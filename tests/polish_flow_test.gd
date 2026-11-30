extends Node
## Pause menu, camera shake and particle bursts in the real game scene. From
## the repo root:
##   godot --headless --path . res://tests/polish_flow_test.tscn
## Exits with code 1 if any check fails.

const TEST_SAVE := "user://test_save.cfg"

var _failed := false


func _ready() -> void:
	Campaign.save_path = TEST_SAVE
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	Campaign.selected = Campaign.ENDLESS
	var m: Main = load("res://scenes/main.tscn").instantiate()
	add_child(m)
	# No waves and no auto-fire: real fights would add their own bursts and shakes.
	m.director.set_physics_process(false)
	await get_tree().process_frame
	for e in get_tree().get_nodes_in_group(&"enemies"):
		e.queue_free()
	m.player.set_physics_process(false)

	_check(not m.pause_menu.is_open() and not get_tree().paused, "the game starts unpaused")
	var esc := InputEventKey.new()
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	m._unhandled_input(esc)
	_check(m.pause_menu.is_open() and get_tree().paused, "Esc opens the pause menu and pauses")
	m._unhandled_input(esc)
	_check(not m.pause_menu.is_open() and not get_tree().paused, "Esc again resumes")
	m.pause_menu.open()
	get_tree().paused = true
	m.pause_menu.resumed.emit()
	_check(not m.pause_menu.is_open() and not get_tree().paused, "the Devam button resumes")

	m._choosing = true
	m._unhandled_input(esc)
	_check(not m.pause_menu.is_open(), "Esc is ignored while choosing a card")
	m._choosing = false
	get_tree().paused = true
	m._unhandled_input(esc)
	_check(not m.pause_menu.is_open(), "Esc does not stack on another pause (e.g. level-up)")
	get_tree().paused = false

	var shakes := m.shake_count
	m.player.take_damage(1.0)
	_check(m.shake_count == shakes, "a trickle of damage does not shake the screen")
	m.player.take_damage(20.0)
	_check(m.shake_count == shakes + 1, "a heavy hit shakes the screen")
	await get_tree().process_frame
	_check(absf(m.camera.h_offset) + absf(m.camera.v_offset) > 0.0, "the camera is displaced while shaking")
	await get_tree().create_timer(1.5).timeout
	_check(m.camera.h_offset == 0.0 and m.camera.v_offset == 0.0, "the shake dies down")

	var e := Enemy.new()
	e.setup(Enemy.Kind.BRUTE, 1000.0, 1.0, 0.0)
	e.player = m.player
	e.gem_parent = m.get_node("Gems")
	m.get_node("Enemies").add_child(e)
	e.global_position = Vector3(5, 0, 0)
	e.set_physics_process(false)
	Fx.reset()
	e.hit(1.0, Vector3.RIGHT)
	_check(Fx.active == 1, "hitting an enemy spawns a spark burst")
	e.hit(1e9, Vector3.RIGHT)
	_check(Fx.active == 3, "the killing blow adds a spark and a death burst (%d)" % Fx.active)
	_check(Fx.texts == 1, "a kill shows its XP as floating text (%d)" % Fx.texts)
	await get_tree().create_timer(1.5).timeout
	_check(Fx.active == 0, "bursts clean themselves up (%d left)" % Fx.active)
	_check(Fx.texts == 0, "floating texts fade away (%d left)" % Fx.texts)

	m.player.add_xp(2)
	_check(m.hud._xp_text.text == "2 / 5", "the XP bar shows numbers (%s)" % m.hud._xp_text.text)
	m.player.apply_upgrade("pierce")
	_check(m.hud._stats.is_row_visible("pierce"), "taking a card adds its row to the HUD stats")

	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	print("polish flow: %s" % ("FAILED" if _failed else "ok"))
	get_tree().quit(1 if _failed else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed = true
		printerr("FAIL: " + what)
