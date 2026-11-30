class_name EnemyShot
extends Node3D
## Slow glowing bolt fired by spitters. Hurts the player once, then vanishes.

const SPEED := 9.0
const LIFE := 2.2
const HIT_RADIUS := 0.35

var dir := Vector3.FORWARD
var damage := 10.0
var player: Player
## Boss shots are big red balls.
var red := false

var _age := 0.0

static var _mesh: Mesh
static var _red_mesh: Mesh


func _ready() -> void:
	add_to_group(&"enemy_shots")
	var mesh := _red_mesh if red else _mesh
	if not mesh:
		var sphere := SphereMesh.new()
		var r := 0.38 if red else 0.22
		sphere.radius = r
		sphere.height = r * 2.0
		sphere.radial_segments = 10
		sphere.rings = 5
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(1.0, 0.3, 0.25) if red else Color(0.7, 1.0, 0.35)
		mat.emission_enabled = true
		mat.emission = Color(1.0, 0.15, 0.1) if red else Color(0.55, 1.0, 0.2)
		mat.emission_energy_multiplier = 3.0
		sphere.material = mat
		mesh = sphere
		if red:
			_red_mesh = sphere
		else:
			_mesh = sphere
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > LIFE or not is_instance_valid(player) or player.dead:
		queue_free()
		return
	global_position += dir * SPEED * delta
	var d := player.global_position - global_position
	if Vector2(d.x, d.z).length() < HIT_RADIUS + Player.RADIUS:
		player.take_damage(damage)
		queue_free()
