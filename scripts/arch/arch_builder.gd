@tool
class_name ArchBuilder
extends RefCounted
## Turns an ArchAssembly into nodes. All generated geometry of the assembly becomes one
## MeshInstance3D per group (structure, ceilings, and the fine detail of each) with one
## surface per shared material; every handcrafted module goes through KitLib.merge as one
## more mesh; collision is one StaticBody3D. A whole building is therefore a handful of
## nodes however many components it was assembled from.
##
## options:
##   ceilings (true)   include the ceiling groups
##   lights (true)     include the kit fixtures' lamps
##   chunk (0.0)       when above 0, split every group into cells of this many metres (and
##                     `storey` metres of height) so the renderer can cull a building by part
##   storey (3.5)      cell height when chunking
##   detail_range (45) metres beyond which the Detail groups (panel reveals, ribs, tile lines,
##                     stains and cracks) fade out; 0 keeps them always
##   occluders (true)  one occluder mesh from the large wall and slab volumes
##   collision (true)  the collision body
##
## Slots named detail and overlay_* are fine geometry; every other slot is structure. This is
## the LOD seam: distant rooms keep their silhouette and drop their detail triangles.

static func build(asm: ArchAssembly, options := {}) -> Node3D:
	var root := Node3D.new()
	root.name = "ArchBuilding"
	var chunk: float = float(options.get("chunk", 0.0))
	var storey: float = float(options.get("storey", 3.5))
	var groups := {}   # name -> {key: buffers}
	var kit_items: Array = []
	var shapes := 0
	var body := StaticBody3D.new()
	body.name = "Collision"
	body.collision_layer = 1
	body.collision_mask = 0
	body.set_meta("surface", "concrete")
	body.set_meta("pen_resist", 14.0)
	body.set_meta("thickness", 0.1)
	var occl := {"v": PackedVector3Array(), "i": PackedInt32Array()}
	var want_collision: bool = bool(options.get("collision", true))
	for pl: ArchAssembly.Placement in asm.placements:
		var part := pl.part
		var def := part.def
		if def.generator == "kit":
			var opt := {"lights": options.get("lights", true)}
			if def.materials.has("surface"):
				opt["swap"] = {"pbr_drywall_white": part.material_key("surface")}
			kit_items.append([def.kit, pl.xform, opt])
			continue
		var cell := ""
		if chunk > 0.0:
			cell = "_%d_%d_%d" % [floori(pl.xform.origin.x / chunk), floori(pl.xform.origin.z / chunk), floori((pl.xform.origin.y + 0.01) / storey)]
		var base := "Ceilings" if def.category == "ceiling" else "Structure"
		var buf := part.mesh()
		for slot: String in buf.slots:
			var gname := base + ("Detail" if _is_detail(slot) else "") + cell
			if not groups.has(gname):
				groups[gname] = {}
			var group: Dictionary = groups[gname]
			var key := part.material_key(slot)
			if not group.has(key):
				group[key] = {"v": PackedVector3Array(), "n": PackedVector3Array(), "uv": PackedVector2Array(), "t": PackedFloat32Array(), "i": PackedInt32Array()}
			_append(group[key], buf.slots[slot], pl.xform)
		for ins in part.inserts:
			kit_items.append([ins[0], pl.xform * (ins[1] as Transform3D), {"solid": false, "lights": false}])
		for pr: ArchPrism in pl.world_prisms():
			if want_collision:
				_add_shape(body, pr)
			_add_occluder(occl, pr)
			shapes += 1
	var tris := 0
	var detail_tris := 0
	var surfaces := 0
	var names := groups.keys()
	names.sort()
	for gname: String in names:
		if gname.begins_with("Ceilings") and not options.get("ceilings", true):
			continue
		var mesh := ArrayMesh.new()
		for key: String in groups[gname]:
			var d: Dictionary = groups[gname][key]
			var arrays := []
			arrays.resize(Mesh.ARRAY_MAX)
			arrays[Mesh.ARRAY_VERTEX] = d.v
			arrays[Mesh.ARRAY_NORMAL] = d.n
			arrays[Mesh.ARRAY_TEX_UV] = d.uv
			arrays[Mesh.ARRAY_TANGENT] = d.t
			arrays[Mesh.ARRAY_INDEX] = d.i
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
			mesh.surface_set_material(mesh.get_surface_count() - 1, PbrLib.get_mat(key))
			tris += d.i.size() / 3
			if gname.contains("Detail"):
				detail_tris += d.i.size() / 3
			surfaces += 1
		if mesh.get_surface_count() > 0:
			var mi := MeshInstance3D.new()
			mi.name = gname
			mi.mesh = mesh
			var range_end: float = float(options.get("detail_range", 45.0))
			if gname.contains("Detail") and range_end > 0.0:
				mi.visibility_range_end = range_end
				mi.visibility_range_end_margin = 4.0
				mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(mi)
	if body.get_child_count() > 0:
		root.add_child(body)
	else:
		body.free()
	if bool(options.get("occluders", true)) and not occl.v.is_empty():
		var oc := ArrayOccluder3D.new()
		oc.set_arrays(occl.v, occl.i)
		var oi := OccluderInstance3D.new()
		oi.name = "Occluders"
		oi.occluder = oc
		root.add_child(oi)
	if not kit_items.is_empty():
		var kit := KitLib.merge(kit_items)
		kit.name = "Handcrafted"
		root.add_child(kit)
	root.set_meta("stats", {"placements": asm.placements.size(), "generated_surfaces": surfaces, "generated_triangles": tris, "detail_triangles": detail_tris,
		"collision_shapes": shapes, "handcrafted": kit_items.size(), "groups": names.size()})
	return root

static func _is_detail(slot: String) -> bool:
	return slot == "detail" or slot.begins_with("overlay_")

static func _append(dst: Dictionary, src: Dictionary, xf: Transform3D) -> void:
	var base: int = dst.v.size()
	for v in src.v:
		dst.v.append(xf * v)
	for n in src.n:
		dst.n.append(xf.basis * n)
	dst.uv.append_array(src.uv)
	for k in range(0, src.t.size(), 4):
		var t := xf.basis * Vector3(src.t[k], src.t[k + 1], src.t[k + 2])
		dst.t.append_array([t.x, t.y, t.z, src.t[k + 3]])
	for i in src.i:
		dst.i.append(base + i)

static func _add_shape(body: StaticBody3D, pr: ArchPrism) -> void:
	var cs := CollisionShape3D.new()
	var box := pr.as_box()
	if not box.is_empty():
		var bs := BoxShape3D.new()
		bs.size = box[1]
		cs.shape = bs
		cs.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(box[2])), box[0])
	else:
		var pts := PackedVector3Array()
		for q in pr.poly:
			pts.append(Vector3(q.x, pr.y0, q.y))
			pts.append(Vector3(q.x, pr.y1, q.y))
		var cp := ConvexPolygonShape3D.new()
		cp.points = pts
		cs.shape = cp
	body.add_child(cs)

## Large solid volumes (walls, slabs, columns) become one occluder mesh.
const OCCLUDER_AREA := 5.0

static func _add_occluder(occl: Dictionary, pr: ArchPrism) -> void:
	var b := pr.as_box()
	if b.is_empty():
		return
	var s: Vector3 = b[1]
	if maxf(s.x * s.y, maxf(s.z * s.y, s.x * s.z)) < OCCLUDER_AREA:
		return
	var basis := Basis(Vector3.UP, deg_to_rad(b[2]))
	var base: int = occl.v.size()
	for ix in [-0.5, 0.5]:
		for iy in [-0.5, 0.5]:
			for iz in [-0.5, 0.5]:
				occl.v.append(b[0] + basis * Vector3(ix * s.x, iy * s.y, iz * s.z))
	for f in [[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]]:
		occl.i.append_array([base + f[0], base + f[1], base + f[2], base + f[0], base + f[2], base + f[3]])
