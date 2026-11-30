class_name Boss
extends Enemy
## Stage boss: a giant that alternates telegraphed ground slams with summoning
## a pack of fast enemies. Below half health it slams three times in a row and
## recovers faster. Reuses the brute model with a per-stage tint.

signal health_changed(hp: float, max_hp: float)
signal defeated
## Emitted when a slam lands; Main shakes the camera.
signal slammed

const SLAM_RADIUS := 3.8
const SLAM_WINDUP := 1.1
const SLAM_DAMAGE := 30.0
const SUMMON_WINDUP := 1.0
const RECOVER_TIME := 0.8
const FIRST_ATTACK := 2.5
## Red balls: a fan of VOLLEY_SHOTS (more when enraged) aimed at the hero while
## the boss walks, so it threatens from a distance too.
const VOLLEY_COOLDOWN := 2.4
const VOLLEY_ENRAGED := 1.6
const VOLLEY_SHOTS := 3
const VOLLEY_SPREAD := 0.28
const BALL_DAMAGE := 12.0

enum State { CHASE, SLAM, SUMMON, RECOVER }

var title := "Boss"
var slams_done := 0
var summons_done := 0
var volleys_done := 0

var _state := State.CHASE
var _t := FIRST_ATTACK
var _slams_left := 0
var _slam_at := Vector3.ZERO
var _summon_next := false
var _volley_t := 1.5


func _desired_velocity(dir: Vector3, _dist: float, delta: float) -> Vector3:
	_t -= delta
	match _state:
		State.CHASE:
			_volley_t -= delta
			if _volley_t <= 0.0:
				_volley(dir)
			if _t <= 0.0:
				_begin_attack()
			return dir * speed
		State.SLAM:
			if _t <= 0.0:
				_slam_hit()
			return Vector3.ZERO
		State.SUMMON:
			if _t <= 0.0:
				_summon()
			return Vector3.ZERO
		_:
			if _t <= 0.0:
				_state = State.CHASE
				_t = _cooldown()
			return Vector3.ZERO


func _volley(dir: Vector3) -> void:
	volleys_done += 1
	_volley_t = VOLLEY_ENRAGED if _enraged() else VOLLEY_COOLDOWN
	var n := VOLLEY_SHOTS + (2 if _enraged() else 0)
	Audio.play("shoot", -8.0, 0.1)
	for i in n:
		var shot := EnemyShot.new()
		shot.red = true
		shot.dir = dir.rotated(Vector3.UP, (i - (n - 1) / 2.0) * VOLLEY_SPREAD)
		shot.damage = BALL_DAMAGE * _dmg_mult
		shot.player = player
		get_parent().add_child(shot)
		shot.global_position = global_position + Vector3(0, 1.8, 0) + shot.dir * (radius + 0.4)


func _enraged() -> bool:
	return hp < max_hp * 0.5


func _cooldown() -> float:
	return 2.0 if _enraged() else 3.0


func _begin_attack() -> void:
	if _summon_next:
		_state = State.SUMMON
		_t = SUMMON_WINDUP
		_visual.flash(SUMMON_WINDUP)
	else:
		_slams_left = 3 if _enraged() else 1
		_start_slam()
	_summon_next = not _summon_next


func _start_slam() -> void:
	_state = State.SLAM
	_t = SLAM_WINDUP
	_slam_at = player.global_position
	_slam_at.y = 0.0
	var mark := GroundTelegraph.new()
	mark.radius = SLAM_RADIUS
	mark.duration = SLAM_WINDUP
	get_parent().add_child(mark)
	mark.global_position = _slam_at
	_visual.flash(0.25)


func _slam_hit() -> void:
	slams_done += 1
	Audio.play("brute_die", -8.0, 0.05)
	Fx.burst(get_parent(), _slam_at + Vector3(0, 0.3, 0), Color(1.0, 0.55, 0.3), 30, 7.0, 0.2, 0.6)
	slammed.emit()
	var d := player.global_position - _slam_at
	if Vector2(d.x, d.z).length() < SLAM_RADIUS + Player.RADIUS:
		player.take_damage(SLAM_DAMAGE * _dmg_mult)
	_slams_left -= 1
	if _slams_left > 0:
		_start_slam()
	else:
		_state = State.RECOVER
		_t = RECOVER_TIME


func _summon() -> void:
	summons_done += 1
	var count := 4 if _enraged() else 3
	for i in count:
		var a := TAU * i / count + randf() * 0.5
		spawn_child(Kind.FAST, global_position + Vector3(cos(a), 0, sin(a)) * (radius + 1.0))
	_state = State.RECOVER
	_t = RECOVER_TIME


func hit(dmg: float, from_dir: Vector3) -> void:
	super.hit(dmg, from_dir)
	health_changed.emit(maxf(hp, 0.0), max_hp)


func _die() -> void:
	defeated.emit()
	super._die()
