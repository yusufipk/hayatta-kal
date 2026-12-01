class_name Main
extends Node3D
## Runs one stage of the campaign (Campaign.selected) or endless mode. A stage
## starts the hero at its fixed start level; endless mode starts at level 1.
## Only stage progress is saved (boss bonuses derive from it).

const SAVE_PATH := "user://save.cfg"
const CAM_OFFSET := Vector3(0, 11.55, 7.35)
const MAP := "res://scenes/map.tscn"
@onready var player: Player = $Player
@onready var hud: Hud = $HUD
@onready var director: WaveDirector = $WaveDirector
@onready var level_up: LevelUpScreen = $LevelUp
@onready var camera: Camera3D = $Camera3D

var dialogue: DialogueScreen
var pause_menu: PauseMenu
## Number of camera shakes so far (tests read it; the shake itself is brief).
var shake_count := 0

var elapsed := 0.0
var best_time := 0.0
var game_over := false
var _choosing := false
var _autopilot := false
var _endless := true
var _stage_index := 0
var _won := false
var _win_pending := false
var _shake := 0.0
var _card_heading := LevelUpScreen.DEFAULT_TITLE
var _last_hp := 0.0


static func ensure_input() -> void:
	var map := {
		&"move_up": [KEY_W, KEY_UP], &"move_down": [KEY_S, KEY_DOWN],
		&"move_left": [KEY_A, KEY_LEFT], &"move_right": [KEY_D, KEY_RIGHT],
		&"restart": [KEY_R], &"to_map": [KEY_M],
	}
	for action in map:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for k in map[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)


func _ready() -> void:
	ensure_input()
	get_tree().paused = false
	best_time = load_best()
	_endless = Campaign.is_endless()
	player.projectile_parent = $Projectiles
	player.health_changed.connect(hud.set_health)
	player.xp_changed.connect(hud.set_xp)
	player.leveled_up.connect(_on_leveled_up)
	player.died.connect(_on_died)
	level_up.chosen.connect(_on_upgrade_chosen)
	Fx.reset()
	Enemy.kills = 0
	dialogue = DialogueScreen.new()
	add_child(dialogue)
	pause_menu = PauseMenu.new()
	add_child(pause_menu)
	pause_menu.resumed.connect(_toggle_pause)
	pause_menu.to_map.connect(_to_map)
	player.health_changed.connect(_on_player_health)
	hud.bind_player(player)
	Shop.apply(player)
	director.player = player
	director.enemy_parent = $Enemies
	director.gem_parent = $Gems
	director.difficulty = Settings.difficulty_mult()
	director.wave_started.connect(hud.set_wave)
	director.wave_started.connect(func(_n: int) -> void:
		hud.set_enemy_power(director.enemy_power()))
	director.wave_started.connect(func(_n: int) -> void: Audio.play("wave", -4.0, 0.0))
	director.stage_cleared.connect(_on_stage_cleared)
	if _endless:
		director.wave_started.connect(func(n: int) -> void:
			var w := WaveDirector.arena_widen(n)
			if w > $Arena.widen:
				$Arena.widen_to(w)
				director.side_extra = w
				hud.show_message("Dalga %d
Arena genişledi!" % n)
			var m := WaveDirector.endless_xp_mult(n)
			if m == player.xp_mult:
				return
			player.xp_mult = m
			player.xp_need = player.xp_floor + player.need_for(player.level)
			player.xp_changed.emit(player.xp, player.xp_need, player.level, player.xp_floor))
	director.boss_spawned.connect(_on_boss_spawned)
	if not _endless:
		_stage_index = clampi(Campaign.selected, 0, Campaign.count() - 1)
		var s := Campaign.stage(_stage_index)
		player.xp_mult = s.xp_mult
		player.start_at_level(s.start_level)
		director.max_waves = s.waves
		for name in s.mix:
			director.kind_weights[Enemy.Kind[name]] = s.mix[name]
		director.wave_offset = s.wave_offset
		director.boss_title = s.boss.name
		director.boss_tint = s.boss.tint
		hud.max_waves = s.waves
		hud.stage_name = "%d. %s" % [_stage_index + 1, s.name]
	Audio.music()
	_begin_stage()
	_autopilot = Autopilot.enabled()
	if _autopilot:
		player.autopilot = true
		Engine.time_scale = 3.0
		Engine.physics_ticks_per_second = 180
	camera.global_position = player.global_position + CAM_OFFSET
	camera.look_at(player.global_position + Vector3(0, 0.5, 0))


## Plays the stage's intro dialogue the first time, then starts the waves.
func _begin_stage() -> void:
	var intro := [] if _endless else Story.take_intro(_stage_index)
	if intro.is_empty():
		director.start()
		return
	get_tree().paused = true
	dialogue.finished.connect(_on_intro_done, CONNECT_ONE_SHOT)
	dialogue.play(intro)


func _on_intro_done() -> void:
	get_tree().paused = false
	director.start()


## Brief camera shake; `amount` is the peak offset in world units.
func shake(amount: float) -> void:
	_shake = maxf(_shake, amount)
	shake_count += 1


func _on_player_health(hp: float, _max_hp: float) -> void:
	# Only real hits shake the screen, not the per-frame trickle of contact damage.
	if _last_hp - hp >= 5.0:
		shake(0.12)
	_last_hp = hp


func _can_pause() -> bool:
	if game_over or _won or _choosing or dialogue.is_open():
		return false
	return pause_menu.is_open() or not get_tree().paused


func _toggle_pause() -> void:
	if pause_menu.is_open():
		pause_menu.close()
		get_tree().paused = false
	elif _can_pause():
		pause_menu.open()
		get_tree().paused = true


func _process(delta: float) -> void:
	if not game_over and not get_tree().paused:
		elapsed += delta
	hud.set_time(elapsed, best_time)
	var target := player.global_position + CAM_OFFSET
	camera.global_position = camera.global_position.lerp(target, 1.0 - exp(-6.0 * delta))
	camera.h_offset = randf_range(-1.0, 1.0) * _shake
	camera.v_offset = randf_range(-1.0, 1.0) * _shake
	_shake = maxf(_shake - delta * 0.9, 0.0)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo \
			and (event as InputEventKey).physical_keycode == KEY_ESCAPE and _can_pause():
		get_viewport().set_input_as_handled()
		_toggle_pause()
		return
	if _won:
		if event is InputEventKey and event.pressed and not event.echo \
				and (event as InputEventKey).physical_keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_M]:
			_to_map()
		return
	if event.is_action_pressed(&"restart"):
		get_tree().paused = false
		get_tree().reload_current_scene()
	elif game_over and event.is_action_pressed(&"to_map"):
		_to_map()


func _to_map() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file(MAP)


func _on_leveled_up() -> void:
	if _choosing or game_over:
		return
	var choices := Upgrades.roll(3, player.taken)
	_choosing = true
	get_tree().paused = true
	Audio.play("level_up", -3.0, 0.0)
	Fx.burst(self, player.global_position + Vector3(0, 1.0, 0), UiKit.GOLD, 24, 6.0, 0.15, 0.7)
	level_up.open(choices, _card_heading)
	_card_heading = LevelUpScreen.DEFAULT_TITLE
	if _autopilot:
		_on_upgrade_chosen.call_deferred(choices.pick_random().id)
		level_up.close()


func _on_upgrade_chosen(id: String) -> void:
	Audio.play("card_pick", -4.0, 0.0)
	player.apply_upgrade(id)
	player.pending_levels -= 1
	_choosing = false
	get_tree().paused = false
	if player.pending_levels > 0:
		_on_leveled_up()
	elif _win_pending:
		_win()


func _on_boss_spawned(boss: Boss) -> void:
	hud.show_boss(boss.title, boss.hp, boss.max_hp)
	boss.health_changed.connect(hud.set_boss_hp)
	boss.defeated.connect(hud.hide_boss)
	boss.defeated.connect(func() -> void: _on_boss_defeated(boss.global_position))
	boss.slammed.connect(func() -> void: shake(0.3))


## In endless mode killing a boss heals the hero fully
## and offers a bonus card (a stage's boss ends the stage, so a card is moot).
func _on_boss_defeated(at := Vector3.ZERO) -> void:
	if game_over:
		return
	if not _endless:
		hud.show_message("BOSS YENİLDİ!")
		return
	player.hp = player.max_hp
	player.health_changed.emit(player.hp, player.max_hp)
	hud.show_message("BOSS YENİLDİ!\nTam can + bonus kart + zırh parçası")
	var piece := Gem.new()
	piece.armor = true
	$Gems.add_child(piece)
	piece.global_position = Vector3(at.x, 0, at.z)
	if not _choosing:
		_card_heading = "Boss ödülü! Bir güç seç"
	player.pending_levels += 1
	_on_leveled_up()


func _on_stage_cleared() -> void:
	if _choosing:
		_win_pending = true
		return
	_win()


func _win() -> void:
	_win_pending = false
	if _won or game_over:
		return
	_won = true
	game_over = true
	var first_clear := not Campaign.is_completed(_stage_index)
	Campaign.complete(_stage_index)
	Audio.play("level_up", -2.0, 0.0)
	var last := _stage_index == Campaign.count() - 1
	if _autopilot:
		print("AUTOPILOT stage %d cleared: %.1f s, level %d" % [_stage_index + 1, elapsed, player.level])
		get_tree().create_timer(1.0).timeout.connect(_to_map)
		return
	get_tree().paused = true
	dialogue.finished.connect(_show_victory.bind(last, first_clear), CONNECT_ONE_SHOT)
	dialogue.play(Story.outro(_stage_index) if first_clear else [])


func _show_victory(last: bool, first_clear: bool) -> void:
	var r := Shop.reward_for(_stage_index)
	var stats := "Süre %s   ·   Öldürülen %d   ·   Seviye %d" % [Hud.fmt(elapsed), Enemy.kills, player.level]
	var bonus := "Boss ödülü: %s (%s)" % [r.title, r.desc] if first_clear else ""
	if last:
		hud.show_victory("LANET KIRILDI!", "Kara Kale düştü. Köyler artık güvende.", bonus, stats)
	else:
		hud.show_victory("BÖLÜM TAMAMLANDI", "%s temizlendi. Yeni yol açıldı: %s" % [
			Campaign.stage(_stage_index).name, Campaign.stage(_stage_index + 1).name], bonus, stats)


func _on_died() -> void:
	game_over = true
	Audio.play("game_over", -2.0, 0.0)
	Audio.music(-26.0, 1.0)
	if _autopilot:
		print("AUTOPILOT died: stage %s, %.1f s, wave %d, level %d" % [
			"endless" if _endless else str(_stage_index + 1), elapsed, director.wave, player.level])
		get_tree().create_timer(1.0).timeout.connect(get_tree().reload_current_scene)
		return
	var record := _endless and elapsed > best_time
	if record:
		best_time = elapsed
		save_best(best_time)
	get_tree().paused = true
	hud.show_game_over(elapsed, best_time, record)


## Endless best times are kept per difficulty ("best_time_<index>"). The old
## single record counts for the default difficulty.
static func best_key(difficulty: int) -> String:
	return "best_time_%d" % difficulty


static func load_best(difficulty := Settings.difficulty) -> float:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		return 0.0
	var legacy = cfg.get_value("score", "best_time", 0.0) if difficulty == Settings.DEFAULT_DIFFICULTY else 0.0
	var v = cfg.get_value("score", best_key(difficulty), legacy)
	return float(v) if v is int or v is float else 0.0


static func save_best(t: float, difficulty := Settings.difficulty) -> void:
	var cfg := ConfigFile.new()
	cfg.load(SAVE_PATH)
	cfg.set_value("score", best_key(difficulty), t)
	cfg.save(SAVE_PATH)
