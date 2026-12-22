extends Node
## Główny węzeł: przełącza między menu a meczem.
##
## Opcje do testów automatycznych (po "--" w linii poleceń):
##   --autotest-practice    mecz: bot kontra bot na jednym komputerze
##   --autotest-host        host w sieci lokalnej sterowany przez bota
##   --autotest-join        klient łączący się z 127.0.0.1, sterowany przez bota
##   --map=port             mapa dla treningu i hosta (domyślnie "dust")

var menu: Control = null
var game: Game = null
var _autotest := ""


func _ready() -> void:
	Net.session_ready.connect(_on_session_ready)
	Net.session_ended.connect(_on_session_ended)
	SteamService.invite_received.connect(_on_invite)
	SteamService.lobby_invite_received.connect(_on_lobby_invite)
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--autotest-"):
			_autotest = a.trim_prefix("--autotest-")
		elif a.begins_with("--map="):
			Net.map_id = a.trim_prefix("--map=")
	_show_menu("")
	match _autotest:
		"practice":
			Net.start_practice()
		"host":
			Net.host_lan()
		"join":
			await get_tree().create_timer(1.0).timeout
			Net.join_lan("127.0.0.1")
	if _autotest != "":
		get_tree().create_timer(240.0).timeout.connect(func():
			print("[TEST] BŁĄD – przekroczono czas testu")
			get_tree().quit(2))
	var invite := SteamService.take_pending_invite()
	if invite != 0:
		menu.show_joining()
		Net.join_steam_lobby(invite)
	var shot_set := ""
	for a in args:
		if a.begins_with("--shotset="):
			shot_set = a.trim_prefix("--shotset=")
		if a.begins_with("--devscript="):
			_run_devscript(a.trim_prefix("--devscript="))
			return
	for a in args:
		if a.begins_with("--shots="):
			var dir := a.trim_prefix("--shots=")
			match shot_set:
				"models":
					_showcase_models(dir)
				"vm":
					_showcase_vm(dir)
				_:
					_take_screenshots(dir)


## Tryb deweloperski: uruchamia skrypt z metodą run(main) (np. podgląd viewmodelu) i zamyka grę.
func _run_devscript(path: String) -> void:
	if menu:
		remove_child(menu)
		menu.queue_free()
		menu = null
	var script := load(path) as GDScript
	if script == null:
		get_tree().quit(1)
		return
	var dev: Node = script.new()
	add_child(dev)
	await dev.run(self)
	get_tree().quit(0)


func _showcase_models(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	if menu:
		remove_child(menu)
		menu.queue_free()
		menu = null
	await get_tree().create_timer(1.0).timeout
	await Showcase.models(self, dir)
	get_tree().quit(0)


func _showcase_vm(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	await get_tree().create_timer(1.0).timeout
	Net.start_practice()
	await get_tree().create_timer(0.5).timeout
	await Showcase.viewmodel(self, dir, game)
	get_tree().quit(0)


## Tryb deweloperski: robi serię zrzutów ekranu (menu, gra) i zamyka grę.
func _take_screenshots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	await get_tree().create_timer(3.0).timeout
	await _save_shot(dir + "/01_menu.png")
	Net.start_practice()
	await get_tree().create_timer(0.5).timeout
	var me: Player = game.local_player
	var bot: Player = game.get_opponent(me.peer_id)
	bot.brain = null
	bot.input = Player.PInput.new()
	await get_tree().create_timer(4.5).timeout
	await _save_shot(dir + "/02_spawn.png")
	me.global_position = Vector3(5, 0, -7)
	me.yaw = -PI / 2
	me.pitch = -0.05
	bot.global_position = Vector3(10, 0, -7.5)
	bot.yaw = PI / 2 + 0.4
	me.reset_physics_interpolation()
	await get_tree().create_timer(1.5).timeout
	await _save_shot(dir + "/03_enemy.png")
	bot.crouch_amount = 1.0
	bot.pitch = 0.4
	bot.switch_to(2)
	me.switch_to(2)
	await get_tree().create_timer(1.6).timeout
	await _save_shot(dir + "/04_pistol_crouch.png")
	me.switch_to(3)
	me.global_position = Vector3(-15, 0, 9)
	me.yaw = -PI / 2 - 0.5
	me.reset_physics_interpolation()
	await get_tree().create_timer(1.2).timeout
	await _save_shot(dir + "/05_knife_lane.png")
	Input.action_press("scoreboard")
	await get_tree().create_timer(0.6).timeout
	await _save_shot(dir + "/06_scoreboard.png")
	Input.action_release("scoreboard")
	game.ui_blocking = true
	game.pause_menu.open()
	await get_tree().create_timer(0.6).timeout
	await _save_shot(dir + "/07_pause.png")
	get_tree().quit(0)


func _save_shot(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	print("[SHOT] ", path)


func _show_menu(message: String) -> void:
	if menu == null:
		menu = preload("res://scripts/ui/menu.gd").new()
		menu.name = "Menu"
		add_child(menu)
	if message != "":
		menu.show_message(message)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _on_session_ready() -> void:
	if game != null:
		return
	if menu != null:
		remove_child(menu)
		menu.queue_free()
		menu = null
	game = Game.new()
	game.name = "Game"
	game.practice = Net.mode == Net.Mode.PRACTICE
	game.autotest = _autotest != ""
	add_child(game)


func _on_session_ended(reason: String) -> void:
	var finished := game != null and game.state == Game.State.MATCH_END
	if game != null:
		remove_child(game)
		game.queue_free()
		game = null
	if _autotest != "":
		if finished:
			print("[TEST] OK – przeciwnik wyszedł po końcu meczu")
			get_tree().quit(0)
			return
		print("[TEST] BŁĄD – sesja zakończona: ", reason)
		get_tree().quit(1)
		return
	_show_menu(reason)


func _on_invite(lobby_id: int) -> void:
	# Zaproszenie ze Steama przyjęte w trakcie działania gry.
	if game != null:
		return
	if menu != null:
		menu.show_joining()
	Net.join_steam_lobby(lobby_id)


func _on_lobby_invite(inviter_id: int, lobby_id: int) -> void:
	# Znajomy kliknął u siebie „Zaproś”. W trakcie meczu nie przerywamy gry.
	if game != null or menu == null or lobby_id == 0:
		return
	if Net.mode == Net.Mode.STEAM_CLIENT:
		return
	menu.show_invite(SteamService.friend_name(inviter_id), lobby_id)


## Wywoływane z menu pauzy.
func leave_game() -> void:
	Net.leave()
	if game != null:
		remove_child(game)
		game.queue_free()
		game = null
	_show_menu("")
