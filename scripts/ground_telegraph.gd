class_name GroundTelegraph
extends Node3D
## Warning disc on the ground: a red ring with a fill that grows to the full
## radius over `duration`, then lingers briefly and frees itself. Purely
## visual; whoever placed it applies the damage when the fill is full.

const LINGER := 0.2

var radius := 3.0
var duration := 1.0

var _t := 0.0
var _fill: MeshInstance3D


func _ready() -> void:
	add_to_group(&"telegraphs")
	_add_disc(radius, Color(1.0, 0.15, 0.1, 0.22))
	_fill = _add_disc(radius, Color(1.0, 0.2, 0.1, 0.5))
	_fill.scale = Vector3(0.01, 1, 0.01)


func _add_disc(r: float, color: Color) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = r
	mesh.bottom_radius = r
	mesh.height = 0.02
	mesh.radial_segments = 32
	mesh.rings = 1
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = color
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position.y = 0.04
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _process(delta: float) -> void:
	_t += delta
	var k := clampf(_t / duration, 0.0, 1.0)
	_fill.scale = Vector3(maxf(k, 0.01), 1, maxf(k, 0.01))
	if _t >= duration + LINGER:
		queue_free()
