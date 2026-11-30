class_name Hud
extends CanvasLayer

var _time: Label
var _best: Label
var _wave: Label
var _power: Label
var _wave_n := 1
var _lvl := 1
var _hp_bar: ProgressBar
var _hp_text: Label
var _xp_bar: ProgressBar
var _xp_text: Label
var _stats: StatsPanel
var _over: Control
var _over_time: Label
var _over_best: Label
var _over_record: Label
var _banner: Label
var _over_hint: Label
var _win: Control
var _win_title: Label
var _win_sub: Label
var _win_stats: Label
## Set by Main before the first wave: campaign stages show "Dalga 2 / 5" and
## hide the endless best time.
var max_waves := 0
var stage_name := ""

var _win_gold: Label
var _boss_box: Control
var _boss_name: Label
var _boss_bar: ProgressBar


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# Top centre: survived time and best time.
	var top := VBoxContainer.new()
	top.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	top.position.y = 14
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	top.grow_horizontal = Control.GROW_DIRECTION_BOTH
	root.add_child(top)
	_time = _label(52, Color.WHITE)
	_best = _label(20, Color(1, 0.85, 0.45))
	top.add_child(_time)
	top.add_child(_best)

	# Top left: health and wave.
	var tl := VBoxContainer.new()
	tl.position = Vector2(24, 20)
	tl.custom_minimum_size = Vector2(320, 0)
	root.add_child(tl)
	var hp_box := Control.new()
	hp_box.custom_minimum_size = Vector2(320, 30)
	tl.add_child(hp_box)
	_hp_bar = _bar(Color(0.85, 0.2, 0.2))
	_hp_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	hp_box.add_child(_hp_bar)
	_hp_text = _label(18, Color.WHITE)
	_hp_text.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hp_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hp_box.add_child(_hp_text)
	_wave = _label(24, Color(0.9, 0.9, 0.9))
	tl.add_child(_wave)

	# XP bar sits under the health bar (top left); the wave label below it
	# also shows the hero level.
	_xp_bar = _bar(Color(0.25, 0.85, 1.0))
	_xp_bar.custom_minimum_size = Vector2(320, 20)
	tl.add_child(_xp_bar)
	_power = _label(18, Color(1, 0.6, 0.55))
	tl.add_child(_power)
	_xp_text = _label(14, Color.WHITE)
	_xp_text.set_anchors_preset(Control.PRESET_FULL_RECT)
	_xp_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_xp_bar.add_child(_xp_text)
	_stats = StatsPanel.new()
	root.add_child(_stats)

	_banner = _label(44, Color(1, 0.9, 0.6))
	_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_banner.position.y -= 160
	_banner.modulate.a = 0
	root.add_child(_banner)

	_build_boss_bar(root)
	_build_game_over(root)
	_build_victory(root)
	set_health(100, 100)
	set_xp(0, 7, 1)


func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("outline_size", maxi(4, size / 6))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _bar(color: Color) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.55)
	bg.set_corner_radius_all(6)
	bg.border_color = Color(0, 0, 0, 0.8)
	bg.set_border_width_all(2)
	var fg := StyleBoxFlat.new()
	fg.bg_color = color
	fg.set_corner_radius_all(6)
	b.add_theme_stylebox_override("background", bg)
	b.add_theme_stylebox_override("fill", fg)
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


func _build_game_over(root: Control) -> void:
	_over = ColorRect.new()
	(_over as ColorRect).color = Color(0.05, 0.02, 0.02, 0.72)
	_over.set_anchors_preset(Control.PRESET_FULL_RECT)
	_over.visible = false
	root.add_child(_over)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.add_theme_constant_override("separation", 12)
	_over.add_child(box)
	box.add_child(_label(84, Color(0.95, 0.3, 0.25)))
	(box.get_child(0) as Label).text = "DÜŞTÜN"
	_over_time = _label(40, Color.WHITE)
	_over_best = _label(28, Color(1, 0.85, 0.45))
	_over_record = _label(32, Color(0.5, 1, 0.6))
	_over_hint = _label(26, Color(0.85, 0.85, 0.85))
	for c in [_over_time, _over_best, _over_record, _over_hint]:
		box.add_child(c)


func _build_boss_bar(root: Control) -> void:
	_boss_box = Control.new()
	_boss_box.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_boss_box.offset_left = -280
	_boss_box.offset_right = 280
	_boss_box.offset_top = 112
	_boss_box.offset_bottom = 146
	_boss_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_box.visible = false
	root.add_child(_boss_box)
	_boss_bar = _bar(Color(0.7, 0.2, 0.75))
	_boss_bar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_boss_box.add_child(_boss_bar)
	_boss_name = _label(20, Color.WHITE)
	_boss_name.set_anchors_preset(Control.PRESET_FULL_RECT)
	_boss_name.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_boss_box.add_child(_boss_name)


func _build_victory(root: Control) -> void:
	_win = ColorRect.new()
	(_win as ColorRect).color = Color(0.03, 0.05, 0.03, 0.72)
	_win.set_anchors_preset(Control.PRESET_FULL_RECT)
	_win.visible = false
	root.add_child(_win)
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.add_theme_constant_override("separation", 14)
	_win.add_child(box)
	_win_title = _label(76, Color(0.55, 1, 0.6))
	_win_sub = _label(34, Color(1, 0.88, 0.5))
	var hint := _label(26, Color(0.85, 0.85, 0.85))
	hint.text = "Haritaya dönmek için Enter"
	_win_stats = _label(26, Color(0.8, 0.9, 1.0))
	_win_gold = _label(30, Color(1, 0.85, 0.4))
	for c in [_win_title, _win_sub, _win_stats, _win_gold, hint]:
		box.add_child(c)


static func fmt(t: float) -> String:
	var s := int(t)
	return "%02d:%02d" % [s / 60, s % 60]


func set_time(t: float, best: float) -> void:
	_time.text = fmt(t)
	_best.text = "" if max_waves > 0 else "En iyi (%s)  %s" % [Settings.difficulty_name(), fmt(maxf(best, t))]


func set_health(hp: float, max_hp: float) -> void:
	_hp_bar.max_value = max_hp
	_hp_bar.value = hp
	_hp_text.text = "%d / %d" % [ceili(hp), int(max_hp)]


## Hooks the stats panel up to the hero.
func bind_player(p: Player) -> void:
	_stats.bind(p)


func set_xp(xp: int, need: int, level: int, floor := 0) -> void:
	_xp_bar.min_value = floor
	_xp_bar.max_value = need
	_xp_bar.value = xp
	_xp_text.text = "%d / %d" % [xp, need]
	_lvl = level
	_refresh_wave_label()


func set_wave(n: int) -> void:
	_wave_n = n
	_refresh_wave_label()
	var w := "Dalga %d / %d" % [n, max_waves] if max_waves > 0 else "Dalga %d" % n
	if max_waves > 0 and n == max_waves:
		w = "Son dalga!"
	_flash_banner(stage_name + "\n" + w if n == 1 and stage_name != "" else w)


## Shows the current enemy power as one number (WaveDirector.enemy_power).
func set_enemy_power(power: float) -> void:
	_power.text = "Düşman gücü   %.1f" % power


func _refresh_wave_label() -> void:
	var w := "Dalga %d / %d" % [_wave_n, max_waves] if max_waves > 0 else "Dalga %d" % _wave_n
	_wave.text = "%s   ·   Seviye %d" % [w, _lvl]


func _flash_banner(text: String) -> void:
	_banner.text = text
	var tw := create_tween()
	tw.tween_property(_banner, "modulate:a", 1.0, 0.25)
	tw.tween_interval(1.2)
	tw.tween_property(_banner, "modulate:a", 0.0, 0.5)


## A large message in the middle of the screen that fades out.
func show_message(text: String) -> void:
	_flash_banner(text)


func show_boss(title: String, hp: float, max_hp: float) -> void:
	_boss_name.text = title
	set_boss_hp(hp, max_hp)
	_boss_box.visible = true
	_flash_banner("BOSS\n" + title)


func set_boss_hp(hp: float, max_hp: float) -> void:
	_boss_bar.max_value = max_hp
	_boss_bar.value = hp


func hide_boss() -> void:
	_boss_box.visible = false


func show_game_over(t: float, best: float, record: bool) -> void:
	_over_time.text = "Hayatta kaldığın süre  " + fmt(t)
	_over_best.text = "En iyi (%s)  %s" % [Settings.difficulty_name(), fmt(best)]
	_over_record.text = "Yeni rekor!" if record else ""
	if max_waves > 0:
		_over_best.text = ""
		_over_hint.text = "R  tekrar dene        M  haritaya dön"
	else:
		_over_hint.text = "R  yeniden başla        M  haritaya dön"
	_over.visible = true
	_over.modulate.a = 0
	create_tween().tween_property(_over, "modulate:a", 1.0, 0.6)


## `bonus` is a line under the title, e.g. the reward just earned.
func show_victory(title: String, sub: String, bonus := "", stats := "") -> void:
	_win_stats.text = stats
	_win_gold.text = bonus
	_win_title.text = title
	_win_sub.text = sub
	_win.visible = true
	_win.modulate.a = 0
	create_tween().tween_property(_win, "modulate:a", 1.0, 0.6)
