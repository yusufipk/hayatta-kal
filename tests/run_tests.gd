extends Node
## Headless unit tests, run as a scene so autoloads exist. From the repo root:
##   godot --headless --path . res://tests/run_tests.tscn
## Exits with code 1 if any check fails.

const TEST_SAVE := "user://test_save.cfg"

var _failed := 0
var _checks := 0


func _ready() -> void:
	for t in [
		"test_campaign_defaults", "test_campaign_complete", "test_campaign_corrupt_save",
		"test_roll_never_empty", "test_cap_bonus", "test_build_roundtrip", "test_wave_size",
	]:
		Campaign.save_path = TEST_SAVE
		DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
		call(t)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	print("%d checks, %d failed" % [_checks, _failed])
	get_tree().quit(1 if _failed else 0)


func check(ok: bool, what: String) -> void:
	_checks += 1
	if not ok:
		_failed += 1
		printerr("FAIL: " + what)


func test_campaign_defaults() -> void:
	check(Campaign.unlocked() == 1, "fresh save unlocks stage 1 only")
	check(Campaign.hero_build().is_empty(), "fresh save has no hero build")


func test_campaign_complete() -> void:
	Campaign.complete(0)
	check(Campaign.unlocked() == 2, "clearing stage 1 unlocks stage 2")
	check(Campaign.is_completed(0), "stage 1 marked completed")
	Campaign.complete(Campaign.count() - 1)
	check(Campaign.unlocked() == Campaign.count(), "clearing the last stage caps unlocks")
	Campaign.complete(0)
	check(Campaign.unlocked() == Campaign.count(), "replaying stage 1 does not lower unlocks")
	Campaign.reset()
	check(Campaign.unlocked() == 1, "reset locks everything again")


func test_campaign_corrupt_save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("campaign", "unlocked", "abc")
	cfg.set_value("campaign", "hero", 5)
	cfg.save(TEST_SAVE)
	check(Campaign.unlocked() == 1, "bad unlocked value falls back to 1")
	check(Campaign.hero_build().is_empty(), "bad hero value falls back to empty")


func test_roll_never_empty() -> void:
	var taken := {}
	for u in Upgrades.POOL:
		taken[u.id] = u.max
	var hand := Upgrades.roll(3, taken, 0)
	check(hand.size() == 3, "maxed pool still deals 3 cards")
	var fallback_ids := Upgrades.FALLBACK.map(func(f): return f.id)
	check(hand.all(func(c): return c.id in fallback_ids), "maxed pool deals only fallback cards")


func test_cap_bonus() -> void:
	var taken := {}
	for u in Upgrades.POOL:
		taken[u.id] = u.max
	var ids := func(hand: Array) -> Array: return hand.map(func(c): return c.id)
	var seen_at_0 := false
	var seen_at_1 := false
	for i in 50:
		seen_at_0 = seen_at_0 or "fire_rate" in ids.call(Upgrades.roll(3, taken, 0))
		seen_at_1 = seen_at_1 or "fire_rate" in ids.call(Upgrades.roll(3, taken, 1))
	check(not seen_at_0, "capped card is not dealt without bonus")
	check(seen_at_1, "cap bonus lets a capped card be dealt again")


func test_build_roundtrip() -> void:
	var a := Player.new()
	for id in ["damage", "damage", "multishot", "max_hp", "fire_rate", "might"]:
		a.apply_upgrade(id)
	a.level = 7
	a.xp = 3
	a.xp_need = 30
	var b := Player.new()
	b.load_build(a.get_build())
	check(is_equal_approx(a.damage, b.damage), "damage restored")
	check(a.shots == b.shots, "shots restored")
	check(is_equal_approx(a.fire_interval, b.fire_interval), "fire rate restored")
	check(b.hp == b.max_hp and b.max_hp == a.max_hp, "health filled to restored max")
	check(b.level == 7 and b.xp == 3 and b.xp_need == 30, "level and xp restored")
	check(b.taken == a.taken, "picked cards restored")
	a.free()
	b.free()


func test_wave_size() -> void:
	check(WaveDirector.wave_size(1) == 8, "first wave has 8 enemies")
	check(WaveDirector.wave_size(3) > WaveDirector.wave_size(2), "waves grow")
