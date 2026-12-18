class_name BotBrain
extends RefCounted
## Prosty bot do treningu (i do automatycznych testów): pilnuje pozycji, chodzi na boki,
## a gdy zobaczy przeciwnika, zatrzymuje się, celuje i strzela krótkimi seriami.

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


func _init(p: Player, g: Node, difficulty := 0) -> void:
	player = p
	game = g
	match difficulty:
		0:
			reaction = 0.6
			aim_error_deg = 2.4
			aim_speed = 6.0
			aim_head = false
		1:
			reaction = 0.4
			aim_error_deg = 1.3
			aim_speed = 9.0
			aim_head = true
		_:
			reaction = 0.25
			aim_error_deg = 0.4
			aim_speed = 14.0
			aim_head = true


func reset(at: Vector3) -> void:
	anchor = at
	_seen_time = 0.0
	_burst = 0.0
	_pause = 0.0


func think(delta: float, input) -> void:
	if not player.alive:
		return
	var target: Player = game.get_opponent(player.peer_id)
	var sees := false
	var aim_point := Vector3.ZERO
	if target and target.alive:
		aim_point = target.get_head_position() if aim_head else target.get_chest_position()
		sees = _line_of_sight(player.get_eye_position(), target.get_head_position())

	if player.weapon_id != "ak47" and player.inventory.has(WeaponData.SLOT_PRIMARY):
		input.slot = WeaponData.SLOT_PRIMARY
	var a: Array = player.get_ammo()
	if int(a[0]) == 0 and int(a[1]) > 0 and not player.is_reloading():
		input.reload = true

	if not sees:
		_seen_time = 0.0
		# Chodzenie na boki wokół pozycji.
		var right := Basis(Vector3.UP, player.yaw).x
		var off := (player.global_position - anchor).dot(right)
		if off > strafe_range:
			_strafe_dir = -1.0
		elif off < -strafe_range:
			_strafe_dir = 1.0
		input.move = Vector2(_strafe_dir, 0)
		input.walk = true
		if target and target.alive:
			_turn_towards(target.get_chest_position(), delta * 0.5, Vector2.ZERO)
		if int(a[0]) < 10 and int(a[1]) > 0 and not player.is_reloading():
			input.reload = true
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
		_crouching = randf() < 0.3
	input.crouch = _crouching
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
	if WeaponData.get_weapon(player.weapon_id)["auto"]:
		input.fire = true
	else:
		_tap_toggle = not _tap_toggle
		input.fire = _tap_toggle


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
	return space.intersect_ray(q).is_empty()
