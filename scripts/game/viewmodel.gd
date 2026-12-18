class_name Viewmodel
extends Node3D
## Broń i ręce widoczne w pierwszej osobie.
## Warstwy: kołysanie/odrzut (liczone w kodzie) -> animacja z klatek kluczowych -> broń i dłonie.
## Przedramiona dopasowują się same do dłoni (odwrotna kinematyka), więc ręce zawsze trzymają broń.
## Animacje: wyciąganie, strzał, przeładowanie (z wyjęciem magazynka i przeładowaniem zamka),
## oglądanie broni (F), ciosy karambitem i obrót karambitu na palcu.

## Cały model jest pomniejszony i bliżej kamery, żeby nie wchodził w ściany.
const SCALE := 0.35

const RIGS := {
	"ak47": {"pos": Vector3(0.155, -0.215, -0.43), "rot": Vector3(0.0, 1.5, 0.0), "inspect": 4.2},
	"p2000": {"pos": Vector3(0.13, -0.165, -0.43), "rot": Vector3(0.0, 2.0, 0.0), "inspect": 3.4},
	"knife": {"pos": Vector3(0.165, -0.165, -0.38), "rot": Vector3(22.0, -4.0, 92.0), "inspect": 4.4},
}
## Barki (w układzie widoku). Ramię i przedramię dopasowują się do dłoni.
const SHOULDER_R := Vector3(0.22, -0.42, 0.06)
const SHOULDER_L := Vector3(-0.2, -0.44, 0.02)
const UPPER_LEN := 0.3
const FORE_LEN := 0.27

## Klatki kluczowe: tor -> płaska lista [czas, x, y, z, czas, x, y, z, ...] (czas 0..1).
## gp/gr – przesunięcie/obrót broni, lw – waga chwytu lewej dłoni (x: magazynek, y: zamek),
## lp/lr – przesunięcie/obrót lewej dłoni, mp – magazynek, s_mag – (przyczepiony do dłoni, ukryty),
## bp – zamek/suwadło, kr – obrót karambitu na palcu, fc – rozluźnienie palców (x: prawa, y: lewa),
## ev – dźwięki [czas, nazwa].
const ANIMS := {
	"ak47": {
		"draw": {
			"gp": [0, 0.04, -0.2, 0.08, 0.42, 0.0, 0.008, 0.0, 0.7, 0.0, -0.004, 0.0, 1, 0, 0, 0],
			"gr": [0, -50, 10, -25, 0.42, 6, -2, 4, 0.7, -2, 0, -1, 1, 0, 0, 0],
			"lw": [0, 0, 1, 0, 0.62, 0, 1, 0, 0.86, 0, 0, 0],
			"lp": [0, -0.05, -0.25, 0.1, 0.42, 0, 0, 0, 0.56, 0, 0, 0, 0.62, 0, 0, 0.07, 0.66, 0, 0.012, 0.085, 0.74, 0, 0.02, 0.03, 0.86, 0, 0, 0],
			"bp": [0, 0, 0, 0, 0.56, 0, 0, 0, 0.62, 0, 0, 0.07, 0.65, 0, 0, 0],
			"ev": [0.02, "draw", 0.62, "bolt_back", 0.65, "bolt_fwd"],
		},
		"reload": {
			"gp": [0, 0, 0, 0, 0.1, -0.01, -0.025, 0.02, 0.3, -0.01, -0.035, 0.025, 0.58, -0.005, -0.03, 0.02,
				0.63, -0.005, -0.02, 0.016, 0.7, 0, -0.01, 0.01, 0.8, 0, -0.014, 0.018, 0.9, 0, -0.004, 0.004, 1, 0, 0, 0],
			"gr": [0, 0, 0, 0, 0.1, -6, 8, 26, 0.3, -8, 10, 32, 0.58, -6, 8, 30, 0.63, -3, 7, 25, 0.72, 2, -4, -18,
				0.8, 3, -5, -22, 0.9, 1, -1, -4, 1, 0, 0, 0],
			"lw": [0, 0, 0, 0, 0.06, 0, 0, 0, 0.16, 1, 0, 0, 0.64, 1, 0, 0, 0.72, 0, 1, 0, 0.84, 0, 1, 0, 0.94, 0, 0, 0],
			"lp": [0, 0, 0, 0, 0.16, 0, 0, 0, 0.22, 0, -0.006, -0.01, 0.26, 0, -0.02, -0.02, 0.36, 0.01, -0.28, 0.06,
				0.48, 0.01, -0.3, 0.06, 0.56, 0, -0.06, 0.0, 0.6, 0, -0.012, -0.006, 0.64, 0, 0, 0, 0.74, 0, 0, 0,
				0.79, 0, 0, 0.075, 0.82, 0, 0.012, 0.085, 0.88, 0, 0.02, 0.03, 0.96, 0, 0, 0],
			"lr": [0, 0, 0, 0, 0.22, 0, 0, 0, 0.26, -22, 0, 0, 0.36, -10, 0, 15, 0.5, -10, 0, 15, 0.58, -20, 0, 0, 0.64, 0, 0, 0],
			"s_mag": [0, 0, 0, 0, 0.2, 1, 0, 0, 0.42, 1, 1, 0, 0.5, 1, 0, 0, 0.64, 0, 0, 0],
			"bp": [0, 0, 0, 0, 0.74, 0, 0, 0, 0.79, 0, 0, 0.075, 0.82, 0, 0, 0],
			"ev": [0.04, "reload_out", 0.62, "reload_in", 0.79, "bolt_back", 0.82, "bolt_fwd"],
		},
		"inspect": {
			"gp": [0, 0, 0, 0, 0.12, -0.07, 0.04, 0.09, 0.4, -0.075, 0.045, 0.095, 0.5, -0.05, 0.03, 0.08,
				0.62, -0.1, 0.02, 0.1, 0.82, -0.105, 0.025, 0.1, 0.94, -0.01, 0, 0.01, 1, 0, 0, 0],
			"gr": [0, 0, 0, 0, 0.12, 8, -12, 62, 0.4, 10, -14, 66, 0.5, 4, 10, 20, 0.62, 2, 42, -28, 0.82, 4, 44, -30,
				0.94, 0, 2, -2, 1, 0, 0, 0],
			"ev": [0.04, "cloth", 0.5, "cloth", 0.92, "cloth"],
		},
	},
	"p2000": {
		"draw": {
			"gp": [0, 0.03, -0.16, 0.06, 0.5, 0, 0.008, 0, 1, 0, 0, 0],
			"gr": [0, -45, 10, -30, 0.5, 5, -2, 3, 1, 0, 0, 0],
			"lp": [0, -0.08, -0.2, 0.1, 0.55, 0, 0, 0, 1, 0, 0, 0],
			"ev": [0.02, "draw"],
		},
		"reload": {
			"gp": [0, 0, 0, 0, 0.08, -0.01, -0.01, 0.02, 0.6, -0.01, -0.015, 0.02, 0.66, -0.008, -0.006, 0.018,
				0.74, 0, 0, 0.01, 0.84, 0, -0.006, 0.012, 1, 0, 0, 0],
			"gr": [0, 0, 0, 0, 0.08, 4, 10, 22, 0.3, 6, 12, 26, 0.6, 6, 10, 24, 0.68, 3, 8, 20, 0.74, -2, -6, -10,
				0.84, -3, -8, -14, 0.92, 0, 0, 0, 1, 0, 0, 0],
			"mp": [0, 0, 0, 0, 0.1, 0, 0, 0, 0.2, 0, -0.3, 0.075, 0.45, 0, -0.3, 0.075, 0.46, 0, 0, 0],
			"s_mag": [0, 0, 0, 0, 0.2, 0, 1, 0, 0.46, 1, 0, 0, 0.68, 0, 0, 0],
			"lw": [0, 0, 0, 0, 0.12, 0, 0, 0, 0.3, 1, 0, 0, 0.68, 1, 0, 0, 0.74, 0, 1, 0, 0.86, 0, 1, 0, 0.94, 0, 0, 0],
			"lp": [0, 0, 0, 0, 0.12, -0.02, -0.08, 0.03, 0.28, -0.02, -0.3, 0.08, 0.46, 0, -0.3, 0.08, 0.58, 0, -0.06, 0.02,
				0.64, 0, -0.012, 0.004, 0.68, 0, 0, 0, 0.76, 0, 0, 0, 0.81, 0, 0, 0.026, 0.84, 0, 0.01, 0.03,
				0.9, 0, 0.01, 0.01, 1, 0, 0, 0],
			"bp": [0, 0, 0, 0, 0.76, 0, 0, 0, 0.81, 0, 0, 0.026, 0.83, 0, 0, 0],
			"ev": [0.06, "reload_out", 0.66, "reload_in", 0.81, "bolt_back", 0.83, "bolt_fwd"],
		},
		"inspect": {
			"gp": [0, 0, 0, 0, 0.12, -0.05, 0.03, 0.06, 0.4, -0.05, 0.035, 0.065, 0.52, -0.07, 0.03, 0.07,
				0.8, -0.075, 0.03, 0.07, 0.93, 0, 0, 0.01, 1, 0, 0, 0],
			"gr": [0, 0, 0, 0, 0.12, 10, -20, 75, 0.4, 12, -22, 78, 0.52, 5, 25, -20, 0.62, 5, 40, -50, 0.8, 6, 42, -52,
				0.93, 0, 2, 0, 1, 0, 0, 0],
			"lp": [0, 0, 0, 0, 0.08, -0.04, -0.12, 0.06, 0.15, -0.06, -0.3, 0.12, 0.85, -0.06, -0.3, 0.12, 0.95, 0, 0, 0, 1, 0, 0, 0],
			"ev": [0.04, "cloth", 0.52, "cloth"],
		},
	},
	"knife": {
		"draw": {
			"gp": [0, 0.02, -0.18, 0.06, 0.35, 0, 0.01, -0.01, 0.6, 0, 0, 0, 1, 0, 0, 0],
			"gr": [0, -30, 0, -30, 0.35, 4, 0, 4, 1, 0, 0, 0],
			"kr": [0, -360, 0, 0, 0.15, -330, 0, 0, 0.55, -12, 0, 0, 0.7, 0, 0, 0],
			"fc": [0, 0.55, 0, 0, 0.55, 0.55, 0, 0, 0.7, 0, 0, 0],
			"ev": [0.05, "draw", 0.3, "knife_spin"],
		},
		"slash_a": {
			"gp": [0, 0, 0, 0, 0.12, 0.05, 0.025, 0.03, 0.38, -0.16, 0.02, -0.08, 0.55, -0.2, -0.02, -0.05, 0.8, -0.06, -0.02, 0, 1, 0, 0, 0],
			"gr": [0, 0, 0, 0, 0.12, -5, -20, -15, 0.38, 15, 55, 30, 0.55, 20, 65, 40, 0.8, 5, 15, 10, 1, 0, 0, 0],
		},
		"slash_b": {
			"gp": [0, 0, 0, 0, 0.14, -0.1, 0.04, 0.02, 0.4, 0.08, 0, -0.08, 0.58, 0.1, -0.03, -0.04, 0.82, 0.03, -0.01, 0, 1, 0, 0, 0],
			"gr": [0, 0, 0, 0, 0.14, 5, 40, 35, 0.4, 10, -45, -35, 0.58, 12, -55, -40, 0.82, 3, -10, -8, 1, 0, 0, 0],
		},
		"stab": {
			"gp": [0, 0, 0, 0, 0.25, 0.02, 0.03, 0.04, 0.45, -0.07, -0.06, -0.15, 0.6, -0.08, -0.08, -0.13, 0.85, -0.01, -0.01, 0, 1, 0, 0, 0],
			"gr": [0, 0, 0, 0, 0.25, -15, -5, -8, 0.45, 45, 20, 10, 0.6, 50, 22, 12, 0.85, 8, 4, 2, 1, 0, 0, 0],
		},
		"inspect": {
			# Uniesienie i pochylenie ostrza do kamery, dwa obroty na palcu, potem obrót ostrzem do góry.
			"gp": [0, 0, 0, 0, 0.1, -0.04, 0.05, 0.02, 0.3, -0.045, 0.055, 0.02, 0.5, -0.04, 0.05, 0.02,
				0.64, -0.03, 0.02, 0.03, 0.84, -0.032, 0.024, 0.032, 0.95, 0, 0, 0, 1, 0, 0, 0],
			"gr": [0, 0, 0, 0, 0.1, 35, 0, -8, 0.3, 38, 2, -10, 0.5, 34, 0, -8, 0.64, 24, -24, 52, 0.84, 26, -28, 56,
				0.95, 0, 0, 0, 1, 0, 0, 0],
			"kr": [0, 0, 0, 0, 0.12, 0, 0, 0, 0.32, 360, 0, 0, 0.5, 720, 0, 0, 1, 720, 0, 0],
			"fc": [0, 0, 0, 0, 0.1, 0, 0, 0, 0.14, 0.55, 0, 0, 0.48, 0.55, 0, 0, 0.54, 0, 0, 0],
			"ev": [0.14, "knife_spin", 0.33, "knife_spin", 0.58, "cloth"],
		},
	},
}

var weapon_id := ""
var model: Node3D
var mag: Node3D
var mag_rest := Transform3D.IDENTITY
var bolt: Node3D
var flash: MeshInstance3D
var sleeve_color := Color(0.2, 0.25, 0.35)
var glove_mat_id := "glove_ct"

var _sway_node: Node3D
var _anim_node: Node3D
var _grip_node: Node3D
var _rhand: HandModel
var _lhand: HandModel
var _arms := {}
var _rh := Transform3D.IDENTITY
var _lh := Transform3D.IDENTITY
var _lh_mag := Transform3D.IDENTITY
var _lh_bolt := Transform3D.IDENTITY
var _has_left := false
var _pose_r := "rifle_grip"
var _pose_l := "handguard"
var _mag_axis := Vector3.DOWN

var _anim := ""
var _anim_t := 0.0
var _anim_len := 1.0
var _anim_def: Dictionary = {}
var _ev_done := 0

var _kick := 0.0
var _kick_side := 0.0
var _bolt_kick := 0.0
var _sway := Vector2.ZERO
var _bob := 0.0
var _idle := 0.0
var _flash_t := 0.0
var _land := 0.0
var _swing_side := 1.0

static var _parsed := {}


func _ready() -> void:
	scale = Vector3.ONE * SCALE
	_sway_node = Node3D.new()
	_sway_node.name = "Sway"
	add_child(_sway_node)
	_anim_node = Node3D.new()
	_anim_node.name = "Anim"
	_sway_node.add_child(_anim_node)
	# Stałe ułożenie broni w dłoni (RIGS.rot). Animacje obracają węzeł wyżej, więc ich osie
	# są zawsze zgodne z ekranem (x – w prawo, y – w górę), niezależnie od chwytu.
	_grip_node = Node3D.new()
	_grip_node.name = "Grip"
	_anim_node.add_child(_grip_node)
	var sleeve := WeaponModels.team_mat(sleeve_color)
	var glove := WeaponModels.mat(glove_mat_id)
	_rhand = HandModel.new()
	_rhand.name = "RightHand"
	_grip_node.add_child(_rhand)
	_rhand.build(false, glove, glove, false, WeaponModels.mat("knuckle") if glove_mat_id == "glove_ct" else null)
	_lhand = HandModel.new()
	_lhand.name = "LeftHand"
	_grip_node.add_child(_lhand)
	_lhand.build(true, glove, glove, false, WeaponModels.mat("knuckle") if glove_mat_id == "glove_ct" else null)
	for side in ["r", "l"]:
		_arms[side + "_fore"] = MeshKit.inst(self, MeshKit.limb_unit(0.034, 0.046, 14), sleeve)
		_arms[side + "_upper"] = MeshKit.inst(self, MeshKit.limb_unit(0.05, 0.058, 14), sleeve)
		_arms[side + "_elbow"] = MeshKit.inst(self, MeshKit.ellipsoid(Vector3(0.05, 0.05, 0.05), 14), sleeve)
		_arms[side + "_cuff"] = MeshKit.inst(self, MeshKit.limb_unit(0.039, 0.04, 14), sleeve)
	_set_no_shadows(self)


func set_weapon(id: String, draw_time: float) -> void:
	weapon_id = id
	if model:
		model.queue_free()
	model = WeaponModels.build(id)
	_grip_node.add_child(model)
	_rh = model.get_meta("rh")
	_has_left = model.has_meta("lh")
	_lh = model.get_meta("lh", Transform3D.IDENTITY)
	_lh_mag = model.get_meta("lh_mag", _lh)
	_lh_bolt = model.get_meta("lh_bolt", _lh)
	_pose_r = model.get_meta("pose_r", "rifle_grip")
	_pose_l = model.get_meta("pose_l", "handguard")
	_mag_axis = model.get_meta("mag_axis", Vector3.DOWN)
	mag = model.get_node_or_null("Mag")
	if mag:
		mag_rest = mag.transform
	bolt = model.get_node_or_null("Bolt")
	flash = null
	if id != "knife":
		flash = _make_flash()
		(model.find_child("Muzzle", true, false) as Node3D).add_child(flash)
	_rhand.set_pose(_pose_r)
	_lhand.set_pose(_pose_l)
	_lhand.visible = true
	_set_no_shadows(model)
	var rig: Dictionary = RIGS.get(id, RIGS["knife"])
	_sway_node.position = rig["pos"]
	_grip_node.rotation_degrees = rig["rot"]
	_play("draw", maxf(draw_time, 0.05) if id != "knife" else maxf(draw_time * 1.6, 0.9))
	animate(0.0, 0.0, true, 0.0)


func _make_flash() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.16, 0.16)
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.albedo_texture = Effects.radial_texture(Color(1.0, 0.85, 0.5, 1.0), Color(1.0, 0.45, 0.1, 0.0))
	mi.material_override = m
	mi.position = Vector3(0, 0, -0.04)
	mi.visible = false
	return mi


func _set_no_shadows(n: Node) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_set_no_shadows(c)


# --- Klatki kluczowe -----------------------------------------------------------------

static func _get_def(id: String, anim_name: String) -> Dictionary:
	var key := id + "/" + anim_name
	if _parsed.has(key):
		return _parsed[key]
	var out := {}
	var src: Dictionary = ANIMS.get(id, {}).get(anim_name, {})
	for track in src:
		var flat: Array = src[track]
		if track == "ev":
			var evs := []
			for i in range(0, flat.size(), 2):
				evs.append([float(flat[i]), str(flat[i + 1])])
			out[track] = evs
			continue
		var keys := []
		for i in range(0, flat.size(), 4):
			keys.append([float(flat[i]), Vector3(float(flat[i + 1]), float(flat[i + 2]), float(flat[i + 3]))])
		out[track] = keys
	_parsed[key] = out
	return out


## Wartość toru w chwili u (0..1). Interpolacja Catmulla-Roma (płynny ruch przez klatki).
static func _sample(keys: Array, u: float, step := false) -> Vector3:
	var n := keys.size()
	if n == 0:
		return Vector3.ZERO
	if u <= float(keys[0][0]):
		return keys[0][1]
	if u >= float(keys[n - 1][0]):
		return keys[n - 1][1]
	var i := 0
	while i < n - 2 and u > float(keys[i + 1][0]):
		i += 1
	var t0: float = keys[i][0]
	var t1: float = keys[i + 1][0]
	var p0: Vector3 = keys[i][1]
	var p1: Vector3 = keys[i + 1][1]
	if step:
		return p0
	var span := maxf(t1 - t0, 0.0001)
	var f := (u - t0) / span
	var m0 := Vector3.ZERO
	var m1 := Vector3.ZERO
	if i > 0:
		m0 = (p1 - (keys[i - 1][1] as Vector3)) / maxf(t1 - float(keys[i - 1][0]), 0.0001) * span
	if i + 2 < n:
		m1 = ((keys[i + 2][1] as Vector3) - p0) / maxf(float(keys[i + 2][0]) - t0, 0.0001) * span
	var f2 := f * f
	var f3 := f2 * f
	return p0 * (2.0 * f3 - 3.0 * f2 + 1.0) + m0 * (f3 - 2.0 * f2 + f) + p1 * (-2.0 * f3 + 3.0 * f2) + m1 * (f3 - f2)


func _track(track: String, u: float) -> Vector3:
	if _anim == "" or not _anim_def.has(track):
		return Vector3.ZERO
	return _sample(_anim_def[track], u, track.begins_with("s_"))


func _play(anim_name: String, length: float) -> void:
	_anim_def = _get_def(weapon_id, anim_name)
	if _anim_def.is_empty():
		_anim = ""
		return
	_anim = anim_name
	_anim_t = 0.0
	_anim_len = maxf(length, 0.05)
	_ev_done = 0


func _stop_anim() -> void:
	_anim = ""
	_anim_def = {}


# --- Zdarzenia ----------------------------------------------------------------

func on_fire(kick: float) -> void:
	_kick = minf(_kick + kick, 1.6)
	_kick_side = randf_range(-1.0, 1.0)
	_bolt_kick = 1.0
	if _anim == "inspect":
		_stop_anim()
	if flash:
		flash.visible = true
		flash.rotation.z = randf() * TAU
		flash.scale = Vector3.ONE * randf_range(0.8, 1.25)
		_flash_t = 0.045


func on_reload(duration: float) -> void:
	_play("reload", duration)


func cancel_reload() -> void:
	if _anim == "reload":
		_stop_anim()
	if mag:
		mag.transform = mag_rest
		mag.visible = true


func on_knife(kind: int) -> void:
	if kind == 1:
		_play("stab", 0.75)
	else:
		_swing_side = -_swing_side
		_play("slash_a" if _swing_side > 0.0 else "slash_b", 0.42)


func on_inspect() -> void:
	if _anim == "" or _anim == "inspect":
		_play("inspect", float(RIGS.get(weapon_id, RIGS["knife"])["inspect"]))


func is_busy() -> bool:
	return _anim != "" and _anim != "inspect"


func on_land(strength: float) -> void:
	_land = minf(_land + strength, 1.0)


func add_sway(rel: Vector2) -> void:
	_sway += rel * 0.0009
	_sway = _sway.limit_length(0.12)


# --- Animacja (wywoływana co klatkę przez gracza) --------------------------------

func animate(delta: float, speed_frac: float, on_floor: bool, crouch: float) -> void:
	if model == null:
		return
	var rig: Dictionary = RIGS.get(weapon_id, RIGS["knife"])
	var pos: Vector3 = rig["pos"]
	var rot := Vector3.ZERO

	# Oddech, gdy stoimy.
	_idle += delta
	pos.y += sin(_idle * 1.7) * 0.0018
	rot.x += sin(_idle * 1.7 + 0.6) * 0.004

	# Kołysanie przy chodzeniu (ósemka jak w CS).
	if on_floor and speed_frac > 0.05:
		_bob += delta * (5.0 + 6.0 * speed_frac)
	var amp := 0.013 * speed_frac * (1.0 if on_floor else 0.3)
	pos.x += sin(_bob) * amp
	pos.y -= absf(cos(_bob)) * amp * 0.9
	rot.z += sin(_bob) * amp * 1.6
	rot.y += sin(_bob) * amp * 0.8

	# Opóźnienie broni za ruchem myszy.
	_sway = _sway.lerp(Vector2.ZERO, 1.0 - exp(-9.0 * delta))
	pos.x -= _sway.x * 0.15
	pos.y += _sway.y * 0.12
	rot.y -= _sway.x * 0.6
	rot.x -= _sway.y * 0.5
	rot.z -= _sway.x * 0.25

	# Kucanie: broń lekko bliżej środka.
	pos.y += crouch * 0.006
	pos.x -= crouch * 0.012
	rot.z += crouch * 0.05

	# Lądowanie po skoku.
	_land = move_toward(_land, 0.0, delta * 4.0)
	pos.y -= sin(_land * PI) * 0.025
	rot.x -= sin(_land * PI) * 0.06

	# Odrzut po strzale.
	_kick = lerpf(_kick, 0.0, 1.0 - exp(-14.0 * delta))
	pos.z += _kick * 0.035
	pos.y += _kick * 0.006
	rot.x += _kick * 0.09
	rot.z += _kick * _kick_side * 0.02
	_bolt_kick = move_toward(_bolt_kick, 0.0, delta / 0.075)

	_sway_node.position = pos
	_sway_node.rotation = rot

	# Klatki kluczowe.
	var u := 0.0
	if _anim != "":
		_anim_t += delta
		u = clampf(_anim_t / _anim_len, 0.0, 1.0)
		if _anim_def.has("ev"):
			var evs: Array = _anim_def["ev"]
			while _ev_done < evs.size() and u >= float(evs[_ev_done][0]):
				_play_event(str(evs[_ev_done][1]))
				_ev_done += 1
	_anim_node.position = _track("gp", u)
	_anim_node.rotation_degrees = _track("gr", u)

	# Prawa dłoń i karambit.
	var fc := _track("fc", u)
	_rhand.transform = _rh
	_rhand.blend_pose(_pose_r, _pose_r, 0.0, fc.x)
	if weapon_id == "knife":
		var kr := _track("kr", u)
		model.transform = Transform3D(Basis.from_euler(kr * (PI / 180.0)), _track("kp", u))
	else:
		model.transform = Transform3D.IDENTITY

	# Lewa dłoń.
	if _has_left:
		var lw := _track("lw", u)
		var lt := _lh.interpolate_with(_lh_mag, clampf(lw.x, 0.0, 1.0))
		lt = lt.interpolate_with(_lh_bolt, clampf(lw.y, 0.0, 1.0))
		var lr := _track("lr", u) * (PI / 180.0)
		lt.basis = lt.basis * Basis.from_euler(lr)
		lt.origin += _track("lp", u)
		_lhand.transform = lt
		var pose_b := "mag" if lw.x >= lw.y else "pinch"
		_lhand.blend_pose(_pose_l, pose_b, maxf(lw.x, lw.y), fc.y)
		_lhand.visible = true
	else:
		# Wolna lewa ręka przy karambicie jest poza ekranem.
		_lhand.visible = false

	# Magazynek.
	if mag:
		var sm := _track("s_mag", u)
		if sm.x > 0.5 and _has_left:
			mag.transform = _lhand.transform * _lh_mag.affine_inverse() * mag_rest
		else:
			var mp := _track("mp", u)
			mag.transform = Transform3D(mag_rest.basis, mag_rest.origin + mp)
		mag.visible = sm.y < 0.5
	if bolt:
		var back := _track("bp", u).z
		if weapon_id == "ak47":
			back += _bolt_kick * 0.05
		elif weapon_id == "p2000":
			back += _bolt_kick * 0.022
		bolt.position = Vector3(0, 0, back)

	if _anim != "" and _anim_t >= _anim_len:
		_stop_anim()

	if _flash_t > 0.0:
		_flash_t -= delta
		if _flash_t <= 0.0 and flash:
			flash.visible = false

	_update_arms()


func _play_event(ev: String) -> void:
	match ev:
		"cloth":
			Sfx.play_2d("cloth", -16.0, randf_range(0.9, 1.1))
		"knife_spin":
			Sfx.play_2d("knife_swing", -20.0, 1.35)
		"draw":
			Sfx.play_2d("draw", -12.0)
		_:
			Sfx.play_2d(ev, -8.0)


# --- Ręce (odwrotna kinematyka dwóch kości) --------------------------------------------

func _update_arms() -> void:
	_solve_arm("r", _rhand, SHOULDER_R, Vector3(1.0, -0.6, 0.3))
	var show_left := _lhand.visible
	for k in ["l_fore", "l_upper", "l_elbow", "l_cuff"]:
		(_arms[k] as Node3D).visible = show_left
	if show_left:
		_solve_arm("l", _lhand, SHOULDER_L, Vector3(-1.0, -0.8, 0.2))


func _solve_arm(side: String, hand: HandModel, shoulder: Vector3, pole: Vector3) -> void:
	var hand_t := global_transform.affine_inverse() * hand.global_transform
	var wrist := hand_t * HandModel.wrist_local()
	var cuff_end := hand_t * (HandModel.wrist_local() + Vector3(0, 0, 0.02))
	var elbow := solve_ik(shoulder, wrist, UPPER_LEN, FORE_LEN, pole)
	place_limb(_arms[side + "_fore"], wrist, elbow)
	place_limb(_arms[side + "_upper"], elbow, shoulder)
	place_limb(_arms[side + "_cuff"], hand_t * (HandModel.wrist_local() - Vector3(0, 0, 0.012)), cuff_end + (elbow - wrist).normalized() * 0.03)
	(_arms[side + "_elbow"] as Node3D).position = elbow


## Zwraca pozycję łokcia. Gdy ręka nie sięga, przedramię zachowuje długość, a ramię się wydłuża.
static func solve_ik(shoulder: Vector3, wrist: Vector3, l1: float, l2: float, pole: Vector3) -> Vector3:
	var d := wrist - shoulder
	var dist := d.length()
	if dist < 0.0001:
		return shoulder + pole.normalized() * l1
	var dir := d / dist
	if dist >= l1 + l2 - 0.001:
		var bend := (pole - dir * pole.dot(dir)).normalized() * 0.02
		return wrist - dir * l2 + bend
	dist = maxf(dist, absf(l1 - l2) + 0.001)
	var a := (l1 * l1 - l2 * l2 + dist * dist) / (2.0 * dist)
	var h := sqrt(maxf(l1 * l1 - a * a, 0.0))
	var perp := pole - dir * pole.dot(dir)
	if perp.length() < 0.0001:
		perp = Vector3.DOWN
	return shoulder + dir * a + perp.normalized() * h


## Ustawia stożek kończyny (siatka od z=0 do z=-1) między punktami a i b.
static func place_limb(mi: Node3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var length := d.length()
	if length < 0.0001:
		return
	var up := Vector3.UP if absf(d.normalized().dot(Vector3.UP)) < 0.95 else Vector3.FORWARD
	mi.transform = Transform3D(Basis.looking_at(d / length, up) * Basis.from_scale(Vector3(1, 1, length)), a)


func muzzle_global() -> Vector3:
	if model:
		var m := model.find_child("Muzzle", true, false) as Node3D
		if m:
			return m.global_position
	return global_position
