class_name Effects
extends Node3D
## Efekty wizualne: smugi pocisków, ślady po kulach, kurz, krew, błysk z lufy.

const MAX_DECALS := 60

static var _tex_cache := {}

var _decals: Array[Decal] = []
var _tracer_mat: StandardMaterial3D
var _dust_mat: StandardMaterial3D
var _blood_mat: StandardMaterial3D
var _decal_tex: Texture2D
var _particle_mesh: BoxMesh


func _ready() -> void:
	name = "Effects"
	_tracer_mat = StandardMaterial3D.new()
	_tracer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tracer_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_tracer_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_tracer_mat.albedo_color = Color(1.0, 0.8, 0.45, 0.85)
	_dust_mat = StandardMaterial3D.new()
	_dust_mat.albedo_color = Color(0.72, 0.66, 0.55)
	_dust_mat.roughness = 1.0
	_blood_mat = StandardMaterial3D.new()
	_blood_mat.albedo_color = Color(0.5, 0.02, 0.02)
	_blood_mat.roughness = 0.6
	_decal_tex = radial_texture(Color(0.04, 0.035, 0.03, 1.0), Color(0.1, 0.09, 0.08, 0.0), 0.35)
	_particle_mesh = BoxMesh.new()
	_particle_mesh.size = Vector3(0.025, 0.025, 0.025)


static func radial_texture(inner: Color, outer: Color, inner_offset := 0.0) -> GradientTexture2D:
	var key := "%s_%s_%s" % [inner.to_html(), outer.to_html(), inner_offset]
	if _tex_cache.has(key):
		return _tex_cache[key]
	var g := Gradient.new()
	g.set_color(0, inner)
	g.set_color(1, outer)
	if inner_offset > 0.0:
		g.add_point(inner_offset, inner)
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 64
	t.height = 64
	_tex_cache[key] = t
	return t


static func basis_from_normal(n: Vector3) -> Basis:
	n = n.normalized()
	var a := Vector3.UP if absf(n.dot(Vector3.UP)) < 0.9 else Vector3.RIGHT
	var x := a.cross(n).normalized()
	var z := x.cross(n).normalized()
	return Basis(x, n, z)


func tracer(from: Vector3, to: Vector3) -> void:
	var dist := from.distance_to(to)
	if dist < 1.0:
		return
	var seg := minf(2.5, dist * 0.5)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.012, 0.012, seg)
	mi.mesh = bm
	mi.material_override = _tracer_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var dir := (to - from) / dist
	var up := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.95 else Vector3.RIGHT
	var start := from + dir * seg * 0.5
	var finish := to - dir * seg * 0.5
	mi.global_transform = Transform3D(Basis.looking_at(dir, up), start)
	var tw := mi.create_tween()
	tw.tween_property(mi, "global_position", finish, maxf(dist / 380.0, 0.02))
	tw.tween_callback(mi.queue_free)


func impact(pos: Vector3, normal: Vector3) -> void:
	var d := Decal.new()
	d.size = Vector3(0.09, 0.12, 0.09)
	d.texture_albedo = _decal_tex
	d.cull_mask = 1
	add_child(d)
	d.global_transform = Transform3D(basis_from_normal(normal), pos)
	_decals.append(d)
	while _decals.size() > MAX_DECALS:
		var old: Decal = _decals.pop_front()
		if is_instance_valid(old):
			old.queue_free()
	_burst(pos, normal, _dust_mat, 10, 3.0, 0.55)


func blood(pos: Vector3, normal: Vector3) -> void:
	_burst(pos, normal, _blood_mat, 14, 2.5, 0.5)


func _burst(pos: Vector3, normal: Vector3, material: Material, count: int, speed: float, life: float) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = count
	p.lifetime = life
	p.explosiveness = 1.0
	p.mesh = _particle_mesh
	p.material_override = material
	p.direction = Vector3.UP
	p.spread = 40.0
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -7.0, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.global_transform = Transform3D(basis_from_normal(normal), pos + normal * 0.02)
	p.emitting = true
	get_tree().create_timer(life + 0.3).timeout.connect(p.queue_free)


func muzzle_light(pos: Vector3) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.75, 0.4)
	l.light_energy = 2.5
	l.omni_range = 4.0
	l.shadow_enabled = false
	add_child(l)
	l.global_position = pos
	get_tree().create_timer(0.05).timeout.connect(l.queue_free)
