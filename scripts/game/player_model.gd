class_name PlayerModel
extends Node3D
## Postać gracza widziana przez przeciwnika (etap 1: zbudowana z brył) wraz ze strefami trafień.
## Strefy trafień poruszają się razem z częściami ciała, więc kucanie i chodzenie zmienia, gdzie trafiasz.

const LAYER_HITBOX := 4

const TEAM_COLORS := [
	{"shirt": Color(0.18, 0.24, 0.36), "vest": Color(0.11, 0.14, 0.2), "pants": Color(0.2, 0.22, 0.27), "helmet": Color(0.14, 0.19, 0.28)},
	{"shirt": Color(0.56, 0.46, 0.31), "vest": Color(0.33, 0.26, 0.17), "pants": Color(0.4, 0.36, 0.28), "helmet": Color(0.17, 0.16, 0.15)},
]

var owner_player: Node = null
var hitboxes: Array[Area3D] = []

var hips: Node3D
var spine: Node3D
var chest: Node3D
var head: Node3D
var arms: Node3D
var weapon_holder: Node3D
var thigh_l: Node3D
var thigh_r: Node3D
var shin_l: Node3D
var shin_r: Node3D
var weapon_model: Node3D
var _arm_meshes: Array[Node3D] = []
var _colors: Dictionary
var _phase := 0.0
var _move_amount := 0.0
var _dead_t := -1.0
var _swing_t := -1.0
var _shadow_only := false


func build(team: int, player: Node) -> void:
	owner_player = player
	_colors = TEAM_COLORS[clampi(team, 0, 1)]
	var pants := WeaponModels.team_mat(_colors["pants"])
	var shirt := WeaponModels.team_mat(_colors["shirt"])
	var vest := WeaponModels.team_mat(_colors["vest"])
	var helmet := WeaponModels.team_mat(_colors["helmet"])

	hips = _node(self, "Hips", Vector3(0, 0.92, 0))
	thigh_l = _node(hips, "ThighL", Vector3(-0.1, 0, 0))
	WeaponModels.box(thigh_l, Vector3(0.15, 0.46, 0.16), Vector3(0, -0.225, 0), pants)
	shin_l = _node(thigh_l, "ShinL", Vector3(0, -0.45, 0))
	WeaponModels.box(shin_l, Vector3(0.13, 0.42, 0.14), Vector3(0, -0.2, 0), pants)
	WeaponModels.box(shin_l, Vector3(0.14, 0.09, 0.26), Vector3(0, -0.425, -0.04), "polymer")
	thigh_r = _node(hips, "ThighR", Vector3(0.1, 0, 0))
	WeaponModels.box(thigh_r, Vector3(0.15, 0.46, 0.16), Vector3(0, -0.225, 0), pants)
	shin_r = _node(thigh_r, "ShinR", Vector3(0, -0.45, 0))
	WeaponModels.box(shin_r, Vector3(0.13, 0.42, 0.14), Vector3(0, -0.2, 0), pants)
	WeaponModels.box(shin_r, Vector3(0.14, 0.09, 0.26), Vector3(0, -0.425, -0.04), "polymer")

	spine = _node(hips, "Spine", Vector3.ZERO)
	WeaponModels.box(spine, Vector3(0.36, 0.27, 0.22), Vector3(0, 0.13, 0), shirt)
	WeaponModels.box(spine, Vector3(0.38, 0.05, 0.24), Vector3(0, 0.02, 0), "polymer")
	chest = _node(spine, "Chest", Vector3(0, 0.26, 0))
	WeaponModels.box(chest, Vector3(0.42, 0.33, 0.25), Vector3(0, 0.16, 0), shirt)
	WeaponModels.box(chest, Vector3(0.44, 0.27, 0.28), Vector3(0, 0.15, 0), vest)
	head = _node(chest, "Head", Vector3(0, 0.37, 0))
	var head_mesh := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.115
	sm.height = 0.25
	head_mesh.mesh = sm
	head_mesh.material_override = WeaponModels.mat("skin")
	head_mesh.position = Vector3(0, 0.09, 0)
	head.add_child(head_mesh)
	var helmet_mesh := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.13
	hm.height = 0.18
	hm.is_hemisphere = true
	helmet_mesh.mesh = hm
	helmet_mesh.material_override = helmet
	helmet_mesh.position = Vector3(0, 0.12, 0)
	head.add_child(helmet_mesh)
	WeaponModels.box(head, Vector3(0.16, 0.035, 0.04), Vector3(0, 0.1, -0.105), "polymer")
	WeaponModels.box(chest, Vector3(0.1, 0.08, 0.1), Vector3(0, 0.34, 0), WeaponModels.mat("skin"))

	arms = _node(chest, "Arms", Vector3(0, 0.25, 0))
	weapon_holder = _node(arms, "WeaponHolder", Vector3(0.07, -0.08, -0.36))

	# Strefy trafień (jak w CS: głowa, klatka, brzuch, nogi).
	_hitbox(head, WeaponData.Hit.HEAD, _sphere(0.13), Vector3(0, 0.1, 0))
	_hitbox(chest, WeaponData.Hit.CHEST, _boxs(Vector3(0.46, 0.36, 0.3)), Vector3(0, 0.17, 0))
	_hitbox(spine, WeaponData.Hit.STOMACH, _boxs(Vector3(0.4, 0.28, 0.27)), Vector3(0, 0.13, 0))
	_hitbox(thigh_l, WeaponData.Hit.LEGS, _boxs(Vector3(0.17, 0.46, 0.19)), Vector3(0, -0.225, 0))
	_hitbox(thigh_r, WeaponData.Hit.LEGS, _boxs(Vector3(0.17, 0.46, 0.19)), Vector3(0, -0.225, 0))
	_hitbox(shin_l, WeaponData.Hit.LEGS, _boxs(Vector3(0.15, 0.46, 0.2)), Vector3(0, -0.22, -0.02))
	_hitbox(shin_r, WeaponData.Hit.LEGS, _boxs(Vector3(0.15, 0.46, 0.2)), Vector3(0, -0.22, -0.02))
	_hitbox(arms, WeaponData.Hit.CHEST, _boxs(Vector3(0.5, 0.14, 0.42)), Vector3(0, -0.06, -0.18))


func _node(parent: Node3D, node_name: String, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = node_name
	n.position = pos
	parent.add_child(n)
	return n


func _sphere(r: float) -> SphereShape3D:
	var s := SphereShape3D.new()
	s.radius = r
	return s


func _boxs(size: Vector3) -> BoxShape3D:
	var b := BoxShape3D.new()
	b.size = size
	return b


func _hitbox(parent: Node3D, group: int, shape: Shape3D, pos: Vector3) -> void:
	var a := Area3D.new()
	a.name = "Hitbox_%d" % hitboxes.size()
	a.collision_layer = LAYER_HITBOX
	a.collision_mask = 0
	a.monitoring = false
	a.monitorable = true
	a.set_meta("hitgroup", group)
	a.set_meta("player", owner_player)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	a.add_child(cs)
	a.position = pos
	parent.add_child(a)
	hitboxes.append(a)


func set_hitboxes_enabled(on: bool) -> void:
	for a in hitboxes:
		a.collision_layer = LAYER_HITBOX if on else 0


func hitbox_rids() -> Array[RID]:
	var out: Array[RID] = []
	for a in hitboxes:
		out.append(a.get_rid())
	return out


func set_shadow_only(on: bool) -> void:
	_shadow_only = on
	_apply_shadow_mode(self)


func _apply_shadow_mode(n: Node) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY if _shadow_only else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for c in n.get_children():
		_apply_shadow_mode(c)


func set_weapon(id: String) -> void:
	if weapon_model:
		weapon_model.queue_free()
	for m in _arm_meshes:
		m.queue_free()
	_arm_meshes.clear()
	weapon_model = WeaponModels.build(id)
	weapon_holder.add_child(weapon_model)
	var sleeve := WeaponModels.team_mat(_colors["shirt"])
	var rh: Vector3 = weapon_holder.position + (weapon_model.get_meta("right_hand") as Vector3)
	_arm_meshes.append(WeaponModels.limb(arms, Vector3(0.21, 0.0, 0.0), rh, 0.09, sleeve))
	if weapon_model.has_meta("left_hand"):
		var lh: Vector3 = weapon_holder.position + (weapon_model.get_meta("left_hand") as Vector3)
		_arm_meshes.append(WeaponModels.limb(arms, Vector3(-0.21, 0.0, 0.0), lh, 0.09, sleeve))
	else:
		_arm_meshes.append(WeaponModels.limb(arms, Vector3(-0.21, 0.0, 0.0), Vector3(-0.2, -0.3, -0.12), 0.09, sleeve))
	_apply_shadow_mode(self)


func muzzle_global() -> Vector3:
	if weapon_model and weapon_model.has_node("Muzzle"):
		return (weapon_model.get_node("Muzzle") as Node3D).global_position
	return global_position + Vector3(0, 1.4, 0)


func play_swing() -> void:
	_swing_t = 0.0


func set_dead(dead: bool) -> void:
	if dead:
		if _dead_t < 0.0:
			_dead_t = 0.0
	else:
		_dead_t = -1.0
		rotation = Vector3.ZERO
		position = Vector3.ZERO
	set_hitboxes_enabled(not dead)


## local_vel: prędkość w układzie postaci (x = w bok, z = przód/tył).
func animate(delta: float, local_vel: Vector3, on_floor: bool, crouch: float, pitch: float) -> void:
	if _dead_t >= 0.0:
		_dead_t = minf(_dead_t + delta * 2.2, 1.0)
		var e := ease(_dead_t, 0.4)
		rotation.x = e * 1.45
		position.y = e * 0.12
		arms.rotation.x = lerpf(arms.rotation.x, -1.2, delta * 4.0)
		return

	var hspeed := Vector2(local_vel.x, local_vel.z).length()
	_move_amount = lerpf(_move_amount, clampf(hspeed / 5.5, 0.0, 1.0), 1.0 - exp(-10.0 * delta))
	if on_floor:
		_phase += hspeed * delta * 2.4
	var swing := sin(_phase) * 0.55 * _move_amount
	if not on_floor:
		swing = 0.25

	# Kucanie: biodra niżej, uda do przodu, łydki do tyłu.
	hips.position.y = lerpf(0.92, 0.56, crouch)
	var thigh_crouch := 0.95 * crouch
	var shin_crouch := -1.9 * crouch
	var back_sign := -1.0 if local_vel.z > 0.3 else 1.0
	thigh_l.rotation.x = thigh_crouch + swing * back_sign
	thigh_r.rotation.x = thigh_crouch - swing * back_sign
	shin_l.rotation.x = shin_crouch - maxf(0.0, -sin(_phase)) * 0.7 * _move_amount
	shin_r.rotation.x = shin_crouch - maxf(0.0, sin(_phase)) * 0.7 * _move_amount
	if not on_floor:
		shin_l.rotation.x = shin_crouch - 0.6
		shin_r.rotation.x = shin_crouch - 0.3
	spine.rotation.x = -0.22 * crouch
	spine.rotation.z = sin(_phase) * 0.04 * _move_amount

	# Celowanie: ręce z bronią i głowa podążają za kątem patrzenia.
	var p := clampf(pitch, -1.2, 1.2)
	arms.rotation.x = p + 0.22 * crouch
	head.rotation.x = p * 0.6 + 0.22 * crouch * 0.5

	if _swing_t >= 0.0:
		_swing_t += delta / 0.4
		arms.rotation.y = sin(clampf(_swing_t, 0.0, 1.0) * PI) * -0.7
		if _swing_t >= 1.0:
			_swing_t = -1.0
			arms.rotation.y = 0.0
