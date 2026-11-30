extends Node
## Plays stage 1 with an unkillable, standing hero and random card picks,
## then checks the win and unlock were saved. From the repo root:
##   godot --headless --path . res://tests/stage_flow_test.tscn
## Exits with code 1 on failure or after 180 s of game time without a win.

const TEST_SAVE := "user://test_save.cfg"

var _main: Main
var _failed := false


func _ready() -> void:
	Campaign.save_path = TEST_SAVE
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	Campaign.selected = 0
	Story.skip = true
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
		_check(_main.player.gold > 0, "the run collected gold (%d)" % _main.player.gold)
		_finish()
	elif _main.elapsed > 180.0:
		_check(false, "stage 1 not cleared within 180 s (wave %d)" % _main.director.wave)
		for e in get_tree().get_nodes_in_group(&"enemies"):
			printerr("  alive ", Enemy.Kind.keys()[e.kind], " at ", e.global_position, " hp ", e.hp,
				" nearest_to_hero=", _main.player._nearest_enemy() == e, " paused=", get_tree().paused,
				" arrows=", _main.get_node("Projectiles").get_child_count(), " fire_cd=", _main.player._fire_cd)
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
