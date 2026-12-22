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
			m.albedo_color = Color(0.085, 0.085, 0.09)
			m.albedo_texture = noise_tex("leather", 73, 0.1, Color(0.65, 0.65, 0.65), Color(1, 1, 1), 4)
			m.roughness = 0.58
			_tri(m, Vector3(14, 14, 14))
		"skin":
			m.albedo_color = Color(0.8, 0.6, 0.47)
			m.albedo_texture = noise_tex("skin", 81, 0.08, Color(0.9, 0.86, 0.84), Color(1, 1, 1))
			m.roughness = 0.62
			_tri(m, Vector3(8, 8, 8))
		"nail":
			m.albedo_color = Color(0.86, 0.68, 0.6)
			m.roughness = 0.35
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
		"polymer_green":
			# Kolba i łoże AWP (zielony polimer).
			m.albedo_color = Color(0.2, 0.25, 0.16)
			m.albedo_texture = noise_tex("poly", 41, 0.08, Color(0.8, 0.8, 0.8), Color(1, 1, 1))
			m.normal_enabled = true
			m.normal_texture = normal_tex("stipple", 42, 0.35, 3.0, 2, FastNoiseLite.TYPE_CELLULAR)
			m.normal_scale = 0.3
			m.roughness = 0.7
			_tri(m, Vector3(10, 10, 10))
		"anodized":
			# Anodowane aluminium (komora M4).
			m.albedo_color = Color(0.11, 0.11, 0.115)
			m.albedo_texture = noise_tex("wear", 11, 0.03, Color(0.7, 0.7, 0.72), Color(1, 1, 1), 5)
			m.metallic = 0.45
			m.roughness = 0.5
			_tri(m, Vector3(6, 6, 6))
		"olive":
			m.albedo_color = Color(0.27, 0.3, 0.18)
			m.albedo_texture = noise_tex("wear", 11, 0.03, Color(0.75, 0.75, 0.75), Color(1, 1, 1), 5)
			m.metallic = 0.25
			m.roughness = 0.6
			_tri(m, Vector3(14, 14, 14))
		"nade_grey":
			m.albedo_color = Color(0.48, 0.5, 0.52)
			m.metallic = 0.55
			m.roughness = 0.4
			m.roughness_texture = noise_tex("rough", 12, 0.05, Color(0.55, 0.55, 0.55), Color(1, 1, 1))
			_tri(m, Vector3(14, 14, 14))
		"smoke_body":
			m.albedo_color = Color(0.2, 0.22, 0.2)
			m.albedo_texture = noise_tex("wear", 11, 0.03, Color(0.75, 0.75, 0.75), Color(1, 1, 1), 5)
			m.metallic = 0.3
			m.roughness = 0.55
			_tri(m, Vector3(14, 14, 14))
		"band_yellow":
			m.albedo_color = Color(0.85, 0.7, 0.2)
			m.roughness = 0.6
		"band_white":
			m.albedo_color = Color(0.85, 0.85, 0.82)
			m.roughness = 0.55
		"brass":
			m.albedo_color = Color(0.78, 0.58, 0.25)
			m.metallic = 0.9
			m.roughness = 0.3
		"sight_dot":
			m.albedo_color = Color(0.95, 0.95, 0.9)
			m.emission_enabled = true
			m.emission = Color(0.4, 0.4, 0.35)
			m.roughness = 0.4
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
	var mi := MeshKit.inst(parent, mesh, _m(material), Vector3(x0, 0, 0))
	mi.name = key
	return mi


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
		"m4a4":
			_build_m4(root)
		"awp":
			_build_awp(root)
		"p2000":
			_build_pistol(root)
		"glock":
			_build_glock(root)
		"deagle":
			_build_deagle(root)
		"he", "flash", "smoke":
			_build_nade(root, id)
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


## Przekrój (x, y) wyciągnięty wzdłuż osi Z od z0 do z1 (np. zaokrąglona pokrywa zamka).
static func xsec(parent: Node3D, key: String, poly: PackedVector2Array, z0: float, z1: float, bevel: float, material, smooth := 40.0) -> MeshInstance3D:
	var hw := absf(z1 - z0) * 0.5
	var mesh := MeshKit.cached("x_" + key, func(): return MeshKit.extrude(poly, hw, bevel, smooth))
	var mi := MeshKit.inst(parent, mesh, _m(material), Vector3(0, 0, (z0 + z1) * 0.5), Vector3(0, 90, 0))
	mi.name = key
	return mi


## Łuk punktów (x, y) wokół środka c, od kąta a0 do a1 (stopnie), promienie r.
static func _arc(c: Vector2, r: Vector2, a0: float, a1: float, steps: int) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in steps + 1:
		var a := deg_to_rad(lerpf(a0, a1, float(i) / float(steps)))
		out.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	return out


## Chwyt dłoni: origin – środek dłoni, palm – kierunek z wnętrza dłoni do trzymanego elementu,
## wrist – przybliżony kierunek od palców do nadgarstka (wyrównywany prostopadle do palm).
static func hand_at(origin: Vector3, palm: Vector3, wrist: Vector3) -> Transform3D:
	var y := -palm.normalized()
	var z := (wrist - y * wrist.dot(y)).normalized()
	return Transform3D(Basis(y.cross(z), y, z), origin)


## AK-47 (odmiana AKM) w proporcjach prawdziwej broni (ok. 1,1×). Spust w z = 0, oś lufy w y = 0.
static func _build_ak(root: Node3D) -> void:
	# Komora zamkowa (tłoczona blacha) z przetłoczeniem nad gniazdem magazynka.
	prof(root, "ak_recv", _pts([Vector2(-0.127, 0.0165), Vector2(-0.127, -0.03), Vector2(-0.121, -0.036),
		Vector2(0.15, -0.036), Vector2(0.192, -0.026), Vector2(0.192, 0.0165)]), 0.0165, 0.0022, "metal")
	for side in [-1.0, 1.0]:
		MeshKit.inst(root, MeshKit.ellipsoid(Vector3(0.0012, 0.0062, 0.017), 12), mat("metal_dark"), Vector3(0.0162 * side, -0.013, -0.062))
		for p in [Vector2(-0.119, -0.026), Vector2(-0.106, -0.026), Vector2(-0.119, 0.004), Vector2(0.013, -0.022), Vector2(0.034, -0.022),
				Vector2(0.168, -0.022), Vector2(0.168, 0.004), Vector2(0.18, -0.012)]:
			MeshKit.inst(root, MeshKit.tube(0.0021, -0.0009, 0.0009, 8), mat("metal_light"), Vector3(0.0166 * side, p.y, p.x), Vector3(0, 90, 0))
	# Pokrywa zamka: zaokrąglona u góry, z żeberkami z tyłu i przyciskiem sprężyny powrotnej.
	var cover := PackedVector2Array([Vector2(-0.0168, 0.011), Vector2(0.0168, 0.011)])
	cover.append_array(_arc(Vector2(0, 0.021), Vector2(0.0168, 0.0135), 0.0, 180.0, 12))
	xsec(root, "ak_cover", cover, -0.098, 0.194, 0.003, "metal")
	var rib := PackedVector2Array([Vector2(-0.0176, 0.013), Vector2(0.0176, 0.013)])
	rib.append_array(_arc(Vector2(0, 0.021), Vector2(0.0176, 0.0143), 0.0, 180.0, 12))
	for zz in [0.112, 0.128, 0.144, 0.16, 0.176]:
		xsec(root, "ak_coverrib", rib, zz - 0.002, zz + 0.002, 0.0008, "metal")
	MeshKit.inst(root, MeshKit.tube(0.0042, 0.19, 0.2015, 12), mat("metal_light"), Vector3(0, 0.027, 0))
	# Blok celownika z szczerbinką (celownik krzywkowy) i suwakiem.
	prof(root, "ak_rsb", _pts([Vector2(-0.17, -0.012), Vector2(-0.17, 0.02), Vector2(-0.158, 0.03), Vector2(-0.097, 0.03),
		Vector2(-0.097, -0.012)]), 0.0138, 0.0025, "metal")
	prof(root, "ak_leaf", _pts([Vector2(-0.152, 0.029), Vector2(-0.108, 0.0335), Vector2(-0.104, 0.0405), Vector2(-0.1, 0.0405),
		Vector2(-0.1, 0.031), Vector2(-0.152, 0.0345)]), 0.0085, 0.0012, "metal_dark")
	MeshKit.inst(root, MeshKit.rbox(Vector3(0.021, 0.0065, 0.011), 0.0015), mat("metal_dark"), Vector3(0, 0.035, -0.128))
	MeshKit.inst(root, MeshKit.rbox(Vector3(0.004, 0.0035, 0.0045), 0.0005), mat("bore"), Vector3(0, 0.0405, -0.102))
	MeshKit.inst(root, MeshKit.rbox(Vector3(0.004, 0.012, 0.016), 0.0012), mat("metal"), Vector3(0.0155, 0.02, -0.163))
	# Łoże górne na rurze gazowej i łoże dolne (drewno) z okuciami.
	prof(root, "ak_uguard", _pts([Vector2(-0.17, 0.0145), Vector2(-0.17, 0.035), Vector2(-0.178, 0.0395),
		Vector2(-0.33, 0.0395), Vector2(-0.338, 0.034), Vector2(-0.338, 0.0145)]), 0.0136, 0.0075, "wood", 0.0, 60.0)
	prof(root, "ak_lguard", _pts([Vector2(-0.136, 0.009), Vector2(-0.136, -0.031), Vector2(-0.146, -0.0385),
		Vector2(-0.236, -0.041), Vector2(-0.33, -0.0365), Vector2(-0.344, -0.027), Vector2(-0.344, 0.009)]), 0.0215, 0.0095, "wood", 0.0, 60.0)
	for zz in [-0.27, -0.29]:
		for side in [-1.0, 1.0]:
			MeshKit.inst(root, MeshKit.rbox(Vector3(0.0016, 0.006, 0.05), 0.0006), mat("wood"), Vector3(0.0213 * side, -0.018, zz - 0.02))
	MeshKit.inst(root, MeshKit.rbox(Vector3(0.046, 0.05, 0.011), 0.003), mat("metal"), Vector3(0, -0.0145, -0.131))
	MeshKit.inst(root, MeshKit.rbox(Vector3(0.045, 0.05, 0.012), 0.003), mat("metal"), Vector3(0, -0.0135, -0.35))
	MeshKit.inst(root, MeshKit.rbox(Vector3(0.003, 0.008, 0.024), 0.001), mat("metal"), Vector3(0.0235, -0.006, -0.353))
	# Lufa, blok gazowy z rurą gazową, muszka w osłonie, wycior, hamulec wylotowy (ukośny).
	MeshKit.inst(root, MeshKit.tube(0.0094, -0.556, -0.13, 18), mat("metal"))
	MeshKit.inst(root, MeshKit.tube(0.0084, -0.372, -0.165, 16), mat("metal"), Vector3(0, 0.026, 0))
	MeshKit.inst(root, MeshKit.lathe(_pts([Vector2(-0.386, 0.0), Vector2(-0.386, 0.0118), Vector2(-0.383, 0.0128),
		Vector2(-0.36, 0.0128), Vector2(-0.357, 0.0118), Vector2(-0.357, 0.0)]), 18), mat("metal"))
	prof(root, "ak_gasblock", _pts([Vector2(-0.384, 0.004), Vector2(-0.39, 0.016), Vector2(-0.385, 0.033), Vector2(-0.372, 0.0365),
		Vector2(-0.36, 0.034), Vector2(-0.356, 0.024), Vector2(-0.358, 0.004)]), 0.0105, 0.003, "metal", 0.0, 50.0)
	MeshKit.inst(root, MeshKit.torus_x(0.0062, 0.0016, 18, 8), mat("metal"), Vector3(-0.0125, 0.006, -0.371))
	prof(root, "ak_fsb", _pts([Vector2(-0.553, -0.019), Vector2(-0.553, 0.011), Vector2(-0.546, 0.0305), Vector2(-0.517, 0.0305),
		Vector2(-0.507, 0.011), Vector2(-0.507, -0.019)]), 0.0102, 0.0025, "metal")
	for side in [-1.0, 1.0]:
		prof(root, "ak_ear", _pts([Vector2(-0.542, 0.026), Vector2(-0.5395, 0.051), Vector2(-0.5245, 0.051), Vector2(-0.522, 0.026)]),
			0.0017, 0.0006, "metal", 0.0083 * side)
	# Muszka stoi na bloku (od jego górnej ścianki), a nie lewituje nad nim.
	MeshKit.inst(root, MeshKit.tube(0.0019, -0.0475, -0.026, 10), mat("metal_dark"), Vector3(0, 0, -0.5315), Vector3(90, 0, 0))
	MeshKit.inst(root, MeshKit.rbox(Vector3(0.0105, 0.012, 0.024), 0.002), mat("metal"), Vector3(0, -0.0215, -0.529))
	MeshKit.inst(root, MeshKit.tube(0.0027, -0.55, -0.344, 8), mat("metal_light"), Vector3(0, -0.0195, 0))
	MeshKit.inst(root, MeshKit.tube(0.0038, -0.556, -0.548, 10), mat("metal_light"), Vector3(0, -0.0195, 0))
	var brake := MeshKit.cached("ak_brake", func():
		var back := MeshKit.ring(-0.5535, 0.0112, 0.0112, 0.0112, Vector2.ZERO, 2.0, 18)
		var mid := MeshKit.ring(-0.556, 0.0115, 0.0115, 0.0115, Vector2.ZERO, 2.0, 18)
		var front := PackedVector3Array()
		var lip := PackedVector3Array()
		for p in MeshKit.ring(0.0, 0.0115, 0.0115, 0.0115, Vector2.ZERO, 2.0, 18):
			# Ukośne ścięcie: dół wystaje do przodu.
			front.append(Vector3(p.x, p.y, -0.581 + 0.0065 * (p.y / 0.0115)))
			lip.append(Vector3(p.x * 0.97, p.y * 0.97, -0.5825 + 0.0065 * (p.y / 0.0115)))
		return MeshKit.loft([back, mid, front, lip]))
	MeshKit.inst(root, brake, mat("metal"))
	MeshKit.inst(root, MeshKit.tube(0.0056, -0.5895, -0.57, 12), mat("bore"))
	# Chwyt pistoletowy, kabłąk, spust i zatrzask magazynka.
	prof(root, "ak_grip", _pts([Vector2(0.04, -0.034), Vector2(0.1, -0.034), Vector2(0.104, -0.044), Vector2(0.13, -0.132),
		Vector2(0.128, -0.143), Vector2(0.118, -0.149), Vector2(0.083, -0.149), Vector2(0.074, -0.141), Vector2(0.052, -0.06)]),
		0.0155, 0.0065, "wood", 0.0, 50.0)
	prof(root, "ak_tguard", MeshKit.stroke(MeshKit.bezier(Vector2(-0.024, -0.035), Vector2(-0.022, -0.075), Vector2(0.03, -0.073),
		Vector2(0.046, -0.036), 12), 0.0058), 0.0052, 0.0015, "metal")
	prof(root, "ak_trig", MeshKit.stroke(MeshKit.bezier(Vector2(0.004, -0.035), Vector2(-0.001, -0.046), Vector2(0.001, -0.056),
		Vector2(0.009, -0.062), 6), 0.0052), 0.0033, 0.001, "metal_dark")
	prof(root, "ak_magrel", _pts([Vector2(-0.022, -0.036), Vector2(-0.029, -0.053), Vector2(-0.034, -0.051), Vector2(-0.028, -0.036)]),
		0.0058, 0.0012, "metal")
	# Przełącznik ognia (duża dźwignia po prawej) i okno wyrzutowe.
	prof(root, "ak_sel", _pts([Vector2(0.155, -0.002), Vector2(0.151, -0.0105), Vector2(0.03, -0.0065), Vector2(-0.006, -0.0005),
		Vector2(-0.013, 0.0085), Vector2(-0.004, 0.0115), Vector2(0.03, 0.0035), Vector2(0.15, 0.0062)]), 0.0011, 0.0004, "metal", 0.0178)
	MeshKit.inst(root, MeshKit.tube(0.0048, -0.0012, 0.0012, 12), mat("metal"), Vector3(0.0182, -0.002, 0.151), Vector3(0, 90, 0))
	MeshKit.inst(root, MeshKit.rbox(Vector3(0.002, 0.0135, 0.086), 0.0005), mat("bore"), Vector3(0.0158, 0.004, -0.04))
	# Suwadło z rączką przeładowania (prawa strona) – widoczne w oknie wyrzutowym.
	var bolt := Node3D.new()
	bolt.name = "Bolt"
	root.add_child(bolt)
	MeshKit.inst(bolt, MeshKit.rbox(Vector3(0.002, 0.0095, 0.05), 0.0006), mat("metal_light"), Vector3(0.016, 0.005, -0.052))
	MeshKit.inst(bolt, MeshKit.tube(0.0038, 0.0, 0.019, 10), mat("metal_light"), Vector3(0.0165, 0.007, -0.074), Vector3(-8, 90, 0))
	MeshKit.inst(bolt, MeshKit.ellipsoid(Vector3(0.0062, 0.0056, 0.0078), 12), mat("metal_light"), Vector3(0.0365, 0.0098, -0.074))
	# Zakrzywiony magazynek z przetłoczeniami.
	var mag := Node3D.new()
	mag.name = "Mag"
	mag.position = Vector3(0, -0.031, -0.061)
	root.add_child(mag)
	var front := MeshKit.bezier(Vector2(-0.031, 0.004), Vector2(-0.033, -0.082), Vector2(-0.06, -0.148), Vector2(-0.108, -0.198), 12)
	var back := MeshKit.bezier(Vector2(0.03, 0.004), Vector2(0.024, -0.09), Vector2(-0.007, -0.166), Vector2(-0.058, -0.226), 12)
	var mpoly := PackedVector2Array()
	mpoly.append_array(front)
	back.reverse()
	mpoly.append_array(back)
	prof(mag, "ak_mag", mpoly, 0.0145, 0.0035, "metal", 0.0, 50.0)
	var mrib := MeshKit.bezier(Vector2(0.0, -0.022), Vector2(-0.004, -0.096), Vector2(-0.031, -0.153), Vector2(-0.075, -0.197), 10)
	for side in [-1.0, 1.0]:
		prof(mag, "ak_magrib", MeshKit.stroke(mrib, 0.017), 0.0014, 0.0007, "metal", 0.0146 * side)
	prof(mag, "ak_magfoot", _pts([Vector2(-0.112, -0.196), Vector2(-0.106, -0.19), Vector2(-0.054, -0.222), Vector2(-0.059, -0.232)]),
		0.0163, 0.0022, "metal_dark")
	# Kolba (drewno) ze stopką i bączkiem na pas.
	prof(root, "ak_stock", _pts([Vector2(0.186, 0.0145), Vector2(0.25, 0.0105), Vector2(0.368, -0.002), Vector2(0.374, -0.008),
		Vector2(0.379, -0.121), Vector2(0.372, -0.131), Vector2(0.33, -0.119), Vector2(0.26, -0.076), Vector2(0.215, -0.049),
		Vector2(0.19, -0.037)]), 0.019, 0.0085, "wood", 0.0, 50.0)
	prof(root, "ak_butt", _pts([Vector2(0.372, -0.0015), Vector2(0.382, -0.004), Vector2(0.386, -0.125), Vector2(0.378, -0.135),
		Vector2(0.37, -0.131)]), 0.0195, 0.0035, "metal")
	MeshKit.inst(root, MeshKit.torus_x(0.0065, 0.0017, 18, 8), mat("metal"), Vector3(-0.02, -0.06, 0.29))
	_marker(root, "Muzzle", Vector3(0, 0.0, -0.59))
	_marker(root, "Eject", Vector3(0.018, 0.005, -0.045))
	root.set_meta("rh", hand_at(Vector3(0.031, -0.091, 0.11), Vector3(-1, 0, 0), Vector3(0.35, -0.2, 1.0)))
	root.set_meta("lh", hand_at(Vector3(-0.004, -0.063, -0.25), Vector3(0.1, 1, 0), Vector3(-0.75, -0.1, 0.65)))
	root.set_meta("lh_mag", hand_at(Vector3(-0.036, -0.13, -0.09), Vector3(1, 0, 0), Vector3(-0.3, -1.0, 0.4)))
	# Zamek: dłoń nad komorą, wnętrzem w dół i w prawo, palce owijają rączkę zamka po prawej stronie.
	root.set_meta("lh_bolt", hand_at(Vector3(0.008, 0.058, -0.066), Vector3(0.3, -1.0, 0), Vector3(-0.9, -0.1, 0.45)))
	root.set_meta("pose_bolt", "bolt_ak")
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
	_marker(slide, "Eject", Vector3(0.008, 0.037, -0.006))
	_pistol_metas(root)


## Chwyty pistoletu: prawa dłoń na rękojeści, lewa podtrzymuje od spodu, przy przeładowaniu
## chwyta magazynek, a potem zamek od góry (palce po prawej stronie, kciuk po lewej).
## grip_c – środek rękojeści na wysokości dłoni, dist – odległość dłoni od środka rękojeści.
static func _pistol_metas(root: Node3D, grip_c := Vector3(0, -0.062, 0.05), dist := 0.028, slide_top := 0.036, slide_rear := 0.05) -> void:
	root.set_meta("rh", grip(grip_c, Vector3(0, -0.97, 0.24), Vector3(-1, 0, 0), dist, 0.012))
	root.set_meta("lh", grip(grip_c + Vector3(-0.01, -0.008, -0.012), Vector3(0, 0.97, -0.24), Vector3(0.94, 0.34, 0), dist + 0.022, -0.006))
	root.set_meta("lh_mag", grip(grip_c + Vector3(0, -0.013, 0), Vector3(0, 0.97, -0.24), Vector3(1, 0, 0), dist, 0.012))
	root.set_meta("lh_bolt", hand_at(Vector3(0.002, slide_top + 0.019, slide_rear - 0.006), Vector3(0.05, -1.0, 0.0), Vector3(-0.85, 0.1, 0.5)))
	root.set_meta("pose_bolt", "slide")
	root.set_meta("pose_r", "pistol_grip")
	root.set_meta("pose_l", "support")
	root.set_meta("mag_axis", Vector3(0, -0.97, 0.24))


## Glock-18: kanciasty zamek z płaską górą i szkielet z wyżłobieniami na palce.
## Układ jak w P2000 (oś lufy y = 0,019), więc dłonie trzymają go tak samo.
static func _build_glock(root: Node3D) -> void:
	var slide := Node3D.new()
	slide.name = "Bolt"
	root.add_child(slide)
	prof(slide, "g_slide", _pts([Vector2(-0.122, 0.0055), Vector2(-0.122, 0.029), Vector2(-0.116, 0.0345),
		Vector2(0.058, 0.0345), Vector2(0.064, 0.03), Vector2(0.064, 0.0055)]), 0.0128, 0.0026, "metal_dark")
	for i in 9:
		for side in [-1.0, 1.0]:
			box(slide, Vector3(0.001, 0.02, 0.0015), Vector3(0.0128 * side, 0.02, 0.022 + i * 0.0043), "bore", Vector3.ZERO, 0.0003)
	box(slide, Vector3(0.016, 0.003, 0.032), Vector3(0.003, 0.0347, -0.006), "bore", Vector3.ZERO, 0.0005)
	box(slide, Vector3(0.0125, 0.004, 0.026), Vector3(0.003, 0.0338, -0.006), "metal_light", Vector3.ZERO, 0.001)
	box(slide, Vector3(0.0034, 0.0055, 0.0045), Vector3(0, 0.0372, -0.113), "metal_dark")
	box(slide, Vector3(0.0018, 0.0018, 0.001), Vector3(0, 0.0378, -0.1155), "sight_dot")
	prof(slide, "g_rsight", _pts([Vector2(0.046, 0.034), Vector2(0.047, 0.0405), Vector2(0.058, 0.0405), Vector2(0.06, 0.034)]), 0.0095, 0.0012, "metal_dark")
	for side in [-1.0, 1.0]:
		box(slide, Vector3(0.0016, 0.0016, 0.001), Vector3(0.0038 * side, 0.039, 0.0465), "sight_dot")
	MeshKit.inst(slide, MeshKit.tube(0.0052, -0.1225, -0.12, 12), mat("bore"), Vector3(0, 0.019, 0))
	MeshKit.inst(slide, MeshKit.tube(0.007, -0.1222, -0.119, 12), mat("metal"), Vector3(0, 0.019, 0))
	prof(root, "g_frame", _pts([Vector2(-0.113, 0.0065), Vector2(-0.113, -0.006), Vector2(-0.106, -0.0145), Vector2(-0.03, -0.0145),
		Vector2(0.05, -0.0125), Vector2(0.064, 0.0065)]), 0.0132, 0.003, "polymer")
	for i in 2:
		box(root, Vector3(0.024, 0.0025, 0.004), Vector3(0, -0.0152, -0.098 + i * 0.012), "polymer", Vector3.ZERO, 0.001)
	var guard := MeshKit.stroke(_pts([Vector2(-0.058, -0.013), Vector2(-0.061, -0.046), Vector2(-0.052, -0.055), Vector2(-0.012, -0.054),
		Vector2(0.004, -0.04), Vector2(0.007, -0.024)]), 0.0072)
	prof(root, "g_guard", guard, 0.0082, 0.0018, "polymer", 0.0, 50.0)
	var trig := MeshKit.stroke(MeshKit.bezier(Vector2(-0.016, -0.013), Vector2(-0.024, -0.025), Vector2(-0.024, -0.035), Vector2(-0.017, -0.043), 6), 0.0048)
	prof(root, "g_trig", trig, 0.0028, 0.0009, "polymer")
	prof(root, "g_grip", _pts([Vector2(0.004, -0.013), Vector2(0.058, -0.013), Vector2(0.071, -0.024), Vector2(0.075, -0.034),
		Vector2(0.097, -0.12), Vector2(0.093, -0.128), Vector2(0.04, -0.128), Vector2(0.033, -0.118), Vector2(0.03, -0.104),
		Vector2(0.026, -0.096), Vector2(0.027, -0.086), Vector2(0.023, -0.077), Vector2(0.019, -0.069), Vector2(0.02, -0.06),
		Vector2(0.015, -0.05), Vector2(0.009, -0.04)]), 0.0154, 0.0058, "polymer", 0.0, 50.0)
	for side in [-1.0, 1.0]:
		prof(root, "g_gript", _pts([Vector2(0.034, -0.038), Vector2(0.064, -0.038), Vector2(0.085, -0.116), Vector2(0.046, -0.116), Vector2(0.036, -0.08)]),
			0.001, 0.0005, "grip", 0.0154 * side)
	prof(root, "g_stop", _pts([Vector2(-0.028, -0.001), Vector2(0.014, 0.0), Vector2(0.017, 0.006), Vector2(-0.024, 0.006)]), 0.0013, 0.0005, "metal_dark", -0.0136)
	var mag := Node3D.new()
	mag.name = "Mag"
	mag.position = Vector3(0, -0.128, 0.064)
	root.add_child(mag)
	prof(mag, "g_mag", _pts([Vector2(-0.044, 0.113), Vector2(-0.01, 0.113), Vector2(0.022, 0.0), Vector2(-0.016, 0.0)]), 0.0115, 0.002, "polymer")
	prof(mag, "g_magbase", _pts([Vector2(-0.024, 0.003), Vector2(0.028, 0.003), Vector2(0.03, -0.005), Vector2(-0.027, -0.006)]), 0.0158, 0.0025, "polymer")
	_marker(slide, "Muzzle", Vector3(0, 0.019, -0.125))
	_marker(slide, "Eject", Vector3(0.008, 0.036, -0.006))
	_pistol_metas(root, Vector3(0, -0.062, 0.05), 0.028, 0.0345, 0.05)


## Desert Eagle: masywny jasny zamek, nieruchoma lufa o trapezowym przekroju, duży chwyt z gumowymi okładzinami.
static func _build_deagle(root: Node3D) -> void:
	var bsec := _pts([Vector2(-0.0098, 0.0045), Vector2(0.0098, 0.0045), Vector2(0.0128, 0.03), Vector2(0.0108, 0.0395),
		Vector2(-0.0108, 0.0395), Vector2(-0.0128, 0.03)])
	xsec(root, "d_barrel", bsec, -0.205, -0.03, 0.0018, "metal_light")
	for side in [-1.0, 1.0]:
		box(root, Vector3(0.001, 0.0035, 0.15), Vector3(0.0124 * side, 0.026, -0.118), "metal_dark", Vector3.ZERO, 0.0004)
	MeshKit.inst(root, MeshKit.tube(0.0068, -0.2058, -0.2, 14), mat("bore"), Vector3(0, 0.024, 0))
	box(root, Vector3(0.0042, 0.0062, 0.008), Vector3(0, 0.0425, -0.196), "metal_dark")
	box(root, Vector3(0.0018, 0.0018, 0.001), Vector3(0, 0.0438, -0.2005), "sight_dot")
	var slide := Node3D.new()
	slide.name = "Bolt"
	root.add_child(slide)
	prof(slide, "d_slide", _pts([Vector2(-0.034, 0.0045), Vector2(-0.034, 0.0405), Vector2(0.066, 0.0405), Vector2(0.078, 0.032),
		Vector2(0.078, 0.0045)]), 0.0148, 0.0028, "metal_light")
	for i in 7:
		for side in [-1.0, 1.0]:
			box(slide, Vector3(0.001, 0.024, 0.002), Vector3(0.0148 * side, 0.022, 0.036 + i * 0.0055), "metal_dark", Vector3.ZERO, 0.0004)
	box(slide, Vector3(0.002, 0.012, 0.034), Vector3(0.0148, 0.029, -0.008), "bore", Vector3.ZERO, 0.0005)
	prof(slide, "d_rsight", _pts([Vector2(0.056, 0.04), Vector2(0.057, 0.047), Vector2(0.07, 0.047), Vector2(0.072, 0.04)]), 0.011, 0.0014, "metal_dark")
	for side in [-1.0, 1.0]:
		box(slide, Vector3(0.0016, 0.0016, 0.001), Vector3(0.004 * side, 0.0455, 0.0565), "sight_dot")
		MeshKit.inst(slide, MeshKit.tube(0.0042, -0.0012, 0.0012, 12), mat("metal_dark"), Vector3(0.0152 * side, 0.024, 0.07), Vector3(0, 90, 0))
	prof(root, "d_frame", _pts([Vector2(-0.12, 0.0048), Vector2(-0.12, -0.006), Vector2(-0.112, -0.016), Vector2(-0.03, -0.016),
		Vector2(0.06, -0.014), Vector2(0.078, 0.0048)]), 0.0145, 0.003, "metal_light")
	var guard := MeshKit.stroke(_pts([Vector2(-0.066, -0.015), Vector2(-0.069, -0.05), Vector2(-0.075, -0.057), Vector2(-0.06, -0.062),
		Vector2(-0.012, -0.058), Vector2(0.005, -0.042), Vector2(0.009, -0.026)]), 0.0075)
	prof(root, "d_guard", guard, 0.0085, 0.002, "metal_light", 0.0, 50.0)
	var trig := MeshKit.stroke(MeshKit.bezier(Vector2(-0.018, -0.015), Vector2(-0.026, -0.027), Vector2(-0.026, -0.037), Vector2(-0.018, -0.045), 6), 0.005)
	prof(root, "d_trig", trig, 0.003, 0.001, "metal_dark")
	prof(root, "d_grip", _pts([Vector2(0.005, -0.015), Vector2(0.064, -0.015), Vector2(0.079, -0.033), Vector2(0.1, -0.124),
		Vector2(0.095, -0.134), Vector2(0.04, -0.134), Vector2(0.031, -0.118), Vector2(0.023, -0.062), Vector2(0.01, -0.043)]),
		0.0158, 0.006, "metal_light", 0.0, 50.0)
	for side in [-1.0, 1.0]:
		prof(root, "d_gript", _pts([Vector2(0.03, -0.036), Vector2(0.066, -0.036), Vector2(0.09, -0.126), Vector2(0.043, -0.126), Vector2(0.033, -0.09)]),
			0.0014, 0.0007, "rubber", 0.0158 * side, 50.0)
	prof(root, "d_hammer", _pts([Vector2(0.076, 0.004), Vector2(0.088, 0.008), Vector2(0.091, 0.026), Vector2(0.082, 0.03), Vector2(0.076, 0.016)]),
		0.005, 0.0012, "metal_dark")
	var mag := Node3D.new()
	mag.name = "Mag"
	mag.position = Vector3(0, -0.134, 0.066)
	root.add_child(mag)
	prof(mag, "d_mag", _pts([Vector2(-0.046, 0.118), Vector2(-0.008, 0.118), Vector2(0.024, 0.0), Vector2(-0.017, 0.0)]), 0.0122, 0.002, "metal_light")
	prof(mag, "d_magbase", _pts([Vector2(-0.026, 0.003), Vector2(0.03, 0.003), Vector2(0.032, -0.007), Vector2(-0.029, -0.008)]), 0.0162, 0.003, "metal_dark")
	_marker(root, "Muzzle", Vector3(0, 0.024, -0.207))
	_marker(slide, "Eject", Vector3(0.016, 0.03, -0.008))
	_pistol_metas(root, Vector3(0, -0.065, 0.055), 0.0286, 0.0405, 0.062)


## Szyna Picatinny: listwa z poprzecznymi nacięciami (jeden obrys, więc jedna siatka).
## dir = 1 – nacięcia u góry, dir = -1 – u dołu.
static func _rail(parent: Node3D, key: String, z0: float, z1: float, y0: float, hw: float, height := 0.0095, dir := 1.0) -> MeshInstance3D:
	var pts := PackedVector2Array()
	var top := y0 + height * dir
	var cut := y0 + height * 0.5 * dir
	pts.append(Vector2(z0, y0))
	pts.append(Vector2(z1, y0))
	pts.append(Vector2(z1, top))
	var z := z1 - 0.004
	while z - 0.0052 > z0 + 0.003:
		pts.append(Vector2(z, top))
		pts.append(Vector2(z, cut))
		pts.append(Vector2(z - 0.0052, cut))
		pts.append(Vector2(z - 0.0052, top))
		z -= 0.01
	pts.append(Vector2(z0, top))
	return prof(parent, key, pts, hw, 0.0, "anodized", 0.0, 10.0)


## Zaokrąglony kwadrat (superelipsa) w płaszczyźnie (x, y).
static func _squircle(hw: float, hh: float, cy: float, n := 4.0, count := 28) -> PackedVector2Array:
	var out := PackedVector2Array()
	var e := 2.0 / n
	for i in count:
		var t := TAU * float(i) / float(count)
		var c := cos(t)
		var s := sin(t)
		out.append(Vector2(hw * signf(c) * pow(absf(c), e), cy + hh * signf(s) * pow(absf(s), e)))
	return out


## M4A4: komora z szyną, łoże z czterema szynami, muszka w trójkątnej podstawie, prosty magazynek
## STANAG, rura kolby i kolba składana. Spust w z = 0, oś lufy w y = 0 (jak AK, więc te same chwyty).
static func _build_m4(root: Node3D) -> void:
	prof(root, "m4_upper", _pts([Vector2(-0.137, -0.012), Vector2(-0.137, 0.024), Vector2(0.14, 0.024), Vector2(0.14, -0.004),
		Vector2(0.125, -0.012)]), 0.0122, 0.0022, "anodized")
	_rail(root, "m4_toprail", -0.137, 0.138, 0.024, 0.0105)
	box(root, Vector3(0.002, 0.014, 0.05), Vector3(0.0122, 0.006, -0.032), "bore", Vector3.ZERO, 0.0005)
	box(root, Vector3(0.006, 0.014, 0.012), Vector3(0.0142, 0.009, 0.006), "anodized", Vector3.ZERO, 0.002)
	MeshKit.inst(root, MeshKit.tube(0.0048, 0.0, 0.032, 12), mat("anodized"), Vector3(0.0152, 0.012, 0.082), Vector3(0, 8, 0))
	MeshKit.inst(root, MeshKit.tube(0.0056, 0.03, 0.036, 12), mat("metal_dark"), Vector3(0.0152, 0.012, 0.082), Vector3(0, 8, 0))
	prof(root, "m4_lower", _pts([Vector2(-0.133, -0.011), Vector2(-0.133, -0.03), Vector2(-0.125, -0.074), Vector2(-0.043, -0.074),
		Vector2(-0.036, -0.036), Vector2(0.05, -0.036), Vector2(0.062, -0.03), Vector2(0.125, -0.03), Vector2(0.138, -0.011)]), 0.0132, 0.0022, "anodized")
	prof(root, "m4_bcatch", _pts([Vector2(-0.028, -0.012), Vector2(-0.01, -0.012), Vector2(-0.012, -0.028), Vector2(-0.026, -0.024)]), 0.0015, 0.0005, "metal_dark", -0.0142)
	MeshKit.inst(root, MeshKit.tube(0.0045, -0.0012, 0.0012, 12), mat("metal_dark"), Vector3(0.0142, -0.042, -0.03), Vector3(0, 90, 0))
	prof(root, "m4_sel", _pts([Vector2(0.06, -0.016), Vector2(0.078, -0.012), Vector2(0.08, -0.018), Vector2(0.062, -0.022)]), 0.0012, 0.0004, "metal_dark", -0.0143)
	MeshKit.inst(root, MeshKit.tube(0.005, -0.0012, 0.0012, 12), mat("metal_dark"), Vector3(-0.0142, -0.019, 0.062), Vector3(0, 90, 0))
	prof(root, "m4_tguard", MeshKit.stroke(_pts([Vector2(-0.034, -0.036), Vector2(-0.032, -0.064), Vector2(0.044, -0.064), Vector2(0.05, -0.036)]), 0.005),
		0.007, 0.0015, "anodized")
	prof(root, "m4_trig", MeshKit.stroke(MeshKit.bezier(Vector2(0.004, -0.036), Vector2(-0.001, -0.047), Vector2(0.001, -0.056),
		Vector2(0.009, -0.061), 6), 0.005), 0.0032, 0.001, "metal_dark")
	prof(root, "m4_grip", _pts([Vector2(0.04, -0.033), Vector2(0.1, -0.033), Vector2(0.105, -0.045), Vector2(0.131, -0.132),
		Vector2(0.129, -0.143), Vector2(0.118, -0.149), Vector2(0.083, -0.149), Vector2(0.074, -0.141), Vector2(0.063, -0.105),
		Vector2(0.058, -0.097), Vector2(0.06, -0.09), Vector2(0.052, -0.06)]), 0.0155, 0.0065, "polymer", 0.0, 50.0)
	# Rura kolby, nakrętka i kolba składana.
	MeshKit.inst(root, MeshKit.tube(0.0155, 0.13, 0.36, 20), mat("anodized"), Vector3(0, -0.003, 0))
	MeshKit.inst(root, MeshKit.tube(0.0185, 0.138, 0.15, 16), mat("metal_dark"), Vector3(0, -0.003, 0))
	prof(root, "m4_stock", _pts([Vector2(0.235, 0.019), Vector2(0.362, 0.02), Vector2(0.372, 0.012), Vector2(0.376, -0.098),
		Vector2(0.366, -0.108), Vector2(0.346, -0.108), Vector2(0.3, -0.05), Vector2(0.255, -0.031), Vector2(0.235, -0.024)]), 0.0205, 0.006, "polymer", 0.0, 50.0)
	prof(root, "m4_butt", _pts([Vector2(0.37, 0.019), Vector2(0.383, 0.017), Vector2(0.386, -0.104), Vector2(0.374, -0.11)]), 0.021, 0.003, "rubber")
	# Łoże z czterema szynami i nakrętka lufy.
	xsec(root, "m4_hguard", _squircle(0.0215, 0.0235, -0.002, 4.0), -0.41, -0.137, 0.002, "anodized")
	_rail(root, "m4_hrail_top", -0.405, -0.14, 0.0215, 0.0105)
	_rail(root, "m4_hrail_bot", -0.405, -0.16, -0.0255, 0.0105, 0.0095, -1.0)
	for side in [-1.0, 1.0]:
		var r := _rail(root, "m4_hrail_side", -0.4, -0.31, 0.0, 0.0105, 0.0085)
		r.position = Vector3(0.0215 * side, -0.002, 0.0)
		r.rotation_degrees = Vector3(0, 0, -90.0 * side)
	MeshKit.inst(root, MeshKit.tube(0.026, -0.145, -0.134, 20), mat("metal_dark"), Vector3(0, -0.002, 0))
	# Lufa, podstawa muszki, tłumik płomienia.
	MeshKit.inst(root, MeshKit.tube(0.0085, -0.528, -0.13, 16), mat("metal"))
	prof(root, "m4_fsb", _pts([Vector2(-0.44, -0.016), Vector2(-0.44, 0.012), Vector2(-0.43, 0.052), Vector2(-0.42, 0.052),
		Vector2(-0.41, 0.012), Vector2(-0.41, -0.016)]), 0.008, 0.0022, "anodized")
	for side in [-1.0, 1.0]:
		prof(root, "m4_fsear", _pts([Vector2(-0.432, 0.048), Vector2(-0.43, 0.066), Vector2(-0.42, 0.066), Vector2(-0.418, 0.048)]),
			0.0016, 0.0006, "anodized", 0.0072 * side)
	MeshKit.inst(root, MeshKit.tube(0.0017, -0.065, -0.046, 10), mat("metal_dark"), Vector3(0, 0, -0.425), Vector3(90, 0, 0))
	MeshKit.inst(root, MeshKit.lathe(_pts([Vector2(-0.568, 0.0), Vector2(-0.568, 0.0098), Vector2(-0.562, 0.0106), Vector2(-0.53, 0.0106),
		Vector2(-0.526, 0.0092), Vector2(-0.526, 0.0)]), 16), mat("metal_dark"))
	for k in 4:
		var a := deg_to_rad(45.0 + 90.0 * k)
		if k == 3:
			continue
		box(root, Vector3(0.0035, 0.0035, 0.026), Vector3(cos(a) * 0.0098, sin(a) * 0.0098, -0.55), "bore", Vector3(0, 0, rad_to_deg(a)), 0.0006)
	MeshKit.inst(root, MeshKit.tube(0.0052, -0.5695, -0.56, 12), mat("bore"))
	# Celownik przerzutowy.
	prof(root, "m4_rsight", _pts([Vector2(0.088, 0.0335), Vector2(0.09, 0.05), Vector2(0.1, 0.056), Vector2(0.114, 0.052), Vector2(0.118, 0.0335)]),
		0.0095, 0.0016, "metal_dark")
	box(root, Vector3(0.0035, 0.0035, 0.006), Vector3(0, 0.048, 0.1), "bore", Vector3.ZERO, 0.0008)
	# Rączka przeładowania (cofa się przy przeładowaniu zamka).
	var bolt := Node3D.new()
	bolt.name = "Bolt"
	root.add_child(bolt)
	box(bolt, Vector3(0.008, 0.006, 0.032), Vector3(0, 0.02, 0.126), "anodized", Vector3.ZERO, 0.0015)
	box(bolt, Vector3(0.036, 0.0065, 0.011), Vector3(0, 0.02, 0.143), "anodized", Vector3.ZERO, 0.002)
	box(bolt, Vector3(0.009, 0.004, 0.009), Vector3(-0.0135, 0.0245, 0.141), "metal_dark", Vector3.ZERO, 0.001)
	# Magazynek STANAG (prawie prosty).
	var mag := Node3D.new()
	mag.name = "Mag"
	mag.position = Vector3(0, -0.035, -0.078)
	root.add_child(mag)
	var front := MeshKit.bezier(Vector2(-0.034, 0.004), Vector2(-0.034, -0.09), Vector2(-0.039, -0.15), Vector2(-0.05, -0.19), 10)
	var back := MeshKit.bezier(Vector2(0.034, 0.004), Vector2(0.034, -0.1), Vector2(0.028, -0.16), Vector2(0.018, -0.2), 10)
	var mpoly := PackedVector2Array()
	mpoly.append_array(front)
	back.reverse()
	mpoly.append_array(back)
	prof(mag, "m4_mag", mpoly, 0.0122, 0.0025, "anodized", 0.0, 50.0)
	var mrib := MeshKit.bezier(Vector2(-0.006, -0.04), Vector2(-0.006, -0.1), Vector2(-0.011, -0.15), Vector2(-0.02, -0.18), 8)
	for side in [-1.0, 1.0]:
		prof(mag, "m4_magrib", MeshKit.stroke(mrib, 0.012), 0.0012, 0.0006, "anodized", 0.0123 * side)
	prof(mag, "m4_magbase", _pts([Vector2(-0.055, -0.185), Vector2(-0.047, -0.188), Vector2(0.022, -0.198), Vector2(0.025, -0.206),
		Vector2(-0.053, -0.195)]), 0.0138, 0.002, "polymer")
	_marker(root, "Muzzle", Vector3(0, 0.0, -0.57))
	_marker(root, "Eject", Vector3(0.0135, 0.006, -0.03))
	root.set_meta("rh", hand_at(Vector3(0.031, -0.091, 0.11), Vector3(-1, 0, 0), Vector3(0.35, -0.2, 1.0)))
	root.set_meta("lh", hand_at(Vector3(-0.004, -0.057, -0.255), Vector3(0.1, 1, 0), Vector3(-0.75, -0.1, 0.65)))
	root.set_meta("lh_mag", hand_at(Vector3(-0.036, -0.13, -0.1), Vector3(1, 0, 0), Vector3(-0.3, -1.0, 0.4)))
	# Rączka przeładowania: dłoń nad tyłem komory, palce zaczepiają rączkę z prawej strony.
	root.set_meta("lh_bolt", hand_at(Vector3(0.004, 0.06, 0.128), Vector3(0.3, -1.0, 0), Vector3(-0.9, -0.1, 0.45)))
	root.set_meta("pose_bolt", "bolt_ak")
	root.set_meta("pose_r", "rifle_grip")
	root.set_meta("pose_l", "handguard")
	root.set_meta("mag_axis", Vector3(0, -0.97, -0.2))


## AWP: zielona kolba z otworem na kciuk, długa lufa z hamulcem wylotowym, luneta i zamek
## obrotowo-ślizgowy z dużą czarną gałką (prawa dłoń przeładowuje go po każdym strzale).
static func _build_awp(root: Node3D) -> void:
	var green := "polymer_green"
	prof(root, "awp_bed", _pts([Vector2(-0.37, 0.006), Vector2(-0.37, -0.04), Vector2(-0.356, -0.056), Vector2(-0.118, -0.056),
		Vector2(-0.108, -0.04), Vector2(0.045, -0.04), Vector2(0.06, 0.006)]), 0.0235, 0.008, green, 0.0, 50.0)
	prof(root, "awp_grip", _pts([Vector2(0.04, -0.036), Vector2(0.105, -0.036), Vector2(0.131, -0.132), Vector2(0.129, -0.143),
		Vector2(0.117, -0.15), Vector2(0.083, -0.15), Vector2(0.073, -0.142), Vector2(0.052, -0.06)]), 0.0158, 0.0065, green, 0.0, 50.0)
	prof(root, "awp_comb", _pts([Vector2(0.03, 0.006), Vector2(0.07, 0.024), Vector2(0.235, 0.03), Vector2(0.235, -0.028),
		Vector2(0.135, -0.03), Vector2(0.105, -0.038), Vector2(0.03, -0.038)]), 0.02, 0.007, green, 0.0, 50.0)
	prof(root, "awp_stock", _pts([Vector2(0.225, 0.03), Vector2(0.455, 0.036), Vector2(0.472, 0.027), Vector2(0.477, -0.116),
		Vector2(0.466, -0.136), Vector2(0.444, -0.142), Vector2(0.3, -0.127), Vector2(0.225, -0.118)]), 0.021, 0.008, green, 0.0, 50.0)
	prof(root, "awp_lower", _pts([Vector2(0.112, -0.104), Vector2(0.235, -0.104), Vector2(0.235, -0.124), Vector2(0.13, -0.142),
		Vector2(0.116, -0.14)]), 0.0175, 0.006, green, 0.0, 50.0)
	prof(root, "awp_butt", _pts([Vector2(0.47, 0.033), Vector2(0.486, 0.031), Vector2(0.49, -0.136), Vector2(0.475, -0.142)]), 0.0215, 0.004, "rubber")
	for side in [-1.0, 1.0]:
		MeshKit.inst(root, MeshKit.tube(0.0034, -0.0012, 0.0012, 10), mat("metal_dark"), Vector3(0.0238 * side, -0.02, -0.25), Vector3(0, 90, 0))
	# Komora zamka, szyna pod lunetę, okno wyrzutowe.
	MeshKit.inst(root, MeshKit.tube(0.0165, -0.1, 0.075, 20), mat("metal_dark"))
	box(root, Vector3(0.018, 0.007, 0.19), Vector3(0, 0.0185, -0.012), "metal_dark", Vector3.ZERO, 0.0015)
	box(root, Vector3(0.0015, 0.012, 0.045), Vector3(0.0162, 0.003, -0.025), "bore", Vector3.ZERO, 0.0004)
	# Lufa z hamulcem wylotowym.
	MeshKit.inst(root, MeshKit.lathe(_pts([Vector2(-0.715, 0.0), Vector2(-0.715, 0.0095), Vector2(-0.36, 0.0118), Vector2(-0.1, 0.0125),
		Vector2(-0.1, 0.0)]), 18), mat("metal_dark"))
	MeshKit.inst(root, MeshKit.lathe(_pts([Vector2(-0.775, 0.0), Vector2(-0.775, 0.0135), Vector2(-0.77, 0.0145), Vector2(-0.72, 0.0145),
		Vector2(-0.712, 0.011), Vector2(-0.712, 0.0)]), 18), mat("metal_dark"))
	for zz in [-0.762, -0.75, -0.738]:
		for side in [-1.0, 1.0]:
			box(root, Vector3(0.004, 0.012, 0.006), Vector3(0.0128 * side, 0, zz), "bore", Vector3.ZERO, 0.0008)
	MeshKit.inst(root, MeshKit.tube(0.0055, -0.7765, -0.765, 12), mat("bore"))
	# Luneta: tubus z obiektywem i okularem, bębny regulacji, obejmy.
	var sy := 0.06
	MeshKit.inst(root, MeshKit.lathe(_pts([Vector2(-0.215, 0.0), Vector2(-0.215, 0.0245), Vector2(-0.2, 0.026), Vector2(-0.165, 0.026),
		Vector2(-0.125, 0.0128), Vector2(0.1, 0.0128), Vector2(0.125, 0.019), Vector2(0.172, 0.0195), Vector2(0.176, 0.021),
		Vector2(0.192, 0.021), Vector2(0.192, 0.0)]), 26), mat("metal_dark"), Vector3(0, sy, 0))
	MeshKit.inst(root, MeshKit.tube(0.0218, -0.2162, -0.214, 22), mat("lens"), Vector3(0, sy, 0))
	MeshKit.inst(root, MeshKit.tube(0.016, 0.192, 0.1935, 18), mat("lens"), Vector3(0, sy, 0))
	MeshKit.inst(root, MeshKit.tube(0.0214, 0.176, 0.192, 22), mat("rubber"), Vector3(0, sy, 0))
	MeshKit.inst(root, MeshKit.tube(0.0105, 0.0, 0.024, 16), mat("metal_dark"), Vector3(0, sy + 0.011, -0.005), Vector3(-90, 0, 0))
	MeshKit.inst(root, MeshKit.tube(0.0112, 0.019, 0.026, 16), mat("metal_light"), Vector3(0, sy + 0.011, -0.005), Vector3(-90, 0, 0))
	MeshKit.inst(root, MeshKit.tube(0.0095, 0.0, 0.02, 16), mat("metal_dark"), Vector3(0.011, sy, -0.005), Vector3(0, 90, 0))
	MeshKit.inst(root, MeshKit.tube(0.0085, 0.0, 0.016, 16), mat("metal_dark"), Vector3(-0.011, sy, -0.005), Vector3(0, -90, 0))
	for zz in [-0.062, 0.052]:
		MeshKit.inst(root, MeshKit.tube(0.0158, zz - 0.007, zz + 0.007, 18), mat("metal_dark"), Vector3(0, sy, 0))
		box(root, Vector3(0.014, 0.024, 0.012), Vector3(0, 0.034, zz), "metal_dark", Vector3.ZERO, 0.002)
	# Zamek z rączką i gałką (obraca się w górę i cofa przy przeładowaniu).
	var bolt := Node3D.new()
	bolt.name = "Bolt"
	root.add_child(bolt)
	MeshKit.inst(bolt, MeshKit.tube(0.0098, 0.04, 0.112, 16), mat("metal_light"))
	MeshKit.inst(bolt, MeshKit.lathe(_pts([Vector2(0.105, 0.0), Vector2(0.105, 0.0125), Vector2(0.125, 0.0115), Vector2(0.128, 0.0)]), 16), mat("metal_dark"))
	MeshKit.inst(bolt, MeshKit.rbox(Vector3(0.036, 0.0065, 0.0075), 0.002), mat("metal_light"), Vector3(0.03, -0.01, 0.07), Vector3(0, 0, -28))
	MeshKit.inst(bolt, MeshKit.ellipsoid(Vector3(0.0098, 0.0098, 0.0108), 14), mat("polymer"), Vector3(0.049, -0.02, 0.07))
	# Magazynek na 5 nabojów.
	var mag := Node3D.new()
	mag.name = "Mag"
	mag.position = Vector3(0, -0.04, -0.073)
	root.add_child(mag)
	prof(mag, "awp_mag", _pts([Vector2(-0.032, 0.012), Vector2(0.03, 0.012), Vector2(0.028, -0.058), Vector2(-0.03, -0.058)]), 0.0165, 0.002, "metal_dark")
	prof(mag, "awp_magbase", _pts([Vector2(-0.034, -0.056), Vector2(0.032, -0.056), Vector2(0.031, -0.064), Vector2(-0.033, -0.064)]), 0.0175, 0.002, "polymer")
	prof(root, "awp_tguard", MeshKit.stroke(_pts([Vector2(-0.012, -0.04), Vector2(-0.009, -0.068), Vector2(0.03, -0.072), Vector2(0.046, -0.04)]), 0.0055),
		0.0075, 0.0015, "metal_dark")
	prof(root, "awp_trig", MeshKit.stroke(MeshKit.bezier(Vector2(0.01, -0.04), Vector2(0.005, -0.05), Vector2(0.007, -0.058),
		Vector2(0.015, -0.063), 6), 0.005), 0.0032, 0.001, "metal_light")
	_marker(root, "Muzzle", Vector3(0, 0.0, -0.778))
	_marker(root, "Eject", Vector3(0.018, 0.004, -0.025))
	root.set_meta("rh", hand_at(Vector3(0.031, -0.091, 0.11), Vector3(-1, 0, 0), Vector3(0.35, -0.2, 1.0)))
	root.set_meta("lh", hand_at(Vector3(-0.004, -0.078, -0.24), Vector3(0.1, 1, 0), Vector3(-0.75, -0.1, 0.65)))
	root.set_meta("lh_mag", hand_at(Vector3(-0.04, -0.1, -0.095), Vector3(1, 0, 0), Vector3(-0.3, -1.0, 0.4)))
	# Prawa dłoń na gałce zamka (w układzie zamka, więc dłoń podąża za jego obrotem i cofnięciem).
	root.set_meta("rh_bolt", hand_at(Vector3(0.062, -0.042, 0.088), Vector3(-0.45, 0.75, -0.45), Vector3(0.35, -0.55, 0.75)))
	root.set_meta("pose_rbolt", "bolt_r")
	root.set_meta("pose_r", "rifle_grip")
	root.set_meta("pose_l", "handguard")
	root.set_meta("mag_axis", Vector3(0, -1, 0))


## Granaty: HE (kulisty, oliwkowy), błyskowy (walec z otworami) i dymny (większy walec z opaską).
## Środek granatu w (0, 0, 0), zapalnik u góry (+Y), łyżka po prawej (+X), zawleczka po lewej (-X).
static func _build_nade(root: Node3D, kind: String) -> void:
	var top := 0.034
	var r := 0.033
	match kind:
		"he":
			MeshKit.inst(root, MeshKit.ellipsoid(Vector3(0.032, 0.034, 0.032), 22), mat("olive"))
			MeshKit.inst(root, MeshKit.torus_x(0.0318, 0.0012, 32, 6), mat("olive"), Vector3.ZERO, Vector3(0, 0, 90))
			MeshKit.inst(root, MeshKit.tube(0.0115, 0.0, 0.006, 16), mat("olive"), Vector3(0, 0.03, 0), Vector3(-90, 0, 0))
			top = 0.035
			r = 0.032
		"flash":
			MeshKit.inst(root, MeshKit.tube(0.021, -0.048, 0.04, 22), mat("nade_grey"), Vector3.ZERO, Vector3(-90, 0, 0))
			MeshKit.inst(root, MeshKit.tube(0.0214, -0.006, 0.004, 22), mat("band_white"), Vector3.ZERO, Vector3(-90, 0, 0))
			for row in [-0.026, 0.018]:
				for k in 6:
					var a := TAU * float(k) / 6.0 + (0.52 if row > 0.0 else 0.0)
					MeshKit.inst(root, MeshKit.ellipsoid(Vector3(0.0058, 0.0058, 0.0016), 10), mat("bore"),
						Vector3(cos(a) * 0.0207, row, sin(a) * 0.0207), Vector3(0, 90.0 - rad_to_deg(a), 0))
			top = 0.04
			r = 0.021
		_:
			MeshKit.inst(root, MeshKit.tube(0.029, -0.058, 0.05, 24), mat("smoke_body"), Vector3.ZERO, Vector3(-90, 0, 0))
			MeshKit.inst(root, MeshKit.tube(0.0294, -0.02, -0.002, 24), mat("band_white"), Vector3.ZERO, Vector3(-90, 0, 0))
			MeshKit.inst(root, MeshKit.tube(0.0294, 0.03, 0.036, 24), mat("band_yellow"), Vector3.ZERO, Vector3(-90, 0, 0))
			for k in 4:
				var a := TAU * float(k) / 4.0 + 0.4
				MeshKit.inst(root, MeshKit.tube(0.004, 0.0, 0.0015, 10), mat("bore"), Vector3(cos(a) * 0.018, 0.05, sin(a) * 0.018), Vector3(-90, 0, 0))
			top = 0.05
			r = 0.029
	# Zapalnik, łyżka i zawleczka z pierścieniem.
	MeshKit.inst(root, MeshKit.tube(0.0088, 0.0, 0.017, 14), mat("metal_light"), Vector3(0, top - 0.002, 0), Vector3(-90, 0, 0))
	MeshKit.inst(root, MeshKit.tube(0.0062, 0.0, 0.006, 12), mat("metal_light"), Vector3(0, top + 0.014, 0), Vector3(-90, 0, 0))
	var spoon := MeshKit.stroke(MeshKit.bezier(Vector2(0.0, top + 0.017), Vector2(0.012 + r * 0.6, top + 0.016), Vector2(r + 0.005, top - 0.008),
		Vector2(r + 0.002, top - 0.052), 10), 0.0028)
	xsec(root, "nade_spoon_" + kind, spoon, -0.0065, 0.0065, 0.0008, "metal_light")
	var pin := Node3D.new()
	pin.name = "Pin"
	pin.position = Vector3(0.0, top + 0.009, 0.0)
	root.add_child(pin)
	MeshKit.inst(pin, MeshKit.tube(0.0011, -0.012, 0.012, 6), mat("metal_light"), Vector3.ZERO, Vector3(0, 90, 0))
	MeshKit.inst(pin, MeshKit.torus_x(0.0105, 0.0014, 20, 6), mat("metal_light"), Vector3(-0.022, -0.003, 0.0), Vector3(0, 90, 15))
	_marker(root, "Muzzle", Vector3.ZERO)
	# Prawa dłoń obejmuje granat (łyżka pod palcami), lewa czeka poza ekranem i wyciąga zawleczkę.
	root.set_meta("rh", hand_at(Vector3(r + 0.016, -0.004, 0.004), Vector3(-1, 0, 0), Vector3(0.0, -0.25, 1.0)))
	root.set_meta("lh", hand_at(Vector3(-0.15, -0.3, 0.12), Vector3(1, 0.2, 0), Vector3(-0.2, -0.9, 0.4)))
	root.set_meta("lh_bolt", hand_at(Vector3(-0.05, top + 0.018, 0.012), Vector3(0.85, -0.45, -0.1), Vector3(-0.55, -0.55, 0.6)))
	root.set_meta("pose_r", "grenade")
	root.set_meta("pose_l", "relaxed")
	root.set_meta("pose_bolt", "pin_pull")


## Karambit jak w CS: wąskie ostrze wygięte w pazur o niemal stałej szerokości i ostrym czubku
## skierowanym do góry, pierścień na palec wskazujący, okładziny G10 z wyżłobieniami na palce.
## Środek pierścienia leży w (0, 0, 0), rękojeść idzie w dół (-Y), ostrze wygina się do przodu (-Z) i w górę.
static func _build_karambit(root: Node3D) -> void:
	MeshKit.inst(root, MeshKit.torus_x(0.0162, 0.0044, 30, 10), mat("steel_dark"))
	# Wkładka (stal) i okładziny rękojeści (rękojeść lekko wygięta, węższa przy ostrzu).
	var hf := MeshKit.bezier(Vector2(-0.0112, -0.013), Vector2(-0.0158, -0.045), Vector2(-0.0128, -0.078), Vector2(-0.0078, -0.101), 8)
	var hb := MeshKit.bezier(Vector2(0.0122, -0.013), Vector2(0.0142, -0.04), Vector2(0.0158, -0.072), Vector2(0.0148, -0.101), 8)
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
	for yy in [-0.036, -0.06, -0.084]:
		MeshKit.inst(root, MeshKit.ellipsoid(Vector3(0.0088, 0.004, 0.003), 8), mat("g10"), Vector3(0, yy, -0.0152))
	for yy in [-0.03, -0.088]:
		for side in [-1.0, 1.0]:
			MeshKit.inst(root, MeshKit.tube(0.0026, -0.0008, 0.0008, 10), mat("steel"), Vector3(0.0084 * side, yy, 0.0015), Vector3(0, 90, 0))
	# Ostrze: łuk (środek c, promień R) z grzbietem po zewnętrznej stronie i ostrzem od środka łuku.
	var spine := PackedVector2Array()
	var edge := PackedVector2Array()
	var c := Vector2(-0.0375, -0.101)
	var R := 0.042
	var n := 20
	for i in n + 1:
		var t := float(i) / float(n)
		var a := deg_to_rad(lerpf(0.0, -162.0, t))
		var dir := Vector2(cos(a), sin(a))
		var p := c + dir * R
		spine.append(p + dir * 0.0098 * (1.0 - pow(t, 2.6)))
		edge.append(p - dir * 0.0098 * (1.0 - pow(t, 1.3)))
	var bl := MeshKit.cached("kb_blade2", func(): return MeshKit.blade(spine, edge, 0.0019, 0.42))
	MeshKit.inst(root, bl, mat("steel"))
	prof(root, "kb_bolster", _pts([Vector2(-0.0106, -0.097), Vector2(0.0158, -0.095), Vector2(0.0158, -0.106), Vector2(-0.0094, -0.107)]),
		0.0045, 0.0012, "steel_dark")
	# Nacięcia na grzbiecie (jimping) przy rękojeści.
	for i in 5:
		var p := spine[1 + i]
		var d := (spine[2 + i] - spine[i]).normalized()
		MeshKit.inst(root, MeshKit.rbox(Vector3(0.0046, 0.0016, 0.0018), 0.0004), mat("steel_dark"), Vector3(0, p.y, p.x),
			Vector3(rad_to_deg(atan2(d.x, -d.y)), 0, 0))
	_marker(root, "Muzzle", Vector3(0, -0.15, -0.04))
	# Chwyt odwrotny: palec wskazujący w pierścieniu, ostrze wychodzi spod małego palca.
	root.set_meta("rh", Transform3D(Basis(Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)), Vector3(0.026, -0.0285, 0.037)))
	root.set_meta("pose_r", "karambit")
