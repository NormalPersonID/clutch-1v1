extends Node
## Ustawienia gracza zapisywane na dysku oraz przypisanie klawiszy.

signal changed

const PATH := "user://settings.cfg"

## Czułość myszy liczona tak samo jak w CS (stopnie = piksele * czułość * 0.022).
var sensitivity := 2.0
var volume := 0.8
var fullscreen := true
var vsync := true
var player_name := ""
var crosshair_color := Color(0.2, 1.0, 0.35)
## 0 = krzyżyk, 1 = krzyżyk z kropką, 2 = sama kropka.
var crosshair_style := 0
var crosshair_size := 1.0
## Celownik nie rozszerza się przy ruchu i strzelaniu (jak cl_crosshairstyle 4 w CS).
var crosshair_static := false
## Pole widzenia broni (jak viewmodel_fov w CS): mniejsze – broń większa i bliżej środka.
var viewmodel_fov := 54.0

const CROSSHAIR_COLORS := [
	["zielony", Color(0.2, 1.0, 0.35)], ["żółty", Color(1.0, 0.92, 0.2)], ["błękitny", Color(0.3, 0.9, 1.0)],
	["biały", Color(1, 1, 1)], ["różowy", Color(1.0, 0.4, 0.85)], ["czerwony", Color(1.0, 0.25, 0.2)],
]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	load_settings()
	apply()


func _setup_input() -> void:
	_bind_key("move_forward", KEY_W)
	_bind_key("move_back", KEY_S)
	_bind_key("move_left", KEY_A)
	_bind_key("move_right", KEY_D)
	_bind_key("jump", KEY_SPACE)
	_bind_key("crouch", KEY_CTRL)
	_bind_key("walk", KEY_SHIFT)
	_bind_key("reload", KEY_R)
	_bind_key("slot_1", KEY_1)
	_bind_key("slot_2", KEY_2)
	_bind_key("slot_3", KEY_3)
	_bind_key("slot_4", KEY_4)
	_bind_key("buy_menu", KEY_B)
	_bind_key("drop", KEY_G)
	_bind_key("use", KEY_E)
	_bind_key("last_weapon", KEY_Q)
	_bind_key("inspect", KEY_F)
	_bind_key("scoreboard", KEY_TAB)
	_bind_key("pause", KEY_ESCAPE)
	_bind_mouse("fire", MOUSE_BUTTON_LEFT)
	_bind_mouse("fire2", MOUSE_BUTTON_RIGHT)
	_bind_mouse("next_weapon", MOUSE_BUTTON_WHEEL_DOWN)
	_bind_mouse("prev_weapon", MOUSE_BUTTON_WHEEL_UP)


func _bind_key(action: String, keycode: Key) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var ev := InputEventKey.new()
	ev.physical_keycode = keycode
	InputMap.action_add_event(action, ev)


func _bind_mouse(action: String, button: MouseButton) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action)
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	InputMap.action_add_event(action, ev)


func _input(event: InputEvent) -> void:
	# Alt+Enter przełącza pełny ekran.
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ENTER and event.alt_pressed:
			fullscreen = not fullscreen
			apply()
			save_settings()
			get_viewport().set_input_as_handled()


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	sensitivity = clampf(float(cfg.get_value("input", "sensitivity", sensitivity)), 0.05, 20.0)
	volume = clampf(float(cfg.get_value("audio", "volume", volume)), 0.0, 1.0)
	fullscreen = bool(cfg.get_value("video", "fullscreen", fullscreen))
	vsync = bool(cfg.get_value("video", "vsync", vsync))
	player_name = str(cfg.get_value("player", "name", player_name))
	crosshair_color = cfg.get_value("video", "crosshair_color", crosshair_color)
	crosshair_style = clampi(int(cfg.get_value("video", "crosshair_style", crosshair_style)), 0, 2)
	crosshair_size = clampf(float(cfg.get_value("video", "crosshair_size", crosshair_size)), 0.5, 2.5)
	crosshair_static = bool(cfg.get_value("video", "crosshair_static", crosshair_static))
	viewmodel_fov = clampf(float(cfg.get_value("video", "viewmodel_fov", viewmodel_fov)), 45.0, 68.0)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("input", "sensitivity", sensitivity)
	cfg.set_value("audio", "volume", volume)
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.set_value("video", "vsync", vsync)
	cfg.set_value("video", "crosshair_color", crosshair_color)
	cfg.set_value("video", "crosshair_style", crosshair_style)
	cfg.set_value("video", "crosshair_size", crosshair_size)
	cfg.set_value("video", "crosshair_static", crosshair_static)
	cfg.set_value("video", "viewmodel_fov", viewmodel_fov)
	cfg.set_value("player", "name", player_name)
	cfg.save(PATH)


func apply() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	Viewmodel.set_vm_fov(viewmodel_fov)
	if DisplayServer.get_name() == "headless":
		changed.emit()
		return
	var mode := DisplayServer.window_get_mode()
	if fullscreen and mode != DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif not fullscreen and mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_size(Vector2i(1600, 900))
		var screen := DisplayServer.screen_get_usable_rect()
		DisplayServer.window_set_position(screen.position + (screen.size - Vector2i(1600, 900)) / 2)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0 if vsync else 300
	changed.emit()


## Nick do gry LAN (przez Steam używamy nicku ze Steama).
func get_display_name() -> String:
	if SteamService.available and SteamService.persona != "":
		return SteamService.persona
	if player_name.strip_edges() != "":
		return player_name.strip_edges().substr(0, 24)
	return "Gracz"
