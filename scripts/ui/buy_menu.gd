class_name BuyMenu
extends CanvasLayer
## Sklep pod klawiszem B: pistolety, karabiny, granaty i pancerz z cenami jak w CS:GO.
## Kupować można przed startem rundy i przez 15 s po nim, stojąc przy swoim odrodzeniu.
## Przy otwartym sklepie można chodzić (jak w CS), ale nie strzelać.

var game: Node = null
var _money: Label
var _time: Label
var _cards := {}
var _refresh_t := 0.0


func _ready() -> void:
	layer = 12
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UITheme.get_theme()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.35)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 24)
	box.add_child(head)
	head.add_child(UITheme.label("SKLEP", 36, UITheme.ACCENT))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(spacer)
	_time = UITheme.label("", 20, UITheme.DIM)
	_time.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(_time)
	_money = UITheme.label("$0", 36, Color(0.55, 0.95, 0.45))
	head.add_child(_money)

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 18)
	box.add_child(cols)
	for cat in Economy.CATALOG:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 10)
		cols.add_child(col)
		col.add_child(UITheme.label(cat["title"], 20, UITheme.DIM))
		for id in cat["items"]:
			col.add_child(_make_card(id))

	var hint := UITheme.label("Kliknij przedmiot, żeby go kupić.   B albo ESC – zamknij.   Ze sklepem otwartym możesz chodzić.", 18, UITheme.DIM)
	box.add_child(hint)
	visible = false


func _make_card(id: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(270, 96)
	b.pressed.connect(_buy.bind(id))
	b.focus_mode = Control.FOCUS_NONE
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 16
	v.offset_top = 8
	v.offset_right = -12
	v.offset_bottom = -6
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var name_l := UITheme.label(Economy.item_name(id), 23, Color.WHITE)
	name_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(name_l)
	var price_l := UITheme.label("", 21, Color(0.55, 0.95, 0.45))
	price_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(price_l)
	var desc_l := UITheme.label("", 15, UITheme.DIM)
	desc_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desc_l.clip_text = true
	v.add_child(desc_l)
	_cards[id] = {"button": b, "name": name_l, "price": price_l, "desc": desc_l}
	return b


func _buy(id: String) -> void:
	if game and game.local_player:
		game.request_buy(game.local_player.peer_id, id)


func open() -> void:
	visible = true
	refresh()


func close() -> void:
	visible = false


func refresh() -> void:
	if game == null or game.local_player == null:
		return
	var p: Player = game.local_player
	var money: int = game.get_money(p.peer_id)
	_money.text = "$%d" % money
	_time.text = "Czas na zakupy: %d s" % ceili(game.buy_time_left())
	for id in _cards:
		var c: Dictionary = _cards[id]
		var b: Button = c["button"]
		b.visible = Economy.available_for_team(id, p.team)
		var why := Economy.check_item(p, id, money)
		var price := Economy.price_for(p, id)
		(c["price"] as Label).text = "$%d" % price
		var poor := why == "Za mało pieniędzy"
		(c["price"] as Label).add_theme_color_override("font_color", Color(1.0, 0.42, 0.38) if poor else Color(0.55, 0.95, 0.45))
		(c["desc"] as Label).text = why if why != "" else Economy.item_desc(id)
		(c["name"] as Label).add_theme_color_override("font_color", Color(0.55, 0.55, 0.58) if why != "" else Color.WHITE)
		b.disabled = why != ""


func _process(delta: float) -> void:
	if not visible:
		return
	_refresh_t -= delta
	if _refresh_t <= 0.0:
		_refresh_t = 0.2
		refresh()
