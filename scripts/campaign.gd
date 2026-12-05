class_name Campaign
extends RefCounted
## Stage list and campaign progress. The chosen stage survives scene changes
## in the static `selected` (-1 = endless mode). Progress lives in the save
## file next to the endless best time. The hero is never saved: every run of a
## stage starts at that stage's `start_level` with a fixed set of free cards.

const ENDLESS := -1

## `waves`: waves to clear. `wave_offset`: added to the wave number for enemy
## count, strength and which enemy kinds appear. `start_level`: the level the
## hero starts the stage at (Player.start_at_level). `xp_mult`: how much more XP each level costs in this stage (later
## stages level up slower; the higher start levels offset the fewer cards).
## `mix`: enemy kind name -> factor on its spawn chance (WaveDirector.kind_weights),
## so each stage favours different enemies.
## `boss`: the stage's final-wave
## boss (name shown on the HUD, tint over the brute model).
const STAGES := [
	{
		"name": "Taş Meydan",
		"story": "Kara Kale'nin laneti sınırdaki köylere ulaştı. Köyün taş meydanı ilk savunma hattı. Arbaletini al, avcı: meydanı tutarsan yol açılır.",
		"waves": 5, "wave_offset": 0, "start_level": 1, "xp_mult": 1.0,
		"mix": {},
		"boss": {"name": "Taş Muhafız", "tint": Color(0.75, 0.75, 0.8)},
	},
	{
		"name": "Sisli Orman",
		"story": "Meydanı kurtardın ama akıncılar ormana çekildi. Sis ağaçların arasında kalınlaşıyor; içinde iri gölgeler kıpırdıyor.",
		"waves": 6, "wave_offset": 2, "start_level": 7, "xp_mult": 1.5,
		"mix": {"SPITTER": 2.2},
		"boss": {"name": "Orman Ruhu", "tint": Color(0.5, 1.0, 0.55)},
	},
	{
		"name": "Kızıl Vadi",
		"story": "Ormanın ötesinde toprak kızıla dönüyor. Burası lanetin ilk düştüğü yer; düşmanlar daha kalabalık, daha öfkeli.",
		"waves": 7, "wave_offset": 4, "start_level": 10, "xp_mult": 2.0,
		"mix": {"CHARGER": 2.0, "BRUTE": 1.3},
		"boss": {"name": "Kızıl Dev", "tint": Color(1.0, 0.45, 0.35)},
	},
	{
		"name": "Buzul Geçidi",
		"story": "Kale'ye giden tek yol dağların arasından geçiyor. Soğuk nefesini kesiyor, ama geri dönüş yok.",
		"waves": 8, "wave_offset": 6, "start_level": 14, "xp_mult": 2.5,
		"mix": {"SPLITTER": 2.2, "BRUTE": 1.2},
		"boss": {"name": "Buzul Devi", "tint": Color(0.6, 0.85, 1.3)},
	},
	{
		"name": "Gölge Bataklığı",
		"story": "Kale'nin eteklerindeki bataklık lanetin beslendiği yer. Işık burada zayıf, düşmanlar ise hiç olmadığı kadar güçlü.",
		"waves": 9, "wave_offset": 8, "start_level": 17, "xp_mult": 3.0,
		"mix": {"SPITTER": 1.6, "CHARGER": 1.6},
		"boss": {"name": "Gölge Efendisi", "tint": Color(0.7, 0.5, 1.0)},
	},
	{
		"name": "Kara Kale",
		"story": "Lanetin kaynağı karşında. Kale avlusu son savaş alanın. Burada düşersen köyleri kimse koruyamaz.",
		"waves": 10, "wave_offset": 10, "start_level": 21, "xp_mult": 3.5,
		"mix": {"ELITE": 2.0, "SPITTER": 1.3, "CHARGER": 1.3},
		"boss": {"name": "Kara Kale Lordu", "tint": Color(0.5, 0.35, 0.55)},
	},
]

static var selected := 0
static var save_path := "user://save.cfg"


static func count() -> int:
	return STAGES.size()


static func stage(i: int) -> Dictionary:
	return STAGES[clampi(i, 0, count() - 1)]


static func is_endless() -> bool:
	return selected == ENDLESS


## Number of stages the player may enter (at least 1, at most count()).
static func unlocked() -> int:
	var v = _load().get_value("campaign", "unlocked", 1)
	if not (v is int or v is float):
		return 1
	return clampi(int(v), 1, count())


static func is_completed(i: int) -> bool:
	var v = _load().get_value("campaign", "completed", [])
	return v is Array and i in v


static func complete(i: int) -> void:
	var cfg := _load()
	var done = cfg.get_value("campaign", "completed", [])
	if not done is Array:
		done = []
	if not i in done:
		done.append(i)
	cfg.set_value("campaign", "completed", done)
	cfg.set_value("campaign", "unlocked", maxi(unlocked(), mini(i + 2, count())))
	cfg.save(save_path)


## Clears campaign progress (and with it the boss bonuses); the endless best time is kept.
static func reset() -> void:
	var cfg := _load()
	for section in ["campaign", "shop"]:
		if cfg.has_section(section):
			cfg.erase_section(section)
	cfg.save(save_path)


static func _load() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.load(save_path)
	return cfg
