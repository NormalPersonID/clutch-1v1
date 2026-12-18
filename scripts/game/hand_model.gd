class_name HandModel
extends Node3D
## Dłoń w rękawiczce z ruchomymi palcami (3 człony na palec, kciuk osobno).
## Układ dłoni: palce wyprostowane wskazują -Z, wnętrze dłoni patrzy w -Y,
## nadgarstek jest po stronie +Z. W prawej dłoni kciuk jest po stronie -X, w lewej po +X.

## [x (prawa dłoń), z początku palca, długości członów, promień]
const FINGERS := [
	[-0.0285, -0.041, [0.043, 0.026, 0.021], 0.0098],
	[-0.0095, -0.045, [0.047, 0.029, 0.022], 0.0101],
	[0.0095, -0.043, [0.044, 0.027, 0.021], 0.0097],
	[0.0275, -0.037, [0.036, 0.022, 0.019], 0.0088],
]
const THUMB_LEN := [0.036, 0.03, 0.025]

## Gotowe ułożenia palców. curl: zgięcie 0..1 dla palców (wskazujący, środkowy, serdeczny, mały),
## index: opcjonalne kąty członów palca wskazującego (np. palec na spuście),
## thumb: [obrót do środka dłoni, opuszczenie, zgięcie] w stopniach.
const POSES := {
	"open": {"curl": [0.08, 0.08, 0.1, 0.12], "thumb": [10.0, 5.0, 5.0]},
	"rifle_grip": {"curl": [0.0, 0.92, 0.95, 0.98], "index": [28.0, 52.0, 22.0], "thumb": [38.0, 34.0, 32.0]},
	"pistol_grip": {"curl": [0.0, 0.9, 0.94, 0.96], "index": [24.0, 48.0, 20.0], "thumb": [30.0, 24.0, 18.0]},
	"handguard": {"curl": [0.62, 0.7, 0.74, 0.78], "thumb": [24.0, 10.0, 14.0]},
	"support": {"curl": [0.72, 0.78, 0.8, 0.82], "thumb": [16.0, 4.0, 10.0]},
	"mag": {"curl": [0.55, 0.6, 0.64, 0.66], "thumb": [34.0, 18.0, 22.0]},
	"pinch": {"curl": [0.55, 0.62, 0.75, 0.85], "thumb": [44.0, 30.0, 26.0]},
	"fist": {"curl": [0.96, 1.0, 1.0, 1.0], "thumb": [50.0, 34.0, 34.0]},
	# Karambit: palec wskazujący w pierścieniu (zostaje zgięty nawet przy obracaniu noża), reszta owija rękojeść.
	"karambit": {"curl": [0.9, 0.85, 0.87, 0.9], "fingers": [[96.0, 72.0, 44.0], [64.0, 84.0, 52.0], [66.0, 86.0, 54.0], [70.0, 88.0, 56.0]],
		"thumb": [120.0, 44.0, 36.0, 85.0], "keep_index": true},
	"relaxed": {"curl": [0.35, 0.42, 0.48, 0.55], "thumb": [18.0, 10.0, 12.0]},
}

var is_left := false
var _fingers: Array = []
var _thumb: Array = []
var _pose_a: Dictionary = POSES["open"]
var _pose_b: Dictionary = POSES["open"]
var _blend := 0.0
var _open := 0.0


func build(left: bool, glove: Material, cuff: Material, low_detail := false, knuckles: Material = null) -> void:
	is_left = left
	var s := -1.0 if left else 1.0
	var seg := 6 if low_detail else 10
	# Śródręcze, kłykcie i poduszka kciuka.
	MeshKit.inst(self, MeshKit.rbox(Vector3(0.08, 0.03, 0.086), 0.012), glove, Vector3(0, 0, -0.002))
	MeshKit.inst(self, MeshKit.ellipsoid(Vector3(0.04, 0.012, 0.03), seg + 4), glove, Vector3(0.0, 0.011, -0.03))
	MeshKit.inst(self, MeshKit.ellipsoid(Vector3(0.017, 0.014, 0.032), seg + 4), glove, Vector3(-0.026 * s, -0.012, 0.01), Vector3(0, -14 * s, 0))
	if knuckles and not low_detail:
		# Twarda osłona kłykci: cienka płytka i cztery wypukłości nad palcami.
		MeshKit.inst(self, MeshKit.rbox(Vector3(0.066, 0.007, 0.022), 0.0034), knuckles, Vector3(0.0, 0.0175, -0.033))
		for f in FINGERS:
			MeshKit.inst(self, MeshKit.ellipsoid(Vector3(0.0085, 0.0045, 0.0085), seg), knuckles, Vector3(float(f[0]) * s, 0.021, -0.036))
	# Mankiet rękawicy.
	MeshKit.inst(self, MeshKit.tube(0.037, 0.03, 0.075, seg + 4), cuff, Vector3.ZERO, Vector3.ZERO, Vector3(1.0, 0.72, 1.0))
	if not low_detail:
		MeshKit.inst(self, MeshKit.rbox(Vector3(0.05, 0.012, 0.03), 0.004), cuff, Vector3(0.0, 0.028, 0.055))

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
			var rr := r * (1.0 - 0.07 * i)
			MeshKit.inst(j, MeshKit.capsule(rr, rr * 0.93, float(lens[i]) - rr * 0.6, seg), glove)
			chain.append(j)
			parent = j
		_fingers.append(chain)

	var tparent: Node3D = self
	for i in 3:
		var j := Node3D.new()
		if i == 0:
			j.position = Vector3(-0.03 * s, -0.008, 0.022)
		else:
			j.position = Vector3(0, 0, -float(THUMB_LEN[i - 1]))
		tparent.add_child(j)
		var tr := 0.0115 - 0.0012 * i
		MeshKit.inst(j, MeshKit.capsule(tr, tr * 0.92, float(THUMB_LEN[i]) - tr * 0.5, seg), glove)
		_thumb.append(j)
		tparent = j
	_apply()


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
	var spread := [-5.0, -1.5, 2.0, 7.0]
	for i in 4:
		var ang := _finger_angles(_pose_a, i).lerp(_finger_angles(_pose_b, i), _blend)
		if not (i == 0 and _pose_a.get("keep_index", false)):
			ang = ang.lerp(Vector3(6.0, 6.0, 4.0), _open)
		var chain: Array = _fingers[i]
		for k in 3:
			var j: Node3D = chain[k]
			j.rotation_degrees = Vector3(-ang[k], (spread[i] * s if k == 0 else 0.0), 0.0)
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


## Punkt nadgarstka w układzie dłoni (tu zaczyna się przedramię).
static func wrist_local() -> Vector3:
	return Vector3(0.0, 0.002, 0.06)
