extends Node
## Boss and splitter in the real game scene (wave spawning off, hero standing
## and unkillable). Checks the boss telegraphs and lands a slam, summons
## helpers, shows and hides its HUD bar, and that a splitter bursts into two
## minis. From the repo root:
##   godot --headless --path . res://tests/boss_behavior_test.tscn
## Exits with code 1 if any check fails.

var _main: Main
var _failed := false


func _ready() -> void:
	Campaign.selected = Campaign.ENDLESS
	Engine.time_scale = 3.0
	_main = load("res://scenes/main.tscn").instantiate()
	add_child(_main)
	_main.director.set_physics_process(false)
	_main.player.set_physics_process(false)
	_main.player.max_hp = 1e9
	_main.player.hp = 1e9
	await _test_boss()
	await _test_splitter()
	_test_arena_widen()
	print("boss behavior: %s" % ("FAILED" if _failed else "ok"))
	get_tree().quit(1 if _failed else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed = true
		printerr("FAIL: " + what)


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _count(kind: Enemy.Kind) -> int:
	var n := 0
	for e in get_tree().get_nodes_in_group(&"enemies"):
		if (e as Enemy).kind == kind:
			n += 1
	return n


func _test_boss() -> void:
	var seen_telegraph := false
	_main.director.boss_title = "Test Boss"
	_main.director._side = 1
	_main.director.wave = 1
	_main.director._spawn_boss()
	var boss: Boss = null
	for e in get_tree().get_nodes_in_group(&"enemies"):
		boss = e as Boss
	_check(boss != null, "director spawned a boss")
	if boss == null:
		return
	_check(boss.title == "Test Boss", "boss carries the stage's title")
	_check(_main.hud._boss_box.visible, "boss bar shown when the boss spawns")
	# Keep the boss away so contact damage does not matter; only its attacks.
	boss.speed = 0.0
	for i in 200:
		await get_tree().physics_frame
		seen_telegraph = seen_telegraph or get_tree().get_nodes_in_group(&"telegraphs").size() > 0
		if boss.slams_done >= 1 and boss.summons_done >= 1:
			break
	_check(boss.volleys_done >= 1, "boss fired red balls")
	_check(seen_telegraph, "boss showed a ground telegraph before slamming")
	var wave_before: int = _main.director.wave
	_main.director.set_physics_process(true)
	_main.director._wave_t = 1000.0
	await _wait(0.3)
	_check(_main.director.wave == wave_before, "no new wave while the boss lives")
	_main.director.set_physics_process(false)
	_check(boss.slams_done >= 1, "boss slammed")
	_check(_main.shake_count >= 1, "a boss slam shakes the camera")
	_check(boss.summons_done >= 1, "boss summoned helpers")
	_check(_count(Enemy.Kind.FAST) >= 3, "summoned fast enemies are in play")
	_main.player.hp = 1e9
	boss.hit(boss.max_hp * 0.4, Vector3.RIGHT)
	_main.player.max_hp = 100.0
	_main.player.hp = 40.0
	_check(_main.hud._boss_bar.value < _main.hud._boss_bar.max_value, "boss bar follows boss health")
	boss.hit(boss.max_hp, Vector3.RIGHT)
	await _wait(0.5)
	_check(not _main.hud._boss_box.visible, "boss bar hidden once the boss is dead")
	_check(_main.player.hp == _main.player.max_hp, "killing a boss in endless mode heals the hero fully")
	_check(_main._choosing and _main.level_up._root.visible, "the boss offers a bonus card")
	var dropped := false
	for g in _main.get_node("Gems").get_children():
		if g is Gem and g.armor:
			dropped = true
	_check(dropped, "the boss drops an armour piece")
	_main._on_upgrade_chosen("damage")
	_check(not get_tree().paused and _main.player.pending_levels == 0, "picking the bonus card resumes the game")
	_check(not is_instance_valid(boss) or boss.dying, "boss died")
	var d: WaveDirector = _main.director
	d._to_spawn = 0
	d._next_wave()
	var base := roundi(WaveDirector.wave_size(d._eff()) * d.difficulty * WaveDirector.COUNT_SCALE)
	_check(d._to_spawn == roundi(WaveDirector.wave_size(d._eff()) * d.difficulty * WaveDirector.COUNT_SCALE * WaveDirector.AFTER_BOSS_CROWD), "the wave after a boss is bigger (%d vs %d)" % [d._to_spawn, base])
	d._to_spawn = 0
	d._next_wave()
	_check(d._to_spawn == roundi(WaveDirector.wave_size(d._eff()) * d.difficulty * WaveDirector.COUNT_SCALE), "the wave after that is normal again")


func _test_splitter() -> void:
	for e in get_tree().get_nodes_in_group(&"enemies"):
		e.remove_from_group(&"enemies")
		e.queue_free()
	await get_tree().process_frame
	var s := Enemy.new()
	s.setup(Enemy.Kind.SPLITTER, 1.0, 1.0, 0.0)
	s.player = _main.player
	s.gem_parent = _main.get_node("Gems")
	_main.get_node("Enemies").add_child(s)
	s.global_position = Vector3(8, 0, 0)
	s.set_physics_process(false)
	s.hit(1e6, Vector3.RIGHT)
	await _wait(0.3)
	_check(_count(Enemy.Kind.MINI) == 2, "a dying splitter leaves exactly two minis (%d)" % _count(Enemy.Kind.MINI))
	_check(get_tree().get_nodes_in_group(&"gems").size() > 0, "splitter still drops a gem")


func _test_arena_widen() -> void:
	var arena: Arena = _main.get_node("Arena")
	var xs := arena._side_bounds.map(func(b): return absf(b.position.x))
	var props := arena._side_props.size()
	var before := get_tree().get_nodes_in_group(&"enemies").size()
	arena.widen_to(4.0)
	var after := arena._side_bounds.map(func(b): return absf(b.position.x))
	_check(after[0] == xs[0] + 4.0 and after[1] == xs[1] + 4.0, "widening moves both side walls out by 4")
	_check(arena.widen == 4.0, "the arena remembers how wide it is")
	arena.widen_to(2.0)
	_check(arena.widen == 4.0, "the arena never narrows")
	arena.widen_to(100.0)
	_check(arena.widen == Arena.MAX_WIDEN, "widening stops at the limit")
	_check(props > 0 and before >= 0, "side props exist")
