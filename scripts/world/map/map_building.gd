@tool
class_name MapBuilding
extends MapPiece
## A building. Holds its fixed shell (Mesh, Interior, collision, Occluder) and the
## pieces inside it. Furniture pieces are merged into the Interior mesh at raid start.

const INTERIOR_RANGE := 95.0

## Title on the raid map. Empty leaves the building off the map.
@export var map_title := ""
## Footprint drawn on the raid map, in local x and z.
@export var footprint := Rect2()
## Roofless: rooms give no real shelter.
@export var ruin := false

var _kit := MeshKit.new()
var _bodies: Dictionary = {}
## Floor height -> kit items of the fittings standing on it.
var _kit_items: Dictionary = {}
## Kind -> transforms of textured props, which cannot join the Interior mesh.
var _textured: Dictionary = {}

func emit(zone: Zone) -> void:
	set_meta("building", true)
	if map_title != "":
		zone.bld(map_title, zone.flat_rect(zone._rel_xform(self), footprint))

## Adds furniture to the interior mesh. `t` is in this building's space.
## `remat` is a wear level: the prop is rematerialed onto the PBR library (PbrRemat).
func furnish(kind: String, t: Transform3D, solid: bool, remat := "") -> void:
	var e := Props.entry(kind)
	if e.has("textured"):
		if not _textured.has(kind):
			_textured[kind] = []
		_textured[kind].append(t)
	else:
		_kit.add_mesh(e.mesh, t, PbrRemat.prop_table(remat if remat != "" else PbrRemat.prop_wear(kind)))
	furnish_body(kind, t, solid)

## Regional assemblies supply their own display meshes. Keep the same physical
## prop and ballistic surface as a standard furnishing in building space.
func furnish_body(kind: String, t: Transform3D, solid: bool) -> void:
	if not solid:
		return
	var e := Props.entry(kind)
	if e.cols.is_empty():
		return
	if not _bodies.has(kind):
		var b := StaticBody3D.new()
		b.name = "Furn_" + kind.validate_node_name()
		b.collision_layer = 1
		b.collision_mask = 0
		b.set_meta("surface", e.info.surface)
		b.set_meta("pen_resist", e.info.pen)
		b.set_meta("thickness", 0.1)
		add_child(b)
		_bodies[kind] = b
	Zone.add_boxes(_bodies[kind], e.cols, t)

## Adds a fitting's baked mesh, already named by material key, to the interior mesh.
func add_fitting(mesh: ArrayMesh, t: Transform3D) -> void:
	_kit.add_mesh(mesh, t)

## Adds a fitting's kit models; `t` places the fitting in this building.
func add_kit(items: Array, t: Transform3D, floor_y: float) -> void:
	for item: Array in items:
		if not _kit_items.has(floor_y):
			_kit_items[floor_y] = []
		_kit_items[floor_y].append([item[0], t * (item[1] as Transform3D), item[2]])

## Called once every piece inside has been emitted.
func finish() -> void:
	for floor_y: float in _kit_items:
		var node := KitLib.merge(_kit_items[floor_y], floor_y)
		node.name = "FittingKit"
		MapKit.settle(node, INTERIOR_RANGE)
		add_child(node, true)
	_kit_items.clear()
	_instance_textured()
	var mi := get_node_or_null("Interior") as MeshInstance3D
	if _kit.is_empty():
		return
	if mi == null:
		mi = MeshInstance3D.new()
		mi.name = "Interior"
		add_child(mi)
	elif mi.mesh is ArrayMesh:
		_kit.add_surfaces(mi.mesh)
	mi.mesh = _kit.build()
	Mats.make_still(mi.mesh)
	mi.visibility_range_end = INTERIOR_RANGE
	mi.visibility_range_end_margin = 10.0
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	# Rooms sit inside the shell, which already shadows them from the sun.
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_kit = MeshKit.new()

## One MultiMesh per textured kind, seen as far as the Interior and shadowed by the shell.
func _instance_textured() -> void:
	for kind: String in _textured:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Props.entry(kind).mesh
		mm.instance_count = _textured[kind].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, _textured[kind][i])
		var node := MultiMeshInstance3D.new()
		node.name = "Textured_" + kind.validate_node_name()
		node.multimesh = mm
		node.visibility_range_end = INTERIOR_RANGE
		node.visibility_range_end_margin = 10.0
		node.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
	_textured.clear()
