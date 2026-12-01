class_name Player
extends CharacterBody3D

signal died
signal health_changed(hp: float, max_hp: float)
## `xp` and `need` are running totals; the bar of the current level runs from
## `floor` (the total at the previous level-up) to `need`.
signal xp_changed(xp: int, need: int, level: int, floor: int)
signal leveled_up
## Any change to the stats StatsPanel shows (cards, start level, shop bonuses).
signal stats_changed

const RADIUS := 0.4
## Angle between neighbouring arrows of a multishot fan. Small enough that a
## two-arrow fan (no centre arrow) still hits a standing target at spitter range.
const FAN_DEGREES := 6.0
const MODEL_PATH := "res://assets/models/hero.glb"
const IDLE_PATH := "res://assets/models/hero_idle.glb"

var max_hp := 100.0
var hp := 100.0
var move_speed := 6.0
var fire_interval := 0.55
var damage := 10.0
var shots := 1
var attack_range := 14.0
var pickup_radius := 4.5
## Extra enemies an arrow passes through.
var pierce := 0
var crit_chance := 0.0
## Health per second.
var regen := 0.0
## Arrow explosion radius (0 = no explosions).
var blast := 0.0
var xp := 0
var level := 1
var xp_need := 7
## Total XP at the last level-up: XP never resets, it keeps adding up.
var xp_floor := 0
## Multiplies the XP every level costs; Main sets it per campaign stage.
var xp_mult := 1.0
var pending_levels := 0
var taken: Dictionary = {}
var dead := false
var projectile_parent: Node
var autopilot := false

var _fire_cd := 0.0
var _regen_acc := 0.0
var _orbit: BladeOrbit
var _hurt_flash_cd := 0.0
var _visual: CharacterVisual
var _aim_dir := Vector3.BACK


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1 | 2
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = RADIUS
	cyl.height = 1.8
	shape.shape = cyl
	shape.position.y = 0.9
	add_child(shape)
	_visual = CharacterVisual.new()
	_visual.model_path = MODEL_PATH
	_visual.extra_anim_paths = [IDLE_PATH]
	_visual.target_height = 1.85
	_visual.placeholder_color = Color(0.2, 0.6, 0.6)
	add_child(_visual)


func _physics_process(delta: float) -> void:
	if dead:
		return
	var input := Input.get_vector(&"move_left", &"move_right", &"move_up", &"move_down")
	if autopilot:
		input = Autopilot.steer(self)
	var move := Vector3(input.x, 0, input.y)
	velocity = move * move_speed
	move_and_slide()
	global_position.y = 0
	_visual.set_motion(move.length() * move_speed / 6.0)

	var target := _nearest_enemy()
	if target:
		var to := target.global_position - global_position
		to.y = 0
		_aim_dir = to.normalized()
	elif move.length() > 0.1:
		_aim_dir = move.normalized()
	_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(_aim_dir.x, _aim_dir.z), 14.0 * delta)

	_fire_cd -= delta
	if target and _fire_cd <= 0.0:
		_fire_cd = fire_interval
		_shoot(_aim_dir)

	for g in get_tree().get_nodes_in_group(&"gems"):
		var gem := g as Gem
		var d := gem.global_position - global_position
		if Vector2(d.x, d.z).length() < pickup_radius:
			gem.attract(self)
	_hurt_flash_cd -= delta
	if regen > 0.0 and hp < max_hp:
		_regen_acc += regen * delta
		if _regen_acc >= 1.0:
			_regen_acc -= 1.0
			hp = minf(hp + 1.0, max_hp)
			health_changed.emit(hp, max_hp)


func _nearest_enemy() -> Enemy:
	var best: Enemy = null
	var best_d := attack_range * attack_range
	for e in get_tree().get_nodes_in_group(&"enemies"):
		var d := global_position.distance_squared_to(e.global_position)
		if d < best_d:
			best_d = d
			best = e
	return best


func _shoot(dir: Vector3) -> void:
	Audio.play("shoot", -10.0)
	var spread := deg_to_rad(FAN_DEGREES)
	for i in shots:
		var offset := (i - (shots - 1) / 2.0) * spread
		var p := Projectile.new()
		p.dir = dir.rotated(Vector3.UP, offset)
		var crit := randf() < crit_chance
		p.damage = damage * (2.0 if crit else 1.0)
		p.pierce = pierce
		p.blast = blast
		# Explosions grow with the card level and crit together with the arrow.
		p.blast_damage = damage * blast_share() * (2.0 if crit else 1.0)
		projectile_parent.add_child(p)
		p.global_position = global_position + Vector3(0, 1.1, 0) + p.dir * 0.5


## Damage of one arrow; `roll` in [0, 1) decides whether it is a critical hit.
func shot_damage(roll: float) -> float:
	return damage * (2.0 if roll < crit_chance else 1.0)


## Share of the hero's damage an explosion deals: 50% at the first card, +15%
## for every further one.
func blast_share() -> float:
	return 0.5 + 0.15 * maxi(0, int(taken.get("explosive", 0)) - 1)


## Orbiting blades the hero currently has.
func blade_count() -> int:
	return _orbit.blades if _orbit else 0


## Armour pieces dropped by endless-mode bosses. Each cuts damage taken by 6%
## and adds 15 health; MAX_ARMOR pieces count (later ones only heal).
const MAX_ARMOR := 8
const ARMOR_NAMES := ["Miğfer", "Göğüslük", "Eldiven", "Çizme", "Omuzluk", "Kolluk", "Dizlik", "Kalkan"]


func armor_pieces() -> int:
	return int(taken.get("armor", 0))


## Picks up the next armour piece; returns its name.
func add_armor() -> String:
	var n := armor_pieces()
	if n >= MAX_ARMOR:
		hp = minf(hp + 15.0, max_hp)
		health_changed.emit(hp, max_hp)
		return "Zırh parçası"
	taken["armor"] = n + 1
	max_hp += 15.0
	hp += 15.0
	health_changed.emit(hp, max_hp)
	stats_changed.emit()
	return ARMOR_NAMES[n]


func take_damage(amount: float) -> void:
	if dead:
		return
	amount *= pow(0.94, armor_pieces())
	hp = maxf(hp - amount, 0.0)
	if _hurt_flash_cd <= 0.0:
		_hurt_flash_cd = 0.25
		_visual.flash(0.1)
		Audio.play("hurt", -5.0)
	health_changed.emit(hp, max_hp)
	if hp <= 0.0:
		dead = true
		_visual.set_motion(0.0)
		died.emit()


## XP needed to leave level `lvl`.
static func xp_for(lvl: int) -> int:
	return int(4 + lvl * 2.0 + pow(lvl, 1.35))


## XP this hero needs to leave level `lvl` (stage multiplier included).
func need_for(lvl: int) -> int:
	return maxi(1, roundi(xp_for(lvl) * xp_mult))


## Starts the run as if the hero had already reached `lvl`: hands out the free
## cards Upgrades.starter_picks chooses and sets level and XP.
func start_at_level(lvl: int) -> void:
	xp_floor = 0
	xp_need = need_for(maxi(lvl, 1))
	if lvl <= 1:
		return
	for id in Upgrades.starter_picks(lvl - 1):
		apply_upgrade(id)
	level = lvl
	xp = 0
	xp_need = need_for(lvl)
	hp = max_hp
	health_changed.emit(hp, max_hp)
	xp_changed.emit(xp, xp_need, level, xp_floor)
	stats_changed.emit()


func add_xp(amount: int) -> void:
	if dead:
		return
	xp += amount
	while xp >= xp_need:
		xp_floor = xp_need
		level += 1
		xp_need = xp_floor + need_for(level)
		pending_levels += 1
	xp_changed.emit(xp, xp_need, level, xp_floor)
	if pending_levels > 0:
		leveled_up.emit()


func apply_upgrade(id: String) -> void:
	taken[id] = taken.get(id, 0) + 1
	match id:
		"fire_rate":
			fire_interval /= 1.2
		"damage":
			damage *= 1.25
		"move_speed":
			move_speed *= 1.12
		"max_hp":
			max_hp += 25.0
			hp = minf(hp + 40.0, max_hp)
		"multishot":
			shots += 1
		"heal":
			hp = minf(hp + max_hp * 0.5, max_hp)
		"might":
			damage *= 1.08
		"vigor":
			max_hp += 10.0
			hp += 10.0
		"pierce":
			pierce += 1
		"crit":
			crit_chance = minf(crit_chance + 0.10, 0.8)
		"regen":
			regen += 1.0
		"magnet":
			pickup_radius *= 1.3
		"orbit":
			if not _orbit:
				_orbit = BladeOrbit.new()
				_orbit.player = self
				add_child(_orbit)
			_orbit.blades += 1
		"explosive":
			blast = 1.5 if blast == 0.0 else blast + 0.5
	health_changed.emit(hp, max_hp)
	stats_changed.emit()
