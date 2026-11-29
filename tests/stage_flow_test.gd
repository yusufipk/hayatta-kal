extends Node
## Plays stage 1 with an unkillable, standing hero and random card picks,
## then checks the win was saved. From the repo root:
##   godot --headless --path . res://tests/stage_flow_test.tscn
## Exits with code 1 on failure or after 120 s of game time without a win.

const TEST_SAVE := "user://test_save.cfg"

var _main: Main
var _failed := false


func _ready() -> void:
	Campaign.save_path = TEST_SAVE
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	Campaign.selected = 0
	Engine.time_scale = 4.0
	Engine.physics_ticks_per_second = 240
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	_main._autopilot = true
	_main.player.max_hp = 1e9
	_main.player.hp = 1e9
	# Flow test, not a balance test: a standing hero needs help with the crowd.
	_main.player.damage *= 5.0


func _process(_delta: float) -> void:
	if _main._won:
		_check(Campaign.unlocked() == 2, "stage 2 unlocked")
		_check(Campaign.is_completed(0), "stage 1 completed")
		var b := Campaign.hero_build()
		_check(int(b.get("level", 0)) > 1, "hero build saved with level > 1")
		_finish()
	elif _main.elapsed > 120.0:
		_check(false, "stage 1 not cleared within 120 s (wave %d)" % _main.director.wave)
		for e in get_tree().get_nodes_in_group(&"enemies"):
			printerr("  alive enemy at ", e.global_position, " dist ", e.global_position.length())
		_finish()


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed = true
		printerr("FAIL: " + what)


func _finish() -> void:
	set_process(false)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	print("stage flow: %s after %.1f s, level %d" % [
		"FAILED" if _failed else "ok", _main.elapsed, _main.player.level])
	get_tree().quit(1 if _failed else 0)
