class_name Campaign
extends RefCounted
## Stage list and campaign progress. The chosen stage survives scene changes
## in the static `selected` (-1 = endless mode). Progress and the hero's build
## live in the save file next to the endless best time.

const ENDLESS := -1

## `waves`: waves to clear. `wave_offset`: added to the wave number for enemy
## count and strength. `cap_bonus`: how many extra steps each upgrade may go.
## Colours restyle the plaza so stages look apart without new art.
const STAGES := [
	{
		"name": "Taş Meydan",
		"story": "Kara Kale'nin laneti sınırdaki köylere ulaştı. Köyün taş meydanı ilk savunma hattı. Arbaletini al, avcı: meydanı tutarsan yol açılır.",
		"waves": 5, "wave_offset": 0, "cap_bonus": 0,
		"fog": Color(0.62, 0.62, 0.58), "fog_density": 0.006,
		"sky_top": Color(0.3, 0.48, 0.75), "sky_horizon": Color(0.75, 0.72, 0.65),
		"sun": Color(1, 0.95, 0.85), "sun_energy": 1.3, "floor": Color(1, 1, 1),
	},
	{
		"name": "Sisli Orman",
		"story": "Meydanı kurtardın ama akıncılar ormana çekildi. Sis ağaçların arasında kalınlaşıyor; içinde iri gölgeler kıpırdıyor.",
		"waves": 6, "wave_offset": 2, "cap_bonus": 1,
		"fog": Color(0.5, 0.62, 0.55), "fog_density": 0.02,
		"sky_top": Color(0.35, 0.5, 0.45), "sky_horizon": Color(0.6, 0.7, 0.62),
		"sun": Color(0.85, 1, 0.85), "sun_energy": 1.0, "floor": Color(0.75, 0.9, 0.7),
	},
	{
		"name": "Kızıl Vadi",
		"story": "Ormanın ötesinde toprak kızıla dönüyor. Burası lanetin ilk düştüğü yer; düşmanlar daha kalabalık, daha öfkeli.",
		"waves": 7, "wave_offset": 4, "cap_bonus": 2,
		"fog": Color(0.75, 0.45, 0.35), "fog_density": 0.012,
		"sky_top": Color(0.55, 0.3, 0.25), "sky_horizon": Color(0.9, 0.55, 0.4),
		"sun": Color(1, 0.7, 0.5), "sun_energy": 1.4, "floor": Color(1, 0.7, 0.6),
	},
	{
		"name": "Buzul Geçidi",
		"story": "Kale'ye giden tek yol dağların arasından geçiyor. Soğuk nefesini kesiyor, ama geri dönüş yok.",
		"waves": 8, "wave_offset": 6, "cap_bonus": 3,
		"fog": Color(0.75, 0.85, 0.95), "fog_density": 0.016,
		"sky_top": Color(0.45, 0.6, 0.85), "sky_horizon": Color(0.85, 0.9, 0.95),
		"sun": Color(0.85, 0.92, 1), "sun_energy": 1.2, "floor": Color(0.85, 0.95, 1.1),
	},
	{
		"name": "Gölge Bataklığı",
		"story": "Kale'nin eteklerindeki bataklık lanetin beslendiği yer. Işık burada zayıf, düşmanlar ise hiç olmadığı kadar güçlü.",
		"waves": 9, "wave_offset": 8, "cap_bonus": 4,
		"fog": Color(0.35, 0.3, 0.45), "fog_density": 0.022,
		"sky_top": Color(0.2, 0.18, 0.3), "sky_horizon": Color(0.4, 0.35, 0.5),
		"sun": Color(0.75, 0.7, 1), "sun_energy": 0.8, "floor": Color(0.6, 0.6, 0.75),
	},
	{
		"name": "Kara Kale",
		"story": "Lanetin kaynağı karşında. Kale avlusu son savaş alanın. Burada düşersen köyleri kimse koruyamaz.",
		"waves": 10, "wave_offset": 10, "cap_bonus": 5,
		"fog": Color(0.3, 0.12, 0.12), "fog_density": 0.015,
		"sky_top": Color(0.12, 0.05, 0.08), "sky_horizon": Color(0.45, 0.15, 0.12),
		"sun": Color(1, 0.55, 0.45), "sun_energy": 1.1, "floor": Color(0.55, 0.45, 0.45),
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


## The hero as they were at the end of the last cleared stage ({} = fresh).
static func hero_build() -> Dictionary:
	var v = _load().get_value("campaign", "hero", {})
	return v if v is Dictionary else {}


static func save_hero_build(b: Dictionary) -> void:
	var cfg := _load()
	cfg.set_value("campaign", "hero", b)
	cfg.save(save_path)


## Clears campaign progress; the endless best time is kept.
static func reset() -> void:
	var cfg := _load()
	if cfg.has_section("campaign"):
		cfg.erase_section("campaign")
	cfg.save(save_path)


static func _load() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.load(save_path)
	return cfg
