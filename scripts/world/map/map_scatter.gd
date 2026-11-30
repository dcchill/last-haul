@tool
class_name MapScatter
extends MapPiece
## A patch of many small props of one kind (grass, distant trees) edited as a group.

@export var kind := "":
	set(v):
		kind = v
		refresh()
@export var solid := false
## One entry per instance. `yaws` is in degrees.
@export var points: PackedVector3Array
@export var yaws: PackedFloat32Array
@export var scales: PackedFloat32Array

func _xform(i: int) -> Transform3D:
	var yaw := yaws[i] if i < yaws.size() else 0.0
	var s := scales[i] if i < scales.size() else 1.0
	return Transform3D(Basis.from_euler(Vector3(0, deg_to_rad(yaw), 0)).scaled(Vector3.ONE * s), points[i])

func _preview() -> Node3D:
	if kind == "" or points.is_empty():
		return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Props.entry(kind).mesh
	mm.instance_count = points.size()
	for i in points.size():
		mm.set_instance_transform(i, _xform(i))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	return mmi

func emit(zone: Zone) -> void:
	var base := zone._rel_xform(self)
	for i in points.size():
		zone.prop_at(kind, base * _xform(i), solid)

func _get_configuration_warnings() -> PackedStringArray:
	return kind_problem(kind)
