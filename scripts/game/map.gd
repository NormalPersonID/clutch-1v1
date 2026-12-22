class_name GameMap
extends Node3D
## Mapa "Pustynia" zbudowana w kodzie. Układ jest symetryczny względem środka (obrót o 180°),
## więc obie strony mają identyczne pozycje.

const LAYER_WORLD := 1

## Miejsca odrodzenia: [pozycja, kąt patrzenia].
var spawns := {
	0: [[Vector3(-21, 0, -1.5), -PI / 2], [Vector3(-21, 0, 1.5), -PI / 2], [Vector3(-22.5, 0, 0), -PI / 2]],
	1: [[Vector3(21, 0, 1.5), PI / 2], [Vector3(21, 0, -1.5), PI / 2], [Vector3(22.5, 0, 0), PI / 2]],
}
## Pozycje dla bota w trybie treningu (dla każdej strony; strona 0 to odbicie strony 1).
var bot_spots := {
	0: [Vector3(-19, 0, 0), Vector3(-14, 0, 8), Vector3(-9, 0, -8.5), Vector3(-16, 0, -7)],
	1: [Vector3(19, 0, 0), Vector3(14, 0, -8), Vector3(9, 0, 8.5), Vector3(16, 0, 7)],
}
## Pozycje do automatycznego testu (przeciwnicy widzą się od razu).
var test_spawns := {0: [Vector3(-14, 0, -7), -PI / 2], 1: [Vector3(14, 0, -7), PI / 2]}

var _mats := {}

## Siatka do chodzenia botów: punkty na podłodze co 2 m i połączenia między sąsiadami,
## między którymi nic nie stoi (liczona raz, przy pierwszym użyciu).
var nav_nodes: Array[Vector3] = []
var nav_links: Array = []
var _nav_built := false


func _ready() -> void:
	name = "Map"
	_build_environment()
	_build_materials()
	_build_geometry()


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var psm := ProceduralSkyMaterial.new()
	psm.sky_top_color = Color(0.3, 0.5, 0.8)
	psm.sky_horizon_color = Color(0.78, 0.8, 0.82)
	psm.ground_bottom_color = Color(0.42, 0.37, 0.3)
	psm.ground_horizon_color = Color(0.76, 0.72, 0.64)
	psm.sun_angle_max = 25.0
	sky.sky_material = psm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_color = Color(0.66, 0.62, 0.56)
	env.ambient_light_sky_contribution = 0.35
	env.ambient_light_energy = 0.7
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.95
	env.ssao_enabled = true
	env.ssao_radius = 1.4
	env.ssao_intensity = 1.6
	env.glow_enabled = true
	env.glow_intensity = 0.25
	env.glow_bloom = 0.03
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.05
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-52, -38, 0)
	sun.light_color = Color(1.0, 0.94, 0.84)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.shadow_blur = 1.2
	add_child(sun)


func _build_materials() -> void:
	var plaster := _noise_tex(4, 0.035, Color(0.78, 0.78, 0.78), Color(1, 1, 1))
	var plaster_n := _noise_normal(5, 0.05, 6.0)
	_mats["wall"] = _triplanar(Color(0.86, 0.76, 0.6), plaster, plaster_n, 0.25, 0.95)
	_mats["wall_dark"] = _triplanar(Color(0.62, 0.52, 0.4), plaster, plaster_n, 0.25, 0.95)
	_mats["divider"] = _triplanar(Color(0.8, 0.68, 0.52), plaster, plaster_n, 0.3, 0.95)
	_mats["floor"] = _triplanar(Color(1, 1, 1), _tile_tex(), _noise_normal(9, 0.08, 3.0), 0.5, 0.92)
	_mats["concrete"] = _triplanar(Color(0.6, 0.6, 0.58), plaster, plaster_n, 0.4, 0.9)
	_mats["trim"] = _triplanar(Color(0.42, 0.34, 0.26), plaster, plaster_n, 0.5, 0.9)
	var crate := StandardMaterial3D.new()
	crate.albedo_texture = _crate_tex()
	crate.roughness = 0.85
	crate.normal_enabled = true
	crate.normal_texture = _noise_normal(11, 0.09, 2.0)
	crate.normal_scale = 0.5
	_mats["crate"] = crate
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.3, 0.29, 0.27)
	metal.metallic = 0.6
	metal.roughness = 0.5
	_mats["metal"] = metal
	_mats["sand"] = _triplanar(Color(0.86, 0.74, 0.55), _noise_tex(14, 0.012, Color(0.82, 0.8, 0.78), Color(1, 1, 1)), _noise_normal(15, 0.03, 4.0), 0.06, 1.0)
	_mats["plaster_b"] = _triplanar(Color(0.8, 0.68, 0.52), plaster, plaster_n, 0.2, 0.95)
	_mats["plaster_c"] = _triplanar(Color(0.9, 0.84, 0.72), plaster, plaster_n, 0.2, 0.95)
	var planks := StandardMaterial3D.new()
	planks.albedo_texture = _planks_tex()
	planks.roughness = 0.88
	planks.uv1_triplanar = true
	planks.uv1_world_triplanar = true
	planks.uv1_scale = Vector3.ONE * 0.5
	_mats["planks"] = planks
	var dark_wood := StandardMaterial3D.new()
	dark_wood.albedo_color = Color(0.3, 0.2, 0.12)
	dark_wood.albedo_texture = _noise_tex(16, 0.08, Color(0.75, 0.75, 0.75), Color(1, 1, 1))
	dark_wood.roughness = 0.8
	_mats["dark_wood"] = dark_wood
	for e in [["barrel_r", Color(0.55, 0.16, 0.1)], ["barrel_b", Color(0.15, 0.3, 0.45)], ["barrel_g", Color(0.25, 0.32, 0.2)]]:
		var b := StandardMaterial3D.new()
		b.albedo_color = e[1]
		b.albedo_texture = _noise_tex(17, 0.05, Color(0.7, 0.68, 0.66), Color(1, 1, 1))
		b.metallic = 0.45
		b.roughness = 0.55
		_mats[e[0]] = b
	var bags := StandardMaterial3D.new()
	bags.albedo_color = Color(0.62, 0.55, 0.4)
	bags.albedo_texture = _noise_tex(18, 0.2, Color(0.8, 0.8, 0.8), Color(1, 1, 1))
	bags.normal_enabled = true
	bags.normal_texture = _noise_normal(19, 0.3, 3.0)
	bags.roughness = 1.0
	_mats["sandbag"] = bags
	_mats["awning_r"] = _stripes_mat(Color(0.72, 0.16, 0.12), Color(0.92, 0.88, 0.8))
	_mats["awning_b"] = _stripes_mat(Color(0.14, 0.32, 0.6), Color(0.92, 0.88, 0.8))
	var window := StandardMaterial3D.new()
	window.albedo_color = Color(0.06, 0.07, 0.08)
	window.metallic = 0.6
	window.roughness = 0.15
	_mats["window"] = window


func _build_geometry() -> void:
	# Podłoga i zewnętrzne ściany.
	_box(Vector3(0, -0.25, 0), Vector3(50, 0.5, 32), "floor", Basis.IDENTITY, false)
	_box(Vector3(0, 3, -15.5), Vector3(50, 6, 1), "wall", Basis.IDENTITY, true)
	_box(Vector3(-24.5, 3, 0), Vector3(1, 6, 32), "wall", Basis.IDENTITY, true)
	_box(Vector3(0, 0.2, -14.97), Vector3(48, 0.4, 0.08), "trim", Basis.IDENTITY, true)
	_box(Vector3(-23.97, 0.2, 0), Vector3(0.08, 0.4, 30), "trim", Basis.IDENTITY, true)
	_box(Vector3(0, 6.1, -15.5), Vector3(50.4, 0.2, 1.3), "wall_dark", Basis.IDENTITY, true)
	_box(Vector3(-24.5, 6.1, 0), Vector3(1.3, 0.2, 32.4), "wall_dark", Basis.IDENTITY, true)

	# Ściany dzielące mapę na trzy korytarze (jedna z przejściem).
	_box(Vector3(-12.25, 1.75, -5), Vector3(3.5, 3.5, 0.6), "divider")
	_box(Vector3(-6.25, 1.75, -5), Vector3(4.5, 3.5, 0.6), "divider")
	_box(Vector3(-9.5, 3.2, -5), Vector3(2.0, 0.6, 0.6), "divider")
	_box(Vector3(-9, 1.75, 5), Vector3(10, 3.5, 0.6), "divider")
	_box(Vector3(-9, 3.55, -5), Vector3(10.2, 0.1, 0.8), "wall_dark")
	_box(Vector3(-9, 3.55, 5), Vector3(10.2, 0.1, 0.8), "wall_dark")

	# Środek.
	_box(Vector3(0, 1.25, 0), Vector3(3, 2.5, 3), "concrete", Basis.IDENTITY, false)
	_box(Vector3(0, 2.55, 0), Vector3(3.2, 0.1, 3.2), "trim", Basis.IDENTITY, false)
	_box(Vector3(-3.2, 0.5, 2.2), Vector3(1, 1, 1), "crate")
	_box(Vector3(-5.5, 0.55, 0), Vector3(0.8, 1.1, 2.4), "concrete")

	# Górny korytarz.
	_box(Vector3(-12, 0.6, -10), Vector3(1.2, 1.2, 1.2), "crate")
	_box(Vector3(-6.5, 0.5, -12.5), Vector3(1, 1, 1), "crate")
	_box(Vector3(-6.5, 1.5, -12.5), Vector3(1, 1, 1), "crate", Basis(Vector3.UP, deg_to_rad(15)))
	_box(Vector3(0, 0.6, -10), Vector3(0.6, 1.2, 4), "concrete", Basis.IDENTITY, false)
	_box(Vector3(0, 0.6, 10), Vector3(0.6, 1.2, 4), "concrete", Basis.IDENTITY, false)

	# Dolny korytarz: podest z rampą.
	_box(Vector3(-6, 0.75, 13), Vector3(6, 1.5, 4), "concrete")
	_box(Vector3(-6, 1.52, 11.05), Vector3(6, 0.06, 0.1), "trim")
	var ramp_angle := atan2(1.5, 3.0)
	var ramp_len := sqrt(9.0 + 2.25)
	var ramp_center := Vector3(-10.5 + 0.15 * sin(ramp_angle), 0.75 - 0.15 * cos(ramp_angle), 13)
	_box(ramp_center, Vector3(ramp_len, 0.3, 4), "metal", Basis(Vector3.BACK, ramp_angle))
	_box(Vector3(-4, 2.0, 13.5), Vector3(1, 1, 1), "crate")

	# Okolice odrodzenia.
	_box(Vector3(-18.5, 0.5, -3.5), Vector3(1, 1, 1), "crate")
	_box(Vector3(-18.5, 0.5, 4), Vector3(1, 1, 1), "crate")
	_box(Vector3(-18.5, 1.5, 4), Vector3(1, 1, 1), "crate", Basis(Vector3.UP, deg_to_rad(-10)))
	_box(Vector3(-21.5, 0.75, 9.5), Vector3(1.5, 1.5, 1.5), "crate")
	_box(Vector3(-21, 0.75, -10), Vector3(1.5, 1.5, 1.5), "crate")
	_build_details()


## Wystrój: miasto za murami, piasek, filary, okna, framugi, beczki, worki z piaskiem, markizy,
## oraz drewniane płoty na niskich murkach (cienkie deski przebijają kule).
func _build_details() -> void:
	# Piasek wokół mapy i budynki za murami (tylko wygląd, gracz tam nie dojdzie).
	_deco(Vector3(0, -0.45, 0), Vector3(220, 0.6, 200), "sand", Basis.IDENTITY, false)
	var town := [
		[Vector3(-19, 0, -22.5), Vector3(11, 9, 9), "plaster_b"], [Vector3(-7, 0, -23.5), Vector3(12, 12.5, 11), "wall"],
		[Vector3(5, 0, -22), Vector3(9, 8, 8), "plaster_c"], [Vector3(16, 0, -23), Vector3(11, 10.5, 10), "wall_dark"],
		[Vector3(27, 0, -21), Vector3(8, 14, 9), "plaster_b"], [Vector3(-31, 0, -8), Vector3(9, 10, 12), "plaster_c"],
		[Vector3(-32, 0, 5), Vector3(10, 7.5, 12), "wall"], [Vector3(-30, 0, 15), Vector3(8, 11, 7), "plaster_b"],
		[Vector3(-12, 0, -33), Vector3(16, 18, 10), "plaster_c"], [Vector3(10, 0, -34), Vector3(14, 15, 10), "plaster_b"],
	]
	for b in town:
		var pos: Vector3 = b[0]
		var size: Vector3 = b[1]
		_deco(pos + Vector3(0, size.y * 0.5, 0), size, b[2])
		_deco(pos + Vector3(0, size.y + 0.12, 0), Vector3(size.x + 0.4, 0.24, size.z + 0.4), "trim")
		# Okna na ścianie od strony mapy.
		var facing := -signf(pos.z) if absf(pos.z) > absf(pos.x) * 0.7 else 0.0
		var cols := int(size.x / 3.2)
		var rows := int((size.y - 2.0) / 3.0)
		for r in rows:
			for c in cols:
				var wx := pos.x - size.x * 0.5 + 1.6 + c * 3.2
				var wy := 2.2 + r * 3.0
				if facing != 0.0:
					_deco(Vector3(wx, wy, pos.z + facing * (size.z * 0.5 + 0.02)), Vector3(1.0, 1.4, 0.06), "window")
				else:
					var fx := -signf(pos.x)
					var wz := pos.z - size.z * 0.5 + 1.6 + c * 3.2
					if wz < pos.z + size.z * 0.5 - 1.0:
						_deco(Vector3(pos.x + fx * (size.x * 0.5 + 0.02), wy, wz), Vector3(0.06, 1.4, 1.0), "window")
	# Filary i okna na murach areny.
	for x in [-18.0, -6.0, 6.0, 18.0]:
		_box(Vector3(x, 3.0, -14.85), Vector3(0.9, 6.0, 0.3), "wall_dark")
	for z in [-8.0, 8.0]:
		_box(Vector3(-23.85, 3.0, z), Vector3(0.3, 6.0, 0.9), "wall_dark")
	for x in [-12.0, 0.0, 12.0]:
		_deco(Vector3(x, 4.3, -14.97), Vector3(1.1, 1.3, 0.06), "window")
		_deco(Vector3(x, 3.58, -14.93), Vector3(1.4, 0.12, 0.16), "dark_wood")
		_deco(Vector3(x, 5.02, -14.93), Vector3(1.4, 0.12, 0.16), "dark_wood")
	# Framugi przejść w murach między korytarzami.
	for x in [-10.6, -8.4]:
		_box(Vector3(x, 1.5, -5), Vector3(0.22, 3.0, 0.8), "dark_wood")
	_box(Vector3(-9.5, 2.98, -5), Vector3(2.44, 0.14, 0.8), "dark_wood")
	# Drewniane płoty na niskich murkach w górnym i dolnym korytarzu (widać przez szpary, kule przechodzą).
	for zc in [-10.0, 10.0]:
		var n := 13
		for i in n:
			var zz: float = zc - 2.0 + 0.16 + i * (3.68 / (n - 1))
			_box(Vector3(0, 1.62, zz), Vector3(0.06, 0.84, 0.25), "planks", Basis.IDENTITY, false)
		for yy in [1.32, 1.92]:
			_box(Vector3(-0.055, yy, zc), Vector3(0.05, 0.09, 4.0), "dark_wood", Basis.IDENTITY, false)
	# Drewniana szopa przy odrodzeniu (cienkie ściany z desek).
	_box(Vector3(-22.2, 1.2, -13.6), Vector3(3.4, 2.4, 0.07), "planks")
	_box(Vector3(-20.55, 1.2, -14.25), Vector3(0.07, 2.4, 1.3), "planks")
	_box(Vector3(-22.2, 2.45, -14.25), Vector3(3.6, 0.1, 1.5), "dark_wood", Basis(Vector3.RIGHT, deg_to_rad(-8)))
	# Beczki.
	for b in [[Vector3(-9.6, 0, -14.35), "barrel_r"], [Vector3(-10.3, 0, -14.4), "barrel_b"], [Vector3(-14.0, 0, 14.35), "barrel_g"],
			[Vector3(-14.7, 0, 14.4), "barrel_r"], [Vector3(-12.5, 0, -4.3), "barrel_b"], [Vector3(-23.4, 0, 6.2), "barrel_g"]]:
		_barrel(b[0], b[1])
	# Worki z piaskiem.
	_sandbags(Vector3(-17.5, 0, -12.2), 2.4, 0.0)
	_sandbags(Vector3(-17.2, 0, 11.6), 2.0, 90.0)
	# Markizy nad odrodzeniem (niebieska dla CT, czerwona dla TT).
	_deco(Vector3(-23.25, 3.35, 0), Vector3(1.6, 0.05, 7.0), "awning_b", Basis(Vector3.BACK, deg_to_rad(-18)), false)
	_deco(Vector3(23.25, 3.35, 0), Vector3(1.6, 0.05, 7.0), "awning_r", Basis(Vector3.BACK, deg_to_rad(18)), false)
	for zz in [-3.4, 3.4]:
		_deco(Vector3(-22.55, 3.05, zz), Vector3(0.05, 0.6, 0.05), "dark_wood", Basis.IDENTITY)
	# Plamy piasku i brudu na płytkach.
	var dirt := Effects.radial_texture(Color(0.45, 0.36, 0.24, 0.55), Color(0.5, 0.42, 0.3, 0.0), 0.15)
	for d in [[Vector3(-16, 0, -3), 3.5], [Vector3(-8, 0, -11), 4.0], [Vector3(-11, 0, 9), 3.0], [Vector3(-2.5, 0, 6.5), 2.5],
			[Vector3(-20, 0, 12), 4.5], [Vector3(-3, 0, -13), 3.0]]:
		for k in [1.0, -1.0]:
			var dec := Decal.new()
			dec.texture_albedo = dirt
			dec.size = Vector3(d[1], 0.6, d[1] * 0.8)
			dec.cull_mask = 1
			add_child(dec)
			dec.position = (d[0] as Vector3) * Vector3(k, 1, k)
			dec.rotation.y = (d[1] as float) * k


## Bryła bez kolizji (wystrój poza zasięgiem graczy). sym – też kopia obrócona o 180°.
func _deco(center: Vector3, size: Vector3, mat_id: String, basis := Basis.IDENTITY, sym := true) -> void:
	for flip in ([false, true] if sym else [false]):
		var t := Transform3D(basis, center)
		if flip:
			t = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) * t
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = size
		mi.mesh = bm
		mi.material_override = _mats[mat_id]
		mi.transform = t
		add_child(mi)


func _barrel(pos: Vector3, mat_id: String) -> void:
	for flip in [false, true]:
		var p := pos if not flip else Vector3(-pos.x, pos.y, -pos.z)
		var body := StaticBody3D.new()
		body.collision_layer = LAYER_WORLD
		body.collision_mask = 0
		body.position = p + Vector3(0, 0.45, 0)
		var cs := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = 0.3
		shape.height = 0.9
		cs.shape = shape
		body.add_child(cs)
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.3
		cm.bottom_radius = 0.3
		cm.height = 0.9
		mi.mesh = cm
		mi.material_override = _mats[mat_id]
		body.add_child(mi)
		for yy in [-0.28, 0.0, 0.28]:
			var ring := MeshInstance3D.new()
			var rm := CylinderMesh.new()
			rm.top_radius = 0.308
			rm.bottom_radius = 0.308
			rm.height = 0.035
			ring.mesh = rm
			ring.material_override = _mats["metal"]
			ring.position.y = yy
			body.add_child(ring)
		add_child(body)


## Niski murek z worków z piaskiem (dwa rzędy zaokrąglonych worków).
func _sandbags(center: Vector3, length: float, yaw_deg: float) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(yaw_deg))
	_box(center + Vector3(0, 0.33, 0), Vector3(length, 0.66, 0.62), "sandbag", b)
	var n := int(length / 0.55)
	for row in 2:
		for i in n:
			var off := Vector3(-length * 0.5 + 0.28 + i * (length - 0.56) / maxf(n - 1, 1) + (0.14 if row == 1 else 0.0), 0.17 + row * 0.33, 0)
			if row == 1 and i == n - 1:
				continue
			_deco(center + b * off, Vector3(0.56, 0.3, 0.6), "sandbag", b)


func _stripes_mat(a: Color, b: Color) -> StandardMaterial3D:
	var img := Image.create_empty(64, 8, false, Image.FORMAT_RGB8)
	for x in 64:
		for y in 8:
			img.set_pixel(x, y, a if (x / 8) % 2 == 0 else b)
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.roughness = 0.95
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.35
	return m


## Deski (pionowe, z ciemnymi szparami i słojami).
func _planks_tex() -> ImageTexture:
	var w := 128
	var img := Image.create_empty(w, w, false, Image.FORMAT_RGB8)
	var n := _noise(41, 0.06)
	n.fractal_octaves = 3
	for y in w:
		for x in w:
			var plank := x / 32
			var grain := n.get_noise_2d(float(x) * 3.0 + plank * 40.0, float(y) * 0.2) * 0.5 + 0.5
			var c := Color(0.55, 0.38, 0.22) * (0.75 + 0.4 * grain) * (0.92 + 0.08 * float(plank % 2))
			if x % 32 < 2:
				c = c * 0.45
			c.a = 1.0
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Dodaje bryłę z kolizją. Gdy sym = true, dodaje też kopię obróconą o 180° wokół środka mapy.
func _box(center: Vector3, size: Vector3, mat_id: String, basis := Basis.IDENTITY, sym := true) -> void:
	_add_box(Transform3D(basis, center), size, mat_id)
	if sym:
		var flip := Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
		_add_box(flip * Transform3D(basis, center), size, mat_id)


func _add_box(t: Transform3D, size: Vector3, mat_id: String) -> void:
	var body := StaticBody3D.new()
	body.collision_layer = LAYER_WORLD
	body.collision_mask = 0
	body.transform = t
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	body.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mats[mat_id]
	body.add_child(mi)
	add_child(body)


# --- Tekstury generowane w kodzie ---------------------------------------------------

func _triplanar(color: Color, tex: Texture2D, normal: Texture2D, uv_scale: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.albedo_texture = tex
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * uv_scale
	m.uv1_triplanar_sharpness = 4.0
	m.roughness = rough
	if normal:
		m.normal_enabled = true
		m.normal_texture = normal
		m.normal_scale = 0.6
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _noise(seed_value: int, freq: float) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seed_value
	n.frequency = freq
	n.fractal_octaves = 5
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	return n


func _noise_tex(seed_value: int, freq: float, dark: Color, light: Color) -> NoiseTexture2D:
	var t := NoiseTexture2D.new()
	t.width = 512
	t.height = 512
	t.seamless = true
	t.noise = _noise(seed_value, freq)
	var g := Gradient.new()
	g.set_color(0, dark)
	g.set_color(1, light)
	t.color_ramp = g
	t.generate_mipmaps = true
	return t


func _noise_normal(seed_value: int, freq: float, strength: float) -> NoiseTexture2D:
	var t := NoiseTexture2D.new()
	t.width = 512
	t.height = 512
	t.seamless = true
	t.as_normal_map = true
	t.bump_strength = strength
	t.noise = _noise(seed_value, freq)
	t.generate_mipmaps = true
	return t


## Płytki z piaskowca (2 x 2 płytki na teksturę, czyli płytka ma 1 m).
func _tile_tex() -> ImageTexture:
	var size := 256
	var n := _noise(21, 0.02)
	var img := n.get_seamless_image(size, size, false, false, 0.1, true)
	img.convert(Image.FORMAT_RGB8)
	var base := Color(0.7, 0.6, 0.45)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var tile_tint := []
	for i in 4:
		tile_tint.append(rng.randf_range(0.9, 1.06))
	for y in size:
		for x in size:
			var v := img.get_pixel(x, y).r
			var tile := (x / 128) + 2 * (y / 128)
			var c := base * (0.82 + 0.25 * v) * float(tile_tint[tile])
			var gx := x % 128
			var gy := y % 128
			if gx < 3 or gy < 3:
				c = c * 0.62
			elif gx < 5 or gy < 5:
				c = c * 0.85
			c.a = 1.0
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## Tekstura skrzyni w układzie 3 x 2 (tak BoxMesh rozkłada ściany), każda ściana z ramą i ukośną deską.
func _crate_tex() -> ImageTexture:
	var face := 128
	var img := Image.create_empty(face * 3, face * 2, false, Image.FORMAT_RGB8)
	var n := _noise(33, 0.05)
	n.fractal_octaves = 3
	var wood := Color(0.58, 0.4, 0.22)
	var frame := Color(0.45, 0.3, 0.15)
	for fy in 2:
		for fx in 3:
			for y in face:
				for x in face:
					var grain := n.get_noise_2d(float(x) * 0.15, float(y) * 3.0 + fx * 50.0) * 0.5 + 0.5
					var c := wood * (0.8 + 0.35 * grain)
					var edge := mini(mini(x, y), mini(face - 1 - x, face - 1 - y))
					var diag := absi(x - y)
					if edge < 14:
						c = frame * (0.85 + 0.3 * grain)
						if edge < 2:
							c = c * 0.6
					elif diag < 9:
						c = frame * (0.9 + 0.3 * grain)
						if diag > 7:
							c = c * 0.7
					elif (y % 28) < 2:
						c = c * 0.7
					c.a = 1.0
					img.set_pixel(fx * face + x, fy * face + y, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


# --- Siatka dla botów ---------------------------------------------------------------

func build_nav() -> void:
	if _nav_built:
		return
	_nav_built = true
	var space := get_world_3d().direct_space_state
	var step := 2.0
	var idx := {}
	var sphere := SphereShape3D.new()
	sphere.radius = 0.5
	for ix in range(-11, 12):
		for iz in range(-7, 8):
			var p := Vector3(ix * step, 0.0, iz * step)
			var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 2.8, 0), p + Vector3(0, -1, 0), LAYER_WORLD)
			var hit := space.intersect_ray(q)
			if hit.is_empty() or (hit["position"] as Vector3).y > 0.2:
				continue
			var sq := PhysicsShapeQueryParameters3D.new()
			sq.shape = sphere
			sq.transform = Transform3D(Basis.IDENTITY, Vector3(p.x, 0.95, p.z))
			sq.collision_mask = LAYER_WORLD
			if not space.intersect_shape(sq, 1).is_empty():
				continue
			idx[Vector2i(ix, iz)] = nav_nodes.size()
			nav_nodes.append(p)
	nav_links.resize(nav_nodes.size())
	for i in nav_links.size():
		nav_links[i] = PackedInt32Array()
	for key in idx:
		var a: int = idx[key]
		for d in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, -1)]:
			var k2: Vector2i = (key as Vector2i) + d
			if not idx.has(k2):
				continue
			var b: int = idx[k2]
			if _clear_between(space, nav_nodes[a], nav_nodes[b]):
				var la: PackedInt32Array = nav_links[a]
				la.append(b)
				nav_links[a] = la
				var lb: PackedInt32Array = nav_links[b]
				lb.append(a)
				nav_links[b] = lb


func _clear_between(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3) -> bool:
	var dir := (b - a)
	dir.y = 0.0
	var side := Vector3(-dir.z, 0, dir.x).normalized() * 0.42
	for h in [0.35, 1.1]:
		for off in [Vector3.ZERO, side, -side]:
			var q := PhysicsRayQueryParameters3D.create(a + off + Vector3(0, h, 0), b + off + Vector3(0, h, 0), LAYER_WORLD)
			if not space.intersect_ray(q).is_empty():
				return false
	return true


func nearest_node(p: Vector3) -> int:
	var best := -1
	var best_d := INF
	for i in nav_nodes.size():
		var d := Vector2(nav_nodes[i].x - p.x, nav_nodes[i].z - p.z).length_squared()
		if d < best_d and (nav_links[i] as PackedInt32Array).size() > 0:
			best_d = d
			best = i
	return best


## Najkrótsza droga (BFS) między punktami siatki. Zwraca listę punktów (bez punktu startu).
func find_path(from_i: int, to_i: int) -> Array[Vector3]:
	var out: Array[Vector3] = []
	if from_i < 0 or to_i < 0:
		return out
	var prev := {from_i: -1}
	var queue := [from_i]
	var head := 0
	while head < queue.size():
		var cur: int = queue[head]
		head += 1
		if cur == to_i:
			break
		for nb in (nav_links[cur] as PackedInt32Array):
			if not prev.has(nb):
				prev[nb] = cur
				queue.append(nb)
	if not prev.has(to_i):
		return out
	var c := to_i
	while c != from_i and c >= 0:
		out.push_front(nav_nodes[c])
		c = prev[c]
	return out
