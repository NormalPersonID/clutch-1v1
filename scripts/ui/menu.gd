extends Control
## Menu główne: tworzenie gry przez Steam, dołączanie kodem, trening z botem, LAN i ustawienia.

var _content: PanelContainer
var _status: Label
var _code_label: Label
var _code_hint: Label
var _invite_btn: Button
var _copy_btn: Button
var _friends_box: VBoxContainer
var _join_edit: LineEdit
var _ip_edit: LineEdit
var _name_edit: LineEdit
var _camera: Camera3D
var _cam_angle := 0.6
var _busy_label: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = UITheme.get_theme()

	# Tło: mapa z powoli krążącą kamerą.
	var map := GameMap.new()
	add_child(map)
	_camera = Camera3D.new()
	_camera.fov = 60
	add_child(_camera)
	_camera.current = true

	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.02, 0.03, 0.72)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	shade.offset_right = 600

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 80)
	margin.add_theme_constant_override("margin_top", 70)
	margin.add_theme_constant_override("margin_right", 80)
	margin.add_theme_constant_override("margin_bottom", 60)
	add_child(margin)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 60)
	margin.add_child(row)

	# Lewa kolumna.
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 440
	left.add_theme_constant_override("separation", 14)
	row.add_child(left)
	var title := UITheme.label("CLUTCH", 96, Color.WHITE)
	title.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	title.add_theme_constant_override("outline_size", 6)
	left.add_child(title)
	var sub := UITheme.label("1 v 1", 40, UITheme.ACCENT)
	left.add_child(sub)
	_status = UITheme.label(SteamService.init_message, 18, Color(0.6, 0.9, 0.6) if SteamService.available else Color(1.0, 0.55, 0.45))
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size.x = 440
	left.add_child(_status)
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 20
	left.add_child(spacer)
	left.add_child(UITheme.button("Stwórz grę (host)", _on_host))
	left.add_child(UITheme.button("Dołącz do gry (kod)", _show_join))
	left.add_child(UITheme.button("Trening z botem", _on_practice))
	left.add_child(UITheme.button("Gra w sieci lokalnej (LAN)", _show_lan))
	left.add_child(UITheme.button("Ustawienia", _show_settings))
	left.add_child(UITheme.button("Wyjdź z gry", func(): get_tree().quit()))

	# Prawa część: zmieniający się panel.
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(right)
	_content = PanelContainer.new()
	_content.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_content.custom_minimum_size = Vector2(760, 0)
	right.add_child(_content)

	var ver := UITheme.label("wersja %s" % Net.GAME_VERSION, 16, UITheme.DIM)
	ver.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	ver.position = Vector2(-180, -40)
	add_child(ver)

	Net.status_changed.connect(_on_status)
	Net.lobby_code_ready.connect(_on_code_ready)
	_show_home()


func _process(delta: float) -> void:
	_cam_angle += delta * 0.05
	var pos := Vector3(cos(_cam_angle) * 27.0, 10.0, sin(_cam_angle) * 17.0)
	_camera.global_transform = Transform3D(Basis.looking_at(Vector3(0, 0.5, 0) - pos, Vector3.UP), pos)


func _clear() -> VBoxContainer:
	for c in _content.get_children():
		c.queue_free()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	_content.add_child(box)
	_busy_label = null
	return box


func _text(box: Control, text: String, size := 21, color := UITheme.TEXT) -> Label:
	var l := UITheme.label(text, size, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 700
	box.add_child(l)
	return l


# --- Panele ----------------------------------------------------------------------

func _show_home() -> void:
	var box := _clear()
	_text(box, "Jak zagrać ze znajomym", 32, UITheme.ACCENT)
	_text(box, "1. Obaj włączcie Steama i uruchomcie grę.\n2. Jeden z Was klika „Stwórz grę (host)” i dostaje kod, np. K7Q2M.\n3. Host klika „Zaproś” przy nicku kolegi albo wysyła mu kod.\n4. Kolega klika „Dołącz” w okienku z zaproszeniem (w grze) albo wpisuje kod w „Dołącz do gry (kod)”.\n5. Mecz zaczyna się sam. Wygrywa ten, kto pierwszy wygra 8 rund.")
	_text(box, "Nie trzeba niczego ustawiać na routerze: połączenie idzie przez serwery Steama.", 19, UITheme.DIM)
	_text(box, "Sterowanie: WASD – ruch, Spacja – skok, Ctrl – kucanie, Shift – ciche chodzenie, LPM – strzał, PPM – luneta AWP / mocny cios nożem, B – sklep, R – przeładowanie, 1/2/3 – broń, 4 – granaty, Q – poprzednia broń, F – obejrzyj broń, TAB – wyniki, ESC – menu.", 18, UITheme.DIM)


func show_message(text: String) -> void:
	var box := _clear()
	_text(box, "Informacja", 30, UITheme.ACCENT)
	_text(box, text, 22)
	box.add_child(UITheme.button("OK", _show_home))


func _show_busy(text: String, cancel := true) -> void:
	var box := _clear()
	_busy_label = _text(box, text, 24)
	if cancel:
		box.add_child(UITheme.button("Anuluj", _cancel))


func _on_host() -> void:
	if not SteamService.available:
		show_message(SteamService.init_message + "\n\nBez Steama możesz zagrać przez „Gra w sieci lokalnej (LAN)” albo potrenować z botem.")
		return
	var box := _clear()
	_text(box, "Twoja gra", 32, UITheme.ACCENT)
	_text(box, "Kod gry dla kolegi:", 21, UITheme.DIM)
	var code_row := HBoxContainer.new()
	code_row.add_theme_constant_override("separation", 24)
	box.add_child(code_row)
	_code_label = UITheme.label("…", 84, Color.WHITE)
	code_row.add_child(_code_label)
	_copy_btn = UITheme.button("Kopiuj kod", _copy_code)
	_copy_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_copy_btn.custom_minimum_size.x = 200
	_copy_btn.disabled = true
	code_row.add_child(_copy_btn)
	_code_hint = _text(box, "Tworzę grę na Steamie...", 20, UITheme.DIM)
	# Lista znajomych ze Steama z przyciskiem „Zaproś” (działa bez nakładki Steama).
	var friends_head := HBoxContainer.new()
	friends_head.add_theme_constant_override("separation", 16)
	box.add_child(friends_head)
	var fl := UITheme.label("Albo zaproś znajomego ze Steama:", 21)
	fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	friends_head.add_child(fl)
	var refresh := UITheme.button("Odśwież listę", _fill_friends)
	refresh.custom_minimum_size = Vector2(190, 44)
	friends_head.add_child(refresh)
	_text(box, "Kolega musi mieć już włączoną tę grę. Wtedy zobaczy u siebie okienko z zaproszeniem.", 17, UITheme.DIM)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(700, 210)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_friends_box = VBoxContainer.new()
	_friends_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_friends_box.add_theme_constant_override("separation", 6)
	scroll.add_child(_friends_box)
	_text(_friends_box, "Lista pojawi się, gdy gra będzie gotowa...", 19, UITheme.DIM)
	box.add_child(_free_money_box())
	_invite_btn = null
	if SteamService.overlay_available():
		_invite_btn = UITheme.button("Otwórz okno zaproszeń Steama", func(): Net.invite_friend())
		_invite_btn.disabled = true
		box.add_child(_invite_btn)
	box.add_child(UITheme.button("Anuluj", _cancel))
	Net.host_steam()


## Ustawienia meczu wybierane przez hosta: mapa oraz zwykła ekonomia jak w CS albo rozgrzewka z pełnym budżetem.
func _free_money_box() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.add_child(UITheme.label("Mapa:", 21))
	var maps := OptionButton.new()
	for id in GameMap.MAP_ORDER:
		maps.add_item(GameMap.MAPS[id])
	maps.selected = maxi(GameMap.MAP_ORDER.find(Net.map_id), 0)
	maps.item_selected.connect(func(i: int): Net.map_id = GameMap.MAP_ORDER[i])
	row.add_child(maps)
	box.add_child(row)
	var free := CheckBox.new()
	free.text = "Rozgrzewka: $16000 na każdą rundę (bez oszczędzania)"
	free.button_pressed = Net.free_money
	free.toggled.connect(func(on: bool): Net.free_money = on)
	box.add_child(free)
	return box


func _copy_code() -> void:
	if Net.lobby_code == "":
		return
	DisplayServer.clipboard_set(Net.lobby_code)
	if is_instance_valid(_copy_btn):
		_copy_btn.text = "Skopiowano ✓"


func _fill_friends() -> void:
	if not is_instance_valid(_friends_box):
		return
	for c in _friends_box.get_children():
		c.queue_free()
	if Net.lobby_id == 0:
		_text(_friends_box, "Lista pojawi się, gdy gra będzie gotowa...", 19, UITheme.DIM)
		return
	var friends := SteamService.get_online_friends()
	if friends.is_empty():
		_text(_friends_box, "Nikt z Twoich znajomych nie jest teraz w sieci Steam. Wyślij koledze kod gry.", 19, UITheme.DIM)
		return
	for f in friends:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		_friends_box.add_child(row)
		var name_l := UITheme.label(str(f["name"]), 21)
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		name_l.clip_text = true
		row.add_child(name_l)
		var state := UITheme.label("ma włączoną grę" if f["in_game"] else "w sieci", 17, Color(0.6, 0.9, 0.6) if f["in_game"] else UITheme.DIM)
		state.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(state)
		var fid: int = f["id"]
		var b := Button.new()
		b.text = "Zaproś"
		b.custom_minimum_size = Vector2(150, 44)
		b.pressed.connect(func():
			if Net.invite_user(fid):
				b.text = "Zaproszono ✓"
			else:
				b.text = "Nie wyszło")
		row.add_child(b)


func _on_code_ready(code: String) -> void:
	if Net.mode == Net.Mode.LAN_HOST:
		if is_instance_valid(_busy_label):
			_busy_label.text = "Czekam na przeciwnika w sieci lokalnej.\nTwój adres IP (podaj go koledze): %s" % code
		return
	if is_instance_valid(_code_label):
		_code_label.text = code
	if is_instance_valid(_copy_btn):
		_copy_btn.disabled = false
	if is_instance_valid(_code_hint):
		_code_hint.text = "Wyślij ten kod koledze (np. na Discordzie albo w wiadomości na Steamie). Gdy wpisze go u siebie w „Dołącz do gry (kod)”, mecz zacznie się sam."
	if is_instance_valid(_invite_btn):
		_invite_btn.disabled = false
	_fill_friends()


## Znajomy zaprosił nas przez Steama, a gra jest włączona: pytamy, czy dołączyć.
func show_invite(inviter_name: String, lobby_id: int) -> void:
	var box := _clear()
	_text(box, "Zaproszenie do gry", 32, UITheme.ACCENT)
	_text(box, "%s zaprasza Cię do meczu 1v1." % inviter_name, 24)
	box.add_child(UITheme.button("Dołącz", func():
		_show_busy("Dołączam do gry znajomego...")
		Net.join_steam_lobby(lobby_id)))
	box.add_child(UITheme.button("Nie teraz", _show_home))


## Dołączanie rozpoczęte spoza menu (np. kliknięcie zaproszenia w Steamie).
func show_joining() -> void:
	_show_busy("Dołączam do gry znajomego...")


func _show_join() -> void:
	if not SteamService.available:
		show_message(SteamService.init_message)
		return
	var box := _clear()
	_text(box, "Dołącz do gry", 32, UITheme.ACCENT)
	_text(box, "Wpisz kod, który podał Ci host (5 znaków):", 21)
	_join_edit = LineEdit.new()
	_join_edit.max_length = 5
	_join_edit.placeholder_text = "np. K7Q2M"
	_join_edit.add_theme_font_size_override("font_size", 48)
	_join_edit.custom_minimum_size = Vector2(320, 80)
	_join_edit.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_join_edit.text_changed.connect(func(t: String):
		var up := t.to_upper()
		if up != t:
			var caret := _join_edit.caret_column
			_join_edit.text = up
			_join_edit.caret_column = caret)
	_join_edit.text_submitted.connect(func(_t: String): _do_join())
	box.add_child(_join_edit)
	box.add_child(UITheme.button("Dołącz", _do_join))
	_join_edit.grab_focus()


func _do_join() -> void:
	var code := _join_edit.text
	_show_busy("Szukam gry o kodzie %s..." % code.to_upper())
	Net.join_steam_code(code)


func _on_practice() -> void:
	var box := _clear()
	_text(box, "Trening z botem", 32, UITheme.ACCENT)
	_text(box, "Poziom bota:", 21, UITheme.DIM)
	var diff_row := HBoxContainer.new()
	diff_row.add_theme_constant_override("separation", 12)
	box.add_child(diff_row)
	var diff_buttons: Array[Button] = []
	var names := ["Łatwy", "Normalny", "Trudny"]
	for i in names.size():
		var b := Button.new()
		b.text = names[i]
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(170, 54)
		b.button_pressed = Net.bot_difficulty == i
		diff_row.add_child(b)
		diff_buttons.append(b)
		b.pressed.connect(func():
			Net.bot_difficulty = i
			for k in diff_buttons.size():
				diff_buttons[k].set_pressed_no_signal(k == i))
	_text(box, "Łatwy celuje w tułów i reaguje wolno, Normalny celuje w głowę, Trudny prawie się nie myli.", 18, UITheme.DIM)
	box.add_child(_free_money_box())
	box.add_child(UITheme.button("Graj", func(): Net.start_practice()))


func _show_lan() -> void:
	var box := _clear()
	_text(box, "Gra w sieci lokalnej (LAN) lub po IP", 30, UITheme.ACCENT)
	_text(box, "Działa, gdy jesteście w tej samej sieci (np. ten sam router) albo w programie typu Radmin VPN. Przez internet używaj raczej przycisku „Stwórz grę (host)”.", 19, UITheme.DIM)
	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 12)
	name_row.add_child(UITheme.label("Twój nick:", 21))
	_name_edit = LineEdit.new()
	_name_edit.text = Settings.player_name
	_name_edit.placeholder_text = "Gracz"
	_name_edit.max_length = 24
	_name_edit.custom_minimum_size.x = 300
	_name_edit.text_changed.connect(func(t: String):
		Settings.player_name = t
		Settings.save_settings())
	name_row.add_child(_name_edit)
	box.add_child(name_row)
	box.add_child(_free_money_box())
	box.add_child(UITheme.button("Hostuj w sieci lokalnej", func():
		_show_busy("Uruchamiam serwer...")
		Net.host_lan()))
	var ip_row := HBoxContainer.new()
	ip_row.add_theme_constant_override("separation", 12)
	_ip_edit = LineEdit.new()
	_ip_edit.placeholder_text = "adres IP hosta, np. 192.168.1.20"
	_ip_edit.custom_minimum_size.x = 420
	ip_row.add_child(_ip_edit)
	ip_row.add_child(UITheme.button("Dołącz po IP", func():
		_show_busy("Łączę się z %s..." % _ip_edit.text)
		Net.join_lan(_ip_edit.text)))
	box.add_child(ip_row)


func _show_settings() -> void:
	var box := _clear()
	_text(box, "Ustawienia", 32, UITheme.ACCENT)
	box.add_child(UITheme.settings_box())


func _on_status(text: String) -> void:
	if is_instance_valid(_busy_label):
		_busy_label.text = text
	elif is_instance_valid(_code_hint) and Net.mode == Net.Mode.STEAM_HOST and Net.lobby_code == "":
		_code_hint.text = text


func _cancel() -> void:
	Net.leave()
	_show_home()
