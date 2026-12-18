class_name Showcase
extends RefCounted
## Tryb deweloperski: zrzuty ekranu modeli postaci i klatek animacji z pierwszej osoby.
## Uruchamiany opcją "--shotset=models" albo "--shotset=vm" razem z "--shots=FOLDER".

static func save(main: Node, path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := main.get_viewport().get_texture().get_image()
	img.save_png(path)
	print("[SHOT] ", path)


static func wait(main: Node, frames: int) -> void:
	for i in frames:
		await main.get_tree().process_frame


# --- Postacie ----------------------------------------------------------------------

static func models(main: Node, dir: String) -> void:
	var root := Node3D.new()
	main.add_child(root)
	var map := GameMap.new()
	root.add_child(map)
	var cam := Camera3D.new()
	cam.fov = 40
	root.add_child(cam)
	cam.current = true
	var base := Vector3(-21, 0, 0)
	var ct_h := Node3D.new()
	root.add_child(ct_h)
	var t_h := Node3D.new()
	root.add_child(t_h)
	ct_h.position = base + Vector3(0, 0, -0.6)
	t_h.position = base + Vector3(0, 0, 0.6)
	var ct := PlayerModel.new()
	ct_h.add_child(ct)
	ct.build(0, null)
	ct.set_weapon("ak47")
	var t := PlayerModel.new()
	t_h.add_child(t)
	t.build(1, null)
	t.set_weapon("ak47")
	var poses := [
		["models_front", 0.0, "ak47", 0.0, Vector3.ZERO, false],
		["models_side", 90.0, "ak47", 0.0, Vector3.ZERO, false],
		["models_back", 180.0, "ak47", 0.0, Vector3.ZERO, false],
		["models_pistol", 35.0, "p2000", 0.0, Vector3.ZERO, false],
		["models_knife", 35.0, "knife", 0.0, Vector3.ZERO, false],
		["models_run", 70.0, "ak47", 0.0, Vector3(0, 0, -5.0), false],
		["models_crouch", 50.0, "ak47", 1.0, Vector3.ZERO, false],
		["models_dead", 60.0, "ak47", 0.0, Vector3.ZERO, true],
	]
	for p in poses:
		var yaw_deg: float = p[1]
		for m in [ct, t]:
			(m as PlayerModel).set_dead(false)
			(m as PlayerModel).set_weapon(p[2])
		ct_h.rotation_degrees.y = yaw_deg - 90.0
		t_h.rotation_degrees.y = yaw_deg - 90.0
		if p[5]:
			ct.set_dead(true, Vector3.BACK)
			t.set_dead(true, Vector3(0.6, 0, 0.8))
		for i in 40:
			for m in [ct, t]:
				(m as PlayerModel).animate(1.0 / 30.0, p[4], true, p[3], -0.05)
			if p[4] != Vector3.ZERO and i == 33:
				break
			await main.get_tree().process_frame
		var target := base + Vector3(0, 0.95 if not p[5] else 0.35, 0)
		var eye := base + Vector3(4.2, 1.25 if not p[5] else 2.2, 0)
		cam.global_transform = Transform3D(Basis.looking_at(target - eye, Vector3.UP), eye)
		await wait(main, 2)
		await save(main, "%s/%s.png" % [dir, p[0]])
	# Zbliżenie na głowy.
	for m in [ct, t]:
		(m as PlayerModel).set_dead(false)
		(m as PlayerModel).set_weapon("ak47")
		(m as PlayerModel).animate(0.1, Vector3.ZERO, true, 0.0, 0.0)
	ct_h.rotation_degrees.y = -120
	t_h.rotation_degrees.y = -120
	var head_eye := base + Vector3(1.3, 1.62, 0)
	cam.global_transform = Transform3D(Basis.looking_at(base + Vector3(0, 1.5, 0) - head_eye, Vector3.UP), head_eye)
	await wait(main, 2)
	await save(main, "%s/models_heads.png" % dir)
	root.queue_free()


# --- Widok z pierwszej osoby ------------------------------------------------------------

static func viewmodel(main: Node, dir: String, game: Node) -> void:
	var me: Player = game.local_player
	var bot: Player = game.get_opponent(me.peer_id)
	bot.brain = null
	bot.input = Player.PInput.new()
	await main.get_tree().create_timer(4.0).timeout
	me.global_position = Vector3(-15, 0, 9)
	me.yaw = -PI / 2 - 0.35
	me.pitch = -0.08
	me.reset_physics_interpolation()
	await main.get_tree().create_timer(0.3).timeout
	var vm: Viewmodel = me.viewmodel
	var shots := [
		["ak47", "", 0.0, 1.0], ["ak47", "draw", 0.3, 1.0],
		["ak47", "inspect", 0.25, 4.2], ["ak47", "inspect", 0.72, 4.2],
		["ak47", "reload", 0.3, 2.43], ["ak47", "reload", 0.58, 2.43], ["ak47", "reload", 0.79, 2.43],
		["p2000", "", 0.0, 1.0], ["p2000", "inspect", 0.3, 3.4], ["p2000", "inspect", 0.72, 3.4],
		["p2000", "reload", 0.2, 2.2], ["p2000", "reload", 0.6, 2.2],
		["knife", "", 0.0, 1.0], ["knife", "draw", 0.15, 1.0], ["knife", "draw", 0.4, 1.0], ["knife", "draw", 0.7, 1.0],
		["knife", "inspect", 0.1, 4.4], ["knife", "inspect", 0.25, 4.4], ["knife", "inspect", 0.4, 4.4],
		["knife", "inspect", 0.56, 4.4], ["knife", "inspect", 0.7, 4.4], ["knife", "inspect", 0.88, 4.4],
		["knife", "slash_a", 0.2, 0.42], ["knife", "slash_a", 0.38, 0.42], ["knife", "slash_a", 0.6, 0.42],
		["knife", "slash_b", 0.2, 0.42], ["knife", "slash_b", 0.4, 0.42], ["knife", "slash_b", 0.6, 0.42],
		["knife", "stab", 0.25, 0.75], ["knife", "stab", 0.45, 0.75], ["knife", "stab", 0.65, 0.75],
	]
	var slots := {"ak47": 1, "p2000": 2, "knife": 3}
	# "--shotfilter=knife" ogranicza zrzuty do jednej broni (szybsze poprawki).
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shotfilter="):
			only = a.get_slice("=", 1)
	Engine.time_scale = 0.0
	var n := 0
	for s in shots:
		var id: String = s[0]
		n += 1
		if only != "" and id != only:
			continue
		if me.weapon_id != id:
			me.switch_to(slots[id])
		if s[1] == "":
			vm._stop_anim()
		else:
			vm._play(s[1], s[3])
			vm._anim_t = float(s[2]) * float(s[3])
		await wait(main, 3)
		var label: String = s[1] if s[1] != "" else "idle"
		await save(main, "%s/vm_%02d_%s_%s_%d.png" % [dir, n, id, label, int(float(s[2]) * 100.0)])
	# Widok z boku na broń i dłonie (do sprawdzenia chwytu).
	var side_cam := Camera3D.new()
	side_cam.fov = 35
	side_cam.near = 0.01
	main.add_child(side_cam)
	for id in ["ak47", "p2000", "knife"]:
		if only != "" and id != only:
			continue
		me.switch_to(slots[id])
		vm._stop_anim()
		await wait(main, 2)
		var center: Vector3 = vm.model.global_position
		for view in [["right", Vector3(0.5, 0.05, 0.0)], ["left", Vector3(-0.5, 0.05, -0.05)], ["below", Vector3(0.25, -0.35, 0.1)]]:
			var off: Vector3 = me.camera.global_basis * (view[1] as Vector3)
			var eye := center + off
			side_cam.global_transform = Transform3D(Basis.looking_at(center - eye, Vector3.UP), eye)
			side_cam.current = true
			await wait(main, 2)
			await save(main, "%s/side_%s_%s.png" % [dir, id, view[0]])
		# Zbliżenia na prawą dłoń (układ kamery gracza: x w prawo, y w górę, -z przed siebie).
		var hc: Vector3 = vm._rhand.global_position
		var cb: Basis = me.camera.global_basis
		for view in [["top", Vector3(0.03, 0.2, 0.06), -cb.z], ["front", Vector3(-0.04, 0.03, -0.2), cb.y],
				["out", Vector3(0.2, 0.02, 0.02), cb.y], ["in", Vector3(-0.2, 0.03, 0.0), cb.y],
				["under", Vector3(0.02, -0.2, -0.05), -cb.z]]:
			var eye2: Vector3 = hc + cb * ((view[1] as Vector3) * 0.6)
			side_cam.global_transform = Transform3D(Basis.looking_at(hc - eye2, view[2]), eye2)
			side_cam.current = true
			await wait(main, 2)
			await save(main, "%s/hand_%s_%s.png" % [dir, id, view[0]])
	me.camera.current = true
	Engine.time_scale = 1.0
