class_name Projectile
extends Node3D

const SPEED := 26.0
const LIFE := 0.8
const HIT_RADIUS := 0.35

var dir := Vector3.FORWARD
var damage := 10.0
## Extra enemies the arrow passes through after the first.
var pierce := 0
## Explosion radius on the final hit (0 = none) and the damage it deals.
var blast := 0.0
var blast_damage := 0.0
var _age := 0.0
var _hit: Array[int] = []

static var _mesh: Mesh
static var _blast_mat: StandardMaterial3D


func _ready() -> void:
	if not _mesh:
		var cap := CapsuleMesh.new()
		cap.radius = 0.09
		cap.height = 0.9
		cap.radial_segments = 8
		cap.rings = 2
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(0.55, 1.0, 1.0)
		mat.emission_enabled = true
		mat.emission = Color(0.3, 0.95, 1.0)
		mat.emission_energy_multiplier = 3.0
		cap.material = mat
		_mesh = cap
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.rotation.x = PI / 2
	add_child(mi)
	look_at(global_position + dir, Vector3.UP)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > LIFE:
		queue_free()
		return
	# Test the whole path travelled this frame, not just the end point: an enemy
	# standing on the hero would otherwise sit behind the arrow's spawn point
	# and never be hit.
	var from := Vector2(global_position.x, global_position.z)
	global_position += dir * SPEED * delta
	var to := Vector2(global_position.x, global_position.z)
	for e in get_tree().get_nodes_in_group(&"enemies"):
		var en := e as Enemy
		if en.get_instance_id() in _hit:
			continue
		var at := Vector2(en.global_position.x, en.global_position.z)
		var closest := Geometry2D.get_closest_point_to_segment(at, from, to)
		if at.distance_to(closest) < en.radius + HIT_RADIUS:
			en.hit(damage, dir)
			_hit.append(en.get_instance_id())
			if pierce > 0:
				pierce -= 1
				continue
			_explode(en)
			queue_free()
			return


func _explode(center: Enemy) -> void:
	if blast <= 0.0:
		return
	var at := center.global_position
	for e in get_tree().get_nodes_in_group(&"enemies"):
		var en := e as Enemy
		if en.get_instance_id() in _hit:
			continue
		var d := Vector2(en.global_position.x - at.x, en.global_position.z - at.z)
		if d.length() < blast + en.radius:
			var away := en.global_position - at
			away.y = 0
			en.hit(blast_damage, away.normalized())
	_spawn_blast_visual(at)


func _spawn_blast_visual(at: Vector3) -> void:
	if not _blast_mat:
		_blast_mat = StandardMaterial3D.new()
		_blast_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_blast_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_blast_mat.albedo_color = Color(1.0, 0.6, 0.2, 0.55)
	var ring := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = 16
	sphere.rings = 8
	ring.mesh = sphere
	ring.material_override = _blast_mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var parent := get_parent()
	parent.add_child(ring)
	ring.global_position = Vector3(at.x, 0.8, at.z)
	ring.scale = Vector3.ONE * 0.3
	var tw := ring.create_tween().set_parallel(true)
	tw.tween_property(ring, "scale", Vector3.ONE * blast, 0.18)
	tw.tween_property(ring, "transparency", 1.0, 0.18)
	tw.chain().tween_callback(ring.queue_free)
