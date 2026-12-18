class_name WeaponModels
extends RefCounted
## Proste modele broni zbudowane z brył (etap 1). Przód broni to oś -Z.
## Każdy model ma punkt "Muzzle" (wylot lufy), opcjonalnie węzeł "Mag" (magazynek)
## oraz metadane right_hand / left_hand z pozycjami dłoni.

static var _mats := {}


static func mat(id: String) -> StandardMaterial3D:
	if _mats.has(id):
		return _mats[id]
	var m := StandardMaterial3D.new()
	match id:
		"metal":
			m.albedo_color = Color(0.12, 0.12, 0.13)
			m.metallic = 0.7
			m.roughness = 0.42
		"metal_light":
			m.albedo_color = Color(0.3, 0.3, 0.32)
			m.metallic = 0.8
			m.roughness = 0.35
		"wood":
			m.albedo_color = Color(0.42, 0.2, 0.08)
			m.roughness = 0.55
		"bakelite":
			m.albedo_color = Color(0.45, 0.17, 0.07)
			m.roughness = 0.4
		"polymer":
			m.albedo_color = Color(0.07, 0.07, 0.075)
			m.roughness = 0.7
		"steel":
			m.albedo_color = Color(0.78, 0.79, 0.82)
			m.metallic = 1.0
			m.roughness = 0.16
		"glove":
			m.albedo_color = Color(0.09, 0.09, 0.09)
			m.roughness = 0.9
		"skin":
			m.albedo_color = Color(0.82, 0.62, 0.48)
			m.roughness = 0.75
		_:
			m.albedo_color = Color.MAGENTA
	_mats[id] = m
	return m


static func team_mat(color: Color) -> StandardMaterial3D:
	var key := "team_%s" % color.to_html()
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.85
	_mats[key] = m
	return m


static func box(parent: Node3D, size: Vector3, pos: Vector3, material, rot_deg := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = material if material is Material else mat(str(material))
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


static func cyl(parent: Node3D, radius: float, length: float, pos: Vector3, material, rot_deg := Vector3(90, 0, 0)) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = length
	cm.radial_segments = 10
	cm.rings = 1
	mi.mesh = cm
	mi.material_override = material if material is Material else mat(str(material))
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)
	return mi


## Prostopadłościan rozpięty między punktami a i b (np. przedramię).
static func limb(parent: Node3D, a: Vector3, b: Vector3, width: float, material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	var length := a.distance_to(b)
	bm.size = Vector3(width, width, length)
	mi.mesh = bm
	mi.material_override = material if material is Material else mat(str(material))
	var dir := (b - a).normalized()
	var up := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.95 else Vector3.FORWARD
	mi.transform = Transform3D(Basis.looking_at(dir, up), (a + b) * 0.5)
	parent.add_child(mi)
	return mi


static func build(id: String) -> Node3D:
	var root := Node3D.new()
	root.name = "Weapon_" + id
	match id:
		"ak47":
			_build_ak(root)
		"p2000":
			_build_pistol(root)
		_:
			_build_knife(root)
	return root


static func _marker(root: Node3D, node_name: String, pos: Vector3) -> void:
	var m := Marker3D.new()
	m.name = node_name
	m.position = pos
	root.add_child(m)


static func _build_ak(root: Node3D) -> void:
	box(root, Vector3(0.048, 0.072, 0.34), Vector3(0, 0, 0), "metal")
	box(root, Vector3(0.05, 0.022, 0.3), Vector3(0, 0.045, 0.01), "metal_light")
	box(root, Vector3(0.054, 0.056, 0.2), Vector3(0, -0.004, -0.27), "wood")
	box(root, Vector3(0.042, 0.03, 0.17), Vector3(0, 0.044, -0.26), "wood")
	cyl(root, 0.011, 0.28, Vector3(0, 0.01, -0.5), "metal")
	cyl(root, 0.012, 0.16, Vector3(0, 0.044, -0.42), "metal")
	box(root, Vector3(0.012, 0.05, 0.014), Vector3(0, 0.04, -0.6), "metal")
	cyl(root, 0.016, 0.05, Vector3(0, 0.01, -0.645), "metal")
	box(root, Vector3(0.012, 0.03, 0.04), Vector3(0, 0.06, -0.1), "metal")
	box(root, Vector3(0.036, 0.085, 0.045), Vector3(0, -0.07, 0.11), "wood", Vector3(-18, 0, 0))
	box(root, Vector3(0.008, 0.03, 0.05), Vector3(0, -0.045, 0.06), "metal")
	box(root, Vector3(0.046, 0.08, 0.27), Vector3(0, -0.03, 0.3), "wood", Vector3(7, 0, 0))
	box(root, Vector3(0.05, 0.1, 0.02), Vector3(0, -0.045, 0.435), "polymer", Vector3(7, 0, 0))
	var mag := Node3D.new()
	mag.name = "Mag"
	mag.position = Vector3(0, -0.035, -0.07)
	root.add_child(mag)
	box(mag, Vector3(0.034, 0.11, 0.065), Vector3(0, -0.05, 0), "bakelite", Vector3(12, 0, 0))
	box(mag, Vector3(0.033, 0.1, 0.062), Vector3(0, -0.145, -0.035), "bakelite", Vector3(28, 0, 0))
	_marker(root, "Muzzle", Vector3(0, 0.01, -0.68))
	root.set_meta("right_hand", Vector3(0, -0.075, 0.105))
	root.set_meta("left_hand", Vector3(0, -0.02, -0.27))


static func _build_pistol(root: Node3D) -> void:
	box(root, Vector3(0.03, 0.033, 0.185), Vector3(0, 0.02, -0.02), "metal")
	box(root, Vector3(0.027, 0.022, 0.15), Vector3(0, -0.006, -0.025), "polymer")
	box(root, Vector3(0.03, 0.105, 0.046), Vector3(0, -0.06, 0.045), "polymer", Vector3(-14, 0, 0))
	box(root, Vector3(0.006, 0.018, 0.045), Vector3(0, -0.027, -0.012), "polymer")
	box(root, Vector3(0.008, 0.01, 0.008), Vector3(0, 0.041, -0.105), "metal")
	box(root, Vector3(0.022, 0.01, 0.01), Vector3(0, 0.041, 0.065), "metal")
	var mag := Node3D.new()
	mag.name = "Mag"
	mag.position = Vector3(0, -0.06, 0.045)
	mag.rotation_degrees = Vector3(-14, 0, 0)
	root.add_child(mag)
	box(mag, Vector3(0.026, 0.1, 0.036), Vector3(0, -0.005, 0), "metal_light")
	box(mag, Vector3(0.031, 0.012, 0.048), Vector3(0, -0.057, 0), "polymer")
	_marker(root, "Muzzle", Vector3(0, 0.02, -0.12))
	root.set_meta("right_hand", Vector3(0, -0.06, 0.05))
	root.set_meta("left_hand", Vector3(-0.012, -0.07, 0.035))


static func _build_knife(root: Node3D) -> void:
	box(root, Vector3(0.024, 0.03, 0.11), Vector3(0, 0, 0.035), "polymer")
	box(root, Vector3(0.028, 0.034, 0.012), Vector3(0, 0, 0.095), "metal")
	box(root, Vector3(0.05, 0.045, 0.01), Vector3(0, 0, -0.025), "metal")
	box(root, Vector3(0.005, 0.034, 0.15), Vector3(0, 0.003, -0.105), "steel")
	box(root, Vector3(0.0045, 0.022, 0.05), Vector3(0, 0.009, -0.19), "steel", Vector3(-22, 0, 0))
	_marker(root, "Muzzle", Vector3(0, 0, -0.2))
	root.set_meta("right_hand", Vector3(0, 0, 0.035))
