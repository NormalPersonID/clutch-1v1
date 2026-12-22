class_name PlayerModel
extends Node3D
## Postać gracza widziana przez przeciwnika wraz ze strefami trafień.
## CT: mundur, kamizelka z ładownicami, hełm z goglami i słuchawkami, nakolanniki.
## TT: kurtka, kominiarka, chusta, oporządzenie z ładownicami na magazynki AK.
## Ręce same dopasowują się do broni (odwrotna kinematyka), nogi mają cykl chodu,
## a śmierć to upadek w stronę od strzelającego.
## Strefy trafień poruszają się razem z częściami ciała, więc kucanie i chodzenie zmienia, gdzie trafiasz.

const LAYER_HITBOX := 4

const TEAM_COLORS := [
	{"shirt": Color(0.2, 0.25, 0.34), "vest": Color(0.1, 0.115, 0.14), "pants": Color(0.17, 0.2, 0.26),
		"helmet": Color(0.13, 0.16, 0.21), "mask": Color(0.06, 0.06, 0.065), "accent": Color(0.07, 0.07, 0.08), "glove": "glove_ct"},
	{"shirt": Color(0.47, 0.4, 0.29), "vest": Color(0.29, 0.27, 0.19), "pants": Color(0.33, 0.31, 0.25),
		"helmet": Color(0.12, 0.12, 0.12), "mask": Color(0.09, 0.085, 0.08), "accent": Color(0.66, 0.58, 0.44), "glove": "glove_t"},
]

## Gdzie trzymana jest broń (węzeł WeaponHolder w układzie ramion) i pod jakim kątem.
const HOLD := {
	"ak47": [Vector3(0.1, 0.06, -0.33), Vector3(0, 0, 0)],
	"m4a4": [Vector3(0.1, 0.06, -0.33), Vector3(0, 0, 0)],
	"awp": [Vector3(0.1, 0.045, -0.33), Vector3(0, 0, 0)],
	"p2000": [Vector3(0.03, 0.02, -0.4), Vector3(0, 0, 0)],
	"glock": [Vector3(0.03, 0.02, -0.4), Vector3(0, 0, 0)],
	"deagle": [Vector3(0.03, 0.02, -0.4), Vector3(0, 0, 0)],
	"knife": [Vector3(0.15, -0.12, -0.3), Vector3(-8, 12, 0)],
	"he": [Vector3(0.17, -0.04, -0.3), Vector3(0, 0, 0)],
	"flash": [Vector3(0.17, -0.04, -0.3), Vector3(0, 0, 0)],
	"smoke": [Vector3(0.17, -0.04, -0.3), Vector3(0, 0, 0)],
}
const SHOULDER_R := Vector3(0.18, 0.25, -0.02)
const SHOULDER_L := Vector3(-0.17, 0.25, -0.1)
const UPPER_LEN := 0.29
const FORE_LEN := 0.27

var owner_player: Node = null
var hitboxes: Array[Area3D] = []
var team := 0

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
var foot_l: Node3D
var foot_r: Node3D
var weapon_model: Node3D
var weapon_id := ""
var _colors: Dictionary
var _rhand: HandModel
var _lhand: HandModel
var _limbs := {}
var _phase := 0.0
var _move_amount := 0.0
var _dead_t := -1.0
var _fall_dir := Vector3.BACK
var _swing_t := -1.0
var _swing_kind := 0
var _reload_t := -1.0
var _reload_dur := 1.0
var _shadow_only := false
var _mag: Node3D
var _mag_rest := Transform3D.IDENTITY


func build(p_team: int, player: Node) -> void:
	owner_player = player
	team = clampi(p_team, 0, 1)
	_colors = TEAM_COLORS[team]
	var pants := WeaponModels.team_mat(_colors["pants"])
	var shirt := WeaponModels.team_mat(_colors["shirt"])
	var vest := WeaponModels.team_mat(_colors["vest"], "gear")
	var mask := WeaponModels.team_mat(_colors["mask"])
	var accent := WeaponModels.team_mat(_colors["accent"])
	var helmet := WeaponModels.team_mat(_colors["helmet"], "gear")
	var strap := WeaponModels.mat("strap")
	var rubber := WeaponModels.mat("rubber")
	var ct := team == 0

	# --- Biodra i nogi ---
	hips = _node(self, "Hips", Vector3(0, 0.92, 0))
	MeshKit.inst(hips, MeshKit.ellipsoid(Vector3(0.165, 0.11, 0.115)), pants)
	MeshKit.inst(hips, MeshKit.rbox(Vector3(0.345, 0.05, 0.245), 0.022), strap, Vector3(0, 0.07, 0))
	MeshKit.inst(hips, MeshKit.rbox(Vector3(0.05, 0.034, 0.012), 0.004), WeaponModels.mat("metal_light"), Vector3(0, 0.07, -0.124))
	for side in [-1.0, 1.0]:
		var thigh := _node(hips, "Thigh" + ("L" if side < 0 else "R"), Vector3(0.095 * side, -0.02, 0))
		MeshKit.inst(thigh, MeshKit.capsule(0.084, 0.064, 0.4), pants, Vector3.ZERO, Vector3(-90, 0, 0))
		MeshKit.inst(thigh, MeshKit.rbox(Vector3(0.035, 0.12, 0.11), 0.014), pants, Vector3(0.075 * side, -0.22, 0.0), Vector3(0, 0, 4 * side))
		var shin := _node(thigh, "Shin", Vector3(0, -0.45, 0))
		MeshKit.inst(shin, MeshKit.capsule(0.063, 0.047, 0.32), pants, Vector3(0, -0.015, 0), Vector3(-90, 0, 0))
		if ct:
			MeshKit.inst(shin, MeshKit.rbox(Vector3(0.11, 0.13, 0.05), 0.02), vest, Vector3(0, -0.02, -0.06))
		var foot := _node(shin, "Foot", Vector3(0, -0.37, 0))
		var boot_poly := PackedVector2Array([Vector2(0.052, 0.11), Vector2(0.058, -0.05), Vector2(0.066, -0.085),
			Vector2(-0.125, -0.085), Vector2(-0.155, -0.07), Vector2(-0.152, -0.045), Vector2(-0.09, -0.03),
			Vector2(-0.048, 0.0), Vector2(-0.046, 0.11)])
		WeaponModels.prof(foot, "boot", boot_poly, 0.053, 0.02, WeaponModels.mat("polymer") if ct else WeaponModels.team_mat(Color(0.3, 0.24, 0.17), "gear"), 0.0, 50.0)
		WeaponModels.prof(foot, "sole", PackedVector2Array([Vector2(0.07, -0.08), Vector2(0.07, -0.1), Vector2(-0.158, -0.1),
			Vector2(-0.162, -0.08)]), 0.056, 0.006, rubber)
		if side < 0:
			thigh_l = thigh
			shin_l = shin
			foot_l = foot
		else:
			thigh_r = thigh
			shin_r = shin
			foot_r = foot
	if ct:
		# Kabura na prawym udzie.
		MeshKit.inst(thigh_r, MeshKit.rbox(Vector3(0.045, 0.17, 0.11), 0.015), WeaponModels.mat("polymer"), Vector3(0.095, -0.12, 0.0))
		MeshKit.inst(thigh_r, MeshKit.rbox(Vector3(0.17, 0.03, 0.17), 0.01), strap, Vector3(0.0, -0.17, 0.0))

	# --- Tułów ---
	spine = _node(hips, "Spine", Vector3.ZERO)
	MeshKit.inst(spine, MeshKit.ellipsoid(Vector3(0.155, 0.16, 0.11)), shirt, Vector3(0, 0.14, 0))
	chest = _node(spine, "Chest", Vector3(0, 0.26, 0))
	MeshKit.inst(chest, MeshKit.ellipsoid(Vector3(0.195, 0.2, 0.125)), shirt, Vector3(0, 0.14, 0))
	for side in [-1.0, 1.0]:
		MeshKit.inst(chest, MeshKit.ellipsoid(Vector3(0.07, 0.072, 0.072)), shirt, Vector3(0.185 * side, 0.245, -0.01))
	MeshKit.inst(chest, MeshKit.capsule(0.05, 0.048, 0.07), WeaponModels.mat("skin") if not ct else mask, Vector3(0, 0.3, 0), Vector3(90, 0, 0))
	if ct:
		MeshKit.inst(chest, MeshKit.rbox(Vector3(0.31, 0.31, 0.05), 0.02), vest, Vector3(0, 0.15, -0.108), Vector3(-4, 0, 0))
		MeshKit.inst(chest, MeshKit.rbox(Vector3(0.31, 0.32, 0.05), 0.02), vest, Vector3(0, 0.16, 0.1), Vector3(3, 0, 0))
		MeshKit.inst(chest, MeshKit.rbox(Vector3(0.405, 0.15, 0.225), 0.03), vest, Vector3(0, 0.05, 0))
		for side in [-1.0, 1.0]:
			MeshKit.inst(chest, MeshKit.rbox(Vector3(0.07, 0.035, 0.25), 0.012), vest, Vector3(0.105 * side, 0.305, 0.0))
		for i in 3:
			MeshKit.inst(chest, MeshKit.rbox(Vector3(0.07, 0.1, 0.04), 0.01), vest, Vector3(-0.08 + i * 0.08, 0.04, -0.145))
			MeshKit.inst(chest, MeshKit.rbox(Vector3(0.072, 0.025, 0.045), 0.006), strap, Vector3(-0.08 + i * 0.08, 0.095, -0.145))
		MeshKit.inst(chest, MeshKit.rbox(Vector3(0.055, 0.11, 0.045), 0.01), WeaponModels.mat("polymer"), Vector3(0.1, 0.2, -0.14))
		MeshKit.inst(chest, MeshKit.rbox(Vector3(0.12, 0.05, 0.012), 0.004), WeaponModels.team_mat(Color(0.75, 0.72, 0.6)), Vector3(-0.06, 0.22, -0.136))
	else:
		# Kurtka z kołnierzem i oporządzenie z ładownicami.
		MeshKit.inst(chest, MeshKit.ellipsoid(Vector3(0.12, 0.055, 0.11)), accent, Vector3(0, 0.31, 0.0))
		MeshKit.inst(chest, MeshKit.rbox(Vector3(0.33, 0.17, 0.05), 0.02), vest, Vector3(0, 0.06, -0.12))
		for i in 3:
			MeshKit.inst(chest, MeshKit.rbox(Vector3(0.075, 0.135, 0.045), 0.012), vest, Vector3(-0.08 + i * 0.08, 0.1, -0.155))
			MeshKit.inst(chest, MeshKit.rbox(Vector3(0.078, 0.03, 0.05), 0.008), strap, Vector3(-0.08 + i * 0.08, 0.165, -0.156))
		for side in [-1.0, 1.0]:
			MeshKit.inst(chest, MeshKit.rbox(Vector3(0.045, 0.03, 0.27), 0.01), strap, Vector3(0.1 * side, 0.29, 0.0), Vector3(0, 0, 0))
		MeshKit.inst(chest, MeshKit.rbox(Vector3(0.2, 0.16, 0.06), 0.03), WeaponModels.team_mat(Color(0.25, 0.27, 0.2), "gear"), Vector3(0, 0.12, 0.13))

	# --- Głowa ---
	head = _node(chest, "Head", Vector3(0, 0.37, 0))
	MeshKit.inst(head, MeshKit.ellipsoid(Vector3(0.09, 0.112, 0.1)), mask, Vector3(0, 0.095, 0))
	MeshKit.inst(head, MeshKit.ellipsoid(Vector3(0.076, 0.056, 0.084)), mask, Vector3(0, 0.032, -0.015))
	MeshKit.inst(head, MeshKit.ellipsoid(Vector3(0.016, 0.022, 0.02)), mask, Vector3(0, 0.08, -0.098))
	MeshKit.inst(head, MeshKit.rbox(Vector3(0.105, 0.034, 0.03), 0.012), WeaponModels.mat("skin"), Vector3(0, 0.116, -0.082))
	if ct:
		var hb := MeshKit.Builder.new()
		MeshKit.add_lathe(hb, PackedVector2Array([Vector2(-0.006, 0.12), Vector2(0.0, 0.131), Vector2(0.03, 0.128),
			Vector2(0.062, 0.116), Vector2(0.09, 0.092), Vector2(0.11, 0.062), Vector2(0.122, 0.03), Vector2(0.126, 0.0)]),
			20, Basis.IDENTITY, Vector3.ZERO, 50.0, Vector2(1.0, 1.1))
		var helmet_mesh := MeshKit.cached("helmet", func(): return hb.commit())
		MeshKit.inst(head, helmet_mesh, helmet, Vector3(0, 0.11, 0.005), Vector3(-90, 0, 0))
		for side in [-1.0, 1.0]:
			MeshKit.inst(head, MeshKit.ellipsoid(Vector3(0.024, 0.042, 0.036)), WeaponModels.mat("polymer"), Vector3(0.093 * side, 0.085, 0.0))
			MeshKit.inst(head, MeshKit.ellipsoid(Vector3(0.03, 0.021, 0.012)), WeaponModels.mat("lens"), Vector3(0.033 * side, 0.118, -0.101))
		MeshKit.inst(head, MeshKit.rbox(Vector3(0.13, 0.042, 0.018), 0.012), rubber, Vector3(0, 0.118, -0.094))
		MeshKit.inst(head, MeshKit.torus_x(0.1, 0.007, 24, 6), rubber, Vector3(0, 0.12, 0.0), Vector3(0, 0, 90), Vector3(1, 1, 1.08))
	else:
		for side in [-1.0, 1.0]:
			MeshKit.inst(head, MeshKit.ellipsoid(Vector3(0.012, 0.009, 0.006)), WeaponModels.mat("bore"), Vector3(0.03 * side, 0.117, -0.096))
		MeshKit.inst(head, MeshKit.ellipsoid(Vector3(0.094, 0.05, 0.104)), mask, Vector3(0, 0.168, 0.004))
		MeshKit.inst(head, MeshKit.ellipsoid(Vector3(0.1, 0.05, 0.105)), accent, Vector3(0, -0.02, 0.0))

	# --- Ramiona i dłonie ---
	arms = _node(chest, "Arms", Vector3(0, 0.25, 0))
	weapon_holder = _node(arms, "WeaponHolder", Vector3(0.07, -0.08, -0.36))
	for side in ["r", "l"]:
		_limbs[side + "_upper"] = MeshKit.inst(chest, MeshKit.limb_unit(0.054, 0.046, 10), shirt)
		_limbs[side + "_fore"] = MeshKit.inst(chest, MeshKit.limb_unit(0.045, 0.036, 10), shirt)
		_limbs[side + "_elbow"] = MeshKit.inst(chest, MeshKit.ellipsoid(Vector3(0.047, 0.047, 0.047), 10), shirt)
	var glove := WeaponModels.mat(_colors["glove"])
	_rhand = HandModel.new()
	_rhand.build(false, glove, glove, true)
	weapon_holder.add_child(_rhand)
	_lhand = HandModel.new()
	_lhand.build(true, glove, glove, true)
	weapon_holder.add_child(_lhand)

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


## Własna postać: widać tylko jej cień (żeby nie zasłaniała widoku z pierwszej osoby).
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
	weapon_id = id
	weapon_model = WeaponModels.build(id)
	weapon_holder.add_child(weapon_model)
	var hold: Array = HOLD.get(id, HOLD["knife"])
	weapon_holder.position = hold[0]
	weapon_holder.rotation_degrees = hold[1]
	_rhand.transform = weapon_model.get_meta("rh")
	_rhand.set_pose(weapon_model.get_meta("pose_r", "rifle_grip"))
	if weapon_model.has_meta("lh"):
		_lhand.transform = weapon_model.get_meta("lh")
		_lhand.set_pose(weapon_model.get_meta("pose_l", "handguard"))
	else:
		# Wolna lewa ręka (karambit): pięść przed klatką piersiową.
		_lhand.transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(-10), deg_to_rad(-60), deg_to_rad(80))), Vector3(-0.27, 0.06, 0.1))
		_lhand.set_pose("fist")
	_mag = weapon_model.get_node_or_null("Mag")
	if _mag:
		_mag_rest = _mag.transform
	_reload_t = -1.0
	_apply_shadow_mode(self)


func muzzle_global() -> Vector3:
	if weapon_model:
		var m := weapon_model.find_child("Muzzle", true, false) as Node3D
		if m:
			return m.global_position
	return global_position + Vector3(0, 1.4, 0)


func play_swing(kind := 0) -> void:
	_swing_t = 0.0
	_swing_kind = kind


func play_reload(duration: float) -> void:
	if _mag == null:
		return
	_reload_t = 0.0
	_reload_dur = maxf(duration, 0.1)


## fall_dir: kierunek upadku w układzie postaci (np. od strzelającego).
func set_dead(dead: bool, fall_dir := Vector3.BACK) -> void:
	if dead:
		if _dead_t < 0.0:
			_dead_t = 0.0
			fall_dir.y = 0.0
			_fall_dir = fall_dir.normalized() if fall_dir.length() > 0.01 else Vector3.BACK
	else:
		_dead_t = -1.0
		transform = Transform3D.IDENTITY
	set_hitboxes_enabled(not dead)


## local_vel: prędkość w układzie postaci (x = w bok, z = przód/tył).
func animate(delta: float, local_vel: Vector3, on_floor: bool, crouch: float, pitch: float) -> void:
	if _dead_t >= 0.0:
		_animate_death(delta)
		_update_arms()
		return

	var hspeed := Vector2(local_vel.x, local_vel.z).length()
	_move_amount = lerpf(_move_amount, clampf(hspeed / 5.5, 0.0, 1.0), 1.0 - exp(-10.0 * delta))
	if on_floor:
		_phase += hspeed * delta * 2.3
	var fwd := 1.0
	var side := 0.0
	if hspeed > 0.2:
		fwd = -local_vel.z / hspeed
		side = local_vel.x / hspeed
	var m := _move_amount
	var s := sin(_phase)
	var swing := s * 0.55 * m

	# Kucanie: biodra niżej, uda do przodu, łydki do tyłu.
	hips.position.y = lerpf(0.92, 0.57, crouch) - absf(cos(_phase)) * 0.028 * m * (1.0 - crouch)
	var thigh_c := 0.95 * crouch
	var shin_c := -1.85 * crouch
	thigh_l.rotation = Vector3(thigh_c + swing * fwd, 0.0, -swing * side * 0.5 - 0.03)
	thigh_r.rotation = Vector3(thigh_c - swing * fwd, 0.0, swing * side * 0.5 + 0.03)
	shin_l.rotation.x = shin_c - maxf(0.0, sin(_phase + 1.3)) * 0.85 * m
	shin_r.rotation.x = shin_c - maxf(0.0, sin(_phase + 1.3 + PI)) * 0.85 * m
	if not on_floor:
		thigh_l.rotation.x = thigh_c + 0.55
		thigh_r.rotation.x = thigh_c + 0.2
		shin_l.rotation.x = shin_c - 0.95
		shin_r.rotation.x = shin_c - 0.55
	foot_l.rotation.x = -(thigh_l.rotation.x + shin_l.rotation.x) * 0.8
	foot_r.rotation.x = -(thigh_r.rotation.x + shin_r.rotation.x) * 0.8
	spine.rotation = Vector3(-0.24 * crouch - 0.05 * m * fwd, s * 0.07 * m, s * 0.025 * m)
	chest.rotation.y = -s * 0.05 * m

	# Celowanie: ręce z bronią i głowa podążają za kątem patrzenia.
	var p := clampf(pitch, -1.2, 1.2)
	arms.rotation = Vector3(p + 0.24 * crouch + 0.05 * m * fwd, -chest.rotation.y - spine.rotation.y, 0.0)
	head.rotation.x = p * 0.6 + 0.12 * crouch

	# Ciosy nożem i rzut granatem.
	var hold: Array = HOLD.get(weapon_id, HOLD["knife"])
	weapon_holder.position = hold[0]
	weapon_holder.rotation_degrees = hold[1]
	if _swing_t >= 0.0:
		_swing_t += delta / (0.6 if _swing_kind == 1 else (0.5 if _swing_kind == 2 else 0.4))
		var u := clampf(_swing_t, 0.0, 1.0)
		var k := sin(u * PI)
		if _swing_kind == 1:
			arms.rotation.x -= k * 0.5
			weapon_holder.rotation_degrees.x += k * 50.0
		elif _swing_kind == 2:
			# Zamach za głowę i rzut do przodu.
			var back := sin(clampf(u / 0.45, 0.0, 1.0) * PI * 0.5) * (1.0 - clampf((u - 0.45) / 0.2, 0.0, 1.0))
			var fore := sin(clampf((u - 0.45) / 0.55, 0.0, 1.0) * PI)
			weapon_holder.position += Vector3(0.04 * back, 0.3 * back + 0.08 * fore, 0.28 * back - 0.32 * fore)
			weapon_holder.rotation_degrees.x += 70.0 * back - 45.0 * fore
		else:
			arms.rotation.y += k * -0.8
			weapon_holder.rotation_degrees.z += k * 30.0
		if _swing_t >= 1.0:
			_swing_t = -1.0

	_animate_reload(delta)
	_update_arms()


func _animate_reload(delta: float) -> void:
	if weapon_model == null:
		return
	var lh: Transform3D = weapon_model.get_meta("lh", _lhand.transform)
	if _reload_t < 0.0 or not weapon_model.has_meta("lh"):
		if weapon_model.has_meta("lh"):
			_lhand.transform = lh
		if _mag:
			_mag.transform = _mag_rest
			_mag.visible = true
		return
	_reload_t += delta / _reload_dur
	var u := clampf(_reload_t, 0.0, 1.0)
	var def := Viewmodel._get_def(weapon_id, "reload")
	var tr := func(name: String) -> Vector3:
		return Viewmodel._sample(def.get(name, []), u, name.begins_with("s_"))
	var lw: Vector3 = tr.call("lw")
	var lh_mag: Transform3D = weapon_model.get_meta("lh_mag", lh)
	var lh_bolt: Transform3D = weapon_model.get_meta("lh_bolt", lh)
	var lt := lh.interpolate_with(lh_mag, clampf(lw.x, 0.0, 1.0)).interpolate_with(lh_bolt, clampf(lw.y, 0.0, 1.0))
	lt.basis = lt.basis * Basis.from_euler((tr.call("lr") as Vector3) * (PI / 180.0))
	lt.origin += tr.call("lp")
	_lhand.transform = lt
	var gr: Vector3 = tr.call("gr")
	weapon_holder.rotation_degrees += gr * 0.6
	var sm: Vector3 = tr.call("s_mag")
	if _mag:
		if sm.x > 0.5:
			_mag.transform = lt * lh_mag.affine_inverse() * _mag_rest
		else:
			_mag.transform = Transform3D(_mag_rest.basis, _mag_rest.origin + (tr.call("mp") as Vector3))
		_mag.visible = sm.y < 0.5
	if _reload_t >= 1.0:
		_reload_t = -1.0


func _animate_death(delta: float) -> void:
	_dead_t = minf(_dead_t + delta * 1.25, 1.0)
	var t := _dead_t
	var buckle := ease(clampf(t / 0.3, 0.0, 1.0), 0.5)
	var fall := ease(clampf((t - 0.12) / 0.62, 0.0, 1.0), 2.2)
	var settle := clampf((t - 0.7) / 0.3, 0.0, 1.0)
	# Najpierw uginają się kolana, potem ciało przewraca się w stronę od strzelającego.
	hips.position.y = lerpf(0.92, 0.66, buckle)
	var kt := lerpf(0.75, 0.2, fall)
	var ks := lerpf(-1.4, -0.35, fall)
	thigh_l.rotation = Vector3(kt * buckle + 0.1 * fall, 0, -0.12 * fall)
	thigh_r.rotation = Vector3(kt * buckle * 0.7, 0, 0.1 * fall)
	shin_l.rotation.x = ks * buckle
	shin_r.rotation.x = ks * buckle * 0.8
	spine.rotation = Vector3(lerpf(0.3, -0.15, fall) * buckle, 0.0, 0.0)
	head.rotation.x = lerpf(head.rotation.x, -0.4 * fall, minf(delta * 6.0, 1.0))
	arms.rotation.x = lerpf(arms.rotation.x, -0.9 - 0.4 * settle, minf(delta * 4.0, 1.0))
	var axis := Vector3.UP.cross(_fall_dir).normalized()
	var angle := 1.48 * fall
	var basis := Basis(axis, angle)
	transform = Transform3D(basis, _fall_dir * 0.55 * fall + Vector3(0, 0.1 * fall, 0))


# --- Ręce: łokieć liczony tak, by dłonie trzymały broń ---------------------------------

func _update_arms() -> void:
	var inv := chest.global_transform.affine_inverse()
	_solve_arm("r", inv * _rhand.global_transform, SHOULDER_R, Vector3(1.0, -1.0, 0.4))
	_solve_arm("l", inv * _lhand.global_transform, SHOULDER_L, Vector3(-1.0, -1.2, 0.2))


func _solve_arm(side: String, hand_t: Transform3D, shoulder: Vector3, pole: Vector3) -> void:
	var wrist := hand_t * HandModel.wrist_local()
	var elbow := Viewmodel.solve_ik(shoulder, wrist, UPPER_LEN, FORE_LEN, pole)
	Viewmodel.place_limb(_limbs[side + "_upper"], shoulder, elbow)
	Viewmodel.place_limb(_limbs[side + "_fore"], elbow, wrist)
	(_limbs[side + "_elbow"] as Node3D).position = elbow
