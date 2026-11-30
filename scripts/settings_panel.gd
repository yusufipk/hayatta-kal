class_name SettingsPanel
extends VBoxContainer
## Two volume sliders (music, effects) bound to Settings. Used by the pause
## menu and the map screen.

var music_slider: HSlider
var sfx_slider: HSlider


func _ready() -> void:
	add_theme_constant_override("separation", 16)
	music_slider = _row("Müzik", Settings.music, Settings.set_music, false)
	sfx_slider = _row("Efektler", Settings.sfx, Settings.set_sfx, true)


func _row(title: String, value: float, setter: Callable, preview: bool) -> HSlider:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	var name := UiKit.label(title, 26)
	name.custom_minimum_size = Vector2(150, 0)
	row.add_child(name)
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = value
	slider.custom_minimum_size = Vector2(320, 32)
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.focus_mode = Control.FOCUS_NONE
	row.add_child(slider)
	var percent := UiKit.label("%d%%" % roundi(value * 100.0), 24, Color(0.75, 0.9, 1))
	percent.custom_minimum_size = Vector2(70, 0)
	row.add_child(percent)
	slider.value_changed.connect(func(v: float) -> void:
		setter.call(v)
		percent.text = "%d%%" % roundi(v * 100.0))
	if preview:
		slider.drag_ended.connect(func(_changed: bool) -> void: Audio.play("card_pick", -4.0, 0.0))
	add_child(row)
	return slider
