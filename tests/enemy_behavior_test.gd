extends Node
## Puts one spitter, one charger and one elite near an unkillable hero (wave
## spawning off, enemies made very tough) and checks each kind's ability fires.
## From the repo root:
##   godot --headless --path . res://tests/enemy_behavior_test.tscn
## Exits with code 1 on failure or after 15 s of game time.

var _main: Main
var _spitter: Enemy
var _charger: Enemy
var _elite: Enemy
var _saw_shot := false
var _max_charger_speed := 0.0
var _failed := false


func _ready() -> void:
	Campaign.selected = Campaign.ENDLESS
	Engine.time_scale = 3.0
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	_main.director.set_physics_process(false)
	_main.player.max_hp = 1e9
	_main.player.hp = 1e9
	_main.player.set_physics_process(false)
	_spitter = _spawn(Enemy.Kind.SPITTER, Vector3(14, 0, 0))
	_charger = _spawn(Enemy.Kind.CHARGER, Vector3(0, 0, -9))
	_charger._ability_t = 0.1  # dash right away; the random cooldown made this test flaky
	_elite = _spawn(Enemy.Kind.ELITE, Vector3(-6, 0, 6))


func _spawn(k: Enemy.Kind, pos: Vector3) -> Enemy:
	var e := Enemy.new()
	e.setup(k, 1000.0, 1.0, 1.0)
	e.player = _main.player
	e.gem_parent = _main.get_node("Gems")
	_main.get_node("Enemies").add_child(e)
	e.global_position = pos
	return e


func _physics_process(_delta: float) -> void:
	if get_tree().get_nodes_in_group(&"enemy_shots").size() > 0:
		_saw_shot = true
	_max_charger_speed = maxf(_max_charger_speed, _charger.velocity.length())
	if _main.elapsed > 15.0 or (_saw_shot and _max_charger_speed > 10.0):
		_check(_saw_shot, "spitter fired a bolt")
		_check(_max_charger_speed > 10.0, "charger dashed (peak speed %.1f)" % _max_charger_speed)
		_check(is_instance_valid(_elite) and _elite.max_hp > 200.0 * 1000.0 * 0.99, "elite has elite health")
		set_physics_process(false)
		print("enemy behavior: %s" % ("FAILED" if _failed else "ok"))
		get_tree().quit(1 if _failed else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed = true
		printerr("FAIL: " + what)
