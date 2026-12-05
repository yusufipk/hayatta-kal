class_name WaveDirector
extends Node
## Spawns enemies in waves from the arena edges. Each wave is bigger,
## tougher and faster than the last. In a campaign stage the last wave is
## `max_waves`; clearing it emits `stage_cleared`. Endless mode has no limit.

signal wave_started(n: int)
signal stage_cleared
signal boss_spawned(boss: Boss)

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
## Look of the boss: stages set these; endless mode keeps the defaults.
var boss_title := "Lanetin Gölgesi"
var boss_tint := Color(0.7, 0.5, 1.0)

var _wave_t := 0.0
var _to_spawn := 0
var _spawn_t := 0.0
var _interval := 1.0
var _side := 0
## Enemy count, health and damage multiplier (Settings difficulty; Main sets it).
var difficulty := 0.85
## Per-kind factors on spawn chances (Enemy.Kind -> float); set per stage.
var kind_weights := {}
## The arena is wider by this much on each side (endless mode, from wave 30).
var side_extra := 0.0
var _boss: Enemy
var _after_boss := false


func start() -> void:
	_next_wave()


func _next_wave() -> void:
	wave += 1
	_wave_t = 0.0
	var count := wave_size(_eff()) * difficulty * (AFTER_BOSS_CROWD if _after_boss else 1.0)
	if _tier() > 0:
		count *= LATE_COUNT
	_to_spawn += roundi(count)
	_after_boss = false
	_interval = 13.0 / float(_to_spawn)
	_spawn_t = 0.0
	_side = randi() % 4
	wave_started.emit(wave)
	if boss_due(wave, wave_offset, max_waves):
		_spawn_boss()


## A campaign stage ends with a boss; endless mode brings one every 10th wave.
static func boss_due(wave_no: int, offset: int, last_wave: int) -> bool:
	if last_wave > 0:
		return wave_no == last_wave
	return (wave_no + offset) % 10 == 0


## Endless mode eases off after this wave: difficulty then grows at only
## ENDLESS_EASE (0.45) of the wave rate, so waves 11+ stay manageable longer.
## Global difficulty knob: enemy count, health and damage in every wave and
## mode are multiplied by this (0.85 = 15% easier).
## Endless mode: levels cost more XP as waves grow (enemy counts rise much
## faster than the XP a level needs). Flat up to wave 8, then +14% per wave.
static func endless_xp_mult(wave_no: int) -> float:
	return 1.0 + 0.14 * maxf(0.0, wave_no - 8.0)


## The wave right after a boss is this much bigger, since the field is empty.
const AFTER_BOSS_CROWD := 1.5
const ENDLESS_EASE_FROM := 10
const ENDLESS_EASE := 0.45


## The difficulty level used for counts, strength and enemy kinds. Campaign
## stages use the effective wave as is.
## Extra half-width of the endless arena: 4 units at wave 30, then 4 more every
## 10 waves, up to 12.
static func arena_widen(wave_no: int) -> float:
	if wave_no < 30:
		return 0.0
	return minf(4.0 * (1 + (wave_no - 30) / 10), 12.0)


static func eased(eff: int, endless: bool) -> int:
	if not endless or eff <= ENDLESS_EASE_FROM:
		return eff
	return ENDLESS_EASE_FROM + int((eff - ENDLESS_EASE_FROM) * ENDLESS_EASE)


func _eff() -> int:
	return eased(wave + wave_offset, max_waves == 0)


static func wave_size(n: int) -> int:
	return 4 + n * 4 + int(n * n * 0.22)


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
	elif _boss_alive():
		pass  # no new wave until the boss is dead
	elif _wave_t >= WAVE_TIME or (_to_spawn == 0 and alive == 0 and _wave_t > 3.0):
		_next_wave()


## Late endless mode (wave 50 and on): every 10 waves the weakest enemy kind
## stops spawning, TITANs join, and there are fewer but tougher enemies (less
## to draw and simulate).
const LATE_FROM := 50
const LATE_STEP := 10
const LATE_COUNT := 0.7
const LATE_HP := 1.3
const WEAK_ORDER := [Enemy.Kind.FAST, Enemy.Kind.SPITTER, Enemy.Kind.SPLITTER, Enemy.Kind.CHARGER, Enemy.Kind.BRUTE]


## 0 before wave 50 (and in campaign stages), then 1 for waves 50-59, 2 for 60-69...
static func late_tier(wave_no: int, endless: bool) -> int:
	if not endless or wave_no < LATE_FROM:
		return 0
	return 1 + (wave_no - LATE_FROM) / LATE_STEP


func _tier() -> int:
	return late_tier(wave, max_waves == 0)


## Full spawn distribution (sums to 1, FAST included) for a wave. From tier 1 the
## weakest `tier` kinds are removed and TITANs are added; their share goes to
## the stronger kinds.
static func kind_mix(eff: int, weights := {}, tier := 0) -> Dictionary:
	var mix := kind_chances(eff, weights)
	var rest := 1.0
	for k in mix:
		rest -= mix[k]
	mix[Enemy.Kind.FAST] = maxf(rest, 0.0)
	if tier <= 0:
		return mix
	mix[Enemy.Kind.TITAN] = minf(0.12 + 0.03 * (tier - 1), 0.4)
	for i in mini(tier, WEAK_ORDER.size()):
		mix[WEAK_ORDER[i]] = 0.0
	var sum := 0.0
	for k in mix:
		sum += mix[k]
	for k in mix:
		mix[k] /= sum
	return mix


## Weighted chances never take more than this share; the rest is fast enemies.
const MAX_SPECIAL := 0.85


## Chance of each non-fast kind for an effective wave number (stage offset
## included). Whatever is left over is a fast enemy.
static func kind_chances(eff: int, weights := {}) -> Dictionary:
	var K := Enemy.Kind
	var base := {
		K.ELITE: 0.0 if eff < 12 else minf(0.02 + 0.01 * (eff - 12), 0.12),
		K.CHARGER: 0.0 if eff < 9 else minf(0.03 + 0.01 * (eff - 9), 0.16),
		K.SPLITTER: 0.0 if eff < 6 else minf(0.04 + 0.01 * (eff - 6), 0.12),
		K.SPITTER: 0.0 if eff < 5 else minf(0.05 + 0.01 * (eff - 5), 0.18),
		K.BRUTE: 0.0 if eff < 2 else minf(0.06 + 0.035 * eff, 0.3),
	}
	var sum := 0.0
	for k in base:
		base[k] *= float(weights.get(k, 1.0))
		sum += base[k]
	# Keep fast enemies in the mix.
	if sum > MAX_SPECIAL:
		for k in base:
			base[k] *= MAX_SPECIAL / sum
	return base


## `roll` in [0, 1). The rarest kinds are checked first.
static func pick_kind(eff: int, roll: float, weights := {}, tier := 0) -> Enemy.Kind:
	if tier > 0:
		var mix := kind_mix(eff, weights, tier)
		var acc2 := 0.0
		for k in [Enemy.Kind.TITAN, Enemy.Kind.ELITE, Enemy.Kind.CHARGER, Enemy.Kind.SPLITTER, Enemy.Kind.SPITTER, Enemy.Kind.BRUTE, Enemy.Kind.FAST]:
			acc2 += mix.get(k, 0.0)
			if roll < acc2:
				return k
		# Rounding: the strongest remaining kind.
		return Enemy.Kind.TITAN
	var chances := kind_chances(eff, weights)
	var acc := 0.0
	for k in [Enemy.Kind.ELITE, Enemy.Kind.CHARGER, Enemy.Kind.SPLITTER, Enemy.Kind.SPITTER, Enemy.Kind.BRUTE]:
		acc += chances[k]
		if roll < acc:
			return k
	return Enemy.Kind.FAST


## Past wave 14 health and damage also grow exponentially so enemies keep up
## with a hero who has taken every card. Waves 1-14 stay gentle.
static func hp_mult(eff: int) -> float:
	var w := float(eff - 1)
	return (1.0 + 0.12 * w + 0.008 * w * w) * pow(1.055, maxf(0.0, eff - 14.0))


static func dmg_mult(eff: int) -> float:
	return (1.0 + 0.05 * (eff - 1)) * pow(1.022, maxf(0.0, eff - 14.0))


static func speed_mult(eff: int) -> float:
	return 1.0 + minf(0.02 * (eff - 1), 0.5)


func _edge_point(side: int) -> Vector3:
	var wide := SPAWN_EDGE + side_extra
	var along_x := randf_range(-wide + 4, wide - 4)
	var along_z := randf_range(-SPAWN_EDGE + 4, SPAWN_EDGE - 4)
	match side:
		0: return Vector3(along_x, 0, -SPAWN_EDGE)
		1: return Vector3(wide, 0, along_z)
		2: return Vector3(along_x, 0, SPAWN_EDGE)
		_: return Vector3(-wide, 0, along_z)


## One number for how strong the current enemies are: the XP an average enemy
## of this wave is worth, scaled by their health and damage.
func enemy_power() -> float:
	var eff := _eff()
	var mix := kind_mix(eff, kind_weights, _tier())
	var avg := 0.0
	for k in mix:
		avg += mix[k] * float(Enemy.STATS[k].xp)
	var hp := hp_mult(eff) * difficulty * (LATE_HP if _tier() > 0 else 1.0)
	return avg * sqrt(hp * dmg_mult(eff) * difficulty)


func _boss_alive() -> bool:
	return is_instance_valid(_boss) and not _boss.dying


func _spawn_boss() -> void:
	var eff := _eff()
	var b := Boss.new()
	b.setup(Enemy.Kind.BOSS, hp_mult(eff) * difficulty, speed_mult(eff), dmg_mult(eff) * difficulty)
	b.title = boss_title
	b.tint = boss_tint
	b.player = player
	b.gem_parent = gem_parent
	enemy_parent.add_child(b)
	b.global_position = _edge_point(_side)
	_boss = b
	_after_boss = true
	boss_spawned.emit(b)


func _spawn_cluster(n: int) -> void:
	# Most clusters come from this wave's main side, the rest from anywhere.
	var base := _edge_point(_side if randf() < 0.6 else randi() % 4)
	var eff := _eff()
	for i in n:
		var e := Enemy.new()
		e.setup(pick_kind(eff, randf(), kind_weights, _tier()), hp_mult(eff) * difficulty * (LATE_HP if _tier() > 0 else 1.0), speed_mult(eff), dmg_mult(eff) * difficulty)
		e.player = player
		e.gem_parent = gem_parent
		enemy_parent.add_child(e)
		e.global_position = base + Vector3(randf_range(-2, 2), 0, randf_range(-2, 2))
