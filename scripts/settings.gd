class_name Settings
extends RefCounted
## Player options: music and effects volume (0..1), stored in the save file's
## "settings" section and applied to the "Music" and "SFX" audio buses that the
## Audio autoload creates. Resetting campaign progress keeps these.

const BUSES := {"Music": "music", "SFX": "sfx"}

static var music := 1.0
static var sfx := 1.0


static func load_all() -> void:
	var cfg := ConfigFile.new()
	cfg.load(Campaign.save_path)
	music = _volume(cfg.get_value("settings", "music", 1.0))
	sfx = _volume(cfg.get_value("settings", "sfx", 1.0))
	apply()


static func set_music(v: float) -> void:
	music = clampf(v, 0.0, 1.0)
	apply()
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
