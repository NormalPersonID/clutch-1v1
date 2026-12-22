class_name UITheme
extends RefCounted
## Wspólny wygląd przycisków, paneli i pól tekstowych oraz panel ustawień.

const ACCENT := Color(0.95, 0.63, 0.14)
const TEXT := Color(0.93, 0.93, 0.93)
const DIM := Color(0.62, 0.64, 0.68)

static var _theme: Theme


static func get_theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font_size = 22

	var normal := _flat(Color(0.12, 0.13, 0.15, 0.94), Color(0.26, 0.28, 0.32), 2)
	var hover := _flat(Color(0.19, 0.2, 0.23, 0.97), ACCENT, 2)
	var pressed := _flat(Color(0.5, 0.33, 0.07, 0.97), ACCENT, 2)
	var disabled := _flat(Color(0.1, 0.1, 0.11, 0.7), Color(0.18, 0.18, 0.2), 2)
	for s in [normal, hover, pressed, disabled]:
		s.content_margin_left = 22
		s.content_margin_right = 22
		s.content_margin_top = 12
		s.content_margin_bottom = 12
	t.set_stylebox("normal", "Button", normal)
	t.set_stylebox("hover", "Button", hover)
	t.set_stylebox("pressed", "Button", pressed)
	t.set_stylebox("disabled", "Button", disabled)
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color(0.45, 0.45, 0.48))

	var panel := _flat(Color(0.05, 0.055, 0.065, 0.9), Color(0.2, 0.21, 0.24), 1)
	panel.content_margin_left = 28
	panel.content_margin_right = 28
	panel.content_margin_top = 22
	panel.content_margin_bottom = 22
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_stylebox("panel", "Panel", panel)

	var le := _flat(Color(0.08, 0.085, 0.1, 1.0), Color(0.3, 0.31, 0.35), 2)
	le.content_margin_left = 14
	le.content_margin_right = 14
	le.content_margin_top = 10
	le.content_margin_bottom = 10
	var le_focus := _flat(Color(0.08, 0.085, 0.1, 1.0), ACCENT, 2)
	le_focus.content_margin_left = 14
	le_focus.content_margin_right = 14
	le_focus.content_margin_top = 10
	le_focus.content_margin_bottom = 10
	t.set_stylebox("normal", "LineEdit", le)
	t.set_stylebox("focus", "LineEdit", le_focus)
	t.set_color("font_color", "LineEdit", Color.WHITE)
	t.set_color("font_color", "Label", TEXT)
	t.set_color("font_color", "CheckBox", TEXT)
	t.set_color("font_hover_color", "CheckBox", Color.WHITE)
	t.set_color("font_pressed_color", "CheckBox", Color.WHITE)
	t.set_color("font_hover_pressed_color", "CheckBox", Color.WHITE)
	t.set_color("font_focus_color", "CheckBox", Color.WHITE)
	var cb := StyleBoxEmpty.new()
	cb.content_margin_left = 4
	cb.content_margin_top = 6
	cb.content_margin_bottom = 6
	for st in ["normal", "pressed", "hover", "hover_pressed", "focus", "disabled"]:
		t.set_stylebox(st, "CheckBox", cb)
	_theme = t
	return t


static func _flat(bg: Color, border: Color, bw: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(6)
	return s


static func label(text: String, size := 22, color := TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func button(text: String, callback: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.pressed.connect(callback)
	b.custom_minimum_size = Vector2(0, 54)
	return b


## Panel ustawień używany w menu głównym i w menu pauzy.
static func settings_box() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)

	var sens_row := HBoxContainer.new()
	sens_row.add_theme_constant_override("separation", 12)
	var sens_label := label("Czułość myszy (jak w CS):", 20)
	sens_label.custom_minimum_size.x = 300
	sens_row.add_child(sens_label)
	var sens := HSlider.new()
	sens.min_value = 0.1
	sens.max_value = 8.0
	sens.step = 0.01
	sens.value = Settings.sensitivity
	sens.custom_minimum_size = Vector2(260, 30)
	sens.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	sens_row.add_child(sens)
	var sens_edit := LineEdit.new()
	sens_edit.text = "%.2f" % Settings.sensitivity
	sens_edit.custom_minimum_size.x = 100
	sens_row.add_child(sens_edit)
	sens.value_changed.connect(func(v: float):
		Settings.sensitivity = v
		sens_edit.text = "%.2f" % v
		Settings.save_settings())
	sens_edit.text_submitted.connect(func(txt: String):
		var v := clampf(txt.replace(",", ".").to_float(), 0.05, 20.0)
		if v > 0.0:
			Settings.sensitivity = v
			sens.set_value_no_signal(clampf(v, sens.min_value, sens.max_value))
			sens_edit.text = "%.2f" % v
			Settings.save_settings())
	box.add_child(sens_row)

	var vol_row := HBoxContainer.new()
	vol_row.add_theme_constant_override("separation", 12)
	var vol_label := label("Głośność:", 20)
	vol_label.custom_minimum_size.x = 300
	vol_row.add_child(vol_label)
	var vol := HSlider.new()
	vol.min_value = 0.0
	vol.max_value = 1.0
	vol.step = 0.01
	vol.value = Settings.volume
	vol.custom_minimum_size = Vector2(260, 30)
	vol.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	vol.value_changed.connect(func(v: float):
		Settings.volume = v
		Settings.apply()
		Settings.save_settings())
	vol_row.add_child(vol)
	box.add_child(vol_row)

	var fs := CheckBox.new()
	fs.text = "Pełny ekran (Alt+Enter)"
	fs.button_pressed = Settings.fullscreen
	fs.toggled.connect(func(on: bool):
		Settings.fullscreen = on
		Settings.apply()
		Settings.save_settings())
	box.add_child(fs)

	var vs := CheckBox.new()
	vs.text = "Synchronizacja pionowa (VSync)"
	vs.button_pressed = Settings.vsync
	vs.toggled.connect(func(on: bool):
		Settings.vsync = on
		Settings.apply()
		Settings.save_settings())
	box.add_child(vs)

	# Celownik: wygląd, kolor, wielkość.
	var ch_row := HBoxContainer.new()
	ch_row.add_theme_constant_override("separation", 12)
	var ch_label := label("Celownik:", 20)
	ch_label.custom_minimum_size.x = 300
	ch_row.add_child(ch_label)
	var style := OptionButton.new()
	for s in ["krzyżyk", "krzyżyk z kropką", "kropka"]:
		style.add_item(s)
	style.selected = Settings.crosshair_style
	style.item_selected.connect(func(i: int):
		Settings.crosshair_style = i
		Settings.save_settings())
	ch_row.add_child(style)
	var color := OptionButton.new()
	var sel := 0
	for i in Settings.CROSSHAIR_COLORS.size():
		var entry: Array = Settings.CROSSHAIR_COLORS[i]
		color.add_item(entry[0])
		if (entry[1] as Color).is_equal_approx(Settings.crosshair_color):
			sel = i
	color.selected = sel
	color.item_selected.connect(func(i: int):
		Settings.crosshair_color = Settings.CROSSHAIR_COLORS[i][1]
		Settings.save_settings())
	ch_row.add_child(color)
	box.add_child(ch_row)

	var size_row := HBoxContainer.new()
	size_row.add_theme_constant_override("separation", 12)
	var size_label := label("Wielkość celownika:", 20)
	size_label.custom_minimum_size.x = 300
	size_row.add_child(size_label)
	var size_slider := HSlider.new()
	size_slider.min_value = 0.5
	size_slider.max_value = 2.5
	size_slider.step = 0.05
	size_slider.value = Settings.crosshair_size
	size_slider.custom_minimum_size = Vector2(260, 30)
	size_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	size_slider.value_changed.connect(func(v: float):
		Settings.crosshair_size = v
		Settings.save_settings())
	size_row.add_child(size_slider)
	box.add_child(size_row)

	var vm_row := HBoxContainer.new()
	vm_row.add_theme_constant_override("separation", 12)
	var vm_label := label("Pole widzenia broni:", 20)
	vm_label.custom_minimum_size.x = 300
	vm_row.add_child(vm_label)
	var vm_slider := HSlider.new()
	vm_slider.min_value = 45.0
	vm_slider.max_value = 68.0
	vm_slider.step = 1.0
	vm_slider.value = Settings.viewmodel_fov
	vm_slider.custom_minimum_size = Vector2(260, 30)
	vm_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var vm_value := label("%d" % int(Settings.viewmodel_fov), 20)
	vm_slider.value_changed.connect(func(v: float):
		Settings.viewmodel_fov = v
		Viewmodel.set_vm_fov(v)
		vm_value.text = "%d" % int(v)
		Settings.save_settings())
	vm_row.add_child(vm_slider)
	vm_row.add_child(vm_value)
	box.add_child(vm_row)

	var stat := CheckBox.new()
	stat.text = "Celownik się nie rozszerza (statyczny)"
	stat.button_pressed = Settings.crosshair_static
	stat.toggled.connect(func(on: bool):
		Settings.crosshair_static = on
		Settings.save_settings())
	box.add_child(stat)

	var hint := label("Wskazówka: jeśli w CS masz czułość np. 1.8, wpisz tu 1.8 i naciśnij Enter.", 17, DIM)
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size.x = 640
	box.add_child(hint)
	return box
