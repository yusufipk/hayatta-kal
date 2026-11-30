extends Control
## Campaign map: a winding road of stage nodes drawn in code, with the chosen
## stage's story on the right. Arrows or the mouse pick a stage, Enter starts.

const GAME := "res://scenes/main.tscn"
## Node centres on a 1600x900 canvas, first stage bottom left.
const POINTS := [
	Vector2(170, 720), Vector2(390, 590), Vector2(250, 390),
	Vector2(520, 250), Vector2(790, 390), Vector2(930, 160),
]
const NODE_R := 38.0
const GOLD := Color(1, 0.85, 0.45)
const INK := Color(0.93, 0.88, 0.78)

var _sel := 0
var _t := 0.0
var _leaving := false
var _name: Label
var _info: Label
var _story: Label
var _start: Button
var _confirm: ConfirmationDialog
var _gold_label: Label
var _shop: Control
var _settings: Control
var _shop_gold: Label
var _shop_rows: VBoxContainer


func _ready() -> void:
	Main.ensure_input()
	Audio.music(-12.0, 1.0)
	_sel = Campaign.selected if Campaign.selected >= 0 and Campaign.selected < Campaign.unlocked() \
		else Campaign.unlocked() - 1
	_build_ui()
	_refresh()
	if Autopilot.enabled():
		_sel = Campaign.unlocked() - 1
		if Campaign.is_completed(Campaign.count() - 1):
			print("AUTOPILOT campaign complete")
			get_tree().quit()
			return
		_go.call_deferred(_sel)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _build_ui() -> void:
	var title := _label("Lanetli Topraklar", 48, GOLD)
	title.position = Vector2(60, 36)
	add_child(title)
	var sub := _label("Kara Kale'ye giden yol", 22, INK.darkened(0.2))
	sub.position = Vector2(64, 100)
	add_child(sub)

	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.06, 0.05, 0.85)
	sb.border_color = GOLD.darkened(0.3)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", sb)
	panel.position = Vector2(1100, 90)
	panel.custom_minimum_size = Vector2(440, 720)
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)
	_name = _label("", 40, GOLD)
	_info = _label("", 22, Color(0.75, 0.9, 1))
	_story = _label("", 22, INK)
	_story.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_story.custom_minimum_size = Vector2(384, 0)
	_story.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for c in [_name, _info, _story]:
		box.add_child(c)
	_start = _button("Yola Çık  (Enter)", 30)
	_start.pressed.connect(func() -> void: _go(_sel))
	box.add_child(_start)
	var endless := _button("Sonsuz Mod", 24)
	endless.pressed.connect(func() -> void: _go(Campaign.ENDLESS))
	box.add_child(endless)
	var shop := _button("Dükkan", 24)
	shop.pressed.connect(_open_shop)
	box.add_child(shop)
	var options := _button("Ayarlar", 24)
	options.pressed.connect(func() -> void: _settings.visible = true)
	box.add_child(options)
	var reset := _button("İlerlemeyi sıfırla", 18)
	reset.pressed.connect(func() -> void: _confirm.popup_centered())
	box.add_child(reset)

	_confirm = ConfirmationDialog.new()
	_confirm.title = "Emin misin?"
	_confirm.dialog_text = "Tüm bölüm ilerlemesi, altın ve dükkan geliştirmeleri silinecek."
	_confirm.ok_button_text = "Sıfırla"
	_confirm.cancel_button_text = "Vazgeç"
	_confirm.confirmed.connect(func() -> void:
		Campaign.reset()
		_sel = 0
		_refresh())
	add_child(_confirm)
	_gold_label = _label("", 28, Color(1, 0.85, 0.4))
	_gold_label.position = Vector2(1100, 40)
	add_child(_gold_label)
	_build_shop()
	_build_settings()

	var hint := _label("← →  bölüm seç     Enter  başla", 20, INK.darkened(0.35))
	hint.position = Vector2(60, 840)
	add_child(hint)


func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("outline_size", maxi(4, size / 7))
	return l


func _button(text: String, size: int) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", size)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.18, 0.13, 0.08)
	normal.border_color = GOLD.darkened(0.4)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(10)
	normal.set_content_margin_all(10)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.3, 0.22, 0.12)
	hover.border_color = GOLD
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.add_theme_color_override("font_color", INK)
	b.add_theme_color_override("font_hover_color", GOLD)
	return b


func _build_settings() -> void:
	_settings = ColorRect.new()
	(_settings as ColorRect).color = Color(0, 0, 0, 0.6)
	_settings.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings.visible = false
	add_child(_settings)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiKit.panel_style())
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_settings.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 20)
	panel.add_child(box)
	box.add_child(UiKit.label("Ayarlar", 44, UiKit.GOLD))
	box.add_child(SettingsPanel.new())
	var close := UiKit.button("Kapat  (Esc)", 24)
	close.pressed.connect(func() -> void: _settings.visible = false)
	box.add_child(close)


func _build_shop() -> void:
	_shop = ColorRect.new()
	(_shop as ColorRect).color = Color(0, 0, 0, 0.6)
	_shop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_shop.visible = false
	add_child(_shop)
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.07, 0.05, 0.97)
	sb.border_color = GOLD
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(14)
	sb.set_content_margin_all(30)
	panel.add_theme_stylebox_override("panel", sb)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	_shop.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.custom_minimum_size = Vector2(760, 0)
	panel.add_child(box)
	box.add_child(_label("Dükkan", 44, GOLD))
	_shop_gold = _label("", 28, Color(1, 0.85, 0.4))
	box.add_child(_shop_gold)
	_shop_rows = VBoxContainer.new()
	_shop_rows.add_theme_constant_override("separation", 12)
	box.add_child(_shop_rows)
	var note := _label("Kalıcı küçük bonuslar. Kahraman her bölüme o bölümün başlangıç seviyesiyle başlar.", 18, INK.darkened(0.3))
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(note)
	var close := _button("Kapat  (Esc)", 24)
	close.pressed.connect(func() -> void: _shop.visible = false)
	box.add_child(close)


func _open_shop() -> void:
	_refresh_shop()
	_shop.visible = true


func _refresh_shop() -> void:
	_shop_gold.text = "Altın  %d" % Shop.gold()
	_gold_label.text = "Altın  %d" % Shop.gold()
	for c in _shop_rows.get_children():
		c.queue_free()
	for item in Shop.ITEMS:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		var info := _label("%s   %s" % [item.title, item.desc], 24, INK)
		info.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(info)
		row.add_child(_label("%d / %d" % [Shop.level(item.id), item.max], 24, Color(0.75, 0.9, 1)))
		var cost := Shop.cost(item.id)
		var buy := _button("Tamam" if cost < 0 else "Al  (%d)" % cost, 22)
		buy.custom_minimum_size = Vector2(150, 0)
		buy.disabled = cost < 0 or cost > Shop.gold()
		buy.pressed.connect(func() -> void:
			if Shop.buy(item.id):
				Audio.play("card_pick", -6.0, 0.0)
			_refresh_shop())
		row.add_child(buy)
		_shop_rows.add_child(row)


func _refresh() -> void:
	_gold_label.text = "Altın  %d" % Shop.gold()
	var s := Campaign.stage(_sel)
	_name.text = "%d. %s" % [_sel + 1, s.name]
	var done := "   ✓ tamamlandı" if Campaign.is_completed(_sel) else ""
	_info.text = "%d dalga   ·   başlangıç seviyesi %d%s" % [s.waves, s.start_level, done]
	_story.text = s.story


func _draw() -> void:
	var size_scale := size / Vector2(1600, 900)
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.13, 0.1, 0.08))
	var unlocked := Campaign.unlocked()
	# Road: solid where travelled, dotted ahead.
	for i in Campaign.count() - 1:
		var a: Vector2 = POINTS[i] * size_scale
		var b: Vector2 = POINTS[i + 1] * size_scale
		if i + 1 < unlocked:
			draw_line(a, b, Color(0.75, 0.6, 0.35), 8.0, true)
		else:
			draw_dashed_line(a, b, Color(0.5, 0.45, 0.38), 5.0, 14.0)
	var font := ThemeDB.fallback_font
	for i in Campaign.count():
		var p: Vector2 = POINTS[i] * size_scale
		var open := i < unlocked
		var fill := Color(0.62, 0.52, 0.34) if open else Color(0.3, 0.28, 0.26)
		if i == _sel:
			var pulse := 6.0 + sin(_t * 4.0) * 3.0
			draw_circle(p, NODE_R + pulse + 4, Color(GOLD, 0.35))
		draw_circle(p, NODE_R, fill.darkened(0.25))
		draw_arc(p, NODE_R, 0, TAU, 48, GOLD if open else Color(0.45, 0.42, 0.4), 4.0, true)
		var mark := "✓" if Campaign.is_completed(i) else ("%d" % (i + 1) if open else "")
		var col := Color(0.6, 1, 0.6) if Campaign.is_completed(i) else Color.WHITE
		draw_string_outline(font, p + Vector2(-NODE_R, 12), mark, HORIZONTAL_ALIGNMENT_CENTER,
			NODE_R * 2, 32, 6, Color.BLACK)
		draw_string(font, p + Vector2(-NODE_R, 12), mark, HORIZONTAL_ALIGNMENT_CENTER,
			NODE_R * 2, 32, col)
		var name: String = Campaign.stage(i).name
		draw_string_outline(font, p + Vector2(-110, NODE_R + 34), name, HORIZONTAL_ALIGNMENT_CENTER,
			220, 20, 5, Color.BLACK)
		draw_string(font, p + Vector2(-110, NODE_R + 34), name, HORIZONTAL_ALIGNMENT_CENTER,
			220, 20, INK if open else INK.darkened(0.5))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var size_scale := size / Vector2(1600, 900)
		for i in Campaign.unlocked():
			if event.position.distance_to(POINTS[i] * size_scale) < NODE_R + 6:
				if i == _sel and event.double_click:
					_go(i)
				_select(i)


func _unhandled_input(event: InputEvent) -> void:
	if _shop.visible or _settings.visible:
		if event is InputEventKey and event.pressed and (event as InputEventKey).physical_keycode == KEY_ESCAPE:
			_shop.visible = false
			_settings.visible = false
			get_viewport().set_input_as_handled()
		return
	if not event is InputEventKey or not event.pressed or event.echo or _confirm.visible:
		return
	match (event as InputEventKey).physical_keycode:
		KEY_RIGHT, KEY_D, KEY_UP, KEY_W:
			_select(mini(_sel + 1, Campaign.unlocked() - 1))
		KEY_LEFT, KEY_A, KEY_DOWN, KEY_S:
			_select(maxi(_sel - 1, 0))
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			_go(_sel)
		_:
			return
	get_viewport().set_input_as_handled()


func _select(i: int) -> void:
	if i == _sel:
		return
	_sel = i
	Audio.play("card_pick", -10.0, 0.0)
	_refresh()


func _go(i: int) -> void:
	if _leaving:
		return
	_leaving = true
	Campaign.selected = i
	get_tree().change_scene_to_file(GAME)
