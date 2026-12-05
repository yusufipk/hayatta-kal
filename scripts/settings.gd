class_name Settings
extends RefCounted
## Player options: music and effects volume (0..1), stored in the save file's
## "settings" section and applied to the "Music" and "SFX" audio buses that the
## Audio autoload creates. Resetting campaign progress keeps these.

const BUSES := {"Music": "music", "SFX": "sfx"}

## Difficulty levels: enemy count, health and damage are multiplied by `mult`.
## "Zor" (index 2) is the default.
const DIFFICULTIES := [
	{"name": "Kolay", "mult": 0.55},
	{"name": "Normal", "mult": 0.7},
	{"name": "Zor", "mult": 0.85},
	{"name": "Acımasız", "mult": 1.0},
]
const DEFAULT_DIFFICULTY := 2

static var difficulty := DEFAULT_DIFFICULTY
static var music := 1.0
static var sfx := 1.0


static func load_all() -> void:
	var cfg := ConfigFile.new()
	cfg.load(Campaign.save_path)
	music = _volume(cfg.get_value("settings", "music", 1.0))
	sfx = _volume(cfg.get_value("settings", "sfx", 1.0))
	var d = cfg.get_value("settings", "difficulty", DEFAULT_DIFFICULTY)
	difficulty = clampi(int(d), 0, DIFFICULTIES.size() - 1) if d is int or d is float else DEFAULT_DIFFICULTY
	apply()


static func set_music(v: float) -> void:
	music = clampf(v, 0.0, 1.0)
	apply()
	save()


static func difficulty_mult() -> float:
	return DIFFICULTIES[difficulty].mult


static func difficulty_name() -> String:
	return DIFFICULTIES[difficulty].name


## Moves to the next difficulty (wrapping) and saves it.
static func cycle_difficulty() -> void:
	difficulty = (difficulty + 1) % DIFFICULTIES.size()
	save()


static func set_sfx(v: float) -> void:
	sfx = clampf(v, 0.0, 1.0)
	apply()
	save()


static func save() -> void:
	var cfg := ConfigFile.new()
	cfg.load(Campaign.save_path)
	cfg.set_value("settings", "music", music)
	cfg.set_value("settings", "sfx", sfx)
	cfg.set_value("settings", "difficulty", difficulty)
	cfg.save(Campaign.save_path)


static func apply() -> void:
	var levels := {"Music": music, "SFX": sfx}
	for bus in levels:
		var i := AudioServer.get_bus_index(bus)
		if i >= 0:
			AudioServer.set_bus_volume_db(i, db_for(levels[bus]))


## Slider position to decibels; the bottom of the slider is silence.
static func db_for(v: float) -> float:
	return -80.0 if v <= 0.001 else linear_to_db(v)


static func _volume(v) -> float:
	return clampf(float(v), 0.0, 1.0) if v is int or v is float else 1.0
