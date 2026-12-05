class_name BladeOrbit
extends Node3D
## Blades circling the hero (child of Player). Each blade hits any enemy it
## touches for a fraction of the hero's damage, at most once per TICK per enemy.

const RADIUS := 2.4
const SPIN := 3.5
const HIT_DIST := 0.9
const TICK := 0.45
const DAMAGE_SHARE := 0.6
## Enemies this close to the hero (edge to centre) are hit by the whole ring,
## so one hugging the hero cannot slip between the blades.
const CORE_DIST := 1.4

var player: Player
var blades := 0

var _angle := 0.0
var _clock := 0.0
var _meshes: Array[MeshInstance3D] = []
var _last_hit := {}

static var _mesh: Mesh


func _physics_process(delta: float) -> void:
	if not is_instance_valid(player) or player.dead:
		return
	if _meshes.size() != blades:
		_rebuild()
	_clock += delta
	_angle += SPIN * delta
	if _last_hit.size() > 300:
		_last_hit.clear()
	var enemies := get_tree().get_nodes_in_group(&"enemies")
	for i in blades:
		var a := _angle + TAU * i / blades
		var local := Vector3(cos(a) * RADIUS, 0.9, sin(a) * RADIUS)
		_meshes[i].position = local
		_meshes[i].rotation.y = atan2(-sin(a), cos(a))
		var at := global_position + local
		for e in enemies:
			var en := e as Enemy
			if en.dying:
				continue
			var d := Vector2(en.global_position.x - at.x, en.global_position.z - at.z)
			# Every blade keeps its own hit timer per enemy.
			var key := en.get_instance_id() * 64 + i
			if d.length() < HIT_DIST + en.radius * 0.5 \
					and _clock - _last_hit.get(key, -1.0) >= TICK:
				_last_hit[key] = _clock
				_strike(en)
	# The inner ring: enemies hugging the hero are hit once per tick for every
	# blade, spread evenly over the tick.
	for e in enemies:
		var en := e as Enemy
		if en.dying:
			continue
		var d := Vector2(en.global_position.x - global_position.x, en.global_position.z - global_position.z)
		var key := en.get_instance_id() * 64 + 63
		if d.length() < CORE_DIST + en.radius * 0.5 \
				and _clock - _last_hit.get(key, -1.0) >= TICK / blades:
			_last_hit[key] = _clock
			_strike(en)


func _strike(en: Enemy) -> void:
	var away := en.global_position - global_position
	away.y = 0
	# Blades can crit like arrows.
	en.hit(player.shot_damage(randf()) * DAMAGE_SHARE, away.normalized())


func _rebuild() -> void:
	if not _mesh:
		var box := BoxMesh.new()
		box.size = Vector3(0.22, 0.1, 1.0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.85, 0.95, 1.0)
		mat.metallic = 0.8
		mat.roughness = 0.25
		mat.emission_enabled = true
		mat.emission = Color(0.4, 0.8, 1.0)
		mat.emission_energy_multiplier = 1.5
		box.material = mat
		_mesh = box
	for m in _meshes:
		m.queue_free()
	_meshes.clear()
	for i in blades:
		var mi := MeshInstance3D.new()
		mi.mesh = _mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_meshes.append(mi)
