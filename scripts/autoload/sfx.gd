extends Node
## Dźwięki generowane w kodzie (bez plików audio). W etapie 3 zostaną zastąpione nagraniami.

const RATE := 22050

var streams := {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.seed = 1337
	streams["ak47_shot"] = _gunshot(0.55, 0.075, 85.0, 0.9, 0.55)
	streams["p2000_shot"] = _gunshot(0.35, 0.045, 130.0, 0.75, 0.7)
	streams["m4a4_shot"] = _gunshot(0.5, 0.06, 100.0, 0.85, 0.72)
	streams["glock_shot"] = _gunshot(0.3, 0.04, 155.0, 0.72, 0.8)
	streams["deagle_shot"] = _gunshot(0.7, 0.09, 66.0, 1.0, 0.62)
	streams["awp_shot"] = _gunshot(1.1, 0.12, 50.0, 1.05, 0.64)
	streams["awp_bolt_up"] = _click(0.06, 1700.0, 0.7)
	streams["awp_bolt_back"] = _click(0.09, 1050.0, 0.9)
	streams["awp_bolt_fwd"] = _click(0.08, 1900.0, 1.0)
	streams["zoom"] = _click(0.05, 3200.0, 0.4)
	streams["pin"] = _tink(2900.0, 0.09, 0.5)
	streams["throw"] = _whoosh(0.26)
	streams["nade_bounce"] = _tink(2300.0, 0.05, 0.6)
	streams["explode"] = _explosion(1.9)
	streams["flashbang"] = _bang(1.2)
	streams["flash_ring"] = _ring(3.2)
	streams["smoke_pop"] = _hiss(2.6)
	streams["buy"] = _beeps([1320.0, 1760.0], 0.045)
	streams["shell"] = _tink(4300.0, 0.03, 0.35)
	streams["knife_swing"] = _whoosh(0.22)
	streams["knife_stab"] = _whoosh(0.32)
	streams["knife_hit"] = _thud(0.16, 140.0, 0.6)
	streams["hit_body"] = _thud(0.12, 110.0, 0.8)
	streams["headshot"] = _dink()
	streams["headshot_flesh"] = _thud(0.14, 220.0, 1.0)
	streams["land"] = _thud(0.16, 70.0, 0.5)
	streams["dry_fire"] = _click(0.05, 2600.0, 0.6)
	streams["reload_out"] = _click(0.08, 1500.0, 0.8)
	streams["reload_in"] = _click(0.09, 1100.0, 1.0)
	streams["draw"] = _click(0.07, 1900.0, 0.5)
	streams["bolt_back"] = _click(0.08, 1250.0, 0.85)
	streams["bolt_fwd"] = _click(0.07, 2100.0, 1.0)
	streams["cloth"] = _whoosh(0.2)
	streams["round_start"] = _beeps([880.0, 1320.0], 0.12)
	streams["round_win"] = _beeps([660.0, 880.0, 1320.0], 0.13)
	streams["round_lose"] = _beeps([660.0, 495.0, 330.0], 0.15)
	streams["hurt"] = _thud(0.2, 60.0, 0.9)
	for i in 4:
		streams["step_%d" % i] = _step()


# --- Odtwarzanie -------------------------------------------------------------

func play_2d(sound: String, volume_db := 0.0, pitch := 1.0) -> void:
	if not streams.has(sound):
		return
	var p := AudioStreamPlayer.new()
	p.stream = streams[sound]
	p.volume_db = volume_db
	p.pitch_scale = pitch
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func play_3d(sound: String, pos: Vector3, volume_db := 0.0, unit_size := 10.0, pitch := 1.0) -> void:
	if not streams.has(sound):
		return
	var scene := get_tree().current_scene
	if scene == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = streams[sound]
	p.volume_db = volume_db
	p.unit_size = unit_size
	p.max_distance = 90.0
	p.pitch_scale = pitch
	p.attenuation_filter_cutoff_hz = 9000.0
	scene.add_child(p)
	p.global_position = pos
	p.finished.connect(p.queue_free)
	p.play()


func random_step() -> String:
	return "step_%d" % _rng.randi_range(0, 3)


# --- Synteza -----------------------------------------------------------------

func _make(samples: PackedFloat32Array) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(samples.size() * 2)
	for i in samples.size():
		var v := clampf(samples[i], -1.0, 1.0)
		data.encode_s16(i * 2, int(v * 32000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.stereo = false
	s.data = data
	return s


func _gunshot(length: float, tau: float, thump_hz: float, gain: float, brightness: float) -> AudioStreamWAV:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var lp2 := 0.0
	for i in n:
		var t := float(i) / RATE
		var noise := _rng.randf_range(-1.0, 1.0)
		# Filtr dolnoprzepustowy, który z czasem robi się ciemniejszy (huk -> pogłos).
		var k := clampf(brightness * exp(-t * 9.0) + 0.04, 0.02, 0.95)
		lp += (noise - lp) * k
		lp2 += (lp - lp2) * 0.35
		var env := exp(-t / tau) + 0.22 * exp(-t / (tau * 4.0))
		var attack := clampf(t / 0.0015, 0.0, 1.0)
		var thump := sin(TAU * thump_hz * t * (1.0 - t * 0.8)) * exp(-t / 0.045) * 0.9
		var crack := noise * exp(-t / 0.006) * 0.6
		out[i] = tanh((lp2 * 2.4 * env + thump + crack) * attack * gain * 1.6)
	return _make(out)


func _whoosh(length: float) -> AudioStreamWAV:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var hp_prev := 0.0
	for i in n:
		var t := float(i) / length / RATE
		var noise := _rng.randf_range(-1.0, 1.0)
		var k := 0.05 + 0.3 * sin(PI * t)
		lp += (noise - lp) * k
		var hp := lp - hp_prev * 0.6
		hp_prev = lp
		out[i] = hp * sin(PI * t) * 0.8
	return _make(out)


func _thud(length: float, freq: float, gain: float) -> AudioStreamWAV:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		var noise := _rng.randf_range(-1.0, 1.0)
		lp += (noise - lp) * 0.15
		var body := sin(TAU * freq * t * (1.0 - t * 1.5)) * exp(-t / (length * 0.3))
		out[i] = tanh((body * 0.9 + lp * exp(-t / 0.02) * 1.5) * gain)
	return _make(out)


func _dink() -> AudioStreamWAV:
	var n := int(0.45 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var ring := sin(TAU * 2350.0 * t) * 0.5 + sin(TAU * 3520.0 * t) * 0.3 + sin(TAU * 5210.0 * t) * 0.2
		var noise := _rng.randf_range(-1.0, 1.0) * exp(-t / 0.004)
		out[i] = (ring * exp(-t / 0.11) + noise * 0.5) * 0.8
	return _make(out)


func _click(length: float, freq: float, gain: float) -> AudioStreamWAV:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var noise := _rng.randf_range(-1.0, 1.0)
		var tone := sin(TAU * freq * t) * exp(-t / 0.012)
		var tone2 := sin(TAU * freq * 0.5 * t) * exp(-(t - 0.03) * (t - 0.03) / 0.00002) * 0.6
		out[i] = (noise * exp(-t / 0.003) * 0.7 + tone * 0.6 + tone2) * gain
	return _make(out)


func _step() -> AudioStreamWAV:
	var n := int(0.16 * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var second := _rng.randf_range(0.035, 0.06)
	var k := _rng.randf_range(0.08, 0.16)
	for i in n:
		var t := float(i) / RATE
		var noise := _rng.randf_range(-1.0, 1.0)
		lp += (noise - lp) * k
		var env := exp(-t / 0.018) + 0.7 * exp(-maxf(t - second, 0.0) / 0.02) * float(t > second)
		var thump := sin(TAU * 75.0 * t) * exp(-t / 0.03) * 0.5
		out[i] = tanh((lp * 3.0 * env + thump) * 0.9)
	return _make(out)


func _beeps(freqs: Array, each: float) -> AudioStreamWAV:
	var n := int(each * freqs.size() * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var idx := mini(int(t / each), freqs.size() - 1)
		var lt := t - idx * each
		var env := clampf(lt / 0.005, 0.0, 1.0) * clampf((each - lt) / 0.03, 0.0, 1.0)
		out[i] = sin(TAU * float(freqs[idx]) * t) * env * 0.35
	return _make(out)


## Metaliczne brzęknięcie (zawleczka, odbicie granatu).
func _tink(freq: float, decay: float, gain: float) -> AudioStreamWAV:
	var n := int((decay * 6.0 + 0.02) * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var ring := sin(TAU * freq * t) * 0.55 + sin(TAU * freq * 1.47 * t) * 0.3 + sin(TAU * freq * 2.21 * t) * 0.15
		var noise := _rng.randf_range(-1.0, 1.0) * exp(-t / 0.002)
		out[i] = (ring * exp(-t / decay) + noise * 0.4) * gain
	return _make(out)


## Wybuch: uderzenie, niski pomruk i długi pogłos.
func _explosion(length: float) -> AudioStreamWAV:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	var lp2 := 0.0
	for i in n:
		var t := float(i) / RATE
		var noise := _rng.randf_range(-1.0, 1.0)
		var k := clampf(0.5 * exp(-t * 4.0) + 0.02, 0.01, 0.9)
		lp += (noise - lp) * k
		lp2 += (lp - lp2) * 0.2
		var env := exp(-t / 0.18) + 0.35 * exp(-t / 0.7)
		var boom := sin(TAU * 42.0 * t * (1.0 - t * 0.3)) * exp(-t / 0.25)
		var crack := noise * exp(-t / 0.012)
		out[i] = tanh((lp2 * 3.2 * env + boom * 1.1 + crack * 0.8) * 1.4)
	return _make(out)


## Huk granatu błyskowego: ostry trzask z wysokim dzwonieniem.
func _bang(length: float) -> AudioStreamWAV:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var lp := 0.0
	for i in n:
		var t := float(i) / RATE
		var noise := _rng.randf_range(-1.0, 1.0)
		lp += (noise - lp) * 0.45
		var crack := lp * (exp(-t / 0.05) + 0.25 * exp(-t / 0.35))
		var thump := sin(TAU * 90.0 * t) * exp(-t / 0.06)
		out[i] = tanh((crack * 2.2 + thump) * 1.3)
	return _make(out)


## Pisk w uszach po oślepieniu.
func _ring(length: float) -> AudioStreamWAV:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / RATE
		var env := clampf(t / 0.05, 0.0, 1.0) * clampf((length - t) / (length * 0.75), 0.0, 1.0)
		out[i] = (sin(TAU * 3400.0 * t) * 0.6 + sin(TAU * 3420.0 * t) * 0.4) * env * 0.35
	return _make(out)


## Syk wydobywającego się dymu.
func _hiss(length: float) -> AudioStreamWAV:
	var n := int(length * RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var prev := 0.0
	for i in n:
		var t := float(i) / RATE
		var noise := _rng.randf_range(-1.0, 1.0)
		var hp := noise - prev * 0.9
		prev = noise
		var env := clampf(t / 0.08, 0.0, 1.0) * exp(-t / (length * 0.45))
		var pop := sin(TAU * 120.0 * t) * exp(-t / 0.03)
		out[i] = (hp * 0.35 * env + pop * 0.6)
	return _make(out)
