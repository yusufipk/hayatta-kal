class_name Shop
extends RefCounted
## Gold and the permanent bonuses bought with it on the map screen. Bonuses
## are small and apply to the hero at the start of every run; level, XP and
## cards are still never carried over. Stored in the save file's "shop" section
## (Campaign.save_path).

const ITEMS := [
	{"id": "hp", "title": "Zırh", "desc": "Azami can +10", "max": 5},
	{"id": "damage", "title": "Güçlü Yay", "desc": "Hasar %5 artar", "max": 5},
	{"id": "speed", "title": "Hızlı Bacaklar", "desc": "Hareket hızı %3 artar", "max": 5},
	{"id": "magnet", "title": "Geniş Cep", "desc": "Toplama alanı %15 artar", "max": 3},
]
const BASE_COST := 50


static func gold() -> int:
	var v = _load().get_value("shop", "gold", 0)
	return maxi(int(v), 0) if v is int or v is float else 0


static func add_gold(n: int) -> void:
	if n <= 0:
		return
	var cfg := _load()
	cfg.set_value("shop", "gold", gold() + n)
	cfg.save(Campaign.save_path)


static func level(id: String) -> int:
	var v = _load().get_value("shop", "levels", {})
	if not v is Dictionary:
		return 0
	var l = v.get(id, 0)
	return clampi(int(l), 0, _max(id)) if l is int or l is float else 0


## Price of the next level, or -1 when the item is maxed out.
static func cost(id: String) -> int:
	var l := level(id)
	return -1 if l >= _max(id) else BASE_COST * (l + 1)


static func buy(id: String) -> bool:
	var c := cost(id)
	if c < 0 or c > gold():
		return false
	var cfg := _load()
	var levels = cfg.get_value("shop", "levels", {})
	if not levels is Dictionary:
		levels = {}
	levels[id] = level(id) + 1
	cfg.set_value("shop", "levels", levels)
	cfg.set_value("shop", "gold", gold() - c)
	cfg.save(Campaign.save_path)
	return true


## Applies every bought bonus to a fresh hero.
static func apply(p: Player) -> void:
	p.max_hp += 10.0 * level("hp")
	p.hp = p.max_hp
	p.damage *= 1.0 + 0.05 * level("damage")
	p.move_speed *= 1.0 + 0.03 * level("speed")
	p.pickup_radius *= 1.0 + 0.15 * level("magnet")
	p.health_changed.emit(p.hp, p.max_hp)
	p.stats_changed.emit()


static func reset() -> void:
	var cfg := _load()
	if cfg.has_section("shop"):
		cfg.erase_section("shop")
	cfg.save(Campaign.save_path)


static func _max(id: String) -> int:
	for item in ITEMS:
		if item.id == id:
			return item.max
	return 0


static func _load() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.load(Campaign.save_path)
	return cfg
