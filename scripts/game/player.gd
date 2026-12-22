class_name Player
extends CharacterBody3D
## Gracz: ruch jak w CS (Source), broń, celowanie, odrzut i synchronizacja przez sieć.
## Każdy gracz steruje swoją postacią u siebie, a host pilnuje życia, pieniędzy, rund i wyników.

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
## Wyciągnięcie zawleczki granatu (s) – dopiero potem granat można rzucić.
const PIN_TIME := 0.32
## Głębokość materiału (m), jaką przebija pocisk danej broni (ściany cieńsze od tego przepuszczają kule).
const PENETRATION := {"ak47": 0.3, "m4a4": 0.28, "awp": 0.5, "deagle": 0.25, "p2000": 0.12, "glock": 0.1}

class PInput:
	var move := Vector2.ZERO
	var jump := false
	var crouch := false
	var walk := false
	var fire := false
	var fire2 := false
	## Prawy przycisk właśnie wciśnięty (luneta AWP).
	var zoom := false
	var reload := false
	var slot := 0
	var inspect := false
	## Wyrzucenie broni (G) i podniesienie leżącej broni (E).
	var drop := false
	var use := false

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
var armor := 0
var helmet := false
var spawn_seq := 0
var spawn_point := Vector3.ZERO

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
## Granaty: rodzaj -> liczba sztuk.
var nades := {}
var current_slot := WeaponData.SLOT_SECONDARY
var last_slot := WeaponData.SLOT_KNIFE
var weapon_id := "glock"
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
## Luneta AWP: 0 = bez, 1 i 2 = kolejne przybliżenia.
var zoom := 0
var _zoom_start := 0.0
var _rezoom := 0
var _rezoom_at := 0.0
var _fire2_was := false
# Granaty.
var _nade_priming := false
var _nade_prime_t := 0.0
var _nade_strength := 1.0
var _nade_thrown_t := -1.0
## Oślepienie granatem błyskowym: do kiedy pełne i jak długo zanika (czas lokalny).
var flash_until := 0.0
var flash_fade := 0.0
var _last_drop_time := -10.0
var _pickup_wait := 0.0
## Glock-18: tryb serii (prawy przycisk), jak w CS – 3 strzały na jedno naciśnięcie.
var burst_mode := false
var _burst_left := 0
var _burst_next := 0.0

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
var _shake := 0.0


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

	_build_model()

	if not simulated:
		physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

	if is_local_human:
		camera = Camera3D.new()
		camera.name = "Camera"
		camera.fov = FOV
		camera.near = 0.01
		camera.far = 400.0
		camera.top_level = true
		camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(camera)
		camera.current = true
		_build_viewmodel()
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


func _build_model() -> void:
	model = PlayerModel.new()
	model.name = "Model"
	add_child(model)
	model.build(team, self)
	if is_local_human:
		model.set_shadow_only(true)


func _build_viewmodel() -> void:
	viewmodel = Viewmodel.new()
	viewmodel.name = "Viewmodel"
	viewmodel.sleeve_color = PlayerModel.TEAM_COLORS[team]["shirt"]
	viewmodel.glove_mat_id = PlayerModel.TEAM_COLORS[team]["glove"]
	camera.add_child(viewmodel)


## Zmiana drużyny (np. po połowie meczu): nowa postać i nowe ręce w barwach drużyny.
func set_team(new_team: int) -> void:
	if new_team == team:
		return
	team = new_team
	var old := model
	remove_child(old)
	old.queue_free()
	_build_model()
	if viewmodel:
		var old_vm := viewmodel
		camera.remove_child(old_vm)
		old_vm.queue_free()
		_build_viewmodel()
	model.set_weapon(weapon_id)
	if viewmodel:
		viewmodel.set_weapon(weapon_id, 0.05)
	model.set_dead(not alive)


# --- Wyposażenie ----------------------------------------------------------------

func default_pistol() -> String:
	return "p2000" if team == WeaponData.TEAM_CT else "glock"


func _fill_ammo(id: String) -> void:
	var w := WeaponData.get_weapon(id)
	ammo[id] = [int(w.get("mag", 0)), int(w.get("reserve", 0))]


func _give_default_loadout() -> void:
	inventory = {WeaponData.SLOT_SECONDARY: default_pistol(), WeaponData.SLOT_KNIFE: "knife"}
	ammo.clear()
	nades.clear()
	for slot in inventory:
		_fill_ammo(inventory[slot])
	current_slot = WeaponData.SLOT_SECONDARY
	last_slot = WeaponData.SLOT_KNIFE
	weapon_id = inventory[current_slot]


## Najlepsza broń do walki (karabin, potem pistolet, potem nóż).
func best_slot() -> int:
	for s in [WeaponData.SLOT_PRIMARY, WeaponData.SLOT_SECONDARY, WeaponData.SLOT_KNIFE]:
		if inventory.has(s):
			return s
	return WeaponData.SLOT_KNIFE


func nade_count(id: String) -> int:
	return int(nades.get(id, 0))


func total_nades() -> int:
	var n := 0
	for k in nades:
		n += int(nades[k])
	return n


func _first_nade(prefer := "") -> String:
	if prefer != "" and nade_count(prefer) > 0:
		return prefer
	for n in WeaponData.NADES:
		if nade_count(n) > 0:
			return n
	return ""


func _next_nade(after: String) -> String:
	var i := WeaponData.NADES.find(after)
	for k in range(1, WeaponData.NADES.size() + 1):
		var n: String = WeaponData.NADES[(i + k) % WeaponData.NADES.size()]
		if nade_count(n) > 0:
			return n
	return ""


func _sync_nade_slot() -> void:
	var cur := str(inventory.get(WeaponData.SLOT_NADE, ""))
	var n := _first_nade(cur)
	if n == "":
		inventory.erase(WeaponData.SLOT_NADE)
	else:
		inventory[WeaponData.SLOT_NADE] = n


## Zakup potwierdzony przez hosta (wywoływane u wszystkich graczy, żeby każdy znał wyposażenie).
func give_item(id: String) -> void:
	if id == "vest":
		armor = 100
		return
	if id == "vesthelm":
		armor = 100
		helmet = true
		return
	if not WeaponData.has_weapon(id):
		return
	var w := WeaponData.get_weapon(id)
	if w["type"] == "grenade":
		nades[id] = nade_count(id) + 1
		_sync_nade_slot()
		return
	var slot := int(w["slot"])
	inventory[slot] = id
	_fill_ammo(id)
	# Jak w CS: po zakupie od razu wyciągamy nową broń (granatów nie).
	if simulated and alive:
		switch_to(slot, true)


## Granat został rzucony (u wszystkich graczy).
func on_nade_used(id: String) -> void:
	nades[id] = maxi(nade_count(id) - 1, 0)
	if nade_count(id) == 0:
		nades.erase(id)
	_sync_nade_slot()


func _apply_weapon_visuals(initial := false) -> void:
	var w := WeaponData.get_weapon(weapon_id)
	model.set_weapon(weapon_id)
	if viewmodel:
		viewmodel.set_weapon(weapon_id, float(w["draw"]))
		if not initial:
			Sfx.play_2d("draw", -12.0)


func switch_to(slot: int, force := false) -> void:
	if not inventory.has(slot):
		return
	if slot == current_slot and not force:
		# Ponowne "4" przełącza na następny rodzaj granatu.
		if slot == WeaponData.SLOT_NADE:
			var n := _next_nade(weapon_id)
			if n == "" or n == weapon_id:
				return
			inventory[slot] = n
		else:
			return
	if slot != current_slot:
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
	_set_zoom(0)
	_rezoom = 0
	_burst_left = 0
	_nade_priming = false
	_nade_thrown_t = -1.0
	if viewmodel:
		viewmodel.cancel_reload()
	_apply_weapon_visuals()


func get_ammo() -> Array:
	return ammo.get(weapon_id, [0, 0])


func is_reloading() -> bool:
	return reload_end_time > 0.0


func is_scoped() -> bool:
	return zoom > 0


func _set_zoom(level: int) -> void:
	if level == zoom:
		return
	zoom = level
	_zoom_start = _now()
	if viewmodel:
		viewmodel.visible = alive and zoom == 0


# --- Odrodzenie, obrażenia, śmierć ----------------------------------------------

## keep – gracz przeżył poprzednią rundę: zostawia bronie, granaty i pancerz (jak w CS).
func respawn(pos: Vector3, p_yaw: float, seq: int, keep := false) -> void:
	spawn_seq = seq
	spawn_point = pos
	alive = true
	visible = true
	hp = 100
	if keep:
		for id in ammo:
			var a: Array = ammo[id]
			a[1] = int(WeaponData.get_weapon(id).get("reserve", 0))
		_sync_nade_slot()
		current_slot = best_slot()
		last_slot = WeaponData.SLOT_KNIFE if current_slot != WeaponData.SLOT_KNIFE else WeaponData.SLOT_SECONDARY
		weapon_id = inventory[current_slot]
	else:
		armor = 0
		helmet = false
		_give_default_loadout()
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
	zoom = 0
	_rezoom = 0
	_burst_left = 0
	_nade_priming = false
	_nade_thrown_t = -1.0
	flash_until = 0.0
	flash_fade = 0.0
	collision.disabled = false
	_snapshots.clear()
	_remote_vel = Vector3.ZERO
	model.set_dead(false)
	# Po śmierci własne ciało było widoczne (kamera śmierci). Po odrodzeniu znowu
	# zostawiamy z niego tylko cień, inaczej nakłada się na widok z pierwszej osoby.
	if is_local_human:
		model.set_shadow_only(true)
	rotation = Vector3(0, yaw, 0)
	draw_end_time = _now() + 0.3
	next_attack_time = draw_end_time
	_apply_weapon_visuals(true)
	reset_physics_interpolation()
	if viewmodel:
		viewmodel.visible = true


func on_damaged(new_hp: int, new_armor: int, killed: bool, attacker_pos: Vector3) -> void:
	hp = new_hp
	armor = new_armor
	if new_armor <= 0:
		helmet = helmet and new_armor > 0
	if simulated:
		tag_time = 0.35
	if killed:
		die(attacker_pos)


func die(killer_pos: Vector3) -> void:
	if not alive:
		return
	alive = false
	hp = 0
	zoom = 0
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


## Siła oślepienia (0..1) w tej chwili.
func flash_amount() -> float:
	var now := _now()
	if now < flash_until:
		return 1.0
	if flash_fade <= 0.0:
		return 0.0
	return clampf(1.0 - (now - flash_until) / flash_fade, 0.0, 1.0)


## Granat błyskowy wybuchł w pos: liczymy oślepienie jak w CS (kąt patrzenia i odległość).
func apply_flash(pos: Vector3) -> float:
	if not alive:
		return 0.0
	var eye := get_eye_position()
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(pos, eye, LAYER_WORLD)
	if not space.intersect_ray(q).is_empty():
		return 0.0
	var to := pos - eye
	var dist := to.length()
	var view := -aim_basis(false).z
	var dot := view.dot(to / maxf(dist, 0.001))
	var angle_f := 1.0
	if dot < 0.55:
		angle_f = lerpf(0.18, 1.0, clampf((dot + 0.5) / 1.05, 0.0, 1.0))
	var dist_f := clampf(1.0 - (dist - 4.0) / 34.0, 0.2, 1.0)
	var s := angle_f * dist_f
	if s < 0.05:
		return 0.0
	var now := _now()
	var full := 2.4 * s * s
	var fade := 3.2 * s
	# Nowy błysk nie skraca trwającego oślepienia.
	var cur_end := flash_until + flash_fade
	if now + full + fade > cur_end:
		flash_until = now + full
		flash_fade = fade
	return s


func add_shake(amount: float) -> void:
	_shake = minf(_shake + amount, 1.0)


# --- Wejście gracza -------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not is_local_human or game == null or game.ui_blocking:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var rel: Vector2 = event.screen_relative
		var k := Settings.sensitivity * 0.022
		if zoom > 0:
			var zs: Array = WeaponData.get_weapon(weapon_id).get("zoom_sens", [1.0, 1.0])
			k *= float(zs[clampi(zoom - 1, 0, zs.size() - 1)])
		yaw -= deg_to_rad(rel.x * k)
		pitch = clampf(pitch - deg_to_rad(rel.y * k), deg_to_rad(-89.0), deg_to_rad(89.0))
		if viewmodel:
			viewmodel.add_sway(rel)
	elif event.is_action_pressed("next_weapon"):
		_cycle_weapon(1)
	elif event.is_action_pressed("prev_weapon"):
		_cycle_weapon(-1)


func _cycle_weapon(dir: int) -> void:
	var slots := [WeaponData.SLOT_PRIMARY, WeaponData.SLOT_SECONDARY, WeaponData.SLOT_KNIFE, WeaponData.SLOT_NADE]
	var i := slots.find(current_slot)
	for step in slots.size():
		i = wrapi(i + dir, 0, slots.size())
		if inventory.has(slots[i]):
			input.slot = slots[i]
			return


func _gather_human_input() -> void:
	var buying: bool = game.buy_open
	var blocked: bool = game.ui_blocking or (Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not buying)
	var slot_request := input.slot
	input = PInput.new()
	if blocked:
		_fire2_was = false
		return
	input.move = Vector2(
		Input.get_action_strength("move_right") - Input.get_action_strength("move_left"),
		Input.get_action_strength("move_back") - Input.get_action_strength("move_forward"))
	input.jump = Input.is_action_just_pressed("jump")
	input.crouch = Input.is_action_pressed("crouch")
	input.walk = Input.is_action_pressed("walk")
	if buying:
		# Przy otwartym sklepie można chodzić, ale nie strzelać (jak w CS).
		return
	input.fire = Input.is_action_pressed("fire")
	input.fire2 = Input.is_action_pressed("fire2")
	input.zoom = input.fire2 and not _fire2_was
	_fire2_was = input.fire2
	input.reload = Input.is_action_just_pressed("reload")
	input.inspect = Input.is_action_just_pressed("inspect")
	input.drop = Input.is_action_just_pressed("drop")
	input.use = Input.is_action_just_pressed("use")
	input.slot = slot_request
	if Input.is_action_just_pressed("slot_1"):
		input.slot = 1
	elif Input.is_action_just_pressed("slot_2"):
		input.slot = 2
	elif Input.is_action_just_pressed("slot_3"):
		input.slot = 3
	elif Input.is_action_just_pressed("slot_4"):
		input.slot = 4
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
	var w := WeaponData.get_weapon(weapon_id)
	var s := float(w["speed"])
	if zoom > 0 and w.has("speed_scoped"):
		s = float(w["speed_scoped"])
	s *= WeaponData.UNIT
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
	if w["type"] == "knife" or w["type"] == "grenade":
		return 0.0
	var base: float = w["inacc_crouch"] if crouch_amount > 0.5 else w["inacc_stand"]
	var move_inacc := float(w["inacc_move"])
	if zoom > 0 and w.has("inacc_scoped"):
		base = float(w["inacc_scoped"])
		move_inacc = float(w["inacc_scoped_move"])
		# Tuż po przyłożeniu oka do lunety celność jeszcze się ustala.
		base += 2.5 * clampf(1.0 - (_now() - _zoom_start) / 0.22, 0.0, 1.0)
	var speed := Vector2(velocity.x, velocity.z).length()
	var maxs := WeaponData.speed_ms(weapon_id)
	var move_frac := clampf((speed - maxs * 0.34) / (maxs * 0.66), 0.0, 1.0)
	var inacc := base + move_inacc * move_frac + shot_inaccuracy
	if not is_on_floor() and simulated:
		inacc += float(w["inacc_air"])
	return inacc


func _update_weapon(delta: float) -> void:
	var w := WeaponData.get_weapon(weapon_id)
	var now := _now()

	# Odrzut wraca do środka, gdy nie strzelamy.
	if now - last_shot_time > minf(float(w.get("cycle", 0.1)) * 1.6, 0.4):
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

	if input.inspect and viewmodel and not is_reloading() and zoom == 0 and not _nade_priming:
		viewmodel.on_inspect()
	if input.drop and (w["type"] == "rifle" or w["type"] == "sniper" or w["type"] == "pistol"):
		_drop_current()
		return
	_check_pickups()

	if w["type"] == "knife":
		_update_knife(w, now)
		return
	if w["type"] == "grenade":
		_update_grenade(w, now)
		return

	# Luneta AWP: prawy przycisk przełącza przybliżenie, po strzale wraca po przeładowaniu zamka.
	if w["type"] == "sniper":
		if _rezoom > 0 and now >= _rezoom_at and not is_reloading():
			if input.fire2 or _rezoom > 0:
				_set_zoom(_rezoom)
				if is_local_human:
					Sfx.play_2d("zoom", -14.0)
			_rezoom = 0
		if input.zoom and not is_reloading() and now >= draw_end_time and now >= next_attack_time - 0.05:
			_rezoom = 0
			_set_zoom((zoom + 1) % 3)
			if is_local_human:
				Sfx.play_2d("zoom", -14.0)

	if w.has("burst"):
		if input.zoom:
			burst_mode = not burst_mode
			_burst_left = 0
			if is_local_human:
				game.hud.show_notice("Tryb: seria 3 strzałów" if burst_mode else "Tryb: pojedyncze strzały")
				Sfx.play_2d("zoom", -10.0)
		# Kolejne pociski serii lecą same, nawet po puszczeniu spustu.
		if _burst_left > 0 and now >= _burst_next and not is_reloading():
			if int(ammo[weapon_id][0]) > 0:
				_burst_left -= 1
				_burst_next = now + 0.055
				_fire_bullet(w, now)
				next_attack_time = now + 0.5
			else:
				_burst_left = 0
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
	if burst_mode and w.has("burst"):
		_burst_left = 2
		_burst_next = now + 0.055
		next_attack_time = now + 0.5


## Wyrzuca broń z ręki (G). Host tworzy ją na ziemi, a wszyscy usuwają ją z wyposażenia gracza.
func _drop_current() -> void:
	var a: Array = get_ammo()
	_last_drop_time = _now()
	game.request_drop(peer_id, current_slot, int(a[0]), int(a[1]), get_eye_position() - Vector3(0, 0.5, 0), -aim_basis(false).z)


## Leżąca broń blisko gracza: E podnosi (i zamienia), a gdy miejsce na broń jest wolne, wystarczy po niej przejść.
func _check_pickups() -> void:
	if _now() < _pickup_wait:
		return
	var d: Dictionary = game.drop_near(global_position)
	if d.is_empty():
		return
	var w := WeaponData.get_weapon(str(d["weapon"]))
	var slot := int(w["slot"])
	var free := not inventory.has(slot)
	var mine_recent := int(d["by"]) == peer_id and _now() - _last_drop_time < 1.5
	if input.use or (free and not mine_recent):
		var a: Array = ammo.get(inventory.get(slot, ""), [0, 0])
		_pickup_wait = _now() + 0.5
		game.request_pickup(peer_id, int(d["id"]), int(a[0]), int(a[1]))


## Wyrzucona broń znika z wyposażenia (wywoływane u wszystkich graczy).
func on_dropped(slot: int) -> void:
	if not inventory.has(slot):
		return
	inventory.erase(slot)
	if simulated and alive and current_slot == slot:
		switch_to(best_slot(), true)


## Podniesiona broń (u wszystkich graczy, z amunicją z leżącej broni).
func on_picked(weapon: String, mag: int, reserve: int) -> void:
	var slot := int(WeaponData.get_weapon(weapon)["slot"])
	inventory[slot] = weapon
	ammo[weapon] = [mag, reserve]
	if simulated and alive:
		switch_to(slot, true)
		if is_local_human:
			Sfx.play_2d("draw", -8.0)


func _start_reload(w: Dictionary) -> void:
	reload_end_time = _now() + float(w["reload"])
	_set_zoom(0)
	_rezoom = 0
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
	if burst_mode and w.has("burst"):
		spread += 1.2
	var dir := -aim_basis(true).z
	dir = _apply_spread(dir, spread)
	var origin := get_eye_position()
	var max_range := float(w["range"]) * WeaponData.UNIT
	var tr := _trace_bullet(origin, dir, max_range, float(PENETRATION.get(weapon_id, 0.0)))
	var hit: Dictionary = tr["hit"]

	recoil_index = minf(recoil_index + 1.0, 29.0)
	shot_inaccuracy = minf(shot_inaccuracy + float(w["inacc_shot"]), float(w["inacc_shot_max"]))

	var end_point := origin + dir * minf(max_range, 120.0)
	var normal := Vector3.UP
	var kind := 0
	for wall in tr["walls"]:
		game.effects.impact(wall[0], wall[1])
		game.effects.impact(wall[2], wall[3])
	if not hit.is_empty():
		end_point = hit["position"]
		normal = hit["normal"]
		var col: Object = hit["collider"]
		if col is Area3D and col.has_meta("player"):
			kind = 1
			var target: Player = col.get_meta("player")
			var group: int = col.get_meta("hitgroup")
			var dist := origin.distance_to(end_point)
			game.report_hit(peer_id, target.peer_id, group, weapon_id, dist, 0, false, false, float(tr["mult"]))
			game.effects.blood(end_point, -dir)
			if is_local_human:
				if group == WeaponData.Hit.HEAD:
					Sfx.play_2d("headshot" if target.helmet and target.armor > 0 else "headshot_flesh", -4.0)
				else:
					Sfx.play_2d("hit_body", -8.0)
				game.hud.on_hit_confirmed(group == WeaponData.Hit.HEAD)
		else:
			game.effects.impact(end_point, normal)

	# AWP: po strzale luneta znika do czasu przeładowania zamka.
	if w["type"] == "sniper":
		if zoom > 0:
			_rezoom = zoom
			_rezoom_at = now + float(w["cycle"]) - 0.08
		_set_zoom(0)

	# Efekty strzału.
	var muzzle := _muzzle_pos()
	if shots_fired % int(w["tracer_every"]) == 1 or int(w["tracer_every"]) == 1:
		game.effects.tracer(muzzle, end_point)
	if is_local_human:
		Sfx.play_2d(w["sound"], -6.0, randf_range(0.97, 1.03))
		viewmodel.on_fire(float(w["view_kick"]))
		muzzle_light.light_energy = 2.0
		add_shake(0.08 * float(w["view_kick"]))
	else:
		Sfx.play_3d(w["sound"], global_position + Vector3(0, 1.4, 0), 2.0, 14.0)
	_net_fire_fx.rpc(WeaponData.index_of(weapon_id), end_point, normal, kind, tr["walls"])


## Lot pocisku z przebijaniem cienkich ścian (drewno, blacha). Zwraca trafienie,
## mnożnik obrażeń po przebiciu i listę przebitych ścian [wejście, normalna, wyjście, normalna].
func _trace_bullet(origin: Vector3, dir: Vector3, max_range: float, pen: float) -> Dictionary:
	var from := origin
	var remaining := max_range
	var mult := 1.0
	var walls := []
	for i in 3:
		var hit := _trace(from, from + dir * remaining)
		if hit.is_empty() or hit["collider"] is Area3D or pen <= 0.0 or i == 2:
			return {"hit": hit, "mult": mult, "walls": walls}
		var entry: Vector3 = hit["position"]
		var probe := entry + dir * pen
		var space := get_world_3d().direct_space_state
		var q := PhysicsRayQueryParameters3D.create(probe, entry, LAYER_WORLD)
		var back := space.intersect_ray(q)
		if back.is_empty() or back["collider"] != hit["collider"]:
			return {"hit": hit, "mult": mult, "walls": walls}
		var thickness := entry.distance_to(back["position"])
		mult *= sqrt(clampf(1.0 - thickness / pen, 0.0, 1.0)) * 0.9
		if mult < 0.15:
			return {"hit": hit, "mult": mult, "walls": walls}
		walls.append([entry, hit["normal"], back["position"], back["normal"]])
		remaining -= from.distance_to(entry) + thickness
		from = (back["position"] as Vector3) + dir * 0.005
	return {"hit": {}, "mult": mult, "walls": walls}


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
		if is_local_human:
			game.hud.on_hit_confirmed(false)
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


## Granaty: wciśnięcie przycisku wyciąga zawleczkę, puszczenie rzuca.
## Lewy – rzut daleki, prawy – lekki rzut z dołu, oba naraz – średni.
func _update_grenade(_w: Dictionary, now: float) -> void:
	if _nade_thrown_t > 0.0:
		if now >= _nade_thrown_t + 0.42:
			_nade_thrown_t = -1.0
			_after_throw()
		return
	if now < draw_end_time or not game.can_move():
		return
	if not _nade_priming:
		if input.fire or input.fire2:
			_nade_priming = true
			_nade_prime_t = now
			if viewmodel:
				viewmodel.on_nade_prime()
			if is_local_human:
				Sfx.play_2d("pin", -8.0)
		else:
			return
	if input.fire or input.fire2:
		_nade_strength = 1.0 if (input.fire and not input.fire2) else (0.0 if not input.fire else 0.5)
		return
	if now - _nade_prime_t < PIN_TIME:
		return
	_throw_nade(now)


func _throw_nade(now: float) -> void:
	var strength := _nade_strength
	# Jak w CS:GO: rzut jest lekko uniesiony względem celownika.
	var src_pitch := -rad_to_deg(pitch)
	src_pitch = -10.0 + src_pitch * (80.0 / 90.0)
	var dir := Basis.from_euler(Vector3(deg_to_rad(-src_pitch), yaw, 0.0)) * Vector3.FORWARD
	var speed := 750.0 * WeaponData.UNIT * clampf(strength * 0.7 + 0.3, 0.3, 1.0)
	var eye := get_eye_position()
	var origin := eye + dir * 0.4 + Vector3(0, -0.3 * (1.0 - strength), 0)
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(eye, origin, LAYER_WORLD)
	var block := space.intersect_ray(q)
	if not block.is_empty():
		origin = (block["position"] as Vector3) - dir * 0.12
	var vel := dir * speed + velocity * 1.25
	_nade_priming = false
	_nade_thrown_t = now
	if viewmodel:
		viewmodel.on_nade_throw()
	else:
		model.play_swing(2)
	if is_local_human:
		Sfx.play_2d("throw", -8.0)
	game.throw_grenade(peer_id, weapon_id, origin, vel)


func _after_throw() -> void:
	var n := _first_nade(weapon_id)
	if n != "":
		inventory[WeaponData.SLOT_NADE] = n
		switch_to(WeaponData.SLOT_NADE, true)
		return
	var back := last_slot if inventory.has(last_slot) and last_slot != WeaponData.SLOT_NADE else best_slot()
	switch_to(back, true)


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
	if is_local_human and viewmodel and viewmodel.visible:
		return viewmodel.muzzle_global()
	if is_local_human and camera:
		return camera.global_position + camera.global_basis * Vector3(0.0, -0.08, -0.5)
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
func _net_fire_fx(weapon_index: int, end_point: Vector3, normal: Vector3, kind: int, walls: Array) -> void:
	if game == null:
		return
	var w := WeaponData.get_weapon(WeaponData.id_at(weapon_index))
	var muzzle := model.muzzle_global()
	game.effects.tracer(muzzle, end_point)
	game.effects.muzzle_light(muzzle)
	for wall in walls:
		game.effects.impact(wall[0], wall[1])
		game.effects.impact(wall[2], wall[3])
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
	var want_fov := FOV
	if alive and zoom > 0:
		var zf: Array = WeaponData.get_weapon(weapon_id).get("zoom_fov", [FOV])
		want_fov = float(zf[clampi(zoom - 1, 0, zf.size() - 1)])
	camera.fov = want_fov
	_shake = move_toward(_shake, 0.0, delta * 2.5)
	if alive:
		var f := Engine.get_physics_interpolation_fraction()
		var eye := lerpf(_prev_eye, _cur_eye, f)
		var origin := get_global_transform_interpolated().origin + Vector3(0, eye, 0)
		var view_p := pitch + deg_to_rad(aim_punch.y * 0.45)
		var view_y := yaw - deg_to_rad(aim_punch.x * 0.45)
		var roll := 0.0
		if _shake > 0.001:
			var t := _now() * 40.0
			view_p += deg_to_rad(sin(t * 1.3) * 1.2 * _shake)
			view_y += deg_to_rad(sin(t * 0.9 + 1.0) * 1.0 * _shake)
			roll = deg_to_rad(sin(t * 1.1 + 2.0) * 0.8 * _shake)
		camera.global_transform = Transform3D(Basis.from_euler(Vector3(view_p, view_y, roll)), origin)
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
