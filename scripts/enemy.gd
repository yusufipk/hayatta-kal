class_name Enemy
extends CharacterBody3D
## One class for every enemy kind; STATS holds the numbers and `kind` picks the
## behaviour. Spitter, charger and elite reuse the fast and brute models with a
## colour tint and a different size.

enum Kind { FAST, BRUTE, SPITTER, CHARGER, ELITE, SPLITTER, MINI, BOSS, TITAN }

const STATS := {
	Kind.FAST: {"hp": 14.0, "speed": 4.6, "dps": 10.0, "xp": 1, "radius": 0.4, "height": 1.55,
		"model": "res://assets/models/fast.glb", "tint": Color.WHITE, "color": Color(0.55, 0.3, 0.7)},
	Kind.BRUTE: {"hp": 75.0, "speed": 2.1, "dps": 28.0, "xp": 5, "radius": 0.75, "height": 2.5,
		"model": "res://assets/models/brute.glb", "tint": Color.WHITE, "color": Color(0.6, 0.25, 0.2)},
	# Keeps its distance and spits slow bolts.
	Kind.SPITTER: {"hp": 20.0, "speed": 3.0, "dps": 6.0, "xp": 2, "radius": 0.4, "height": 1.7,
		"model": "res://assets/models/fast.glb", "tint": Color(0.55, 1.0, 0.45), "color": Color(0.3, 0.8, 0.3)},
	# Stops, flashes, then dashes in a straight line.
	Kind.CHARGER: {"hp": 40.0, "speed": 2.4, "dps": 24.0, "xp": 3, "radius": 0.6, "height": 2.0,
		"model": "res://assets/models/brute.glb", "tint": Color(1.0, 0.7, 0.35), "color": Color(0.9, 0.5, 0.2)},
	# Huge and slow; drops a lot of XP.
	Kind.ELITE: {"hp": 240.0, "speed": 1.9, "dps": 40.0, "xp": 20, "radius": 1.0, "height": 3.4,
		"model": "res://assets/models/brute.glb", "tint": Color(0.5, 0.6, 1.0), "color": Color(0.3, 0.3, 0.8)},
	# Bursts into two minis when killed.
	Kind.SPLITTER: {"hp": 28.0, "speed": 3.4, "dps": 12.0, "xp": 2, "radius": 0.5, "height": 1.9,
		"model": "res://assets/models/fast.glb", "tint": Color(1.0, 0.45, 0.6), "color": Color(0.9, 0.3, 0.5)},
	# Only ever spawned by a dying splitter; gives no XP.
	Kind.MINI: {"hp": 8.0, "speed": 5.0, "dps": 6.0, "xp": 0, "radius": 0.3, "height": 1.0,
		"model": "res://assets/models/fast.glb", "tint": Color(1.0, 0.55, 0.7), "color": Color(0.9, 0.4, 0.6)},
	# See Boss; the tint is set per stage.
	Kind.BOSS: {"hp": 1400.0, "speed": 3.0, "dps": 45.0, "xp": 60, "radius": 1.6, "height": 5.5,
		"model": "res://assets/models/brute.glb", "tint": Color.WHITE, "color": Color(0.4, 0.2, 0.5)},
	# Late endless mode (wave 50+): replaces the weakest kinds.
	Kind.TITAN: {"hp": 520.0, "speed": 2.3, "dps": 55.0, "xp": 35, "radius": 1.25, "height": 4.0,
		"model": "res://assets/models/brute.glb", "tint": Color(0.95, 0.25, 0.3), "color": Color(0.8, 0.15, 0.2)},
}

const SPITTER_NEAR := 5.5
const SPITTER_FAR := 8.0
const SHOT_RANGE := 10.0
const SHOT_COOLDOWN := 2.2
const SHOT_DAMAGE := 14.0

const CHARGE_MIN := 3.5
const CHARGE_RANGE := 11.0
const CHARGE_WINDUP := 0.7
const CHARGE_TIME := 0.5
const CHARGE_SPEED := 15.0
const CHARGE_COOLDOWN := 3.0

## Seconds spent pushing against an edge prop; past STUCK_TIME the enemy
## walks through props for GHOST_TIME so it cannot stall the final wave.
const STUCK_TIME := 0.6
const GHOST_TIME := 1.5
const PROP_LAYER := 1

enum Charge { CHASE, WINDUP, DASH }

var kind := Kind.FAST
var max_hp := 10.0
var hp := 10.0
var speed := 3.0
var contact_dps := 10.0
var shot_damage := SHOT_DAMAGE
var xp_value := 1
var radius := 0.4
## Multiplies the model colour; set after setup() to override the kind's tint.
var tint := Color.WHITE
var player: Player
var gem_parent: Node
var dying := false
## Enemies killed this run (minis do not count); Main resets it.
static var kills := 0

var _visual: CharacterVisual
var _knock := Vector3.ZERO
var _hp_mult := 1.0
var _speed_mult := 1.0
var _dmg_mult := 1.0
var _stuck_t := 0.0
var _ghost_t := 0.0
var _ability_t := 0.0
var _charge := Charge.CHASE
var _charge_t := 0.0
var _charge_dir := Vector3.ZERO


func setup(k: Kind, hp_mult: float, speed_mult: float, dmg_mult: float) -> void:
	kind = k
	var s: Dictionary = STATS[k]
	max_hp = s.hp * hp_mult
	hp = max_hp
	speed = s.speed * speed_mult * randf_range(0.92, 1.08)
	contact_dps = s.dps * dmg_mult
	shot_damage = SHOT_DAMAGE * dmg_mult
	xp_value = s.xp
	radius = s.radius
	tint = s.tint
	_hp_mult = hp_mult
	_speed_mult = speed_mult
	_dmg_mult = dmg_mult
	_ability_t = randf_range(1.0, 3.0)


func _ready() -> void:
	add_to_group(&"enemies")
	collision_layer = 8
	collision_mask = 1 | 8
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var s: Dictionary = STATS[kind]
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = radius
	cyl.height = s.height
	shape.shape = cyl
	shape.position.y = s.height / 2
	add_child(shape)
	_visual = CharacterVisual.new()
	_visual.model_path = s.model
	_visual.target_height = s.height
	_visual.placeholder_color = s.color
	_visual.tint = tint
	add_child(_visual)


func _physics_process(delta: float) -> void:
	if dying or not is_instance_valid(player):
		return
	var to := player.global_position - global_position
	to.y = 0
	var dist := to.length()
	var dir := to / maxf(dist, 0.001)
	var want := _desired_velocity(dir, dist, delta)
	velocity = want + _knock
	_knock = _knock.move_toward(Vector3.ZERO, 30.0 * delta)
	var before := global_position
	move_and_slide()
	_unstick(before, want.length(), delta)
	global_position.y = 0
	var face := _charge_dir if _charge == Charge.DASH else dir
	if dist > 0.01:
		_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(face.x, face.z), 10.0 * delta)
	_visual.set_motion(1.0 if want.length() > 0.1 else 0.0)
	if dist < radius + Player.RADIUS + 0.15:
		player.take_damage(contact_dps * delta)


## Where the enemy wants to go this frame, before knock-back. Also ticks the
## kind's ability (spitter shots, charger dashes).
func _desired_velocity(dir: Vector3, dist: float, delta: float) -> Vector3:
	match kind:
		Kind.SPITTER:
			_ability_t -= delta
			if _ability_t <= 0.0 and dist < SHOT_RANGE:
				_fire_shot(dir)
				_ability_t = SHOT_COOLDOWN * randf_range(0.9, 1.2)
			if dist > SPITTER_FAR:
				return dir * speed
			if dist < SPITTER_NEAR:
				return -dir * speed * 0.8
			return Vector3.ZERO
		Kind.CHARGER:
			return _charger_velocity(dir, dist, delta)
		_:
			return dir * speed


func _charger_velocity(dir: Vector3, dist: float, delta: float) -> Vector3:
	match _charge:
		Charge.WINDUP:
			_charge_t -= delta
			if _charge_t <= 0.0:
				_charge = Charge.DASH
				_charge_t = CHARGE_TIME
				_charge_dir = dir
			return Vector3.ZERO
		Charge.DASH:
			_charge_t -= delta
			if _charge_t <= 0.0:
				_charge = Charge.CHASE
				_ability_t = CHARGE_COOLDOWN * randf_range(0.9, 1.3)
			return _charge_dir * CHARGE_SPEED
		_:
			_ability_t -= delta
			if _ability_t <= 0.0 and dist > CHARGE_MIN and dist < CHARGE_RANGE:
				_charge = Charge.WINDUP
				_charge_t = CHARGE_WINDUP
				_visual.flash(CHARGE_WINDUP)
			return dir * speed


## Creates another enemy at `pos` with this enemy's strength multipliers and
## adds it next to this one (deferred, so it is safe to call mid-physics).
func spawn_child(k: Kind, pos: Vector3) -> void:
	var e := Enemy.new()
	e.setup(k, _hp_mult, _speed_mult, _dmg_mult)
	e.player = player
	e.gem_parent = gem_parent
	e.position = Vector3(pos.x, 0, pos.z)
	get_parent().add_child.call_deferred(e)


func _fire_shot(dir: Vector3) -> void:
	var shot := EnemyShot.new()
	shot.dir = dir
	shot.damage = shot_damage
	shot.player = player
	get_parent().add_child(shot)
	shot.global_position = global_position + Vector3(0, 1.0, 0) + dir * 0.6


func _unstick(before: Vector3, wanted_speed: float, delta: float) -> void:
	if _ghost_t > 0.0:
		_ghost_t -= delta
		if _ghost_t <= 0.0:
			set_collision_mask_value(PROP_LAYER, true)
		return
	var moved := (global_position - before).length()
	if moved < wanted_speed * delta * 0.3 and global_position.length() > Arena.HALF:
		_stuck_t += delta
		if _stuck_t > STUCK_TIME:
			_stuck_t = 0.0
			_ghost_t = GHOST_TIME
			set_collision_mask_value(PROP_LAYER, false)
	else:
		_stuck_t = 0.0


func hit(dmg: float, from_dir: Vector3) -> void:
	if dying:
		return
	hp -= dmg
	_visual.flash()
	Fx.burst(get_parent(), global_position + Vector3(0, 1.0, 0), Color(1.0, 0.85, 0.5), 4, 3.0, 0.09, 0.25)
	Audio.play("hit", -9.0, 0.12)
	_knock = from_dir * _knock_force()
	if hp <= 0:
		_die()


func _knock_force() -> float:
	match kind:
		Kind.FAST, Kind.SPITTER:
			return 6.0
		Kind.CHARGER:
			return 0.0 if _charge == Charge.DASH else 1.5
		Kind.ELITE, Kind.BOSS, Kind.TITAN:
			return 0.0
		_:
			return 1.5


func _die() -> void:
	dying = true
	if kind != Kind.MINI:
		kills += 1
	Audio.play("brute_die" if kind in [Kind.BRUTE, Kind.ELITE, Kind.BOSS, Kind.TITAN] else "enemy_die", -4.0, 0.1)
	remove_from_group(&"enemies")
	Fx.burst(get_parent(), global_position + Vector3(0, 0.9, 0), (STATS[kind].color as Color).lightened(0.3),
		24 if kind == Kind.BOSS else 10, 5.0, 0.16, 0.5)
	collision_layer = 0
	collision_mask = 0
	if kind == Kind.SPLITTER:
		for side in [-1.0, 1.0]:
			spawn_child(Kind.MINI, global_position + Vector3(side * 0.7, 0, 0))
	if xp_value > 0:
		Fx.floating_text(get_parent(), global_position + Vector3(0, 2.0, 0), "+%d" % xp_value,
			Color(0.55, 0.9, 1.0), 40 if xp_value < 5 else (56 if xp_value < 20 else 72))
		var gem := Gem.new()
		gem.value = xp_value
		gem_parent.add_child(gem)
		gem.global_position = Vector3(global_position.x, 0, global_position.z)
	_visual.set_motion(0.0)
	var tw := create_tween()
	tw.tween_property(_visual, "scale", Vector3(1.2, 0.05, 1.2), 0.18).set_ease(Tween.EASE_IN)
	tw.tween_callback(queue_free)
