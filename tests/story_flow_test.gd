extends Node
## Story and gold flow in the real game scene: the first visit to a stage plays
## its intro and holds the waves back, a win plays the outro then shows the
## victory panel and banks the gold, a replay has no dialogue, and dying banks
## half the gold. From the repo root:
##   godot --headless --path . res://tests/story_flow_test.tscn
## Exits with code 1 if any check fails.

const TEST_SAVE := "user://test_save.cfg"

var _failed := false


func _ready() -> void:
	if Autopilot.enabled():
		printerr("FAIL: remove the autopilot flag file before running this test")
		get_tree().quit(1)
		return
	Campaign.save_path = TEST_SAVE
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	Campaign.selected = 0
	Story.skip = false

	var m := await _start()
	_check(m.dialogue.is_open(), "first visit opens the intro")
	_check(get_tree().paused, "the game is paused during the intro")
	_check(m.director.wave == 0, "waves wait for the intro to end")
	m.dialogue.skip()
	_check(not get_tree().paused and m.director.wave == 1, "waves start after the intro")

	m._win()
	_check(m.dialogue.is_open(), "first clear opens the outro")
	_check(not m.hud._win.visible, "victory panel waits for the outro")
	m.dialogue.skip()
	_check(m.hud._win.visible, "victory panel shows after the outro")
	_check(Shop.level("hp") == 1 and m.hud._win_gold.text.contains("Zırh"), "the first win grants and announces the boss reward")
	_check(Campaign.is_completed(0), "stage 1 completed")
	m = await _restart(m)
	_check(not m.dialogue.is_open() and m.director.wave == 1, "a cleared stage starts without dialogue")

	m._on_died()
	_check(Shop.level("hp") == 1, "dying changes no bonuses")
	m = await _restart(m)

	m._win()
	_check(not m.dialogue.is_open() and m.hud._win.visible, "replaying a cleared stage skips the outro")
	_check(Shop.level("hp") == 1 and m.hud._win_gold.text == "", "a replay win grants nothing again")

	Campaign.selected = 3
	m = await _restart(m)
	var want: int = Campaign.stage(3).start_level
	_check(m.player.level == want, "stage 4 starts the hero at level %d (%d)" % [want, m.player.level])
	_check(m.player.hp == m.player.max_hp and m.player.max_hp > 100.0, "the stage 4 hero starts healthy and tougher")
	_check(m.hud._wave.text.ends_with("Seviye %d" % want), "the HUD shows the start level (%s)" % m.hud._wave.text)
	Campaign.selected = Campaign.ENDLESS
	m = await _restart(m)
	_check(m.player.level == 1 and m.player.taken.is_empty(), "endless mode still starts at level 1")

	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	print("story flow: %s" % ("FAILED" if _failed else "ok"))
	get_tree().quit(1 if _failed else 0)


func _start() -> Main:
	var m: Main = load("res://scenes/main.tscn").instantiate()
	add_child(m)
	await get_tree().process_frame
	return m


func _restart(old: Main) -> Main:
	old.queue_free()
	get_tree().paused = false
	await get_tree().process_frame
	return await _start()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed = true
		printerr("FAIL: " + what)
