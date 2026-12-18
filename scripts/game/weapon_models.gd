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
