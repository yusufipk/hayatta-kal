class_name Fx
extends RefCounted
## One-shot particle bursts (hit sparks, death puffs, pickups). At most
## MAX_ACTIVE exist at once so a crowd of 150 enemies cannot flood the screen
## or the CPU.

const MAX_ACTIVE := 40
## Cap on floating texts alive at once.
const MAX_TEXTS := 24

static var active := 0
static var texts := 0
static var _mesh: Mesh
## Bumped by reset() so timers of an earlier scene do not touch the new count.
static var _generation := 0


## Clears the live-burst counter; call when a scene (re)starts, since bursts
## freed together with their scene never report back.
static func reset() -> void:
	active = 0
	texts = 0
	_generation += 1


static func burst(parent: Node, pos: Vector3, color: Color, amount := 8, speed := 4.0,
		size := 0.12, lifetime := 0.45) -> void:
	if active >= MAX_ACTIVE or not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	if not _mesh:
		var sphere := SphereMesh.new()
		sphere.radius = 0.5
		sphere.height = 1.0
		sphere.radial_segments = 6
		sphere.rings = 3
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		sphere.material = mat
		_mesh = sphere
	var p := CPUParticles3D.new()
	p.mesh = _mesh
	p.local_coords = true  # world-space particles ignored the node position in 4.7
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = amount
	p.lifetime = lifetime
	p.lifetime_randomness = 0.3
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = speed * 0.5
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -9.0, 0)
	p.scale_amount_min = size * 0.8
	p.scale_amount_max = size * 1.4
	# The tonemapper washes bright unshaded colours out; darken to keep them saturated.
	p.color = color * 0.7
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.global_position = pos
	p.emitting = true
	active += 1
	# A timer instead of the `finished` signal, which did not always arrive. It
	# pauses with the game, like the particles do.
	var generation := _generation
	parent.get_tree().create_timer(lifetime + 0.15, false).timeout.connect(func() -> void:
		if generation == _generation:
			active = maxi(active - 1, 0)
		if is_instance_valid(p):
			p.queue_free())


## A short label that rises from `pos` and fades out (e.g. "+5" XP on a kill).
static func floating_text(parent: Node, pos: Vector3, text: String, color: Color, font_size := 40) -> void:
	if texts >= MAX_TEXTS or not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	var label := Label3D.new()
	label.text = text
	label.font_size = font_size
	label.pixel_size = 0.008
	label.outline_size = 14
	label.modulate = color
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.shaded = false
	parent.add_child(label)
	label.global_position = pos
	texts += 1
	var generation := _generation
	var tween := label.create_tween().set_parallel(true)
	tween.tween_property(label, "global_position:y", pos.y + 1.3, 0.9)
	tween.tween_property(label, "modulate:a", 0.0, 0.5).set_delay(0.4)
	tween.chain().tween_callback(func() -> void:
		if generation == _generation:
			texts = maxi(texts - 1, 0)
		label.queue_free())
