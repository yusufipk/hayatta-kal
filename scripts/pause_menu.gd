class_name PauseMenu
extends CanvasLayer
## Esc menu during a run: resume, volume sliders, back to the map. Main pauses
## the tree and listens to `resumed` / `to_map`.

signal resumed
signal to_map

var _root: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 8
	_root = ColorRect.new()
	(_root as ColorRect).color = Color(0, 0, 0, 0.6)
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	add_child(_root)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.panel_style())
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_root.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 20)
	panel.add_child(box)
	box.add_child(UiKit.label("Duraklatıldı", 48, UiKit.GOLD))
	box.add_child(SettingsPanel.new())
	var resume := UiKit.button("Devam  (Esc)", 28)
	resume.pressed.connect(func() -> void: resumed.emit())
	box.add_child(resume)
	var map := UiKit.button("Haritaya dön", 24)
	map.pressed.connect(func() -> void: to_map.emit())
	box.add_child(map)


func is_open() -> bool:
	return _root != null and _root.visible


func open() -> void:
	_root.visible = true


func close() -> void:
	_root.visible = false
