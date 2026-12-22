class_name HandModel
extends Node3D
## Dłoń w rękawiczce z ruchomymi palcami (3 człony na palec, kciuk osobno).
## Układ dłoni: palce wyprostowane wskazują -Z, wnętrze dłoni patrzy w -Y,
## nadgarstek jest po stronie +Z. W prawej dłoni kciuk jest po stronie -X, w lewej po +X.
## Śródręcze jest bryłą z przekrojów (węższe przy nadgarstku, kłykcie ułożone w łuk),
## palce są lekko spłaszczone, a nasada kciuka jest gruba jak prawdziwy mięsień kciuka.

## [x (prawa dłoń), z początku palca, długości członów, promień]
const FINGERS := [
	[-0.0272, -0.0405, [0.042, 0.025, 0.02], 0.0096],
	[-0.009, -0.0445, [0.046, 0.0275, 0.021], 0.0099],
	[0.009, -0.0425, [0.043, 0.026, 0.02], 0.0094],
	[0.0262, -0.0365, [0.035, 0.021, 0.018], 0.0084],
]
const THUMB_BASE := Vector3(-0.025, -0.009, 0.03)
const THUMB_LEN := [0.038, 0.03, 0.024]
const THUMB_R := [0.0132, 0.0107, 0.0097]
## Lekkie rozchylenie palców na boki (stopnie, w kolejności: wskazujący..mały).
const SPREAD := [-4.0, -1.0, 2.0, 6.0]

## Gotowe ułożenia palców. curl: zgięcie 0..1 dla palców (wskazujący, środkowy, serdeczny, mały),
## fingers: opcjonalne kąty członów każdego palca, index: kąty tylko palca wskazującego (np. na spuście),
## thumb: [odchylenie w stronę palców, opuszczenie do wnętrza dłoni, zgięcie, skręt (opcjonalnie)] w stopniach,
## spread: opcjonalne rozchylenie palców (nadpisuje SPREAD).
const POSES := {
	"open": {"curl": [0.08, 0.08, 0.1, 0.12], "thumb": [10.0, 5.0, 5.0]},
	"rifle_grip": {"curl": [0.0, 0.92, 0.95, 0.98], "fingers": [[18.4, 24.8, 71.2], [42.8, 86.1, 21.7], [60.0, 67.5, 58.5], [63.4, 45.8, 49.3]],
		"thumb": [38.0, 34.0, 32.0]},
	"pistol_grip": {"curl": [0.0, 0.9, 0.94, 0.96], "fingers": [[24.0, 48.0, 20.0], [72.4, 85.1, 17.2], [75.0, 69.9, 42.8], [66.0, 46.5, 58.5]],
		"thumb": [30.0, 24.0, 18.0]},
	"handguard": {"curl": [0.62, 0.7, 0.74, 0.78], "fingers": [[61.0, 11.6, 64.0], [83.4, 20.7, 45.9], [95.0, 18.4, 18.8], [95.0, 82.5, 46.5]],
		"thumb": [18.0, -6.0, 10.0, 20.0]},
	"support": {"curl": [0.72, 0.78, 0.8, 0.82], "fingers": [[84.4, 18.8, 2.4], [90.0, 0.0, 52.5], [95.0, 12.9, 1.2], [95.0, 53.5, 65.6]],
		"thumb": [64.9, 20.5, 40.7, 30.0]},
	"mag": {"curl": [0.55, 0.6, 0.64, 0.66], "fingers": [[9.4, 4.7, 3.2], [62.4, 67.5, 52.5], [93.4, 45.8, 35.2], [95.0, 85.1, 39.3]],
		"thumb": [13.2, -6.2, 24.5, 30.0]},
	"pinch": {"curl": [0.55, 0.62, 0.75, 0.85], "thumb": [44.0, 30.0, 26.0]},
	# Lewa dłoń na rączce zamka AK (nad komorą, palce owijają rączkę z przodu).
	"bolt_ak": {"curl": [0.55, 0.62, 0.75, 0.85], "fingers": [[95.0, 77.5, 18.2], [95.0, 41.5, 0.0], [91.0, 81.5, 75.0], [95.0, 32.9, 0.0]],
		"thumb": [42.0, 5.0, 64.0, 40.0]},
	"fist": {"curl": [0.96, 1.0, 1.0, 1.0], "thumb": [50.0, 34.0, 34.0]},
	# Lewa dłoń trzyma zawleczkę: palec wskazujący w pierścieniu, kciuk dociska, reszta zaciśnięta.
	"pin_pull": {"curl": [0.7, 0.92, 0.98, 1.0], "fingers": [[62.0, 70.0, 40.0], [74.0, 92.0, 58.0], [80.0, 96.0, 60.0], [84.0, 96.0, 60.0]],
		"thumb": [52.0, 30.0, 28.0, 40.0]},
	# Granat w prawej dłoni: palce obejmują korpus, kciuk na górze przy zapalniku.
	"grenade": {"curl": [0.55, 0.6, 0.64, 0.68], "fingers": [[38.0, 42.0, 30.0], [40.0, 46.0, 34.0], [44.0, 50.0, 36.0], [50.0, 54.0, 38.0]],
		"thumb": [58.0, 34.0, 22.0, 45.0]},
	# Lewa dłoń na zamku pistoletu od góry: palce po prawej stronie zamka, kciuk po lewej.
	"slide": {"curl": [0.6, 0.65, 0.68, 0.7], "fingers": [[48.0, 52.0, 26.0], [52.0, 56.0, 28.0], [56.0, 58.0, 30.0], [60.0, 58.0, 30.0]],
		"thumb": [30.0, 52.0, 8.0, 25.0]},
	# Prawa dłoń na gałce zamka AWP: kciuk i palec wskazujący chwytają gałkę.
	"bolt_r": {"curl": [0.5, 0.75, 0.85, 0.9], "fingers": [[42.0, 48.0, 30.0], [62.0, 72.0, 42.0], [78.0, 80.0, 46.0], [86.0, 82.0, 48.0]],
		"thumb": [40.0, 5.0, 10.0, 30.0]},
	# Karambit: palec wskazujący w pierścieniu (zostaje zgięty nawet przy obracaniu noża), reszta owija rękojeść.
	"karambit": {"curl": [0.9, 0.85, 0.87, 0.9], "fingers": [[96.0, 72.0, 44.0], [64.0, 84.0, 52.0], [66.0, 86.0, 54.0], [70.0, 88.0, 56.0]],
		"thumb": [120.0, 44.0, 36.0, 85.0], "keep_index": true},
	"relaxed": {"curl": [0.35, 0.42, 0.48, 0.55], "thumb": [18.0, 10.0, 12.0]},
	# Wolna lewa dłoń przy nożu (jak w CS): palce prawie proste, lekko ugięte i rozchylone.
	"loose": {"curl": [0.0, 0.0, 0.0, 0.0], "fingers": [[14.0, 16.0, 8.0], [12.0, 14.0, 8.0], [16.0, 18.0, 10.0], [22.0, 22.0, 12.0]],
		"thumb": [20.0, 24.0, 10.0, 40.0], "spread": [-7.0, -2.0, 3.0, 9.0]},
}

var is_left := false
var _fingers: Array = []
var _thumb: Array = []
var _pose_a: Dictionary = POSES["open"]
var _pose_b: Dictionary = POSES["open"]
var _blend := 0.0
var _open := 0.0


## glove – materiał rękawicy, cuff – mankiet, knuckles – twarda osłona kłykci (rękawice CT),
## skin – gdy podany, rękawica jest bez palców (jak u terrorystów w CS): końce palców są gołe.
func build(left: bool, glove: Material, cuff: Material, low_detail := false, knuckles: Material = null, skin: Material = null) -> void:
	is_left = left
	var s := -1.0 if left else 1.0
	var seg := 6 if low_detail else 12
	var ring_n := 12 if low_detail else 22
	var key := ("hand_l" if left else "hand_r") + ("_lo" if low_detail else "")
	# Śródręcze: przekroje od nadgarstka do kłykci.
	var palm := MeshKit.cached(key + "_palm", func():
		var rings := []
		for r in [
			[0.064, 0.0285, 0.0135, 0.0155, 0.0, 0.0, 0.0, 0.0],
			[0.048, 0.032, 0.0136, 0.0166, -0.001, 0.0, 0.0, 0.0],
			[0.025, 0.0375, 0.0136, 0.0166, -0.001, 0.0, 0.0, 0.0],
			[0.0, 0.041, 0.0134, 0.015, 0.0, 0.0, 0.0, 0.001],
			[-0.022, 0.0425, 0.013, 0.0135, 0.0, 0.0, 0.004, 0.002],
			[-0.036, 0.042, 0.0125, 0.0115, 0.0, 0.0005, 0.007, 0.003],
			[-0.045, 0.039, 0.0105, 0.0085, 0.0, 0.001, 0.009, 0.0035],
			[-0.05, 0.032, 0.0065, 0.0045, 0.0, 0.0015, 0.009, 0.0035],
			[-0.0525, 0.022, 0.002, 0.0015, 0.0, 0.0015, 0.007, 0.003],
		]:
			rings.append(_mirror(MeshKit.ring(r[0], r[1], r[2], r[3], Vector2(r[4], r[5]), 2.5, ring_n, r[6], r[7]), s))
		return MeshKit.loft(rings))
	MeshKit.inst(self, palm, glove)
	# Mięsień kciuka i krawędź dłoni po stronie małego palca.
	MeshKit.inst(self, MeshKit.ellipsoid(Vector3(0.0165, 0.0125, 0.03), seg + 4), glove, Vector3(-0.022 * s, -0.009, 0.018), Vector3(0, -12 * s, 0))
	MeshKit.inst(self, MeshKit.ellipsoid(Vector3(0.011, 0.011, 0.034), seg + 2), glove, Vector3(0.029 * s, -0.005, 0.012))
	if knuckles and not low_detail:
		# Twarda osłona kłykci: płytka wzdłuż łuku kłykci i cztery wypukłości nad palcami.
		var plate := MeshKit.cached(key + "_kplate", func():
			var rings := []
			for r in [[-0.022, 0.034, 0.0035], [-0.03, 0.037, 0.005], [-0.04, 0.036, 0.005], [-0.046, 0.032, 0.003]]:
				rings.append(_mirror(MeshKit.ring(r[0], r[1], r[2], r[2], Vector2(0.0, 0.0148), 2.2, ring_n, 0.008, 0.003), s))
			return MeshKit.loft(rings))
		MeshKit.inst(self, plate, knuckles)
		for f in FINGERS:
			var fx := float(f[0]) * s
			var xn := float(f[0]) / 0.042
			MeshKit.inst(self, MeshKit.ellipsoid(Vector3(0.0078, 0.0034, 0.0074), seg), knuckles,
				Vector3(fx, 0.0178, -0.037 + 0.008 * xn * xn + 0.003 * xn))
	# Mankiet rękawicy z paskiem na rzep.
	var cuff_mesh := MeshKit.cached(key + "_cuff", func():
		var rings := []
		for r in [[0.056, 0.0292, 0.0142, 0.016], [0.07, 0.0305, 0.0158, 0.0172], [0.092, 0.0315, 0.0168, 0.018], [0.1, 0.03, 0.016, 0.017]]:
			rings.append(_mirror(MeshKit.ring(r[0], r[1], r[2], r[3], Vector2.ZERO, 2.4, ring_n), s))
		return MeshKit.loft(rings))
	MeshKit.inst(self, cuff_mesh, cuff)
	if not low_detail:
		MeshKit.inst(self, MeshKit.rbox(Vector3(0.044, 0.006, 0.02), 0.0025), cuff, Vector3(0.002 * s, 0.0162, 0.074), Vector3(-4, 0, 0))

	var fingerless := skin != null and not low_detail
	for f in FINGERS:
		var chain: Array[Node3D] = []
		var parent: Node3D = self
		var lens: Array = f[2]
		var r: float = f[3]
		for i in 3:
			var j := Node3D.new()
			if i == 0:
				j.position = Vector3(float(f[0]) * s, 0.003, float(f[1]))
			else:
				j.position = Vector3(0, 0, -float(lens[i - 1]))
			parent.add_child(j)
			var rr := r * (1.0 - 0.075 * i)
			var r0 := rr * (1.06 if i == 0 else 1.0)
			var m: Material = skin if fingerless and i > 0 else glove
			MeshKit.inst(j, MeshKit.capsule(r0, rr * 0.93, float(lens[i]) - rr * 0.6, seg), m, Vector3.ZERO, Vector3.ZERO, Vector3(1.06, 0.9, 1.0))
			if fingerless and i == 0:
				# Brzeg rękawicy na palcu.
				MeshKit.inst(j, MeshKit.tube(rr * 1.08, -float(lens[0]) * 0.72, -float(lens[0]) * 0.58, seg), glove, Vector3.ZERO, Vector3.ZERO, Vector3(1.06, 0.9, 1.0))
			if fingerless and i == 2:
				_nail(j, rr, float(lens[2]))
			j.set_meta("cap", Vector2(float(lens[i]), rr))
			chain.append(j)
			parent = j
		_fingers.append(chain)

	var tparent: Node3D = self
	for i in 3:
		var j := Node3D.new()
		if i == 0:
			j.position = Vector3(THUMB_BASE.x * s, THUMB_BASE.y, THUMB_BASE.z)
		else:
			j.position = Vector3(0, 0, -float(THUMB_LEN[i - 1]))
		tparent.add_child(j)
		var tr: float = THUMB_R[i]
		var m: Material = skin if fingerless and i == 2 else glove
		var scl := Vector3(1.12, 0.92, 1.0) if i == 0 else Vector3(1.05, 0.92, 1.0)
		MeshKit.inst(j, MeshKit.capsule(tr, tr * 0.9, float(THUMB_LEN[i]) - tr * 0.5, seg), m, Vector3.ZERO, Vector3.ZERO, scl)
		if fingerless and i == 2:
			_nail(j, tr, float(THUMB_LEN[2]))
		j.set_meta("cap", Vector2(float(THUMB_LEN[i]), tr))
		_thumb.append(j)
		tparent = j
	_apply()


static func _mirror(pts: PackedVector3Array, s: float) -> PackedVector3Array:
	if s > 0.0:
		return pts
	var out := PackedVector3Array()
	for p in pts:
		out.append(Vector3(-p.x, p.y, p.z))
	return out


func _nail(j: Node3D, r: float, length: float) -> void:
	MeshKit.inst(j, MeshKit.ellipsoid(Vector3(r * 0.62, r * 0.2, r * 0.85), 10), WeaponModels.mat("nail"),
		Vector3(0, r * 0.8, -length + r * 1.1), Vector3(-6, 0, 0))


## Ustawia ułożenie dłoni od razu.
func set_pose(pose_name: String) -> void:
	_pose_a = POSES.get(pose_name, POSES["open"])
	_pose_b = _pose_a
	_blend = 0.0
	_apply()


## Płynne przejście między dwoma ułożeniami (w = 0 -> a, w = 1 -> b); open rozluźnia palce.
func blend_pose(a: String, b: String, w: float, open := 0.0) -> void:
	_pose_a = POSES.get(a, POSES["open"])
	_pose_b = POSES.get(b, POSES["open"])
	_blend = clampf(w, 0.0, 1.0)
	_open = clampf(open, 0.0, 1.0)
	_apply()


func set_open(amount: float) -> void:
	_open = clampf(amount, 0.0, 1.0)
	_apply()


func _finger_angles(pose: Dictionary, i: int) -> Vector3:
	if pose.has("fingers"):
		var f: Array = pose["fingers"][i]
		return Vector3(f[0], f[1], f[2])
	if i == 0 and pose.has("index"):
		var a: Array = pose["index"]
		return Vector3(a[0], a[1], a[2])
	var c: float = pose["curl"][i]
	return Vector3(c * 78.0, c * 96.0, c * 62.0)


func _apply() -> void:
	if _fingers.is_empty():
		return
	var s := -1.0 if is_left else 1.0
	var spread_a: Array = _pose_a.get("spread", SPREAD)
	var spread_b: Array = _pose_b.get("spread", SPREAD)
	for i in 4:
		var ang := _finger_angles(_pose_a, i).lerp(_finger_angles(_pose_b, i), _blend)
		if not (i == 0 and _pose_a.get("keep_index", false)):
			ang = ang.lerp(Vector3(6.0, 6.0, 4.0), _open)
		var spr := lerpf(float(spread_a[i]), float(spread_b[i]), _blend)
		var chain: Array = _fingers[i]
		for k in 3:
			var j: Node3D = chain[k]
			j.rotation_degrees = Vector3(-ang[k], (spr * s if k == 0 else 0.0), 0.0)
	var ta: Array = _pose_a["thumb"]
	var tb: Array = _pose_b["thumb"]
	var t := Vector3(ta[0], ta[1], ta[2]).lerp(Vector3(tb[0], tb[1], tb[2]), _blend)
	t = t.lerp(Vector3(5.0, 0.0, 0.0), _open)
	# Opcjonalny 4. parametr: skręt kciuka (domyślnie 30°).
	var roll := lerpf(float(ta[3]) if ta.size() > 3 else 30.0, float(tb[3]) if tb.size() > 3 else 30.0, _blend)
	roll = lerpf(roll, 30.0, _open)
	# Kciuk: najpierw odchylenie w stronę palców, potem w dół (do wnętrza dłoni) i zgięcie.
	(_thumb[0] as Node3D).rotation_degrees = Vector3(-t.y - 8.0, (52.0 - t.x) * s, -roll * s)
	(_thumb[1] as Node3D).rotation_degrees = Vector3(-t.z * 0.7, 0.0, 0.0)
	(_thumb[2] as Node3D).rotation_degrees = Vector3(-t.z, 0.0, 0.0)


## Człony palców i kciuka jako odcinki z promieniem (do sprawdzania przenikania).
## Zwraca listę [węzeł stawu, długość, promień].
func segments() -> Array:
	var out := []
	for chain in _fingers:
		for j in chain:
			var c: Vector2 = (j as Node3D).get_meta("cap")
			out.append([j, c.x, c.y])
	for j in _thumb:
		var c: Vector2 = (j as Node3D).get_meta("cap")
		out.append([j, c.x, c.y])
	return out


## Punkt nadgarstka w układzie dłoni (tu zaczyna się przedramię).
static func wrist_local() -> Vector3:
	return Vector3(0.0, 0.002, 0.075)
