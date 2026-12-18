class_name Player
extends CharacterBody3D
## Gracz: ruch jak w CS (Source), broń, celowanie, odrzut i synchronizacja przez sieć.
## Każdy gracz steruje swoją postacią u siebie, a host pilnuje życia, rund i wyników.

const LAYER_WORLD := 1
const LAYER_PLAYERS := 2
const LAYER_HITBOX := 4

# Ruch przeliczony z ustawień CS:GO (jednostki -> metry).
const GRAVITY := 800.0 * WeaponData.UNIT
const JUMP_VELOCITY := 301.993 * WeaponData.UNIT
const ACCELERATE := 5.5
const AIR_ACCELERATE := 12.0
const FRICTION := 5.2
const STOP_SPEED := 80.0 * WeaponData.UNIT
const AIR_SPEED_CAP := 30.0 * WeaponData.UNIT
const WALK_MULT := 0.52
const CROUCH_MULT := 0.34
const STAND_HEIGHT := 72.0 * WeaponData.UNIT
const CROUCH_HEIGHT := 54.0 * WeaponData.UNIT
const STAND_EYE := 64.0 * WeaponData.UNIT
const CROUCH_EYE := 46.0 * WeaponData.UNIT
const RADIUS := 0.4
const CROUCH_SPEED := 7.0
## Poniżej tej prędkości nie słychać kroków (chodzenie z Shiftem jest ciche, jak w CS).
const SILENT_SPEED := 3.45
const FOV := 73.74
const INTERP_DELAY := 0.07

class PInput:
	var move := Vector2.ZERO
	var jump := false
	var crouch := false
	var walk := false
	var fire := false
	var fire2 := false
	var reload := false
	var slot := 0
	var inspect := false

var game: Node = null
var peer_id := 0
var team := 0
var display_name := "Gracz"
var is_bot := false
var simulated := false
var is_local_human := false
var brain: RefCounted = null

# Stan rozgrywki (życie i pancerz ustawia host).
var alive := false
var hp := 100
var armor := 100
var helmet := true
var spawn_seq := 0

# Patrzenie.
var yaw := 0.0
var pitch := 0.0
var aim_punch := Vector2.ZERO
var crouch_amount := 0.0
var _prev_eye := STAND_EYE
var _cur_eye := STAND_EYE

# Broń.
var inventory := {}
var ammo := {}
var current_slot := WeaponData.SLOT_PRIMARY
var last_slot := WeaponData.SLOT_SECONDARY
var weapon_id := "ak47"
var next_attack_time := 0.0
var draw_end_time := 0.0
var reload_end_time := 0.0
var recoil_index := 0.0
var shot_inaccuracy := 0.0
var shots_fired := 0
var trigger_held := false
var last_shot_time := -10.0
var last_knife_hit_time := -10.0
var tag_time := 0.0

var input := PInput.new()

# Węzły.
var collision: CollisionShape3D
var capsule: CapsuleShape3D
var model: PlayerModel
var camera: Camera3D
var viewmodel: Viewmodel
var muzzle_light: OmniLight3D

# Interpolacja przeciwnika.
var _snapshots: Array = []
var _clock_offset := 0.0
var _clock_init := false
var _remote_vel := Vector3.ZERO
var _remote_on_floor := true
var _step_accum := 0.0
var _was_on_floor := true
var _fall_speed := 0.0
var _death_cam_target := Vector3.ZERO
var _death_cam_from := Vector3.ZERO
var _death_t := 0.0


func setup(p_game: Node, p_id: int, p_team: int, p_name: String, p_bot: bool) -> void:
	game = p_game
	peer_id = p_id
	team = p_team
	display_name = p_name
	is_bot = p_bot
	name = str(p_id)


func _enter_tree() -> void:
	set_multiplayer_authority(1 if is_bot else peer_id)


func _ready() -> void:
	simulated = is_multiplayer_authority()
	is_local_human = simulated and not is_bot
	collision_layer = LAYER_PLAYERS
	collision_mask = LAYER_WORLD | LAYER_PLAYERS
	floor_max_angle = deg_to_rad(46.0)
	floor_snap_length = 0.12
	floor_constant_speed = true
	safe_margin = 0.01

	capsule = CapsuleShape3D.new()
	capsule.radius = RADIUS
	capsule.height = STAND_HEIGHT
	collision = CollisionShape3D.new()
	collision.shape = capsule
	collision.position.y = STAND_HEIGHT * 0.5
	add_child(collision)

	model = PlayerModel.new()
	model.name = "Model"
	add_child(model)
	model.build(team, self)

	if not simulated:
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

	if is_local_human:
		model.set_shadow_only(true)
		camera = Camera3D.new()
		camera.name = "Camera"
		camera.fov = FOV
		camera.near = 0.01
		camera.far = 400.0
		camera.top_level = true
		camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(camera)
		camera.current = true
		viewmodel = Viewmodel.new()
		viewmodel.name = "Viewmodel"
		viewmodel.sleeve_color = PlayerModel.TEAM_COLORS[team]["shirt"]
		viewmodel.glove_mat_id = PlayerModel.TEAM_COLORS[team]["glove"]
		camera.add_child(viewmodel)
		muzzle_light = OmniLight3D.new()
		muzzle_light.light_color = Color(1.0, 0.75, 0.4)
		muzzle_light.light_energy = 0.0
		muzzle_light.omni_range = 5.0
		muzzle_light.position = Vector3(0.1, -0.1, -0.6)
		camera.add_child(muzzle_light)

	_give_default_loadout()
	_apply_weapon_visuals(true)
	alive = false
	visible = false


# --- Wyposażenie ----------------------------------------------------------------

func _give_default_loadout() -> void:
	inventory = {WeaponData.SLOT_PRIMARY: "ak47", WeaponData.SLOT_SECONDARY: "p2000", WeaponData.SLOT_KNIFE: "knife"}
	ammo.clear()
	for slot in inventory:
		var w := WeaponData.get_weapon(inventory[slot])
		ammo[inventory[slot]] = [int(w["mag"]), int(w["reserve"])]
	current_slot = WeaponData.SLOT_PRIMARY
	last_slot = WeaponData.SLOT_SECONDARY
	weapon_id = inventory[current_slot]


func _apply_weapon_visuals(initial := false) -> void:
	var w := WeaponData.get_weapon(weapon_id)
	model.set_weapon(weapon_id)
	if viewmodel:
		viewmodel.set_weapon(weapon_id, float(w["draw"]))
		if not initial:
			Sfx.play_2d("draw", -12.0)


func switch_to(slot: int) -> void:
	if not inventory.has(slot) or slot == current_slot:
		return
	last_slot = current_slot
	current_slot = slot
	weapon_id = inventory[slot]
	var w := WeaponData.get_weapon(weapon_id)
	var now := _now()
	draw_end_time = now + float(w["draw"])
	next_attack_time = maxf(next_attack_time, draw_end_time)
	reload_end_time = 0.0
	recoil_index = 0.0
	shots_fired = 0
	if viewmodel:
		viewmodel.cancel_reload()
	_apply_weapon_visuals()


func get_ammo() -> Array:
	return ammo.get(weapon_id, [0, 0])


func is_reloading() -> bool:
	return reload_end_time > 0.0


# --- Odrodzenie, obrażenia, śmierć ----------------------------------------------

func respawn(pos: Vector3, p_yaw: float, seq: int) -> void:
	spawn_seq = seq
	alive = true
	visible = true
	hp = 100
	armor = 100
	helmet = true
	tag_time = 0.0
	global_position = pos
	velocity = Vector3.ZERO
	yaw = p_yaw
	pitch = 0.0
	aim_punch = Vector2.ZERO
	crouch_amount = 0.0
	_set_height(STAND_HEIGHT)
	_prev_eye = STAND_EYE
	_cur_eye = STAND_EYE
	recoil_index = 0.0
	shot_inaccuracy = 0.0
	shots_fired = 0
	reload_end_time = 0.0
	collision.disabled = false
	_snapshots.clear()
	_remote_vel = Vector3.ZERO
	model.set_dead(false)
	# Po śmierci własne ciało było widoczne (kamera śmierci). Po odrodzeniu znowu
	# zostawiamy z niego tylko cień, inaczej nakłada się na widok z pierwszej osoby.
	if is_local_human:
		model.set_shadow_only(true)
	rotation = Vector3(0, yaw, 0)
	_give_default_loadout()
	draw_end_time = _now() + 0.3
	next_attack_time = draw_end_time
	_apply_weapon_visuals(true)
	reset_physics_interpolation()
	if viewmodel:
		viewmodel.visible = true


func on_damaged(new_hp: int, new_armor: int, killed: bool, attacker_pos: Vector3) -> void:
	hp = new_hp
	armor = new_armor
	if simulated:
		tag_time = 0.35
	if killed:
		die(attacker_pos)


func die(killer_pos: Vector3) -> void:
	if not alive:
		return
	alive = false
	hp = 0
	collision.disabled = true
	var away := global_position - killer_pos
	away.y = 0.0
	model.set_dead(true, Basis(Vector3.UP, yaw).inverse() * away)
	velocity = Vector3.ZERO
	if is_local_human:
		viewmodel.visible = false
		model.set_shadow_only(false)
		_death_cam_from = camera.global_position
		_death_cam_target = killer_pos + Vector3(0, 1.4, 0)
		_death_t = 0.0


func get_eye_position() -> Vector3:
	return global_position + Vector3(0, lerpf(STAND_EYE, CROUCH_EYE, crouch_amount), 0)


func get_head_position() -> Vector3:
	return model.head.global_position + Vector3(0, 0.1, 0)


func get_chest_position() -> Vector3:
	return model.chest.global_position + Vector3(0, 0.15, 0)


func aim_basis(extra_punch := true) -> Basis:
	var p := pitch
	var y := yaw
	if extra_punch:
		p += deg_to_rad(aim_punch.y)
		y -= deg_to_rad(aim_punch.x)
	return Basis.from_euler(Vector3(p, y, 0.0))


func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


# --- Wejście gracza -------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not is_local_human or game == null or game.ui_blocking:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var rel: Vector2 = event.screen_relative
		var k := Settings.sensitivity * 0.022
		yaw -= deg_to_rad(rel.x * k)
		pitch = clampf(pitch - deg_to_rad(rel.y * k), deg_to_rad(-89.0), deg_to_rad(89.0))
		if viewmodel:
			viewmodel.add_sway(rel)
	elif event.is_action_pressed("next_weapon"):
		_cycle_weapon(1)
	elif event.is_action_pressed("prev_weapon"):
		_cycle_weapon(-1)


func _cycle_weapon(dir: int) -> void:
	var slots := [WeaponData.SLOT_PRIMARY, WeaponData.SLOT_SECONDARY, WeaponData.SLOT_KNIFE]
	var i := slots.find(current_slot)
	for step in 3:
		i = wrapi(i + dir, 0, 3)
		if inventory.has(slots[i]):
			input.slot = slots[i]
			return


func _gather_human_input() -> void:
	var blocked: bool = game.ui_blocking or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED
	var slot_request := input.slot
	input = PInput.new()
	if blocked:
		return
	input.move = Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_back") - Input.get_action_strength("move_forward"))
	input.jump = Input.is_action_just_pressed("jump")
	input.crouch = Input.is_action_pressed("crouch")
	input.walk = Input.is_action_pressed("walk")
	input.fire = Input.is_action_pressed("fire")
	input.fire2 = Input.is_action_pressed("fire2")
	input.reload = Input.is_action_just_pressed("reload")
	input.inspect = Input.is_action_just_pressed("inspect")
	input.slot = slot_request
	if Input.is_action_just_pressed("slot_1"):
		input.slot = 1
	elif Input.is_action_just_pressed("slot_2"):
		input.slot = 2
	elif Input.is_action_just_pressed("slot_3"):
		input.slot = 3
	elif Input.is_action_just_pressed("last_weapon"):
		input.slot = last_slot


# --- Pętla fizyki -----------------------------------------------------------------

func _physics_process(delta: float) -> void:
	if game == null:
		return
	if not simulated:
		return
	_prev_eye = _cur_eye
	if brain:
		input = PInput.new()
		brain.call("think", delta, input)
	elif is_local_human:
		_gather_human_input()
	if not alive:
		input = PInput.new()
	if not game.can_move():
		var keep_slot := input.slot
		input = PInput.new()
		input.slot = keep_slot

	if alive:
		_update_crouch(delta)
		_move(delta)
	else:
		velocity = Vector3.ZERO
	_update_weapon(delta)
	_cur_eye = lerpf(STAND_EYE, CROUCH_EYE, crouch_amount)
	rotation = Vector3(0, yaw, 0)
	if alive:
		_send_state()


func _update_crouch(delta: float) -> void:
	var target := 1.0 if input.crouch else 0.0
	if target < crouch_amount and not _can_stand():
		target = crouch_amount
	var old_h := capsule.height
	crouch_amount = move_toward(crouch_amount, target, CROUCH_SPEED * delta)
	var new_h := lerpf(STAND_HEIGHT, CROUCH_HEIGHT, crouch_amount)
	if absf(new_h - old_h) > 0.0001:
		_set_height(new_h)
		# W powietrzu podkulamy nogi (głowa zostaje w miejscu), jak przy crouch-jumpie w CS.
		if not is_on_floor() and new_h < old_h:
			global_position.y += old_h - new_h


func _set_height(h: float) -> void:
	capsule.height = maxf(h, RADIUS * 2.0 + 0.01)
	collision.position.y = h * 0.5


func _can_stand() -> bool:
	var space := get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var s := CapsuleShape3D.new()
	s.radius = RADIUS - 0.02
	s.height = STAND_HEIGHT
	q.shape = s
	q.transform = Transform3D(Basis.IDENTITY, global_position + Vector3(0, STAND_HEIGHT * 0.5 + 0.02, 0))
	q.collision_mask = LAYER_WORLD
	return space.intersect_shape(q, 1).is_empty()


func _max_speed() -> float:
	var s := WeaponData.speed_ms(weapon_id)
	if input.walk:
		s *= WALK_MULT
	if crouch_amount > 0.5:
		s *= CROUCH_MULT
	if tag_time > 0.0:
		s *= 0.45
	return s


func _move(delta: float) -> void:
	tag_time = maxf(tag_time - delta, 0.0)
	var wish := Vector3(input.move.x, 0, input.move.y)
	if wish.length() > 1.0:
		wish = wish.normalized()
	wish = Basis(Vector3.UP, yaw) * wish
	var wishdir := wish.normalized() if wish.length() > 0.001 else Vector3.ZERO
	var wishspeed := _max_speed() * minf(wish.length(), 1.0)
	var on_floor := is_on_floor()

	if on_floor:
		if input.jump:
			velocity.y = JUMP_VELOCITY
			on_floor = false
			_play_step(true)
		else:
			_apply_friction(delta)
			velocity.y = 0.0
	if on_floor:
		_accelerate(wishdir, wishspeed, ACCELERATE, delta)
	else:
		_air_accelerate(wishdir, wishspeed, delta)
		velocity.y -= GRAVITY * delta

	_fall_speed = -velocity.y
	move_and_slide()

	var now_on_floor := is_on_floor()
	if now_on_floor and not _was_on_floor:
		if _fall_speed > 4.0:
			_play_step(true)
			if viewmodel:
				viewmodel.on_land(clampf(_fall_speed / 9.0, 0.2, 1.0))
	_was_on_floor = now_on_floor

	var hspeed := Vector2(velocity.x, velocity.z).length()
	if now_on_floor and hspeed > SILENT_SPEED and crouch_amount < 0.5:
		_step_accum += hspeed * delta
		if _step_accum > 2.1:
			_step_accum = 0.0
			_play_step(false)


func _apply_friction(delta: float) -> void:
	var v := Vector3(velocity.x, 0, velocity.z)
	var speed := v.length()
	if speed < 0.01:
		velocity.x = 0.0
		velocity.z = 0.0
		return
	var control := maxf(speed, STOP_SPEED)
	var drop := control * FRICTION * delta
	var new_speed := maxf(speed - drop, 0.0)
	var k := new_speed / speed
	velocity.x *= k
	velocity.z *= k


func _accelerate(wishdir: Vector3, wishspeed: float, accel: float, delta: float) -> void:
	var current := Vector3(velocity.x, 0, velocity.z).dot(wishdir)
	var add := wishspeed - current
	if add <= 0.0:
		return
	var a := minf(accel * delta * wishspeed, add)
	velocity.x += a * wishdir.x
	velocity.z += a * wishdir.z


func _air_accelerate(wishdir: Vector3, wishspeed: float, delta: float) -> void:
	var capped := minf(wishspeed, AIR_SPEED_CAP)
	var current := Vector3(velocity.x, 0, velocity.z).dot(wishdir)
	var add := capped - current
	if add <= 0.0:
		return
	var a := minf(AIR_ACCELERATE * wishspeed * delta, add)
	velocity.x += a * wishdir.x
	velocity.z += a * wishdir.z


func _play_step(loud: bool) -> void:
	var vol := -6.0 if loud else -10.0
	if is_local_human:
		Sfx.play_2d(Sfx.random_step(), vol - 6.0, randf_range(0.9, 1.1))
	else:
		Sfx.play_3d(Sfx.random_step(), global_position, vol + 4.0, 6.0, randf_range(0.9, 1.1))


# --- Broń -----------------------------------------------------------------------

func current_inaccuracy() -> float:
	var w := WeaponData.get_weapon(weapon_id)
	if w["type"] == "knife":
		return 0.0
	var base: float = w["inacc_crouch"] if crouch_amount > 0.5 else w["inacc_stand"]
	var speed := Vector2(velocity.x, velocity.z).length()
	var maxs := WeaponData.speed_ms(weapon_id)
	var move_frac := clampf((speed - maxs * 0.34) / (maxs * 0.66), 0.0, 1.0)
	var inacc := base + float(w["inacc_move"]) * move_frac + shot_inaccuracy
	if not is_on_floor() and simulated:
		inacc += float(w["inacc_air"])
	return inacc


func _update_weapon(delta: float) -> void:
	var w := WeaponData.get_weapon(weapon_id)
	var now := _now()

	# Odrzut wraca do środka, gdy nie strzelamy.
	if now - last_shot_time > float(w.get("cycle", 0.1)) * 1.6:
		recoil_index = maxf(recoil_index - delta * 22.0, 0.0)
	shot_inaccuracy = maxf(shot_inaccuracy - float(w.get("inacc_recover", 5.0)) * delta, 0.0)
	var target_punch := WeaponData.punch_at(weapon_id, recoil_index)
	aim_punch = aim_punch.lerp(target_punch, 1.0 - exp(-25.0 * delta))
	if muzzle_light:
		muzzle_light.light_energy = move_toward(muzzle_light.light_energy, 0.0, delta * 60.0)

	if not alive:
		return
	if input.slot != 0:
		switch_to(input.slot)
		input.slot = 0
		w = WeaponData.get_weapon(weapon_id)

	# Koniec przeładowania.
	if reload_end_time > 0.0 and now >= reload_end_time:
		reload_end_time = 0.0
		var a: Array = ammo[weapon_id]
		var need := int(w["mag"]) - int(a[0])
		var take := mini(need, int(a[1]))
		a[0] = int(a[0]) + take
		a[1] = int(a[1]) - take
		ammo[weapon_id] = a

	if input.inspect and viewmodel and not is_reloading():
		viewmodel.on_inspect()

	if w["type"] == "knife":
		_update_knife(w, now)
		return

	var mag: int = ammo[weapon_id][0]
	if input.reload and not is_reloading() and mag < int(w["mag"]) and int(ammo[weapon_id][1]) > 0:
		_start_reload(w)

	if not input.fire:
		trigger_held = false
		if now - last_shot_time > 0.25:
			shots_fired = 0
		return
	if is_reloading() or now < next_attack_time or now < draw_end_time:
		return
	if not bool(w["auto"]) and trigger_held:
		return
	trigger_held = true
	if mag <= 0:
		if is_local_human:
			Sfx.play_2d("dry_fire", -8.0)
		next_attack_time = now + 0.25
		if int(ammo[weapon_id][1]) > 0:
			_start_reload(w)
		return
	_fire_bullet(w, now)


func _start_reload(w: Dictionary) -> void:
	reload_end_time = _now() + float(w["reload"])
	# Dźwięki przeładowania odtwarza animacja z pierwszej osoby (zgrane z ruchem rąk).
	if viewmodel:
		viewmodel.on_reload(float(w["reload"]))
	else:
		model.play_reload(float(w["reload"]))
	_net_reload.rpc()


func _fire_bullet(w: Dictionary, now: float) -> void:
	ammo[weapon_id][0] = int(ammo[weapon_id][0]) - 1
	next_attack_time = now + float(w["cycle"])
	last_shot_time = now
	shots_fired += 1

	var spread := current_inaccuracy()
	var dir := -aim_basis(true).z
	dir = _apply_spread(dir, spread)
	var origin := get_eye_position()
	var max_range := float(w["range"]) * WeaponData.UNIT
	var hit := _trace(origin, origin + dir * max_range)

	recoil_index = minf(recoil_index + 1.0, 29.0)
	shot_inaccuracy = minf(shot_inaccuracy + float(w["inacc_shot"]), float(w["inacc_shot_max"]))

	var end_point := origin + dir * minf(max_range, 120.0)
	var normal := Vector3.UP
	var kind := 0
	if not hit.is_empty():
		end_point = hit["position"]
		normal = hit["normal"]
		var col: Object = hit["collider"]
		if col is Area3D and col.has_meta("player"):
			kind = 1
			var target: Player = col.get_meta("player")
			var group: int = col.get_meta("hitgroup")
			var dist := origin.distance_to(end_point)
			game.report_hit(peer_id, target.peer_id, group, weapon_id, dist, 0, false)
			game.effects.blood(end_point, -dir)
			if is_local_human:
				if group == WeaponData.Hit.HEAD:
					Sfx.play_2d("headshot" if target.helmet and target.armor > 0 else "headshot_flesh", -4.0)
				else:
					Sfx.play_2d("hit_body", -8.0)
		else:
			game.effects.impact(end_point, normal)

	# Efekty strzału.
	var muzzle := _muzzle_pos()
	if shots_fired % int(w["tracer_every"]) == 1 or int(w["tracer_every"]) == 1:
		game.effects.tracer(muzzle, end_point)
	if is_local_human:
		Sfx.play_2d(w["sound"], -6.0, randf_range(0.97, 1.03))
		viewmodel.on_fire(float(w["view_kick"]))
		muzzle_light.light_energy = 2.0
	else:
		Sfx.play_3d(w["sound"], global_position + Vector3(0, 1.4, 0), 2.0, 14.0)
	_net_fire_fx.rpc(WeaponData.index_of(weapon_id), end_point, normal, kind)


func _update_knife(w: Dictionary, now: float) -> void:
	if now < next_attack_time or now < draw_end_time:
		return
	var attack := -1
	if input.fire2:
		attack = 1
	elif input.fire:
		attack = 0
	if attack < 0:
		return
	var reach: float = w["stab_range"] if attack == 1 else w["slash_range"]
	var origin := get_eye_position()
	var dir := -aim_basis(false).z
	var hit := _trace(origin, origin + dir * reach)
	if hit.is_empty():
		# Drugi promień trochę niżej, żeby łatwiej trafić w tułów.
		var dir2 := (dir + Vector3(0, -0.25, 0)).normalized()
		hit = _trace(origin, origin + dir2 * reach)
	var landed := false
	var got_hit := not hit.is_empty()
	if got_hit and hit["collider"] is Area3D and (hit["collider"] as Area3D).has_meta("player"):
		var target: Player = (hit["collider"] as Area3D).get_meta("player")
		var group: int = (hit["collider"] as Area3D).get_meta("hitgroup")
		var to_me := (global_position - target.global_position)
		to_me.y = 0
		var target_fwd := -Basis(Vector3.UP, target.yaw).z
		var backstab := to_me.length() > 0.01 and target_fwd.dot(to_me.normalized()) < -0.45
		var consecutive := attack == 0 and now - last_knife_hit_time < 1.0
		game.report_hit(peer_id, target.peer_id, group, "knife", origin.distance_to(hit["position"]), attack, backstab, consecutive)
		game.effects.blood(hit["position"], -dir)
		last_knife_hit_time = now
		landed = true
	elif got_hit:
		game.effects.impact(hit["position"], hit["normal"])
	if attack == 1:
		next_attack_time = now + float(w["stab_cycle"])
	else:
		next_attack_time = now + float(w["slash_cycle"] if (landed or got_hit) else w["slash_cycle_miss"])
	if viewmodel:
		viewmodel.on_knife(attack)
	else:
		model.play_swing(attack)
	var snd := "knife_hit" if got_hit else ("knife_stab" if attack == 1 else "knife_swing")
	if is_local_human:
		Sfx.play_2d(snd, -6.0)
	else:
		Sfx.play_3d(snd, global_position + Vector3(0, 1.2, 0), 0.0, 6.0)
	_net_knife_fx.rpc(attack, 1 if got_hit else 0)


func _trace(from: Vector3, to: Vector3) -> Dictionary:
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, to, LAYER_WORLD | LAYER_HITBOX)
	q.collide_with_areas = true
	q.collide_with_bodies = true
	var ex: Array[RID] = [get_rid()]
	ex.append_array(model.hitbox_rids())
	q.exclude = ex
	return space.intersect_ray(q)


func _apply_spread(dir: Vector3, deg: float) -> Vector3:
	if deg <= 0.0:
		return dir
	var r := deg_to_rad(deg) * randf()
	var theta := randf() * TAU
	var right := dir.cross(Vector3.UP)
	if right.length() < 0.01:
		right = Vector3.RIGHT
	right = right.normalized()
	var up := right.cross(dir).normalized()
	return (dir + (right * cos(theta) + up * sin(theta)) * tan(r)).normalized()


func _muzzle_pos() -> Vector3:
	if is_local_human and viewmodel:
		return viewmodel.muzzle_global()
	return model.muzzle_global()


# --- Sieć -----------------------------------------------------------------------

func _send_state() -> void:
	_net_state.rpc(spawn_seq, global_position, velocity, yaw, pitch, crouch_amount,
		WeaponData.index_of(weapon_id), is_on_floor(), _now())


@rpc("authority", "call_remote", "unreliable_ordered")
func _net_state(seq: int, pos: Vector3, vel: Vector3, p_yaw: float, p_pitch: float, crouch: float,
		weapon_index: int, on_floor: bool, t: float) -> void:
	if seq != spawn_seq:
		return
	var local_t := _now()
	var offset := local_t - t
	if not _clock_init:
		_clock_offset = offset
		_clock_init = true
	elif offset < _clock_offset:
		_clock_offset = offset
	else:
		_clock_offset = lerpf(_clock_offset, offset, 0.02)
	_snapshots.append([t, pos, p_yaw, p_pitch, crouch, vel, on_floor])
	if _snapshots.size() > 30:
		_snapshots.pop_front()
	var wid := WeaponData.id_at(weapon_index)
	if wid != weapon_id:
		weapon_id = wid
		model.set_weapon(wid)


@rpc("authority", "call_remote", "unreliable")
func _net_fire_fx(weapon_index: int, end_point: Vector3, normal: Vector3, kind: int) -> void:
	if game == null:
		return
	var w := WeaponData.get_weapon(WeaponData.id_at(weapon_index))
	var muzzle := model.muzzle_global()
	game.effects.tracer(muzzle, end_point)
	game.effects.muzzle_light(muzzle)
	if kind == 1:
		game.effects.blood(end_point, normal)
	else:
		game.effects.impact(end_point, normal)
	Sfx.play_3d(w.get("sound", "ak47_shot"), muzzle, 3.0, 16.0, randf_range(0.97, 1.03))


@rpc("authority", "call_remote", "unreliable")
func _net_knife_fx(attack: int, hit: int) -> void:
	model.play_swing(attack)
	var snd := "knife_hit" if hit == 1 else ("knife_stab" if attack == 1 else "knife_swing")
	Sfx.play_3d(snd, global_position + Vector3(0, 1.2, 0), 0.0, 6.0)


@rpc("authority", "call_remote", "reliable")
func _net_reload() -> void:
	model.play_reload(float(WeaponData.get_weapon(weapon_id).get("reload", 2.0)))
	Sfx.play_3d("reload_out", global_position + Vector3(0, 1.3, 0), -4.0, 5.0)


# --- Każda klatka: kamera, animacje, interpolacja przeciwnika ------------------------

func _process(delta: float) -> void:
	if game == null:
		return
	if not simulated:
		_interpolate_remote(delta)

	var vel := velocity if simulated else _remote_vel
	var floor_now := is_on_floor() if simulated else _remote_on_floor
	var local_vel := Basis(Vector3.UP, yaw).inverse() * vel
	model.animate(delta, local_vel, floor_now, crouch_amount, pitch)

	if is_local_human:
		_update_camera(delta)
		var hspeed := Vector2(velocity.x, velocity.z).length()
		viewmodel.animate(delta, clampf(hspeed / 6.0, 0.0, 1.0), floor_now, crouch_amount)


func _update_camera(delta: float) -> void:
	if alive:
		var f := Engine.get_physics_interpolation_fraction()
		var eye := lerpf(_prev_eye, _cur_eye, f)
		var origin := get_global_transform_interpolated().origin + Vector3(0, eye, 0)
		var view_p := pitch + deg_to_rad(aim_punch.y * 0.45)
		var view_y := yaw - deg_to_rad(aim_punch.x * 0.45)
		camera.global_transform = Transform3D(Basis.from_euler(Vector3(view_p, view_y, 0.0)), origin)
	elif spawn_seq == 0:
		# Przed pierwszą rundą: widok z góry na mapę.
		camera.global_transform = Transform3D(Basis.looking_at(Vector3(0, -12, -18), Vector3.UP), Vector3(0, 12, 18))
	else:
		# Kamera po śmierci: odjeżdża w górę i patrzy na zabójcę.
		_death_t = minf(_death_t + delta * 0.8, 1.0)
		var e := ease(_death_t, 0.3)
		var corpse := global_position + Vector3(0, 0.4, 0)
		var away := (corpse - _death_cam_target)
		away.y = 0
		away = away.normalized() if away.length() > 0.01 else Vector3.BACK
		var cam_pos := _death_cam_from.lerp(corpse + away * 2.2 + Vector3(0, 2.0, 0), e)
		var look := corpse.lerp(_death_cam_target, 0.5)
		if cam_pos.distance_to(look) > 0.1:
			camera.global_transform = Transform3D(Basis.looking_at(look - cam_pos, Vector3.UP), cam_pos)


func _interpolate_remote(delta: float) -> void:
	if _snapshots.is_empty() or not alive:
		return
	var render_t := _now() - _clock_offset - INTERP_DELAY
	var a: Array = _snapshots[0]
	var b: Array = _snapshots[0]
	var found := false
	for i in range(_snapshots.size() - 1):
		if float(_snapshots[i][0]) <= render_t and float(_snapshots[i + 1][0]) >= render_t:
			a = _snapshots[i]
			b = _snapshots[i + 1]
			found = true
			break
	var pos: Vector3
	if found:
		var span := float(b[0]) - float(a[0])
		var f := 0.0 if span <= 0.0 else (render_t - float(a[0])) / span
		pos = (a[1] as Vector3).lerp(b[1], f)
		yaw = lerp_angle(float(a[2]), float(b[2]), f)
		pitch = lerpf(float(a[3]), float(b[3]), f)
		crouch_amount = lerpf(float(a[4]), float(b[4]), f)
		_remote_vel = b[5]
		_remote_on_floor = b[6]
	else:
		var last: Array = _snapshots[_snapshots.size() - 1]
		if render_t > float(last[0]):
			# Brak nowszych danych: krótka ekstrapolacja.
			var ahead := minf(render_t - float(last[0]), 0.1)
			pos = (last[1] as Vector3) + (last[5] as Vector3) * ahead
			b = last
		else:
			pos = a[1]
			b = a
		yaw = float(b[2])
		pitch = float(b[3])
		crouch_amount = float(b[4])
		_remote_vel = b[5]
		_remote_on_floor = b[6]
	global_position = pos
	rotation = Vector3(0, yaw, 0)
	_set_height(lerpf(STAND_HEIGHT, CROUCH_HEIGHT, crouch_amount))
	# Usuwamy stare próbki.
	while _snapshots.size() > 2 and float(_snapshots[1][0]) < render_t - 0.5:
		_snapshots.pop_front()

	# Kroki przeciwnika słychać tylko, gdy biegnie.
	var hspeed := Vector2(_remote_vel.x, _remote_vel.z).length()
	if _remote_on_floor and hspeed > SILENT_SPEED and crouch_amount < 0.5:
		_step_accum += hspeed * delta
		if _step_accum > 2.1:
			_step_accum = 0.0
			_play_step(false)
	var falling: bool = not _remote_on_floor
	if _was_on_floor and falling:
		_fall_speed = 0.0
	if not falling and not _was_on_floor and _remote_vel.y < -4.0:
		_play_step(true)
	_was_on_floor = not falling
