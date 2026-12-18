class_name Viewmodel
extends Node3D
## Broń i ręce widoczne w pierwszej osobie, z prostymi animacjami w kodzie:
## wyciąganie, strzał (odrzut), przeładowanie, ciosy nożem, oglądanie broni, kołysanie.

## Cały model jest pomniejszony i bliżej kamery, żeby nie wchodził w ściany.
const SCALE := 0.35

const BASE_POS := {
	"ak47": Vector3(0.16, -0.2, -0.44),
	"p2000": Vector3(0.15, -0.17, -0.46),
	"knife": Vector3(0.17, -0.19, -0.4),
}

var weapon_id := ""
var holder: Node3D
var model: Node3D
var mag: Node3D
var mag_rest := Vector3.ZERO
var flash: MeshInstance3D
var sleeve_color := Color(0.2, 0.25, 0.35)

var _draw_t := 1.0
var _draw_dur := 1.0
var _reload_t := -1.0
var _reload_dur := 1.0
var _kick := 0.0
var _kick_side := 0.0
var _sway := Vector2.ZERO
var _bob := 0.0
var _swing_t := -1.0
var _swing_kind := 0
var _swing_side := 1.0
var _inspect_t := -1.0
var _flash_t := 0.0
var _land := 0.0


func _ready() -> void:
	scale = Vector3.ONE * SCALE
	holder = Node3D.new()
	holder.name = "Holder"
	add_child(holder)


func set_weapon(id: String, draw_time: float) -> void:
	weapon_id = id
	if model:
		model.queue_free()
	model = WeaponModels.build(id)
	holder.add_child(model)
	_build_arms(model)
	mag = model.get_node_or_null("Mag")
	if mag:
		mag_rest = mag.position
	flash = null
	var muzzle: Node3D = model.get_node("Muzzle")
	if id != "knife":
		flash = _make_flash()
		muzzle.add_child(flash)
	_set_no_shadows(model)
	_draw_t = 0.0
	_draw_dur = maxf(draw_time, 0.05)
	_reload_t = -1.0
	_inspect_t = -1.0
	_swing_t = -1.0


func _build_arms(m: Node3D) -> void:
	var sleeve := WeaponModels.team_mat(sleeve_color)
	var rh: Vector3 = m.get_meta("right_hand")
	WeaponModels.box(m, Vector3(0.045, 0.06, 0.08), rh, "glove")
	WeaponModels.limb(m, rh + Vector3(0.0, -0.015, 0.035), rh + Vector3(0.05, -0.1, 0.24), 0.05, "glove")
	WeaponModels.limb(m, rh + Vector3(0.05, -0.1, 0.22), rh + Vector3(0.1, -0.2, 0.42), 0.062, sleeve)
	if m.has_meta("left_hand"):
		var lh: Vector3 = m.get_meta("left_hand")
		WeaponModels.box(m, Vector3(0.045, 0.055, 0.08), lh + Vector3(0, -0.012, 0), "glove")
		WeaponModels.limb(m, lh + Vector3(-0.005, -0.02, 0.035), lh + Vector3(-0.07, -0.1, 0.2), 0.05, "glove")
		WeaponModels.limb(m, lh + Vector3(-0.07, -0.1, 0.18), lh + Vector3(-0.16, -0.2, 0.36), 0.062, sleeve)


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
	m.no_depth_test = false
	mi.material_override = m
	mi.position = Vector3(0, 0, -0.04)
	mi.visible = false
	return mi


func _set_no_shadows(n: Node) -> void:
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for c in n.get_children():
		_set_no_shadows(c)


# --- Zdarzenia ----------------------------------------------------------------

func on_fire(kick: float) -> void:
	_kick = minf(_kick + kick, 1.6)
	_kick_side = randf_range(-1.0, 1.0)
	_inspect_t = -1.0
	if flash:
		flash.visible = true
		flash.rotation.z = randf() * TAU
		flash.scale = Vector3.ONE * randf_range(0.8, 1.25)
		_flash_t = 0.045


func on_reload(duration: float) -> void:
	_reload_t = 0.0
	_reload_dur = maxf(duration, 0.1)
	_inspect_t = -1.0


func cancel_reload() -> void:
	_reload_t = -1.0
	if mag:
		mag.position = mag_rest
		mag.visible = true


func on_knife(kind: int) -> void:
	_swing_t = 0.0
	_swing_kind = kind
	_swing_side = -_swing_side
	_inspect_t = -1.0


func on_inspect() -> void:
	if _draw_t >= 1.0 and _reload_t < 0.0 and _swing_t < 0.0:
		_inspect_t = 0.0


func on_land(strength: float) -> void:
	_land = minf(_land + strength, 1.0)


func add_sway(rel: Vector2) -> void:
	_sway += rel * 0.0009
	_sway = _sway.limit_length(0.12)


# --- Animacja (wywoływana co klatkę przez gracza) --------------------------------

func animate(delta: float, speed_frac: float, on_floor: bool, crouch: float) -> void:
	if model == null:
		return
	var pos: Vector3 = BASE_POS.get(weapon_id, BASE_POS["knife"])
	var rot := Vector3.ZERO

	# Kołysanie przy chodzeniu.
	if on_floor and speed_frac > 0.05:
		_bob += delta * (5.0 + 6.0 * speed_frac)
	var amp := 0.012 * speed_frac * (1.0 if on_floor else 0.3)
	pos.x += sin(_bob) * amp
	pos.y -= absf(cos(_bob)) * amp * 0.8
	rot.z += sin(_bob) * amp * 1.5

	# Opóźnienie broni za ruchem myszy.
	_sway = _sway.lerp(Vector2.ZERO, 1.0 - exp(-9.0 * delta))
	pos.x -= _sway.x * 0.15
	pos.y += _sway.y * 0.12
	rot.y -= _sway.x * 0.6
	rot.x -= _sway.y * 0.5

	# Kucanie: broń lekko bliżej.
	pos.y += crouch * 0.006
	pos.x -= crouch * 0.01

	# Lądowanie po skoku.
	_land = move_toward(_land, 0.0, delta * 4.0)
	pos.y -= sin(_land * PI) * 0.025

	# Odrzut po strzale.
	_kick = lerpf(_kick, 0.0, 1.0 - exp(-14.0 * delta))
	pos.z += _kick * 0.035
	pos.y += _kick * 0.006
	rot.x += _kick * 0.09
	rot.z += _kick * _kick_side * 0.02

	# Wyciąganie broni.
	if _draw_t < 1.0:
		_draw_t = minf(_draw_t + delta / _draw_dur, 1.0)
		var e := 1.0 - pow(1.0 - _draw_t, 3.0)
		pos.y -= (1.0 - e) * 0.14
		rot.x -= (1.0 - e) * 0.9
		rot.z += (1.0 - e) * 0.4

	# Przeładowanie.
	if _reload_t >= 0.0:
		_reload_t += delta / _reload_dur
		var t := _reload_t
		var tilt := sin(clampf(t, 0.0, 1.0) * PI)
		pos.y -= tilt * 0.035
		pos.x -= tilt * 0.02
		rot.z += tilt * 0.45
		rot.x += tilt * 0.12
		if mag:
			if t < 0.15:
				mag.position = mag_rest
				mag.visible = true
			elif t < 0.4:
				var k := (t - 0.15) / 0.25
				mag.position = mag_rest + Vector3(0, -0.3 * k * k, 0.05 * k)
			elif t < 0.55:
				mag.visible = false
			elif t < 0.8:
				var k2 := 1.0 - (t - 0.55) / 0.25
				mag.visible = true
				mag.position = mag_rest + Vector3(0, -0.22 * k2, 0.03 * k2)
			else:
				mag.position = mag_rest
		if t >= 1.0:
			_reload_t = -1.0
			if mag:
				mag.position = mag_rest
				mag.visible = true

	# Ciosy nożem.
	if _swing_t >= 0.0:
		var dur := 0.38 if _swing_kind == 0 else 0.6
		_swing_t += delta / dur
		var s := clampf(_swing_t, 0.0, 1.0)
		if _swing_kind == 0:
			var arc := sin(s * PI)
			var sweep := lerpf(1.0, -1.0, ease(s, 0.6))
			pos.x += sweep * 0.06 * _swing_side
			pos.y += arc * 0.04
			pos.z -= arc * 0.05
			rot.y += sweep * 0.9 * _swing_side
			rot.z -= arc * 0.8 * _swing_side
			rot.x -= arc * 0.3
		else:
			var thrust := sin(minf(s * 1.6, 1.0) * PI)
			pos.z -= thrust * 0.14
			pos.x -= thrust * 0.05
			pos.y += thrust * 0.02
			rot.x -= thrust * 0.25
		if _swing_t >= 1.0:
			_swing_t = -1.0

	# Oglądanie broni (klawisz F).
	if _inspect_t >= 0.0:
		_inspect_t += delta / 2.6
		var i := clampf(_inspect_t, 0.0, 1.0)
		var phase1 := sin(clampf(i / 0.5, 0.0, 1.0) * PI * 0.5)
		var phase2 := sin(clampf((i - 0.45) / 0.4, 0.0, 1.0) * PI * 0.5)
		var back := clampf((i - 0.85) / 0.15, 0.0, 1.0)
		var amount := (1.0 - back)
		rot.y += (phase1 * 0.9 - phase2 * 1.6) * amount
		rot.z += (phase1 * 0.6 + phase2 * 0.3) * amount
		rot.x += phase2 * 0.25 * amount
		pos.x -= phase1 * 0.04 * amount
		pos.z += phase1 * 0.03 * amount
		if _inspect_t >= 1.0:
			_inspect_t = -1.0

	if _flash_t > 0.0:
		_flash_t -= delta
		if _flash_t <= 0.0 and flash:
			flash.visible = false

	holder.position = pos
	holder.rotation = rot


func muzzle_global() -> Vector3:
	if model and model.has_node("Muzzle"):
		return (model.get_node("Muzzle") as Node3D).global_position
	return global_position
