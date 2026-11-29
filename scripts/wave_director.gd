class_name WaveDirector
extends Node
## Spawns enemies in waves from the arena edges. Each wave is bigger,
## tougher and faster than the last. In a campaign stage the last wave is
## `max_waves`; clearing it emits `stage_cleared`. Endless mode has no limit.

signal wave_started(n: int)
signal stage_cleared

const WAVE_TIME := 20.0
const MAX_ALIVE := 150
const SPAWN_EDGE := 27.0

var player: Player
var enemy_parent: Node
var gem_parent: Node
var wave := 0
## 0 = endless.
var max_waves := 0
## Added to the wave number for enemy count and strength (later stages).
var wave_offset := 0
var cleared := false

var _wave_t := 0.0
var _to_spawn := 0
var _spawn_t := 0.0
var _interval := 1.0
var _side := 0


func start() -> void:
	_next_wave()


func _next_wave() -> void:
	wave += 1
	_wave_t = 0.0
	_to_spawn += wave_size(wave + wave_offset)
	_interval = 13.0 / float(_to_spawn)
	_spawn_t = 0.0
	_side = randi() % 4
	wave_started.emit(wave)


static func wave_size(n: int) -> int:
	return 4 + n * 4 + int(n * n * 0.3)


func _physics_process(delta: float) -> void:
	if wave == 0 or cleared or player.dead:
		return
	_wave_t += delta
	_spawn_t -= delta
	var alive := get_tree().get_node_count_in_group(&"enemies")
	if _to_spawn > 0 and _spawn_t <= 0.0 and alive < MAX_ALIVE:
		var cluster := mini(_to_spawn, randi_range(2, 5))
		_spawn_cluster(cluster)
		_to_spawn -= cluster
		_spawn_t = _interval * cluster
	var last := max_waves > 0 and wave >= max_waves
	if last:
		if _to_spawn == 0 and alive == 0:
			cleared = true
			stage_cleared.emit()
	elif _wave_t >= WAVE_TIME or (_to_spawn == 0 and alive == 0 and _wave_t > 3.0):
		_next_wave()


func _spawn_cluster(n: int) -> void:
	# Most clusters come from this wave's main side, the rest from anywhere.
	var side := _side if randf() < 0.6 else randi() % 4
	var along := randf_range(-SPAWN_EDGE + 4, SPAWN_EDGE - 4)
	var base: Vector3
	match side:
		0: base = Vector3(along, 0, -SPAWN_EDGE)
		1: base = Vector3(SPAWN_EDGE, 0, along)
		2: base = Vector3(along, 0, SPAWN_EDGE)
		_: base = Vector3(-SPAWN_EDGE, 0, along)
	var w := float(wave + wave_offset - 1)
	var hp_mult := 1.0 + 0.16 * w + 0.01 * w * w
	var speed_mult := 1.0 + minf(0.025 * w, 0.45)
	var dmg_mult := 1.0 + 0.07 * w
	var eff := wave + wave_offset
	var brute_chance := 0.0 if eff < 2 else minf(0.06 + 0.035 * eff, 0.4)
	for i in n:
		var e := Enemy.new()
		var k := Enemy.Kind.BRUTE if randf() < brute_chance else Enemy.Kind.FAST
		e.setup(k, hp_mult, speed_mult, dmg_mult)
		e.player = player
		e.gem_parent = gem_parent
		enemy_parent.add_child(e)
		e.global_position = base + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2))
