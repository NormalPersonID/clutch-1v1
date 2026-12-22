class_name Hud
extends CanvasLayer
## Interfejs w trakcie gry: życie, pancerz, pieniądze, amunicja, wyposażenie, celownik, luneta,
## wynik, czas, zabójstwa, informacja po śmierci, wskaźnik obrażeń, oślepienie i tabela wyników (TAB).

class Crosshair extends Control:
	var gap := 5.0
	var length := 8.0
	var thickness := 2.0
	var color := Color(0.2, 1.0, 0.35)
	var dot := false
	var style := 0
	var hit_alpha := 0.0
	var hit_head := false

	func _draw() -> void:
		var c := size * 0.5
		var outline := Color(0, 0, 0, 0.85)
		if hit_alpha > 0.01:
			# Znacznik trafienia (ukośne kreski wokół celownika).
			var hc := Color(1.0, 0.35, 0.3, hit_alpha) if hit_head else Color(1, 1, 1, hit_alpha)
			for d in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
				draw_line(c + d * 7.0, c + d * 15.0, Color(0, 0, 0, hit_alpha * 0.8), 4.0)
				draw_line(c + d * 7.0, c + d * 15.0, hc, 2.0)
		if dot or style == 2:
			draw_rect(Rect2(c - Vector2(2, 2), Vector2(4, 4)), outline)
			draw_rect(Rect2(c - Vector2(1, 1), Vector2(2, 2)), color)
			if style != 2:
				return
		if style == 2:
			return
		for d in [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]:
			var a: Vector2 = c + d * gap
			var b: Vector2 = c + d * (gap + length)
			draw_line(a - d, b + d, outline, thickness + 2.0)
			draw_line(a, b, color, thickness)
		if style == 1:
			draw_rect(Rect2(c - Vector2(1.5, 1.5), Vector2(3, 3)), outline)
			draw_rect(Rect2(c - Vector2(0.5, 0.5), Vector2(1, 1)), color)


class DamageIndicator extends Control:
	var angle := 0.0
	var alpha := 0.0

	func _draw() -> void:
		if alpha <= 0.01:
			return
		var c := size * 0.5
		var r := 170.0
		var col := Color(0.9, 0.1, 0.1, alpha)
		draw_arc(c, r, angle - PI / 2 - 0.35, angle - PI / 2 + 0.35, 24, col, 10.0)


## Luneta AWP: czarne tło z okrągłym wizjerem i cienkim krzyżem.
class ScopeOverlay extends Control:
	var blur := 0.0

	func _draw() -> void:
		var c := size * 0.5
		var r := size.y * 0.47
		var black := Color(0, 0, 0, 1)
		# Boki ekranu.
		draw_rect(Rect2(0, 0, c.x - r, size.y), black)
		draw_rect(Rect2(c.x + r, 0, size.x - c.x - r, size.y), black)
		# Narożniki kwadratu wokół koła (pierścień z wielokątów).
		var steps := 64
		for i in steps:
			var a0 := TAU * float(i) / steps
			var a1 := TAU * float(i + 1) / steps
			var p0 := c + Vector2(cos(a0), sin(a0)) * r
			var p1 := c + Vector2(cos(a1), sin(a1)) * r
			var q0 := c + Vector2(cos(a0), sin(a0)) * r * 1.6
			var q1 := c + Vector2(cos(a1), sin(a1)) * r * 1.6
			draw_colored_polygon(PackedVector2Array([p0, q0, q1, p1]), black)
		draw_arc(c, r, 0, TAU, 96, Color(0, 0, 0, 0.9), 6.0)
		# Krzyż przez cały wizjer.
		var lc := Color(0, 0, 0, 0.95)
		draw_line(Vector2(c.x - r, c.y), Vector2(c.x + r, c.y), lc, 1.5)
		draw_line(Vector2(c.x, c.y - r), Vector2(c.x, c.y + r), lc, 1.5)
		if blur > 0.01:
			draw_circle(c, r, Color(0, 0, 0, 0.35 * blur))


var game: Node = null

var crosshair: Crosshair
var damage_indicator: DamageIndicator
var scope: ScopeOverlay
var hp_label: Label
var armor_label: Label
var money_label: Label
var money_popup: Label
var buy_hint: Label
var notice_label: Label
var pickup_label: Label
var ammo_label: Label
var reserve_label: Label
var weapon_label: Label
var inv_label: Label
var timer_label: Label
var round_label: Label
var score_left: Label
var score_right: Label
var name_left: Label
var name_right: Label
var center_label: Label
var sub_label: Label
var killfeed: VBoxContainer
var flash: ColorRect
var blind_white: ColorRect
var blind_image: TextureRect
var smoke_fog: ColorRect
var death_panel: PanelContainer
var death_label: Label
var scoreboard: PanelContainer
var score_grid: GridContainer
var ping_label: Label
var hint_label: Label

var _center_time := 0.0
var _flash_alpha := 0.0
var _scoreboard_refresh := 0.0
var _money_popup_t := 0.0
var _notice_t := 0.0
var _shown_money := -1.0


func _ready() -> void:
	layer = 5
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UITheme.get_theme()
	add_child(root)

	smoke_fog = ColorRect.new()
	smoke_fog.set_anchors_preset(Control.PRESET_FULL_RECT)
	smoke_fog.color = Color(0.6, 0.61, 0.6, 0.0)
	smoke_fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(smoke_fog)

	scope = ScopeOverlay.new()
	scope.set_anchors_preset(Control.PRESET_FULL_RECT)
	scope.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scope.visible = false
	root.add_child(scope)

	flash = ColorRect.new()
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.color = Color(0.8, 0.0, 0.0, 0.0)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(flash)

	damage_indicator = DamageIndicator.new()
	damage_indicator.set_anchors_preset(Control.PRESET_FULL_RECT)
	damage_indicator.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(damage_indicator)

	crosshair = Crosshair.new()
	crosshair.set_anchors_preset(Control.PRESET_FULL_RECT)
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(crosshair)

	# Lewy dolny róg: życie i pancerz, nad nimi pieniądze.
	var bl := _panel(root, Control.PRESET_BOTTOM_LEFT, Vector2(30, -110), Vector2(360, 84))
	var bl_row := HBoxContainer.new()
	bl_row.add_theme_constant_override("separation", 30)
	bl.add_child(bl_row)
	hp_label = _stat(bl_row, "ŻYCIE")
	armor_label = _stat(bl_row, "PANCERZ")

	var money_panel := _panel(root, Control.PRESET_BOTTOM_LEFT, Vector2(30, -176), Vector2(200, 56))
	money_label = UITheme.label("$800", 34, Color(0.55, 0.95, 0.45))
	money_panel.add_child(money_label)
	money_popup = _outlined(UITheme.label("", 22, Color(0.55, 0.95, 0.45)), 6)
	money_popup.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	money_popup.position = Vector2(244, -168)
	money_popup.size = Vector2(700, 40)
	root.add_child(money_popup)
	buy_hint = _outlined(UITheme.label("", 19, Color(1.0, 0.85, 0.45)), 5)
	buy_hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	buy_hint.position = Vector2(34, -212)
	buy_hint.size = Vector2(600, 30)
	root.add_child(buy_hint)

	# Prawy dolny róg: amunicja, nad nią wyposażenie.
	var br := _panel(root, Control.PRESET_BOTTOM_RIGHT, Vector2(-330, -126), Vector2(300, 100))
	var br_box := VBoxContainer.new()
	br_box.add_theme_constant_override("separation", 0)
	br.add_child(br_box)
	weapon_label = UITheme.label("AK-47", 18, UITheme.DIM)
	weapon_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	br_box.add_child(weapon_label)
	var ammo_row := HBoxContainer.new()
	ammo_row.alignment = BoxContainer.ALIGNMENT_END
	br_box.add_child(ammo_row)
	ammo_label = UITheme.label("30", 46, Color.WHITE)
	ammo_row.add_child(ammo_label)
	reserve_label = UITheme.label(" / 90", 26, UITheme.DIM)
	reserve_label.size_flags_vertical = Control.SIZE_SHRINK_END
	ammo_row.add_child(reserve_label)
	inv_label = _outlined(UITheme.label("", 18, Color(0.9, 0.9, 0.9)), 5)
	inv_label.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	inv_label.position = Vector2(-430, -290)
	inv_label.size = Vector2(400, 150)
	inv_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	inv_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	root.add_child(inv_label)

	# Góra: wynik i czas.
	var top := _panel(root, Control.PRESET_CENTER_TOP, Vector2(-260, 14), Vector2(520, 80))
	var top_box := VBoxContainer.new()
	top_box.add_theme_constant_override("separation", 0)
	top.add_child(top_box)
	var top_row := HBoxContainer.new()
	top_row.alignment = BoxContainer.ALIGNMENT_CENTER
	top_row.add_theme_constant_override("separation", 16)
	top_box.add_child(top_row)
	name_left = UITheme.label("Ty", 20, Color(0.55, 0.72, 1.0))
	name_left.custom_minimum_size.x = 140
	name_left.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	name_left.clip_text = true
	top_row.add_child(name_left)
	score_left = UITheme.label("0", 34, Color.WHITE)
	top_row.add_child(score_left)
	timer_label = UITheme.label("1:45", 30, Color.WHITE)
	timer_label.custom_minimum_size.x = 96
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top_row.add_child(timer_label)
	score_right = UITheme.label("0", 34, Color.WHITE)
	top_row.add_child(score_right)
	name_right = UITheme.label("Przeciwnik", 20, Color(1.0, 0.75, 0.45))
	name_right.custom_minimum_size.x = 140
	name_right.clip_text = true
	top_row.add_child(name_right)
	round_label = UITheme.label("Runda 1", 16, UITheme.DIM)
	round_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	top_box.add_child(round_label)

	# Środek: komunikaty.
	center_label = UITheme.label("", 52, Color.WHITE)
	center_label.set_anchors_preset(Control.PRESET_CENTER)
	center_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	center_label.position = Vector2(-600, -260)
	center_label.size = Vector2(1200, 80)
	_outlined(center_label, 10)
	root.add_child(center_label)
	sub_label = UITheme.label("", 26, Color(0.9, 0.9, 0.9))
	sub_label.set_anchors_preset(Control.PRESET_CENTER)
	sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_label.position = Vector2(-600, -185)
	sub_label.size = Vector2(1200, 40)
	_outlined(sub_label, 8)
	root.add_child(sub_label)
	notice_label = _outlined(UITheme.label("", 24, Color(1.0, 0.8, 0.45)), 7)
	notice_label.set_anchors_preset(Control.PRESET_CENTER)
	notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice_label.position = Vector2(-600, 120)
	notice_label.size = Vector2(1200, 40)
	root.add_child(notice_label)

	pickup_label = _outlined(UITheme.label("", 24, Color.WHITE), 7)
	pickup_label.set_anchors_preset(Control.PRESET_CENTER)
	pickup_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pickup_label.position = Vector2(-600, 70)
	pickup_label.size = Vector2(1200, 40)
	root.add_child(pickup_label)

	# Prawy górny róg: zabójstwa.
	killfeed = VBoxContainer.new()
	killfeed.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	killfeed.position = Vector2(-560, 20)
	killfeed.size = Vector2(540, 200)
	killfeed.alignment = BoxContainer.ALIGNMENT_BEGIN
	killfeed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(killfeed)

	# Informacja po śmierci.
	death_panel = _panel(root, Control.PRESET_CENTER_BOTTOM, Vector2(-380, -300), Vector2(760, 120))
	death_label = UITheme.label("", 22)
	death_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	death_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	death_label.custom_minimum_size.x = 700
	death_panel.add_child(death_label)
	death_panel.visible = false

	# Lewy górny róg: ping.
	ping_label = _outlined(UITheme.label("", 16, Color(0.85, 0.85, 0.85)), 4)
	ping_label.position = Vector2(16, 10)
	root.add_child(ping_label)

	hint_label = UITheme.label("B – sklep    G – wyrzuć broń    E – podnieś    TAB – wyniki    ESC – menu    1/2/3/4 – broń i granaty    R – przeładuj", 17, UITheme.DIM)
	hint_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint_label.position = Vector2(-620, -34)
	hint_label.size = Vector2(1240, 26)
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.add_theme_color_override("font_color", Color(0.9, 0.9, 0.9))
	_outlined(hint_label, 5)
	root.add_child(hint_label)

	# Oślepienie: biały ekran i "powidok" ostatniej klatki (jak w CS).
	blind_image = TextureRect.new()
	blind_image.set_anchors_preset(Control.PRESET_FULL_RECT)
	blind_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	blind_image.stretch_mode = TextureRect.STRETCH_SCALE
	blind_image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	blind_image.modulate.a = 0.0
	root.add_child(blind_image)
	blind_white = ColorRect.new()
	blind_white.set_anchors_preset(Control.PRESET_FULL_RECT)
	blind_white.color = Color(1, 1, 1, 0)
	blind_white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(blind_white)

	# Tabela wyników.
	scoreboard = PanelContainer.new()
	scoreboard.set_anchors_preset(Control.PRESET_CENTER)
	scoreboard.position = Vector2(-470, -200)
	scoreboard.size = Vector2(940, 300)
	root.add_child(scoreboard)
	var sb_box := VBoxContainer.new()
	sb_box.add_theme_constant_override("separation", 14)
	scoreboard.add_child(sb_box)
	var sb_title := UITheme.label("WYNIKI", 30, UITheme.ACCENT)
	sb_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sb_box.add_child(sb_title)
	score_grid = GridContainer.new()
	score_grid.columns = 8
	score_grid.add_theme_constant_override("h_separation", 30)
	score_grid.add_theme_constant_override("v_separation", 10)
	sb_box.add_child(score_grid)
	scoreboard.visible = false


func _outlined(l: Label, size: int) -> Label:
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", size)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _panel(root: Control, preset: int, pos: Vector2, min_size: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	p.set_anchors_preset(preset)
	p.position = pos
	p.custom_minimum_size = min_size
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.45)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	p.add_theme_stylebox_override("panel", sb)
	root.add_child(p)
	return p


func _stat(parent: Control, caption: String) -> Label:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", -4)
	parent.add_child(box)
	box.add_child(UITheme.label(caption, 15, Color(0.85, 0.85, 0.85)))
	var l := UITheme.label("100", 42, Color.WHITE)
	box.add_child(l)
	return l


# --- Zdarzenia z gry ------------------------------------------------------------------

func show_center(text: String, sub := "", duration := 3.0, color := Color.WHITE) -> void:
	center_label.text = text
	center_label.add_theme_color_override("font_color", color)
	sub_label.text = sub
	_center_time = duration


func show_notice(text: String) -> void:
	notice_label.text = text
	_notice_t = 2.2


func on_round_start(round_no: int, halftime := false, rich := false) -> void:
	death_panel.visible = false
	if halftime:
		show_center("ZMIANA STRON", "Druga połowa" if rich else "Druga połowa – pieniądze od nowa ($800)", 4.0, UITheme.ACCENT)
	elif round_no == 1 and not rich:
		show_center("RUNDA 1", "Runda pistoletowa – kup coś w sklepie (B)", 3.5)
	else:
		show_center("RUNDA %d" % round_no, "Przygotuj się! Sklep: B", 2.5)
	if round_no > 3:
		hint_label.visible = false


func on_money(change: int, reason: String) -> void:
	money_popup.text = "%s$%d %s" % ["+" if change > 0 else "-", absi(change), reason]
	money_popup.add_theme_color_override("font_color", Color(0.55, 0.95, 0.45) if change > 0 else Color(1, 0.45, 0.4))
	_money_popup_t = 3.5


func on_hit_confirmed(head: bool) -> void:
	crosshair.hit_alpha = 1.0
	crosshair.hit_head = head


func on_flashed(strength: float) -> void:
	# Powidok: zatrzymany obraz z chwili wybuchu, który powoli blednie.
	if DisplayServer.get_name() != "headless" and strength > 0.25:
		var img := get_viewport().get_texture().get_image()
		if img:
			blind_image.texture = ImageTexture.create_from_image(img)
	Sfx.play_2d("flash_ring", lerpf(-22.0, -6.0, strength))


func on_local_damaged(attacker_pos: Vector3, amount: int) -> void:
	_flash_alpha = clampf(0.12 + amount / 250.0, 0.12, 0.45)
	var p: Player = game.local_player
	if p == null or p.camera == null:
		return
	var to := attacker_pos - p.global_position
	var fwd := -p.camera.global_transform.basis.z
	var a := atan2(to.x, -to.z) - atan2(fwd.x, -fwd.z)
	damage_indicator.angle = a
	damage_indicator.alpha = 1.0


func add_kill(killer: String, victim: String, weapon_id: String, headshot: bool, me_killer: bool, me_victim: bool) -> void:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.55)
	if me_killer or me_victim:
		sb.border_color = Color(0.85, 0.15, 0.15) if me_victim else UITheme.ACCENT
		sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_horizontal = Control.SIZE_SHRINK_END
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	p.add_child(row)
	row.add_child(UITheme.label(killer, 19, Color(1, 1, 1)))
	row.add_child(UITheme.label("[%s]" % WeaponData.get_weapon(weapon_id)["name"], 19, UITheme.DIM))
	if headshot:
		row.add_child(UITheme.label("W GŁOWĘ", 17, Color(1.0, 0.4, 0.3)))
	if killer != victim:
		row.add_child(UITheme.label(victim, 19, Color(1, 1, 1)))
	killfeed.add_child(p)
	get_tree().create_timer(7.0).timeout.connect(p.queue_free)
	while killfeed.get_child_count() > 5:
		killfeed.get_child(0).queue_free()
		killfeed.remove_child(killfeed.get_child(0))


func show_death_info(text: String) -> void:
	death_label.text = text
	death_panel.visible = true


func on_round_end(text: String, sub: String, won: bool, draw: bool) -> void:
	var color := Color(0.45, 1.0, 0.5) if won else Color(1.0, 0.4, 0.35)
	if draw:
		color = Color(0.9, 0.9, 0.9)
	show_center(text, sub, 3.5, color)


# --- Odświeżanie co klatkę ----------------------------------------------------------------

func _process(delta: float) -> void:
	if game == null:
		return
	var p: Player = game.local_player
	var opp: Player = null
	if p:
		opp = game.get_opponent(p.peer_id)

	# Wynik i czas.
	if p:
		name_left.text = p.display_name
		score_left.text = str(game.scores.get(p.peer_id, 0))
		name_left.add_theme_color_override("font_color", Color(0.55, 0.72, 1.0) if p.team == 0 else Color(1.0, 0.75, 0.45))
	if opp:
		name_right.text = opp.display_name
		score_right.text = str(game.scores.get(opp.peer_id, 0))
		name_right.add_theme_color_override("font_color", Color(0.55, 0.72, 1.0) if opp.team == 0 else Color(1.0, 0.75, 0.45))
	var t := maxf(game.time_left, 0.0)
	timer_label.text = "%d:%02d" % [int(t) / 60, int(t) % 60]
	timer_label.add_theme_color_override("font_color", Color(1, 0.35, 0.3) if game.state == Game.State.LIVE and t < 10.0 else Color.WHITE)
	var side := ""
	if p:
		side = "   •   grasz jako %s" % ("CT" if p.team == 0 else "TT")
	round_label.text = "Runda %d   •   do %d wygranych%s" % [game.round_number, game.rounds_to_win, side]
	if game.state == Game.State.FREEZE:
		round_label.text = "Start za %d s   •   kup coś (B)" % ceili(t)

	# Życie, pancerz, pieniądze, amunicja.
	if p:
		hp_label.text = str(p.hp)
		hp_label.add_theme_color_override("font_color", Color(1, 0.3, 0.25) if p.hp <= 25 else Color.WHITE)
		armor_label.text = str(p.armor) + (" +H" if p.helmet and p.armor > 0 else "")
		var m := float(game.get_money(p.peer_id))
		if _shown_money < 0.0:
			_shown_money = m
		_shown_money = move_toward(_shown_money, m, maxf(absf(m - _shown_money) * 6.0, 400.0) * delta)
		money_label.text = "$%d" % int(round(_shown_money))
		var bt: float = game.buy_time_left()
		if p.alive and bt > 0.0 and game.in_buy_zone(p) and not game.buy_open:
			buy_hint.text = "B – sklep (%d s)" % ceili(bt)
		else:
			buy_hint.text = ""
		var w := WeaponData.get_weapon(p.weapon_id)
		weapon_label.text = w["name"]
		if w["type"] == "knife":
			ammo_label.text = "—"
			reserve_label.text = ""
		elif w["type"] == "grenade":
			ammo_label.text = "×%d" % p.nade_count(p.weapon_id)
			reserve_label.text = ""
			ammo_label.add_theme_color_override("font_color", Color.WHITE)
		else:
			var a: Array = p.get_ammo()
			ammo_label.text = str(a[0])
			reserve_label.text = " / %d" % int(a[1])
			ammo_label.add_theme_color_override("font_color", Color(1, 0.35, 0.3) if int(a[0]) <= int(w["mag"]) / 5 else Color.WHITE)
			if p.is_reloading():
				weapon_label.text = "%s – przeładowanie..." % w["name"]
		inv_label.text = _inventory_text(p)
		var near: Dictionary = game.drop_near(p.global_position) if p.alive else {}
		if not near.is_empty():
			var nw := WeaponData.get_weapon(str(near["weapon"]))
			var swap := p.inventory.has(int(nw["slot"]))
			pickup_label.text = "E – %s %s" % ["zamień na" if swap else "podnieś", nw["name"]]
		else:
			pickup_label.text = ""
		_update_crosshair(p, w)
		crosshair.visible = p.alive and not game.ui_blocking and not p.is_scoped() and w["type"] != "sniper"
		scope.visible = p.alive and p.is_scoped()
		# Oślepienie.
		var fl := p.flash_amount()
		blind_white.color.a = clampf(fl * 1.15, 0.0, 1.0) if fl > 0.0 else 0.0
		blind_image.modulate.a = clampf(fl * 0.7, 0.0, 0.7)
		# Kamera w dymie.
		var dens := 0.0
		if p.camera and p.alive:
			dens = game.grenades.smoke_density(p.camera.global_position)
		smoke_fog.color.a = dens * 0.97
	else:
		crosshair.visible = false
		scope.visible = false
	crosshair.hit_alpha = move_toward(crosshair.hit_alpha, 0.0, delta * 4.0)

	# Komunikaty i efekty.
	if _center_time > 0.0:
		_center_time -= delta
		var alpha := clampf(_center_time / 0.5, 0.0, 1.0)
		center_label.modulate.a = alpha
		sub_label.modulate.a = alpha
	_money_popup_t = maxf(_money_popup_t - delta, 0.0)
	money_popup.modulate.a = clampf(_money_popup_t / 0.6, 0.0, 1.0)
	_notice_t = maxf(_notice_t - delta, 0.0)
	notice_label.modulate.a = clampf(_notice_t / 0.4, 0.0, 1.0)
	_flash_alpha = move_toward(_flash_alpha, 0.0, delta * 0.9)
	flash.color.a = _flash_alpha
	if damage_indicator.alpha > 0.0:
		damage_indicator.alpha = move_toward(damage_indicator.alpha, 0.0, delta * 0.8)
		damage_indicator.queue_redraw()

	if Net.is_online():
		var ping: int = Net.ping_ms.get(Net.opponent_id, -1)
		ping_label.text = "Ping: %s" % ("..." if ping < 0 else "%d ms" % ping)
	else:
		ping_label.text = "Trening z botem"

	var show_sb: bool = Input.is_action_pressed("scoreboard") and not game.ui_blocking
	show_sb = show_sb or game.state == Game.State.MATCH_END
	scoreboard.visible = show_sb
	if show_sb:
		_scoreboard_refresh -= delta
		if _scoreboard_refresh <= 0.0:
			_scoreboard_refresh = 0.25
			_fill_scoreboard()


func _inventory_text(p: Player) -> String:
	var lines := PackedStringArray()
	var names := {1: "1", 2: "2", 3: "3"}
	for slot in [1, 2, 3]:
		if p.inventory.has(slot):
			var id: String = p.inventory[slot]
			var mark := "> " if p.current_slot == slot else ""
			lines.append("%s%s  %s" % [mark, WeaponData.get_weapon(id)["name"], names[slot]])
	if p.total_nades() > 0:
		var parts := PackedStringArray()
		for n in WeaponData.NADES:
			var c := p.nade_count(n)
			if c > 0:
				var short: String = {"he": "HE", "flash": "Błysk", "smoke": "Dym"}[n]
				parts.append(short + (" ×%d" % c if c > 1 else ""))
		var mark := "> " if p.current_slot == WeaponData.SLOT_NADE else ""
		lines.append("%s%s  4" % [mark, ", ".join(parts)])
	return "\n".join(lines)


func _update_crosshair(p: Player, w: Dictionary) -> void:
	crosshair.color = Settings.crosshair_color
	crosshair.style = Settings.crosshair_style
	var scale := Settings.crosshair_size
	if w["type"] == "knife" or w["type"] == "grenade":
		crosshair.dot = false
		crosshair.gap = 4.0 * scale
		crosshair.length = 5.0 * scale
		crosshair.queue_redraw()
		return
	crosshair.dot = false
	var inacc := p.current_inaccuracy()
	var vh := get_viewport().get_visible_rect().size.y
	var px := tan(deg_to_rad(inacc)) * (vh * 0.5) / tan(deg_to_rad(Player.FOV * 0.5))
	if Settings.crosshair_static:
		px = 0.0
	crosshair.gap = clampf(3.0 * scale + px * 0.6, 2.0, 60.0)
	crosshair.length = 8.0 * scale
	crosshair.queue_redraw()


func _fill_scoreboard() -> void:
	for c in score_grid.get_children():
		c.queue_free()
	var headers := ["Gracz", "Rundy", "Zabójstwa", "Śmierci", "% w głowę", "Obr./rundę", "Pieniądze", "Ping"]
	for h in headers:
		score_grid.add_child(UITheme.label(h, 18, UITheme.DIM))
	var ids: Array = game.players.keys()
	ids.sort()
	for id in ids:
		var pl: Player = game.players[id]
		var st: Dictionary = game.stats.get(id, {})
		var kills := int(st.get("kills", 0))
		var rounds := maxi(int(st.get("rounds", 0)), 1)
		var col := UITheme.ACCENT if pl == game.local_player else UITheme.TEXT
		score_grid.add_child(UITheme.label(("CT  " if pl.team == 0 else "TT  ") + pl.display_name, 22, col))
		score_grid.add_child(UITheme.label(str(game.scores.get(id, 0)), 22, col))
		score_grid.add_child(UITheme.label(str(kills), 22, col))
		score_grid.add_child(UITheme.label(str(int(st.get("deaths", 0))), 22, col))
		score_grid.add_child(UITheme.label("%d%%" % (0 if kills == 0 else int(100.0 * int(st.get("hs", 0)) / kills)), 22, col))
		score_grid.add_child(UITheme.label(str(int(float(st.get("damage", 0)) / rounds)), 22, col))
		# Jak w CS: pieniędzy przeciwnika nie widać.
		score_grid.add_child(UITheme.label("$%d" % game.get_money(id) if pl == game.local_player else "?", 22, col))
		var ping := "—"
		if pl.is_bot:
			ping = "BOT"
		elif Net.is_online():
			ping = str(Net.ping_ms.get(id, 0))
		score_grid.add_child(UITheme.label(ping, 22, col))
