extends Node
## Plays out the new cards in the real game scene with stationary, very tough
## enemies: pierce, explosive arrows, orbiting blades and regeneration. From
## the repo root:
##   godot --headless --path . res://tests/upgrade_behavior_test.tscn
## Exits with code 1 if any check fails.

var _main: Main
var _failed := false
var _enemies: Array[Enemy] = []


func _ready() -> void:
	Campaign.selected = Campaign.ENDLESS
	Engine.time_scale = 3.0
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	_main.director.set_physics_process(false)
	_main.player.set_physics_process(false)
	_main.player.max_hp = 1e9
	_main.player.hp = 1e9
	await _test_point_blank()
	await _test_even_multishot()
	await _test_pierce()
	await _test_explosive()
	await _test_orbit()
	await _test_regen()
	print("upgrade behavior: %s" % ("FAILED" if _failed else "ok"))
	get_tree().quit(1 if _failed else 0)


func _spawn(pos: Vector3) -> Enemy:
	var e := Enemy.new()
	e.setup(Enemy.Kind.BRUTE, 1000.0, 1.0, 0.0)
	e.player = _main.player
	e.gem_parent = _main.get_node("Gems")
	_main.get_node("Enemies").add_child(e)
	e.global_position = pos
	e.set_physics_process(false)
	_enemies.append(e)
	return e


func _clear() -> void:
	for e in _enemies:
		e.remove_from_group(&"enemies")
		e.queue_free()
	_enemies.clear()
	await get_tree().process_frame


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _hurt(e: Enemy) -> bool:
	return e.hp < e.max_hp


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed = true
		printerr("FAIL: " + what)


func _test_point_blank() -> void:
	var on_hero := _spawn(Vector3(0.05, 0, 0.05))
	_main.player._shoot(Vector3(1, 0, 1).normalized())
	await _wait(0.4)
	_check(_hurt(on_hero), "an enemy standing on the hero can still be hit")
	await _clear()


func _test_even_multishot() -> void:
	# Spitters stand still 12 units away; a two-arrow fan with no centre arrow
	# must still hit them.
	_main.player.shots = 2
	var far := _spawn(Vector3(12, 0, 0))
	_main.player._shoot(Vector3.RIGHT)
	await _wait(0.8)
	_check(_hurt(far), "a two-arrow fan hits a standing enemy 12 units away")
	await _clear()
	_main.player.shots = 1


func _test_pierce() -> void:
	var line: Array[Enemy] = [_spawn(Vector3(3, 0, 0)), _spawn(Vector3(5, 0, 0)), _spawn(Vector3(7, 0, 0))]
	_main.player._shoot(Vector3.RIGHT)
	await _wait(0.6)
	_check(_hurt(line[0]) and not _hurt(line[1]), "an arrow without pierce stops at the first enemy")
	await _clear()
	line = [_spawn(Vector3(3, 0, 0)), _spawn(Vector3(5, 0, 0)), _spawn(Vector3(7, 0, 0))]
	_main.player.apply_upgrade("pierce")
	_main.player.apply_upgrade("pierce")
	_main.player._shoot(Vector3.RIGHT)
	await _wait(0.6)
	_check(line.all(_hurt), "pierce 2 hurts three enemies in a row")
	await _clear()
	_main.player.pierce = 0


func _test_explosive() -> void:
	var target := _spawn(Vector3(3, 0, 0))
	var near := _spawn(Vector3(3, 0, 1.2))
	var far := _spawn(Vector3(3, 0, 6))
	_main.player.apply_upgrade("explosive")
	_main.player._shoot(Vector3.RIGHT)
	await _wait(0.6)
	_check(_hurt(target), "explosive arrow hits its target")
	_check(_hurt(near), "explosion hurts a nearby enemy")
	_check(not _hurt(far), "explosion spares a far enemy")
	await _clear()
	_main.player.blast = 0.0


func _test_orbit() -> void:
	var e := _spawn(Vector3(BladeOrbit.RADIUS, 0, 0))
	_main.player.apply_upgrade("orbit")
	await _wait(2.5)
	_check(_hurt(e), "an orbiting blade hurts an enemy standing on its path")
	await _clear()
	var hugger := _spawn(Vector3(0.7, 0, 0))
	await _wait(1.0)
	_check(_hurt(hugger), "the inner ring hurts an enemy hugging the hero")
	await _clear()


func _test_regen() -> void:
	_main.player.max_hp = 100.0
	_main.player.hp = 50.0
	_main.player.apply_upgrade("regen")
	_main.player.apply_upgrade("regen")
	_main.player.set_physics_process(true)
	await _wait(3.0)
	_check(_main.player.hp >= 55.0, "regen restores health over time (hp %.1f)" % _main.player.hp)
