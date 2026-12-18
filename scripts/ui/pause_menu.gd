class_name PauseMenu
extends CanvasLayer
## Menu pod klawiszem ESC. Gra się nie zatrzymuje (przeciwnik dalej gra), jak w CS.

signal resume_requested
signal leave_requested

var _root: Control


func _ready() -> void:
	layer = 20
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = UITheme.get_theme()
	add_child(_root)
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.55)
	_root.add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)
	var title := UITheme.label("MENU", 40, UITheme.ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	box.add_child(UITheme.button("Wróć do gry", func(): resume_requested.emit()))
	box.add_child(HSeparator.new())
	box.add_child(UITheme.settings_box())
	box.add_child(HSeparator.new())
	box.add_child(UITheme.button("Wyjdź do menu głównego", func(): leave_requested.emit()))
	visible = false


func open() -> void:
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close() -> void:
	visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
