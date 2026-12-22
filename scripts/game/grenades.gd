class_name GrenadeSystem
extends Node3D
## Granaty: lot z odbiciami jak w CS:GO, wybuch HE, błysk i zasłona dymna.
## Tor lotu liczy każdy gracz u siebie (ten sam rzut daje ten sam tor), a o chwili i miejscu
## wybuchu decyduje host, więc dym i wybuch są u obu graczy w tym samym miejscu.

## Granaty w CS:GO mają 0,4 zwykłej grawitacji i tracą ponad połowę prędkości przy odbiciu.
const GRAVITY := 320.0 * WeaponData.UNIT
const ELASTICITY := 0.45
const RADIUS := 0.05
const SMOKE_TIME := 18.0
const SMOKE_FADE := 3.0
const SMOKE_RADIUS := 3.0
const SMOKE_HEIGHT := 2.5
const LAYER_WORLD := 1

var game: Node
var _flying := {}
var _smokes := []
var _smoke_mats: Array[StandardMaterial3D] = []


func _ready() -> void:
	name = "Grenades"


func spawn(key: int, thrower_id: int, kind: String, origin: Vector3, vel: Vector3) -> void:
	var node := WeaponModels.build(kind)
	add_child(node)
	node.global_position = origin
	var rng := RandomNumberGenerator.new()
	rng.seed = key
	_flying[key] = {"node": node, "kind": kind, "thrower": thrower_id, "pos": origin, "vel": vel, "t": 0.0,
		"rest": false, "done": false, "spin": Vector3(rng.randf_range(-9, 9), rng.randf_range(-5, 5), rng.randf_range(-9, 9))}


func clear_all() -> void:
	for key in _flying:
		(_flying[key]["node"] as Node).queue_free()
	_flying.clear()
	for s in _smokes:
		(s["root"] as Node).queue_free()
	_smokes.clear()


func _physics_process(delta: float) -> void:
	for key in _flying.keys():
		if not _flying.has(key):
			continue
		var g: Dictionary = _flying[key]
		g["t"] = float(g["t"]) + delta
		if not g["rest"]:
			_step(g, delta)
		var node: Node3D = g["node"]
		node.global_position = g["pos"]
		if not g["rest"]:
			node.rotation += (g["spin"] as Vector3) * delta
		if multiplayer.is_server() and not g["done"]:
			var kind: String = g["kind"]
			var go := false
			if kind == "smoke":
				go = (g["rest"] and float(g["t"]) > 1.0) or float(g["t"]) > 7.0
			else:
				go = float(g["t"]) >= float(WeaponData.get_weapon(kind)["fuse"])
			if go:
				g["done"] = true
				game.on_grenade_detonate(key, int(g["thrower"]), kind, g["pos"])


func _step(g: Dictionary, delta: float) -> void:
	var v: Vector3 = g["vel"]
	v.y -= GRAVITY * delta
	var from: Vector3 = g["pos"]
	var to := from + v * delta
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(from, to + v.normalized() * RADIUS, LAYER_WORLD)
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		g["pos"] = to
		g["vel"] = v
		return
	var n: Vector3 = hit["normal"]
	var speed_in := v.length()
	# Odbicie jak w silniku Source: odbicie lustrzane, potem utrata prędkości.
	v = (v - n * v.dot(n) * 2.0) * ELASTICITY
	g["pos"] = (hit["position"] as Vector3) + n * RADIUS
	if n.y > 0.7 and v.length() < 0.76:
		v = Vector3.ZERO
		g["rest"] = true
	g["vel"] = v
	g["spin"] = (g["spin"] as Vector3) * 0.6
	if speed_in > 1.5:
		Sfx.play_3d("nade_bounce", g["pos"], clampf(-14.0 + speed_in, -14.0, 0.0), 5.0, randf_range(0.9, 1.15))


## Wybuch (wywołuje host u wszystkich graczy).
func detonate(key: int, kind: String, pos: Vector3) -> void:
	if _flying.has(key):
		(_flying[key]["node"] as Node).queue_free()
		_flying.erase(key)
	match kind:
		"he":
			game.effects.explosion(pos)
		"flash":
			game.effects.flash_burst(pos)
		"smoke":
			_spawn_smoke(pos)


## Czy wybuch dosięga gracza (coś z głowy, klatki albo nóg nie jest zasłonięte ścianą).
func explosion_reaches(pos: Vector3, target: Node3D) -> bool:
	var space := get_world_3d().direct_space_state
	var from := pos + Vector3(0, 0.1, 0)
	for off in [Vector3(0, 1.6, 0), Vector3(0, 1.1, 0), Vector3(0, 0.3, 0)]:
		var q := PhysicsRayQueryParameters3D.create(from, target.global_position + off, LAYER_WORLD)
		if space.intersect_ray(q).is_empty():
			return true
	return false


# --- Dym ----------------------------------------------------------------------------

func _get_smoke_mats() -> Array[StandardMaterial3D]:
	var out: Array[StandardMaterial3D] = []
	var tex := Effects.radial_texture(Color(1, 1, 1, 1), Color(1, 1, 1, 0), 0.5)
	for c in [Color(0.74, 0.74, 0.73), Color(0.66, 0.67, 0.66), Color(0.58, 0.59, 0.59), Color(0.5, 0.51, 0.51)]:
		var m := StandardMaterial3D.new()
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_texture = tex
		m.albedo_color = Color(c.r, c.g, c.b, 0.0)
		m.proximity_fade_enabled = true
		m.proximity_fade_distance = 0.5
		m.disable_receive_shadows = true
		out.append(m)
	return out


func _spawn_smoke(pos: Vector3) -> void:
	var root := Node3D.new()
	add_child(root)
	root.global_position = pos
	var mats := _get_smoke_mats()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(pos.x * 1000.0) ^ int(pos.z * 1000.0)
	var puffs := []
	for i in 70:
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2.ONE * rng.randf_range(2.2, 3.4)
		mi.mesh = q
		mi.material_override = mats[i % mats.size()]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * SMOKE_RADIUS * 0.8
		var h := 0.6 + rng.randf() * SMOKE_HEIGHT * (1.0 - 0.4 * r / SMOKE_RADIUS)
		# Niższe kłęby są ciemniejsze (dym jak w CS ma cień u dołu).
		mi.material_override = mats[clampi(int((1.0 - h / (SMOKE_HEIGHT + 0.6)) * 4.0 + rng.randf() * 1.2), 0, mats.size() - 1)]
		root.add_child(mi)
		puffs.append([mi, Vector3(cos(a) * r, h, sin(a) * r), rng.randf_range(0.0, TAU)])
	_smokes.append({"pos": pos, "center": pos + Vector3(0, SMOKE_HEIGHT * 0.45, 0), "t": 0.0, "root": root,
		"mats": mats, "puffs": puffs})
	Sfx.play_3d("smoke_pop", pos, 0.0, 10.0)


func _process(delta: float) -> void:
	var i := 0
	while i < _smokes.size():
		var s: Dictionary = _smokes[i]
		s["t"] = float(s["t"]) + delta
		var t: float = s["t"]
		if t >= SMOKE_TIME:
			(s["root"] as Node).queue_free()
			_smokes.remove_at(i)
			continue
		var grow := ease(clampf(t / 1.8, 0.0, 1.0), 0.4)
		var alpha := clampf(t / 0.5, 0.0, 1.0) * clampf((SMOKE_TIME - t) / SMOKE_FADE, 0.0, 1.0)
		for m in s["mats"]:
			(m as StandardMaterial3D).albedo_color.a = alpha
		for p in s["puffs"]:
			var mi: MeshInstance3D = p[0]
			var target: Vector3 = p[1]
			var ph: float = p[2]
			mi.position = target * Vector3(grow, lerpf(0.4, 1.0, grow), grow) + Vector3(sin(t * 0.3 + ph), 0.0, cos(t * 0.27 + ph)) * 0.12
		i += 1


func _smoke_strength(s: Dictionary) -> float:
	var t: float = s["t"]
	return clampf((t - 0.4) / 1.2, 0.0, 1.0) * clampf((SMOKE_TIME - t) / (SMOKE_FADE * 0.7), 0.0, 1.0)


## Dym zasłania widok między punktami (dla botów).
func blocks_sight(from: Vector3, to: Vector3) -> bool:
	var k := Vector3(1.0, SMOKE_RADIUS / (SMOKE_HEIGHT * 0.62), 1.0)
	for s in _smokes:
		if _smoke_strength(s) < 0.6:
			continue
		var c: Vector3 = s["center"]
		var r := SMOKE_RADIUS * 0.85
		if ((from - c) * k).length() < r or ((to - c) * k).length() < r:
			return true
		if not Geometry3D.segment_intersects_sphere(from * k, to * k, c * k, r).is_empty():
			return true
	return false


## Gęstość dymu w punkcie (0..1), np. dla kamery w środku chmury.
func smoke_density(p: Vector3) -> float:
	var k := Vector3(1.0, SMOKE_RADIUS / (SMOKE_HEIGHT * 0.62), 1.0)
	var best := 0.0
	for s in _smokes:
		var d := ((p - (s["center"] as Vector3)) * k).length() / SMOKE_RADIUS
		best = maxf(best, clampf((1.0 - d) / 0.35, 0.0, 1.0) * _smoke_strength(s))
	return best
