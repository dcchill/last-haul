extends SceneTree
## Step 1 of the authored rematerial (validation test V4): writes the geometry and source
## colours of the four sample assets to a work folder for tools/realism/blender/remat.py.
##   godot --headless --path . --script res://tools/realism/export_remat.gd -- <work_dir>
## Corners are in the order RealismAdapt.corners() gives them, which is also the order the
## finished UVs are read back in.

const Samples := preload("res://tools/realism/samples.gd")
const Adapt := preload("res://tools/realism/adapt_pbr.gd")

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.is_empty():
		push_error("usage: -- <work_dir>")
		quit(1)
		return
	for kind: String in Samples.KINDS:
		_export(kind, args[0])
	quit()

func _export(kind: String, dir: String) -> void:
	var model: Node = (load(Samples.PATHS[kind]) as PackedScene).instantiate()
	var palette: Image = null
	if kind == "infected":
		palette = _readable(load(Samples.PALETTE))
	var meshes: Array = []
	var textures := {}
	for mi: MeshInstance3D in Samples.meshes_of(model):
		var xf := _in_model(mi, model)
		var positions := []
		var normals := []
		var colours := []
		var uvs := []
		var materials := []
		var sources := []
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s) as BaseMaterial3D
			var a := Adapt._unindexed(mi.mesh.surface_get_arrays(s))
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var name := m.resource_name if m != null else ""
			var texture := ""
			if palette == null and m != null and m.albedo_texture != null:
				texture = "%s_%s.png" % [kind, name]
				if not textures.has(texture):
					textures[texture] = true
					_readable(m.albedo_texture).save_png(dir.path_join(texture))
			for i in v.size():
				# Skinned meshes are painted in their bind space, parts in model space.
				var p := v[i] if a[Mesh.ARRAY_BONES] != null else xf * v[i]
				var n: Vector3 = a[Mesh.ARRAY_NORMAL][i]
				if a[Mesh.ARRAY_BONES] == null:
					n = (xf.basis * n).normalized()
				positions.append_array([p.x, p.y, p.z])
				normals.append_array([n.x, n.y, n.z])
				# Base colour of the source, linear.
				var c := Color.WHITE
				if palette != null:
					var t := i - i % 3
					var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
					var at := (uv[t] + uv[t + 1] + uv[t + 2]) / 3.0
					c = palette.get_pixel(clampi(int(at.x * palette.get_width()), 0, palette.get_width() - 1),
						clampi(int(at.y * palette.get_height()), 0, palette.get_height() - 1)).srgb_to_linear()
				elif m != null:
					c = m.albedo_color.srgb_to_linear()
					if m.vertex_color_use_as_albedo and a[Mesh.ARRAY_COLOR] != null:
						var vc: Color = a[Mesh.ARRAY_COLOR][i]
						c *= vc.srgb_to_linear() if m.vertex_color_is_srgb else vc
				colours.append_array([c.r, c.g, c.b])
				var own := Vector2.ZERO
				if a[Mesh.ARRAY_TEX_UV] != null:
					own = a[Mesh.ARRAY_TEX_UV][i]
				uvs.append_array([own.x, own.y])
			for t in v.size() / 3:
				materials.append(name)
				sources.append(texture)
		meshes.append({"name": String(mi.name), "positions": positions, "normals": normals,
			"colours": colours, "uvs": uvs, "materials": materials, "textures": sources})
	model.free()
	var f := FileAccess.open(dir.path_join(kind + ".json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"kind": kind, "meshes": meshes}))
	print("exported ", kind, " ", meshes.map(func(m): return "%s:%d" % [m.name, m.materials.size()]))

func _readable(texture: Texture2D) -> Image:
	var img := texture.get_image()
	if img.is_compressed():
		img.decompress()
	return img

func _in_model(node: Node3D, model: Node) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var at: Node = node
	while at != null and at != model:
		if at is Node3D:
			xf = (at as Node3D).transform * xf
		at = at.get_parent()
	return xf
