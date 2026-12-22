class_name BotBrain
extends RefCounted
## Bot do treningu (i do automatycznych testów): kupuje broń jak gracz w CS (pełny zakup,
## wymuszony zakup albo oszczędzanie), pilnuje pozycji, chodzi na boki, a gdy zobaczy przeciwnika,
## zatrzymuje się, celuje i strzela krótkimi seriami. Dym zasłania mu widok, a błysk oślepia.

var player: Player
var game: Node
var reaction := 0.55
var aim_error_deg := 2.2
var aim_speed := 7.0
var aim_head := false
var strafe_range := 1.6

var anchor := Vector3.ZERO
var _strafe_dir := 1.0
var _seen_time := 0.0
var _burst := 0.0
var _pause := 0.0
var _err := Vector2.ZERO
var _err_timer := 0.0
var _crouch_timer := 0.0
var _crouching := false
var _tap_toggle := false
var _buy_delay := 0.5
var _bought := false
## Chodzenie po mapie: droga po siatce, ile jeszcze stać w miejscu, wykrywanie zablokowania.
var aggression := 0.5
var _path: Array[Vector3] = []
var _hold_t := 3.0
var _lost_t := 10.0
var _stuck_t := 0.0
var _last_pos := Vector3.ZERO


func _init(p: Player, g: Node, difficulty := 0) -> void:
	player = p
	game = g
	match difficulty:
		0:
			reaction = 0.6
			aim_error_deg = 2.4
			aim_speed = 6.0
			aim_head = false
			aggression = 0.35
		1:
			reaction = 0.4
			aim_error_deg = 1.3
			aim_speed = 9.0
			aim_head = true
			aggression = 0.55
		_:
			reaction = 0.25
			aim_error_deg = 0.4
			aim_speed = 14.0
			aim_head = true
			aggression = 0.7


func reset(at: Vector3) -> void:
	anchor = at
	_seen_time = 0.0
	_burst = 0.0
	_pause = 0.0
	_bought = false
	_buy_delay = randf_range(0.15, 0.45)
	_path.clear()
	_hold_t = randf_range(2.0, 6.0)
	_lost_t = 10.0
	_stuck_t = 0.0


## Zakupy na początku rundy: karabin i pancerz, gdy stać; inaczej Desert Eagle z kamizelką albo oszczędzanie.
func _do_shopping() -> void:
	_bought = true
	var money: int = game.get_money(player.peer_id)
	var items := []
	var rifle := "ak47" if player.team == WeaponData.TEAM_T else "m4a4"
	var rifle_price := int(WeaponData.get_weapon(rifle)["price"])
	var has_primary := player.inventory.has(WeaponData.SLOT_PRIMARY)
	var budget := money
	if not has_primary and budget >= rifle_price + 650:
		if budget >= 4750 + 1000 and randf() < 0.3:
			items.append("awp")
			budget -= 4750
		else:
			items.append(rifle)
			budget -= rifle_price
	elif not has_primary and game.round_number > 1 and budget >= 1350 and randf() < 0.6:
		items.append("deagle")
		budget -= 700
	if player.armor < 100 or not player.helmet:
		var full := Economy.price_for(player, "vesthelm")
		if budget >= full and (has_primary or not items.is_empty() or budget >= 2000):
			items.append("vesthelm")
			budget -= full
		elif player.armor < 100 and budget >= 650:
			items.append("vest")
			budget -= 650
	for it in items:
		game.request_buy(player.peer_id, it)


func think(delta: float, input) -> void:
	if not player.alive:
		return
	if not _bought:
		_buy_delay -= delta
		if _buy_delay <= 0.0:
			_do_shopping()
	var target: Player = game.get_opponent(player.peer_id)
	var sees := false
	var aim_point := Vector3.ZERO
	if target and target.alive:
		aim_point = target.get_head_position() if aim_head else target.get_chest_position()
		sees = _line_of_sight(player.get_eye_position(), target.get_head_position())
	# Oślepiony bot nic nie widzi.
	if player.flash_amount() > 0.35:
		sees = false

	var best := player.best_slot()
	if player.current_slot != best and not player.is_reloading():
		input.slot = best
	var w := WeaponData.get_weapon(player.weapon_id)
	var a: Array = player.get_ammo()
	if w["type"] != "knife" and int(a[0]) == 0 and int(a[1]) > 0 and not player.is_reloading():
		input.reload = true

	if sees:
		_lost_t = 0.0
		_path.clear()
	else:
		_lost_t += delta
	if not sees:
		_seen_time = 0.0
		# Co jakiś czas bot zmienia pozycję: idzie w stronę przeciwnika albo w inne miejsce mapy.
		if _path.is_empty() and game.can_move():
			_hold_t -= delta
			if _hold_t <= 0.0 and _lost_t > 1.0 and player.flash_amount() < 0.3:
				_plan_route(target)
		if not _path.is_empty():
			_follow_path(delta, input)
			return
		# Chodzenie na boki wokół pozycji.
		var right := Basis(Vector3.UP, player.yaw).x
		var off := (player.global_position - anchor).dot(right)
		if off > strafe_range:
			_strafe_dir = -1.0
		elif off < -strafe_range:
			_strafe_dir = 1.0
		input.move = Vector2(_strafe_dir, 0)
		input.walk = true
		if player.flash_amount() > 0.35:
			# Po oślepieniu cofa się i kuca.
			input.move = Vector2(_strafe_dir, 1.0)
			input.crouch = true
		if target and target.alive:
			_turn_towards(target.get_chest_position(), delta * 0.5, Vector2.ZERO)
		if w["type"] != "knife" and int(a[0]) < int(w.get("mag", 0)) / 3 and int(a[1]) > 0 and not player.is_reloading():
			input.reload = true
		if player.is_scoped() and randf() < 0.01:
			input.zoom = true
		return

	_seen_time += delta
	_err_timer -= delta
	if _err_timer <= 0.0:
		_err_timer = randf_range(0.25, 0.6)
		_err = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * aim_error_deg
	var aligned := _turn_towards(aim_point, delta, _err)
	if _seen_time < reaction * 0.5:
		input.move = Vector2(_strafe_dir, 0)
		return
	# Zatrzymanie przed strzałem (jak kontra-strafe), żeby pierwszy pocisk był celny.
	input.move = Vector2.ZERO
	_crouch_timer -= delta
	if _crouch_timer <= 0.0:
		_crouch_timer = randf_range(1.0, 2.5)
		_crouching = randf() < 0.3 and w["type"] != "sniper"
	input.crouch = _crouching
	if w["type"] == "sniper" and not player.is_scoped() and Time.get_ticks_msec() / 1000.0 >= player.next_attack_time:
		input.zoom = true
		return
	if _seen_time < reaction or not aligned:
		return
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	if speed > 1.2:
		return
	if _pause > 0.0:
		_pause -= delta
		return
	_burst += delta
	if _burst > 0.32:
		_burst = 0.0
		_pause = randf_range(0.2, 0.45)
		return
	if w.get("auto", false):
		input.fire = true
	else:
		_tap_toggle = not _tap_toggle
		input.fire = _tap_toggle


func _plan_route(target: Player) -> void:
	var map: GameMap = game.map
	map.build_nav()
	if map.nav_nodes.is_empty():
		_hold_t = 5.0
		return
	var start := map.nearest_node(player.global_position)
	var goal_pos: Vector3
	if target and target.alive and randf() < aggression:
		goal_pos = target.global_position + Vector3(randf_range(-3.0, 3.0), 0.0, randf_range(-3.0, 3.0))
	else:
		goal_pos = map.nav_nodes[randi() % map.nav_nodes.size()]
	_path = map.find_path(start, map.nearest_node(goal_pos))
	# Krótkie odcinki (do ok. 12 m), potem bot znowu chwilę stoi i nasłuchuje.
	if _path.size() > 6:
		_path.resize(6)
	_stuck_t = 0.0
	_last_pos = player.global_position
	if _path.is_empty():
		_hold_t = randf_range(1.0, 3.0)


func _follow_path(delta: float, input) -> void:
	var to := _path[0] - player.global_position
	to.y = 0.0
	if to.length() < 0.7:
		_path.pop_front()
		if _path.is_empty():
			anchor = player.global_position
			_hold_t = randf_range(1.5, 4.5) * (1.4 - aggression)
		return
	var dir := to.normalized()
	var local := Basis(Vector3.UP, player.yaw).inverse() * dir
	input.move = Vector2(local.x, local.z)
	_turn_towards(player.get_eye_position() + dir * 6.0, delta * 0.7, Vector2.ZERO)
	if player.global_position.distance_to(_last_pos) < 0.01:
		_stuck_t += delta
	else:
		_stuck_t = 0.0
	_last_pos = player.global_position
	if _stuck_t > 0.8:
		_path.clear()
		_hold_t = 0.6


func _turn_towards(point: Vector3, delta: float, err_deg: Vector2) -> bool:
	var dir := point - player.get_eye_position()
	if dir.length() < 0.01:
		return true
	var want_yaw := atan2(-dir.x, -dir.z) + deg_to_rad(err_deg.x)
	var want_pitch := atan2(dir.y, Vector2(dir.x, dir.z).length()) + deg_to_rad(err_deg.y)
	var k := 1.0 - exp(-aim_speed * delta)
	player.yaw = lerp_angle(player.yaw, want_yaw, k)
	player.pitch = lerpf(player.pitch, want_pitch, k)
	var diff := absf(angle_difference(player.yaw, want_yaw)) + absf(player.pitch - want_pitch)
	return diff < deg_to_rad(2.5)


func _line_of_sight(from: Vector3, to: Vector3) -> bool:
	var space := player.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, to, Player.LAYER_WORLD)
	if not space.intersect_ray(q).is_empty():
		return false
	return not game.grenades.blocks_sight(from, to)
