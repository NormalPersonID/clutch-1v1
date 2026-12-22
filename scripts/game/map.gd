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
