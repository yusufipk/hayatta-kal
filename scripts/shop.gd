class_name Shop
extends RefCounted
## Permanent hero bonuses won by beating stage bosses. There is nothing to buy:
## clearing stage i (the first time) grants ITEMS[i % ITEMS.size()], so the
## bonuses are always derived from Campaign's completed stages. They apply to
## the hero at the start of every run; level, XP and cards are never carried
## over.

const ITEMS := [
	{"id": "hp", "title": "Zırh", "desc": "Azami can +10", "max": 5},
	{"id": "damage", "title": "Güçlü Yay", "desc": "Hasar %5 artar", "max": 5},
	{"id": "speed", "title": "Hızlı Bacaklar", "desc": "Hareket hızı %3 artar", "max": 5},
	{"id": "magnet", "title": "Geniş Cep", "desc": "Toplama alanı %15 artar", "max": 3},
]


## The bonus earned by clearing stage `stage_index`.
static func reward_for(stage_index: int) -> Dictionary:
	return ITEMS[posmod(stage_index, ITEMS.size())]


## Level of a bonus: how many cleared stages granted it.
static func level(id: String) -> int:
	var n := 0
	for i in Campaign.count():
		if Campaign.is_completed(i) and reward_for(i).id == id:
			n += 1
	return mini(n, _max(id))


## Applies every earned bonus to a fresh hero.
static func apply(p: Player) -> void:
	p.max_hp += 10.0 * level("hp")
	p.hp = p.max_hp
	p.damage *= 1.0 + 0.05 * level("damage")
	p.move_speed *= 1.0 + 0.03 * level("speed")
	p.pickup_radius *= 1.0 + 0.15 * level("magnet")
	p.health_changed.emit(p.hp, p.max_hp)
	p.stats_changed.emit()


## Old saves may still have a "shop" section; drop it.
static func reset() -> void:
	var cfg := ConfigFile.new()
	cfg.load(Campaign.save_path)
	if cfg.has_section("shop"):
		cfg.erase_section("shop")
		cfg.save(Campaign.save_path)


static func _max(id: String) -> int:
	for item in ITEMS:
		if item.id == id:
			return item.max
	return 0
