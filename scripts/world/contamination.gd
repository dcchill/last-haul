class_name Contamination
extends Node3D
## A volume of contaminated air: a box standing on this node. Anyone breathing in it takes
## HELIX exposure (PlayerCondition). Drifting motes show where it is; they are lit like
## anything else, so a flashlight picks them out and nothing glows.

const GROUP := "contamination"
const MOTES_PER_M3 := 0.9
const MOTE_RANGE := 28.0

var size := Vector3(4, 3, 4)
var rate := 0.3

static var _mote: QuadMesh

func _ready() -> void:
	add_to_group(GROUP)
	var p := CPUParticles3D.new()
	p.mesh = _mote_mesh()
	p.amount = clampi(int(size.x * size.y * size.z * MOTES_PER_M3), 24, 320)
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = size * 0.46
	p.position.y = size.y * 0.5
	p.gravity = Vector3(0, -0.012, 0)
	p.direction = Vector3.UP
	p.spread = 180.0
	p.initial_velocity_min = 0.01
	p.initial_velocity_max = 0.07
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.5
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_range_end = MOTE_RANGE
	add_child(p)

static func _mote_mesh() -> QuadMesh:
	if _mote == null:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.62, 0.66, 0.38, 0.7)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.billboard_keep_scale = true
		m.roughness = 1.0
		_mote = QuadMesh.new()
		_mote.size = Vector2(0.02, 0.02)
		_mote.material = m
	return _mote

func contains(point: Vector3) -> bool:
	var l := to_local(point)
	return absf(l.x) <= size.x * 0.5 and absf(l.z) <= size.z * 0.5 and l.y >= 0.0 and l.y <= size.y

## Exposure per second at `point`; overlapping volumes don't add up.
static func rate_at(tree: SceneTree, point: Vector3) -> float:
	var worst := 0.0
	for c: Contamination in tree.get_nodes_in_group(GROUP):
		if c.rate > worst and c.contains(point):
			worst = c.rate
	return worst
