class_name PropBatch
extends RefCounted
## Batches decorative props into MultiMeshInstance3D nodes per kind and grid cell.
## Each prop keeps its own collision (merged into one StaticBody3D per kind and
## cell) so navigation, cover and ballistics match what is drawn. Small props
## go at short range, each by its own distance (DistanceFade); large ones stay visible.

var zone: Node3D
var _groups: Dictionary = {}   # key -> {kind, xforms: Array[Transform3D], solid: Array[bool]}

func _init(z: Node3D) -> void:
	zone = z

## Visibility range for a mesh by its size: small props fade near, large stay.
static func vis_range(aabb: AABB) -> float:
	var s := aabb.get_longest_axis_size()
	if s < 1.3:
		return 60.0
	if s < 3.0:
		return 120.0
	if s < 6.0:
		return 180.0
	return 0.0

static func _cell_size(aabb: AABB) -> float:
	var vr := vis_range(aabb)
	if vr <= 0.0:
		return 160.0
	return 64.0 if vr < 100.0 else 128.0

func add(kind: String, xf: Transform3D, solid: bool) -> void:
	var e := Props.entry(kind)
	var cs := TreeModels.LOD_CELL if e.has("lod") else _cell_size(e.mesh.get_aabb())
	var key := "%s|%d|%d" % [kind, int(floor(xf.origin.x / cs)), int(floor(xf.origin.z / cs))]
	if not _groups.has(key):
		_groups[key] = {"kind": kind, "xforms": [], "solid": []}
	_groups[key].xforms.append(xf)
	_groups[key].solid.append(solid)

func count() -> int:
	var n := 0
	for k in _groups:
		n += _groups[k].xforms.size()
	return n

func _instances(mesh: Mesh, xforms: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = xforms.size()
	for i in xforms.size():
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	return mmi

func flush() -> void:
	for key in _groups:
		var g: Dictionary = _groups[key]
		var e := Props.entry(g.kind)
		var mesh: ArrayMesh = e.mesh
		var box := mesh.get_aabb()
		var vr := vis_range(box)
		var gone := DistanceFade.band(vr)
		if e.has("lod"):
			gone = Vector2(TreeModels.LOD_RANGE - TreeModels.LOD_BLEND, TreeModels.LOD_RANGE)
		if gone.y > 0.0:
			mesh = DistanceFade.mesh(mesh, Vector2.ZERO, gone)
		var mmi := _instances(mesh, g.xforms)
		mmi.name = "Batch_" + key.replace("|", "_").replace("-", "m")
		if gone.y > 0.0:
			DistanceFade.reach(mmi, box, g.xforms, Vector2.ZERO, gone)
		if e.has("lod"):
			# The distant tree is all there before the full one starts to go.
			var come := Vector2(gone.x - TreeModels.LOD_BLEND, gone.x)
			var far := _instances(DistanceFade.mesh(e.lod, come, Vector2.ZERO), g.xforms)
			far.name = "Lod_" + mmi.name.substr(6)
			DistanceFade.reach(far, e.lod.get_aabb(), g.xforms, come, Vector2.ZERO)
			far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			zone.add_child(far)
		if not e.info.shadow:
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		zone.add_child(mmi)
		# Collision: one body per group, one shape per box per instance.
		if e.cols.is_empty():
			continue
		var sb: StaticBody3D = null
		for i in g.xforms.size():
			if not g.solid[i]:
				continue
			if sb == null:
				sb = StaticBody3D.new()
				sb.name = "Col_" + mmi.name.substr(6)
				sb.collision_layer = 1
				sb.collision_mask = 0
				sb.set_meta("surface", e.info.surface)
				sb.set_meta("pen_resist", e.info.pen)
				sb.set_meta("thickness", 0.1)
				zone.add_child(sb)
			var xf: Transform3D = g.xforms[i]
			var scl := xf.basis.get_scale()
			var rot_basis := xf.basis.orthonormalized()
			for b in e.cols:
				var cs := CollisionShape3D.new()
				var bs := BoxShape3D.new()
				bs.size = (b[1] as Vector3) * scl
				cs.shape = bs
				var lb := Basis.from_euler((b[2] as Vector3) * (PI / 180.0)) if b.size() > 2 else Basis.IDENTITY
				cs.transform = Transform3D(rot_basis * lb, xf.origin + rot_basis * ((b[0] as Vector3) * scl))
				sb.add_child(cs)
	_groups.clear()
