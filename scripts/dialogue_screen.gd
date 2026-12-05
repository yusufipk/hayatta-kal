class_name DialogueScreen
extends CanvasLayer
## Story pages in a panel at the bottom of the screen. Enter, Space or a click
## advance; Esc skips the rest. Works while the tree is paused.

signal finished

var _pages: Array = []
var _i := 0
var _root: Control
var _who: Label
var _text: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 6
	_root = ColorRect.new()
	(_root as ColorRect).color = Color(0, 0, 0, 0.45)
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	_root.gui_input.connect(_on_gui_input)
	add_child(_root)
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.06, 0.05, 0.94)
	sb.border_color = Color(0.85, 0.7, 0.35)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(26)
	panel.add_theme_stylebox_override("panel", sb)
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 160
	panel.offset_right = -160
	panel.offset_top = -270
	panel.offset_bottom = -50
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(box)
	_who = _label(32, Color(1, 0.85, 0.45))
	_text = _label(26, Color(0.95, 0.92, 0.85))
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var hint := _label(18, Color(0.65, 0.62, 0.58))
	hint.text = "Enter / tık: devam        Esc: geç"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	for c in [_who, _text, hint]:
		box.add_child(c)


func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func is_open() -> bool:
	return _root != null and _root.visible


## `pages`: Array of [speaker, text]. Emits `finished` right away when empty.
func play(pages: Array) -> void:
	_pages = pages
	_i = 0
	if pages.is_empty():
		finished.emit()
		return
	_root.visible = true
	_show_page()


func advance() -> void:
	if not is_open():
		return
	_i += 1
	if _i >= _pages.size():
		_end()
	else:
		_show_page()


func skip() -> void:
	if is_open():
		_end()


func _show_page() -> void:
	var page: Array = _pages[_i]
	_who.text = page[0]
	_who.visible = page[0] != ""
	_text.text = page[1]
	_text.modulate.a = 0.0
	create_tween().tween_property(_text, "modulate:a", 1.0, 0.25)


func _end() -> void:
	_root.visible = false
	finished.emit()


func _on_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		advance()


func _unhandled_input(event: InputEvent) -> void:
	if not is_open() or not event is InputEventKey or not event.pressed or event.echo:
		return
	get_viewport().set_input_as_handled()
	match (event as InputEventKey).physical_keycode:
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			advance()
		KEY_ESCAPE:
			skip()
