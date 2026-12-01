class_name StatsPanel
extends PanelContainer
## Top-right list of the hero's stats: icon, name, current value and a row of
## pips showing how far the matching card is levelled. Core stats are always
## shown; the rest appear once their card has been taken. Updates on
## Player.stats_changed and flashes the row that changed.

const ROWS := [
	{"id": "damage", "name": "Hasar", "core": true},
	{"id": "fire_rate", "name": "Atış hızı", "core": true},
	{"id": "move_speed", "name": "Hız", "core": true},
	{"id": "multishot", "name": "Ok sayısı", "core": true},
	{"id": "pierce", "name": "Delme", "core": false},
	{"id": "crit", "name": "Kritik", "core": false},
	{"id": "regen", "name": "Yenilenme", "core": false},
	{"id": "magnet", "name": "Toplama", "core": false},
	{"id": "explosive", "name": "Patlama", "core": false},
	{"id": "orbit", "name": "Bıçaklar", "core": false},
	{"id": "armor", "name": "Zırh", "core": false, "icon": "res://assets/icons/max_hp.png"},
]
const PIP_ON := Color(1, 0.85, 0.45)
const PIP_OFF := Color(1, 1, 1, 0.18)

var _player: Player
var _rows := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.04, 0.03, 0.6)
	sb.border_color = Color(0.85, 0.7, 0.35, 0.6)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(12)
	add_theme_stylebox_override("panel", sb)
	set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	grow_horizontal = Control.GROW_DIRECTION_BEGIN
	offset_right = -20
	offset_top = 18
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)
	for def in ROWS:
		box.add_child(_build_row(def))


func _build_row(def: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var icon := TextureRect.new()
	var icon_path: String = def.get("icon", Upgrades.card(def.id).get("icon", ""))
	if ResourceLoader.exists(icon_path):
		icon.texture = load(icon_path)
	icon.custom_minimum_size = Vector2(26, 26)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(icon)
	var name := UiKit.label(def.name, 18)
	name.custom_minimum_size = Vector2(100, 0)
	row.add_child(name)
	var value := UiKit.label("", 18, Color(0.75, 0.9, 1))
	value.custom_minimum_size = Vector2(70, 0)
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(value)
	var pips := HBoxContainer.new()
	pips.add_theme_constant_override("separation", 2)
	pips.custom_minimum_size = Vector2(88, 0)
	pips.alignment = BoxContainer.ALIGNMENT_END
	pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(pips)
	_rows[def.id] = {"box": row, "value": value, "pips": pips, "text": "", "level": -1, "core": def.core}
	return row


func bind(p: Player) -> void:
	_player = p
	p.stats_changed.connect(refresh)
	refresh()


func refresh() -> void:
	if _player == null or _rows.is_empty():
		return
	for id in _rows:
		var r: Dictionary = _rows[id]
		var level := _level(id)
		var text := value_text(id)
		r.box.visible = r.core or level > 0
		(r.value as Label).text = text
		if r.level != level:
			_rebuild_pips(r.pips, level, Player.MAX_ARMOR if id == "armor" else Upgrades.cap(Upgrades.card(id), 0))
		if r.level != -1 and (r.text != text or r.level != level):
			_flash(r.box)
		r.text = text
		r.level = level


## Display text of a stat, e.g. "2.4/sn"; also read by tests.
func value_text(id: String) -> String:
	var p := _player
	match id:
		"damage": return _num(p.damage)
		"fire_rate": return _num(1.0 / p.fire_interval) + "/sn"
		"move_speed": return _num(p.move_speed)
		"multishot": return "%d" % p.shots
		"pierce": return "+%d" % p.pierce
		"crit": return "%d%%" % roundi(p.crit_chance * 100.0)
		"regen": return _num(p.regen) + "/sn"
		"magnet": return _num(p.pickup_radius)
		"explosive": return _num(p.blast)
		"orbit": return "%d" % p.blade_count()
		"armor": return "-%d%%" % roundi((1.0 - pow(0.94, p.armor_pieces())) * 100.0)
	return ""


func is_row_visible(id: String) -> bool:
	return _rows.has(id) and (_rows[id].box as Control).visible


func _level(id: String) -> int:
	return int(_player.taken.get(id, 0))


func _num(v: float) -> String:
	return ("%.1f" % v).trim_suffix(".0")


func _rebuild_pips(pips: HBoxContainer, level: int, cap: int) -> void:
	for c in pips.get_children():
		c.free()
	for i in cap:
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(6, 12)
		pip.color = PIP_ON if i < level else PIP_OFF
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pips.add_child(pip)


func _flash(row: Control) -> void:
	row.modulate = Color(1.8, 1.6, 1.0)
	create_tween().tween_property(row, "modulate", Color.WHITE, 0.6)
