class_name WeaponModels
extends RefCounted
## Modele broni zbudowane w kodzie z profili (widok z boku) wyciągniętych na grubość.
## Przód broni to oś -Z. Każdy model ma:
## - punkt "Muzzle" (wylot lufy / czubek ostrza),
## - opcjonalnie węzeł "Mag" (magazynek) i "Bolt" (zamek / suwadło),
## - metadane z chwytami dłoni (Transform3D w układzie broni): "rh", "lh", "lh_mag", "lh_bolt"
##   oraz pozycje "right_hand" / "left_hand" dla modelu postaci.

static var _mats := {}
static var _tex := {}


# --- Tekstury i materiały ----------------------------------------------------------

static func _noise(seed_value: int, freq: float, octaves := 4, kind := FastNoiseLite.TYPE_SIMPLEX_SMOOTH) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed_value
	n.frequency = freq
	n.fractal_octaves = octaves
	n.noise_type = kind
	return n


static func noise_tex(key: String, seed_value: int, freq: float, dark: Color, light: Color, octaves := 4,
		kind := FastNoiseLite.TYPE_SIMPLEX_SMOOTH, size := 256) -> NoiseTexture2D:
	if _tex.has(key):
		return _tex[key]
	var t := NoiseTexture2D.new()
	t.width = size
	t.height = size
	t.seamless = true
	t.noise = _noise(seed_value, freq, octaves, kind)
	var g := Gradient.new()
	g.set_color(0, dark)
	g.set_color(1, light)
	t.color_ramp = g
	t.generate_mipmaps = true
	_tex[key] = t
	return t


static func normal_tex(key: String, seed_value: int, freq: float, strength: float, octaves := 3,
		kind := FastNoiseLite.TYPE_SIMPLEX_SMOOTH, size := 256) -> NoiseTexture2D:
	if _tex.has(key):
		return _tex[key]
	var t := NoiseTexture2D.new()
	t.width = size
	t.height = size
	t.seamless = true
	t.as_normal_map = true
	t.bump_strength = strength
	t.noise = _noise(seed_value, freq, octaves, kind)
	t.generate_mipmaps = true
	_tex[key] = t
	return t


static func _tri(m: StandardMaterial3D, scale: Vector3) -> void:
	m.uv1_triplanar = true
	m.uv1_world_triplanar = false
	m.uv1_scale = scale
	m.uv1_triplanar_sharpness = 3.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


static func mat(id: String) -> StandardMaterial3D:
	if _mats.has(id):
		return _mats[id]
	var m := StandardMaterial3D.new()
	match id:
		"metal":
			# Oksydowana stal: ciemna, z delikatnymi przetarciami.
			m.albedo_color = Color(0.16, 0.16, 0.17)
			m.albedo_texture = noise_tex("wear", 11, 0.03, Color(0.62, 0.62, 0.64), Color(1, 1, 1), 5)
			m.metallic = 0.72
			m.roughness = 0.42
			m.roughness_texture = noise_tex("rough", 12, 0.05, Color(0.55, 0.55, 0.55), Color(1, 1, 1))
			_tri(m, Vector3(6, 6, 6))
		"metal_dark":
			m.albedo_color = Color(0.09, 0.09, 0.095)
			m.albedo_texture = noise_tex("wear", 11, 0.03, Color(0.62, 0.62, 0.64), Color(1, 1, 1), 5)
			m.metallic = 0.6
			m.roughness = 0.55
			_tri(m, Vector3(6, 6, 6))
		"metal_light":
			m.albedo_color = Color(0.42, 0.42, 0.44)
			m.metallic = 0.9
			m.roughness = 0.28
			m.roughness_texture = noise_tex("rough", 12, 0.05, Color(0.55, 0.55, 0.55), Color(1, 1, 1))
			_tri(m, Vector3(8, 8, 8))
		"wood":
			# Drewno z wyraźnymi słojami wzdłuż broni.
			m.albedo_color = Color(1, 1, 1)
			m.albedo_texture = noise_tex("wood", 31, 0.05, Color(0.24, 0.09, 0.035), Color(0.62, 0.3, 0.12), 3, FastNoiseLite.TYPE_PERLIN)
			m.normal_enabled = true
			m.normal_texture = normal_tex("wood_n", 32, 0.06, 2.0, 2, FastNoiseLite.TYPE_PERLIN)
			m.normal_scale = 0.35
			m.roughness = 0.42
			m.metallic_specular = 0.6
			_tri(m, Vector3(28, 28, 2.2))
		"polymer":
			m.albedo_color = Color(0.075, 0.075, 0.08)
			m.albedo_texture = noise_tex("poly", 41, 0.08, Color(0.8, 0.8, 0.8), Color(1, 1, 1))
			m.normal_enabled = true
			m.normal_texture = normal_tex("stipple", 42, 0.35, 3.0, 2, FastNoiseLite.TYPE_CELLULAR)
			m.normal_scale = 0.4
			m.roughness = 0.68
			_tri(m, Vector3(10, 10, 10))
		"grip":
			m.albedo_color = Color(0.06, 0.06, 0.065)
			m.normal_enabled = true
			m.normal_texture = normal_tex("stipple", 42, 0.35, 3.0, 2, FastNoiseLite.TYPE_CELLULAR)
			m.normal_scale = 1.0
			m.roughness = 0.85
			_tri(m, Vector3(22, 22, 22))
		"steel":
			# Polerowane ostrze ze szczotkowaniem.
			m.albedo_color = Color(0.72, 0.73, 0.75)
			m.metallic = 0.85
			m.roughness = 0.3
			m.roughness_texture = noise_tex("brush", 51, 0.5, Color(0.45, 0.45, 0.45), Color(1, 1, 1), 2)
			_tri(m, Vector3(3, 40, 40))
		"steel_dark":
			m.albedo_color = Color(0.3, 0.3, 0.32)
			m.metallic = 0.9
			m.roughness = 0.32
			_tri(m, Vector3(8, 8, 8))
		"g10":
			# Okładziny rękojeści karambitu (laminat G10).
			m.albedo_color = Color(1, 1, 1)
			m.albedo_texture = noise_tex("g10", 61, 0.09, Color(0.03, 0.03, 0.035), Color(0.12, 0.12, 0.13), 3)
			m.normal_enabled = true
			m.normal_texture = normal_tex("g10_n", 62, 0.25, 4.0, 2, FastNoiseLite.TYPE_CELLULAR)
			m.normal_scale = 0.7
			m.roughness = 0.55
			_tri(m, Vector3(30, 30, 30))
		"bore":
			m.albedo_color = Color(0.01, 0.01, 0.01)
			m.roughness = 1.0
		"glove", "glove_ct":
			m.albedo_color = Color(0.16, 0.15, 0.13)
			m.albedo_texture = noise_tex("fabric", 71, 0.12, Color(0.7, 0.7, 0.7), Color(1, 1, 1), 3)
			m.normal_enabled = true
			m.normal_texture = normal_tex("fabric_n", 72, 0.45, 3.0, 2)
			m.normal_scale = 0.6
			m.roughness = 0.88
			_tri(m, Vector3(18, 18, 18))
		"glove_t":
			m.albedo_color = Color(0.3, 0.2, 0.12)
			m.albedo_texture = noise_tex("leather", 73, 0.1, Color(0.65, 0.65, 0.65), Color(1, 1, 1), 4)
			m.normal_enabled = true
			m.normal_texture = normal_tex("leather_n", 74, 0.3, 2.0, 3)
			m.normal_scale = 0.5
			m.roughness = 0.62
			_tri(m, Vector3(14, 14, 14))
		"knuckle":
			m.albedo_color = Color(0.07, 0.07, 0.075)
			m.roughness = 0.38
			m.metallic = 0.1
		"skin":
			m.albedo_color = Color(0.8, 0.6, 0.47)
			m.albedo_texture = noise_tex("skin", 81, 0.08, Color(0.9, 0.86, 0.84), Color(1, 1, 1))
			m.roughness = 0.62
			_tri(m, Vector3(8, 8, 8))
		"rubber":
			m.albedo_color = Color(0.045, 0.045, 0.045)
			m.roughness = 0.92
		"lens":
			m.albedo_color = Color(0.12, 0.07, 0.02)
			m.metallic = 0.5
			m.roughness = 0.06
			m.metallic_specular = 1.0
		"strap":
			m.albedo_color = Color(0.08, 0.08, 0.075)
			m.normal_enabled = true
			m.normal_texture = normal_tex("fabric_n", 72, 0.45, 3.0, 2)
			m.normal_scale = 0.8
			m.roughness = 0.9
			_tri(m, Vector3(20, 20, 20))
		"polymer_tan":
			m.albedo_color = Color(0.45, 0.38, 0.27)
			m.roughness = 0.75
		_:
			m.albedo_color = Color.MAGENTA
	_mats[id] = m
	return m


## Materiał tkaniny w kolorze drużyny (mundur, spodnie, kamizelka).
static func team_mat(color: Color, kind := "fabric") -> StandardMaterial3D:
	var key := "team_%s_%s" % [kind, color.to_html()]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.albedo_texture = noise_tex("cloth", 91, 0.04, Color(0.78, 0.78, 0.78), Color(1.05, 1.05, 1.05), 4)
	m.normal_enabled = true
	m.normal_texture = normal_tex("weave", 92, 0.6, 2.5, 2)
	m.normal_scale = 0.55 if kind == "fabric" else 0.9
	m.roughness = 0.9 if kind == "fabric" else 0.8
	_tri(m, Vector3(5, 5, 5) if kind == "fabric" else Vector3(9, 9, 9))
	_mats[key] = m
	return m


# --- Proste bryły (zostawione dla zgodności) ------------------------------------------

static func _m(material) -> Material:
	return material if material is Material else mat(str(material))


static func box(parent: Node3D, size: Vector3, pos: Vector3, material, rot_deg := Vector3.ZERO, radius := -1.0) -> MeshInstance3D:
	var r := radius if radius >= 0.0 else minf(minf(size.x, size.y), size.z) * 0.18
	return MeshKit.inst(parent, MeshKit.rbox(size, r), _m(material), pos, rot_deg)


static func cyl(parent: Node3D, radius: float, length: float, pos: Vector3, material, rot_deg := Vector3.ZERO, seg := 14) -> MeshInstance3D:
	return MeshKit.inst(parent, MeshKit.tube(radius, -length * 0.5, length * 0.5, seg), _m(material), pos, rot_deg)


## Profil (z, y) wyciągnięty na grubość 2*hw, przesunięty w osi X o x0.
static func prof(parent: Node3D, key: String, poly: PackedVector2Array, hw: float, bevel: float, material, x0 := 0.0, smooth := 40.0) -> MeshInstance3D:
	var mesh := MeshKit.cached("p_" + key, func(): return MeshKit.extrude(poly, hw, bevel, smooth))
	return MeshKit.inst(parent, mesh, _m(material), Vector3(x0, 0, 0))


static func _pts(arr: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in arr:
		out.append(p)
	return out


## Chwyt dłoni wokół pręta/rękojeści.
## center – środek chwytanego elementu, x_axis – oś dłoni od palca wskazującego do małego (prawa)
## lub od małego do wskazującego (lewa), palm – kierunek od dłoni do elementu.
static func grip(center: Vector3, x_axis: Vector3, palm: Vector3, dist: float, reach: float) -> Transform3D:
	var x := x_axis.normalized()
	var y := -palm.normalized()
	y = (y - x * y.dot(x)).normalized()
	var z := x.cross(y).normalized()
	var origin := center - palm.normalized() * dist + z * reach
	return Transform3D(Basis(x, y, z), origin)


# --- Budowanie modeli ------------------------------------------------------------

static func build(id: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Weapon_" + id
	match id:
		"ak47":
			_build_ak(root)
		"p2000":
			_build_pistol(root)
		_:
			_build_karambit(root)
	var rh: Transform3D = root.get_meta("rh")
	root.set_meta("right_hand", rh.origin)
	if root.has_meta("lh"):
		root.set_meta("left_hand", (root.get_meta("lh") as Transform3D).origin)
	return root


static func _marker(root: Node3D, node_name: String, pos: Vector3) -> Node3D:
	var m := Marker3D.new()
	m.name = node_name
	m.position = pos
	root.add_child(m)
	return m


static func _build_ak(root: Node3D) -> void:
	# Komora zamkowa (tłoczona) i pokrywa.
	prof(root, "ak_recv", _pts([Vector2(-0.172, 0.029), Vector2(-0.172, -0.026), Vector2(-0.16, -0.033),
		Vector2(0.158, -0.033), Vector2(0.166, -0.02), Vector2(0.166, 0.029)]), 0.0225, 0.0035, "metal")
	prof(root, "ak_cover", _pts([Vector2(-0.108, 0.027), Vector2(0.158, 0.027), Vector2(0.17, 0.036),
		Vector2(0.162, 0.046), Vector2(0.148, 0.052), Vector2(-0.09, 0.05), Vector2(-0.104, 0.043)]), 0.0205, 0.008, "metal", 0.0, 60.0)
	# Blok celownika i szczerbinka.
	prof(root, "ak_rsight", _pts([Vector2(-0.106, 0.028), Vector2(-0.106, 0.046), Vector2(-0.124, 0.06),
		Vector2(-0.205, 0.06), Vector2(-0.21, 0.03)]), 0.015, 0.003, "metal")
	box(root, Vector3(0.022, 0.006, 0.07), Vector3(0, 0.064, -0.15), "metal_dark", Vector3(-3, 0, 0))
	box(root, Vector3(0.024, 0.012, 0.01), Vector3(0, 0.068, -0.118), "metal_dark")
	# Łoże górne i dolne (drewno) z obejmami.
	prof(root, "ak_uguard", _pts([Vector2(-0.212, 0.034), Vector2(-0.212, 0.06), Vector2(-0.225, 0.07),
		Vector2(-0.375, 0.068), Vector2(-0.392, 0.058), Vector2(-0.392, 0.034)]), 0.017, 0.009, "wood", 0.0, 60.0)
	prof(root, "ak_lguard", _pts([Vector2(-0.205, 0.026), Vector2(-0.205, -0.022), Vector2(-0.222, -0.04),
		Vector2(-0.37, -0.042), Vector2(-0.398, -0.028), Vector2(-0.398, 0.026)]), 0.0265, 0.011, "wood", 0.0, 60.0)
	for zz in [-0.29, -0.33]:
		box(root, Vector3(0.054, 0.004, 0.012), Vector3(0, -0.033, zz), "wood")
	box(root, Vector3(0.056, 0.072, 0.014), Vector3(0, -0.006, -0.205), "metal")
	box(root, Vector3(0.056, 0.074, 0.016), Vector3(0, -0.004, -0.401), "metal")
	# Lufa, rurka gazowa, blok gazowy, muszka, hamulec wylotowy, wycior.
	MeshKit.inst(root, MeshKit.tube(0.0105, -0.64, -0.4, 16), mat("metal"))
	MeshKit.inst(root, MeshKit.tube(0.0095, -0.45, -0.39, 14), mat("metal"), Vector3(0, 0.048, 0))
	prof(root, "ak_gas", _pts([Vector2(-0.438, -0.013), Vector2(-0.438, 0.058), Vector2(-0.452, 0.064),
		Vector2(-0.47, 0.06), Vector2(-0.476, 0.004), Vector2(-0.468, -0.016)]), 0.0125, 0.003, "metal")
	prof(root, "ak_fsb", _pts([Vector2(-0.575, -0.017), Vector2(-0.575, 0.016), Vector2(-0.588, 0.038),
		Vector2(-0.612, 0.038), Vector2(-0.622, 0.016), Vector2(-0.622, -0.017)]), 0.012, 0.003, "metal")
	for side in [-1.0, 1.0]:
		prof(root, "ak_ear", _pts([Vector2(-0.591, 0.036), Vector2(-0.594, 0.072), Vector2(-0.606, 0.072), Vector2(-0.609, 0.036)]), 0.0018, 0.0006, "metal", 0.009 * side)
	MeshKit.inst(root, MeshKit.tube(0.0022, -0.006, 0.006, 8), mat("metal_dark"), Vector3(0, 0.058, -0.6), Vector3(90, 0, 0))
	MeshKit.inst(root, MeshKit.lathe(_pts([Vector2(-0.678, 0.0), Vector2(-0.678, 0.011), Vector2(-0.672, 0.0135),
		Vector2(-0.638, 0.0135), Vector2(-0.634, 0.0115), Vector2(-0.634, 0.0)]), 16), mat("metal"))
	MeshKit.inst(root, MeshKit.tube(0.0068, -0.6795, -0.677, 12), mat("bore"))
	MeshKit.inst(root, MeshKit.tube(0.003, -0.62, -0.4, 8), mat("metal_light"), Vector3(0, -0.019, 0))
	box(root, Vector3(0.012, 0.016, 0.03), Vector3(0, -0.022, -0.555), "metal")
	# Chwyt pistoletowy, kabłąk i spust.
	prof(root, "ak_grip", _pts([Vector2(0.064, -0.031), Vector2(0.122, -0.031), Vector2(0.126, -0.045),
		Vector2(0.152, -0.132), Vector2(0.148, -0.146), Vector2(0.104, -0.152), Vector2(0.094, -0.142),
		Vector2(0.078, -0.07)]), 0.0158, 0.006, "wood", 0.0, 50.0)
	var guard := MeshKit.stroke(MeshKit.bezier(Vector2(-0.008, -0.031), Vector2(-0.006, -0.08), Vector2(0.05, -0.078), Vector2(0.066, -0.035), 10), 0.006)
	prof(root, "ak_guard", guard, 0.0055, 0.0015, "metal")
	var trig := MeshKit.stroke(MeshKit.bezier(Vector2(0.028, -0.032), Vector2(0.024, -0.045), Vector2(0.026, -0.055), Vector2(0.034, -0.062), 6), 0.0055)
	prof(root, "ak_trig", trig, 0.0035, 0.001, "metal_dark")
	# Przełącznik ognia po prawej stronie i okno wyrzutowe.
	prof(root, "ak_sel", _pts([Vector2(0.095, 0.02), Vector2(0.1, 0.008), Vector2(-0.025, 0.005), Vector2(-0.036, 0.011),
		Vector2(-0.026, 0.017)]), 0.0013, 0.0005, "metal", 0.0235)
	box(root, Vector3(0.002, 0.016, 0.085), Vector3(0.0222, 0.017, -0.025), "bore", Vector3.ZERO, 0.0005)
	# Nity.
	for p in [Vector2(-0.15, -0.02), Vector2(0.15, -0.02), Vector2(0.02, -0.022), Vector2(-0.14, 0.014)]:
		for side in [-1.0, 1.0]:
			MeshKit.inst(root, MeshKit.tube(0.0028, -0.0012, 0.0012, 8), mat("metal_light"), Vector3(0.0228 * side, p.y, p.x), Vector3(0, 90, 0))
	# Kolba z drewna i stopka.
	prof(root, "ak_stock", _pts([Vector2(0.16, 0.028), Vector2(0.24, 0.02), Vector2(0.43, 0.006), Vector2(0.437, -0.002),
		Vector2(0.442, -0.1), Vector2(0.434, -0.114), Vector2(0.36, -0.1), Vector2(0.27, -0.07), Vector2(0.21, -0.045),
		Vector2(0.168, -0.03)]), 0.0215, 0.008, "wood", 0.0, 50.0)
	prof(root, "ak_butt", _pts([Vector2(0.436, 0.008), Vector2(0.447, 0.006), Vector2(0.452, -0.104), Vector2(0.442, -0.118),
		Vector2(0.433, -0.114)]), 0.0225, 0.004, "metal")
	# Suwadło z rączką przeładowania (prawa strona).
	var bolt := Node3D.new()
	bolt.name = "Bolt"
	root.add_child(bolt)
	MeshKit.inst(bolt, MeshKit.tube(0.0045, 0.0, 0.022, 10), mat("metal_light"), Vector3(0.022, 0.02, -0.06), Vector3(0, 90, 0))
	MeshKit.inst(bolt, MeshKit.ellipsoid(Vector3(0.008, 0.008, 0.008), 10), mat("metal_light"), Vector3(0.045, 0.02, -0.06))
	# Magazynek (zakrzywiony, z przetłoczeniami).
	var mag := Node3D.new()
	mag.name = "Mag"
	mag.position = Vector3(0, -0.03, -0.037)
	root.add_child(mag)
	var front := MeshKit.bezier(Vector2(-0.031, 0.004), Vector2(-0.04, -0.09), Vector2(-0.07, -0.16), Vector2(-0.125, -0.215), 10)
	var back := MeshKit.bezier(Vector2(0.03, 0.004), Vector2(0.024, -0.1), Vector2(-0.01, -0.18), Vector2(-0.07, -0.245), 10)
	var mpoly := PackedVector2Array()
	mpoly.append_array(front)
	back.reverse()
	mpoly.append_array(back)
	prof(mag, "ak_mag", mpoly, 0.0165, 0.004, "metal", 0.0, 50.0)
	var rib := MeshKit.bezier(Vector2(0.0, -0.02), Vector2(-0.006, -0.1), Vector2(-0.035, -0.165), Vector2(-0.085, -0.215), 10)
	for side in [-1.0, 1.0]:
		prof(mag, "ak_magrib", MeshKit.stroke(rib, 0.018), 0.0016, 0.0008, "metal", 0.0166 * side)
	prof(mag, "ak_magfoot", _pts([Vector2(-0.128, -0.212), Vector2(-0.122, -0.206), Vector2(-0.066, -0.24), Vector2(-0.07, -0.25)]), 0.018, 0.002, "metal_dark")
	_marker(root, "Muzzle", Vector3(0, 0.0, -0.69))
	root.set_meta("rh", grip(Vector3(0, -0.077, 0.104), Vector3(0, -0.965, 0.263), Vector3(-1, 0, 0), 0.029, 0.012))
	root.set_meta("lh", grip(Vector3(0, -0.012, -0.3), Vector3(0, 0, -1), Vector3(0.45, 0.89, 0), 0.04, 0.012))
	root.set_meta("lh_mag", grip(Vector3(0, -0.13, -0.075), Vector3(0, 0.85, 0.5), Vector3(1, 0, 0), 0.03, 0.02))
	root.set_meta("lh_bolt", grip(Vector3(0.04, 0.03, -0.06), Vector3(0, 0, 1), Vector3(0.4, -0.9, 0), 0.034, 0.02))
	root.set_meta("pose_r", "rifle_grip")
	root.set_meta("pose_l", "handguard")
	root.set_meta("mag_axis", Vector3(0, -0.9, -0.42))


static func _build_pistol(root: Node3D) -> void:
	var slide := Node3D.new()
	slide.name = "Bolt"
	root.add_child(slide)
	prof(slide, "p_slide", _pts([Vector2(-0.121, 0.004), Vector2(-0.121, 0.03), Vector2(-0.116, 0.036),
		Vector2(0.058, 0.036), Vector2(0.066, 0.029), Vector2(0.066, 0.004)]), 0.0145, 0.0032, "metal")
	for i in 7:
		for side in [-1.0, 1.0]:
			box(slide, Vector3(0.0012, 0.022, 0.0028), Vector3(0.0146 * side, 0.021, 0.032 + i * 0.0045), "metal_dark", Vector3.ZERO, 0.0004)
	box(slide, Vector3(0.004, 0.007, 0.006), Vector3(0, 0.039, -0.11), "metal_dark")
	prof(slide, "p_rsight", _pts([Vector2(0.044, 0.035), Vector2(0.044, 0.044), Vector2(0.058, 0.043), Vector2(0.06, 0.035)]), 0.011, 0.0015, "metal_dark")
	box(slide, Vector3(0.003, 0.003, 0.004), Vector3(0, 0.0445, 0.046), "metal_light")
	box(slide, Vector3(0.02, 0.003, 0.03), Vector3(0.003, 0.0362, -0.005), "bore", Vector3.ZERO, 0.0005)
	box(slide, Vector3(0.016, 0.004, 0.026), Vector3(0.003, 0.0352, -0.005), "metal_light", Vector3.ZERO, 0.001)
	MeshKit.inst(slide, MeshKit.tube(0.0055, -0.1225, -0.12, 12), mat("bore"), Vector3(0, 0.019, 0))
	MeshKit.inst(slide, MeshKit.tube(0.0075, -0.1215, -0.118, 12), mat("metal_light"), Vector3(0, 0.019, 0))
	# Szkielet (polimer), szyna, kabłąk, chwyt.
	prof(root, "p_frame", _pts([Vector2(-0.112, 0.006), Vector2(-0.112, -0.006), Vector2(-0.104, -0.014), Vector2(-0.03, -0.014),
		Vector2(0.052, -0.012), Vector2(0.066, 0.006)]), 0.0138, 0.003, "polymer")
	for i in 3:
		box(root, Vector3(0.026, 0.003, 0.004), Vector3(0, -0.0145, -0.095 + i * 0.012), "polymer", Vector3.ZERO, 0.001)
	var guard := MeshKit.stroke(MeshKit.bezier(Vector2(-0.06, -0.012), Vector2(-0.066, -0.055), Vector2(-0.01, -0.058), Vector2(0.006, -0.024), 10), 0.0075)
	prof(root, "p_guard", guard, 0.0085, 0.002, "polymer")
	var trig := MeshKit.stroke(MeshKit.bezier(Vector2(-0.016, -0.012), Vector2(-0.024, -0.024), Vector2(-0.024, -0.034), Vector2(-0.016, -0.042), 6), 0.005)
	prof(root, "p_trig", trig, 0.003, 0.001, "metal_dark")
	prof(root, "p_grip", _pts([Vector2(0.004, -0.013), Vector2(0.06, -0.013), Vector2(0.074, -0.03), Vector2(0.096, -0.118),
		Vector2(0.09, -0.128), Vector2(0.04, -0.128), Vector2(0.032, -0.112), Vector2(0.022, -0.06), Vector2(0.008, -0.04)]), 0.0152, 0.0058, "polymer", 0.0, 50.0)
	for side in [-1.0, 1.0]:
		prof(root, "p_gript", _pts([Vector2(0.03, -0.035), Vector2(0.062, -0.035), Vector2(0.084, -0.115), Vector2(0.046, -0.115), Vector2(0.034, -0.08)]),
			0.0012, 0.0006, "grip", 0.0152 * side)
	prof(root, "p_hammer", _pts([Vector2(0.064, 0.0), Vector2(0.074, 0.002), Vector2(0.078, 0.02), Vector2(0.07, 0.024), Vector2(0.064, 0.012)]), 0.0045, 0.001, "metal_dark")
	prof(root, "p_stop", _pts([Vector2(-0.03, -0.002), Vector2(0.02, 0.0), Vector2(0.024, 0.008), Vector2(-0.025, 0.007)]), 0.0015, 0.0006, "metal_dark", -0.0155)
	var mag := Node3D.new()
	mag.name = "Mag"
	mag.position = Vector3(0, -0.128, 0.064)
	root.add_child(mag)
	prof(mag, "p_mag", _pts([Vector2(-0.045, 0.113), Vector2(-0.01, 0.113), Vector2(0.022, 0.0), Vector2(-0.016, 0.0)]), 0.0118, 0.002, "metal_light")
	prof(mag, "p_magbase", _pts([Vector2(-0.026, 0.002), Vector2(0.029, 0.002), Vector2(0.031, -0.006), Vector2(-0.028, -0.008)]), 0.0158, 0.003, "polymer")
	_marker(slide, "Muzzle", Vector3(0, 0.019, -0.125))
	root.set_meta("rh", grip(Vector3(0, -0.062, 0.05), Vector3(0, -0.97, 0.24), Vector3(-1, 0, 0), 0.028, 0.012))
	root.set_meta("lh", grip(Vector3(-0.01, -0.07, 0.038), Vector3(0, 0.97, -0.24), Vector3(0.94, 0.34, 0), 0.05, -0.006))
	root.set_meta("lh_mag", grip(Vector3(0, -0.075, 0.05), Vector3(0, 0.97, -0.24), Vector3(1, 0, 0), 0.028, 0.012))
	root.set_meta("lh_bolt", grip(Vector3(0, 0.022, 0.035), Vector3(0, 0, 1), Vector3(0.0, -1.0, 0), 0.03, 0.0))
	root.set_meta("pose_r", "pistol_grip")
	root.set_meta("pose_l", "support")
	root.set_meta("mag_axis", Vector3(0, -0.97, 0.24))


## Karambit: zakrzywione ostrze jak pazur, pierścień na palec wskazujący, okładziny G10.
## Środek pierścienia leży w (0, 0, 0), rękojeść idzie w dół (-Y), ostrze zakrzywia się do przodu (-Z).
static func _build_karambit(root: Node3D) -> void:
	MeshKit.inst(root, MeshKit.torus_x(0.0158, 0.0042, 28, 10), mat("steel_dark"))
	# Wkładka (stal) i okładziny rękojeści.
	var hf := MeshKit.bezier(Vector2(-0.0115, -0.012), Vector2(-0.016, -0.045), Vector2(-0.013, -0.08), Vector2(-0.0085, -0.106), 8)
	var hb := MeshKit.bezier(Vector2(0.0125, -0.012), Vector2(0.0145, -0.04), Vector2(0.0165, -0.075), Vector2(0.0155, -0.104), 8)
	var hpoly := PackedVector2Array()
	hpoly.append_array(hf)
	var hbr := hb.duplicate()
	hbr.reverse()
	hpoly.append_array(hbr)
	prof(root, "kb_tang", hpoly, 0.0032, 0.001, "steel_dark")
	var scale_poly := PackedVector2Array()
	for i in hpoly.size():
		var p := hpoly[i]
		var c := Vector2(0.002, p.y)
		scale_poly.append(c + (p - c) * 0.9)
	for side in [-1.0, 1.0]:
		prof(root, "kb_scale", scale_poly, 0.0026, 0.0018, "g10", 0.0056 * side, 60.0)
	# Rowki na palce na przedniej krawędzi rękojeści.
	for yy in [-0.036, -0.06, -0.084]:
		MeshKit.inst(root, MeshKit.ellipsoid(Vector3(0.0088, 0.004, 0.003), 8), mat("g10"), Vector3(0, yy, -0.0152))
	# Śruby.
	for yy in [-0.03, -0.088]:
		for side in [-1.0, 1.0]:
			MeshKit.inst(root, MeshKit.tube(0.0026, -0.0008, 0.0008, 10), mat("steel"), Vector3(0.0084 * side, yy, 0.0015), Vector3(0, 90, 0))
	# Ostrze: grzbiet po zewnętrznej stronie łuku, ostra krawędź od wewnątrz.
	var spine := MeshKit.bezier(Vector2(0.0145, -0.1), Vector2(0.019, -0.158), Vector2(-0.018, -0.208), Vector2(-0.079, -0.176), 14)
	var edge := MeshKit.bezier(Vector2(-0.009, -0.103), Vector2(-0.006, -0.14), Vector2(-0.03, -0.166), Vector2(-0.079, -0.176), 14)
	var bl := MeshKit.cached("kb_blade", func(): return MeshKit.blade(spine, edge, 0.0021, 0.42))
	MeshKit.inst(root, bl, mat("steel"))
	# Jelec / przejście ostrza w rękojeść.
	prof(root, "kb_bolster", _pts([Vector2(-0.011, -0.098), Vector2(0.0158, -0.096), Vector2(0.0158, -0.106), Vector2(-0.0098, -0.108)]), 0.0045, 0.0012, "steel_dark")
	# Nacięcia na grzbiecie (jimping).
	for i in 5:
		var t := 0.12 + i * 0.06
		var p := spine[int(t * 14)]
		MeshKit.inst(root, MeshKit.rbox(Vector3(0.0048, 0.0018, 0.0018), 0.0004), mat("steel_dark"), Vector3(0, p.y, p.x + 0.0006))
	_marker(root, "Muzzle", Vector3(0, -0.17, -0.05))
	# Chwyt odwrotny: palec wskazujący w pierścieniu, ostrze wychodzi spod małego palca.
	# Oś dłoni X (od wskazującego do małego) biegnie wzdłuż rękojeści w dół (-Y), wnętrze dłoni patrzy w -X,
	# palce wskazują -Z (w stronę ostrza). Rękojeść leży w zagłębieniu zaciśniętej pięści.
	root.set_meta("rh", Transform3D(Basis(Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)), Vector3(0.026, -0.0285, 0.037)))
	root.set_meta("pose_r", "karambit")
