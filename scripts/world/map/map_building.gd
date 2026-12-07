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

func emit(zone: Zone) -> void:
	set_meta("building", true)
	if map_title != "":
		zone.bld(map_title, zone.flat_rect(zone._rel_xform(self), footprint))

## Adds furniture to the interior mesh. `t` is in this building's space.
## `remat` is a wear level: the prop is rematerialed onto the PBR library (PbrRemat).
func furnish(kind: String, t: Transform3D, solid: bool, remat := "") -> void:
	var e := Props.entry(kind)
	_kit.add_mesh(e.mesh, t, PbrRemat.table(remat) if remat != "" else {})
	if not solid or e.cols.is_empty():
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

## Called once every piece inside has been emitted.
func finish() -> void:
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
