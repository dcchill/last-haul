extends Node
## Renders every item's 3D model into the pixelated previews the inventory uses.
##   godot --path . --position -4000,-4000 res://tools/icons/bake_item_icons.tscn -- [id,id,...]
## Writes assets/ui/items/<id>.png (grid footprint, ItemIcons.CELL_ART px per cell) and
## assets/ui/items/large/<id>.png (96x96, examine view). Run `--import` afterwards.

const SS := 640
const LARGE := 96
const BAYER := [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

var _vp: SubViewport
var _cam: Camera3D

func _ready() -> void:
	var only := OS.get_cmdline_user_args()
	var ids: Array = ItemDB.items.keys().filter(func(i): return ItemIcons.art_id(i) == i) if only.is_empty() else Array(only[0].split(","))
	_build_studio()
	for dir in [ItemIcons.DIR, ItemIcons.DIR + "large/"]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	for id in ids:
		await _bake(id)
	print("baked %d items" % ids.size())
	get_tree().quit()

func _build_studio() -> void:
	_vp = SubViewport.new()
	_vp.size = Vector2i(SS, SS)
	_vp.transparent_bg = true
	_vp.own_world_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_vp)
	var e := Environment.new()
	e.background_mode = Environment.BG_CLEAR_COLOR
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.75, 0.78, 0.82)
	e.ambient_light_energy = 0.7
	e.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = e
	_vp.add_child(we)
	_cam = Camera3D.new()
	_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	_cam.near = 0.01
	_cam.far = 20.0
	_vp.add_child(_cam)
	# Lights ride on the camera, so every item is lit from the same upper left.
	for l in [[Vector3(-45, -35, 0), 1.5], [Vector3(-10, 60, 0), 0.45]]:
		var s := DirectionalLight3D.new()
		s.rotation_degrees = l[0]
		s.light_energy = l[1]
		_cam.add_child(s)

func _bake(id: String) -> void:
	var d := ItemDB.get_def(id)
	var model: Node3D
	var dir := Vector3(0.45, 0.42, 1.0)
	if d.has("weapon"):
		model = WeaponModels.build_stack(ItemStack.create(id))
		dir = Vector3(1, 0.12, 0.0)   # side profile, muzzle to the right
	else:
		model = ItemModels.build(id)
		if d.has("part"):
			dir = Vector3(0, 0.12, 1)
	_vp.add_child(model)
	var box := _aabb(model)
	if not d.has("weapon") and not d.has("part") and box.size.y < 0.4 * maxf(box.size.x, box.size.z):
		dir = Vector3(0.3, 1.3, 0.8)   # lies flat: look down on it
	_cam.size = box.size.length() * 1.05 + 0.01
	_cam.look_at_from_position(box.get_center() + dir.normalized() * 5.0, box.get_center(), Vector3.UP)
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := _vp.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	model.free()
	var used := img.get_used_rect()
	if not used.has_area():
		push_error("nothing rendered for " + id)
		return
	img = img.get_region(used)
	_pixelate(img, ItemIcons.grid_size(id)).save_png(ItemIcons.DIR + id + ".png")
	_pixelate(img, Vector2i(LARGE, LARGE)).save_png(ItemIcons.DIR + "large/" + id + ".png")

func _aabb(root: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var b := mi.global_transform * mi.mesh.get_aabb()
		out = b if first else out.merge(b)
		first = false
	return out

## Area-averages onto the pixel grid, then 15-bit color with ordered dither and a dark outline.
func _pixelate(src: Image, target: Vector2i) -> Image:
	var room := Vector2(target - Vector2i(2, 2))
	var k := minf(room.x / src.get_width(), room.y / src.get_height())
	var w := clampi(roundi(src.get_width() * k), 1, int(room.x))
	var h := clampi(roundi(src.get_height() * k), 1, int(room.y))
	var data := src.get_data()
	var sw := src.get_width()
	var cells := []
	var lums := []
	for y in h:
		for x in w:
			var x0 := int(float(x) * sw / w)
			var x1 := maxi(x0 + 1, int(float(x + 1) * sw / w))
			var y0 := int(float(y) * src.get_height() / h)
			var y1 := maxi(y0 + 1, int(float(y + 1) * src.get_height() / h))
			var c := Vector3.ZERO
			var a := 0.0
			for sy in range(y0, y1):
				for sx in range(x0, x1):
					var o := (sy * sw + sx) * 4
					if data[o + 3] < 40:
						continue
					c += Vector3(data[o], data[o + 1], data[o + 2])
					a += 1.0
			var cover := a / float((x1 - x0) * (y1 - y0))
			if cover < 0.4:
				cells.append(null)
				continue
			c /= a * 255.0
			cells.append(c)
			lums.append(c.dot(Vector3(0.3, 0.59, 0.11)))
	# Lift dark items off the dark box, but keep black guns darker than white boxes.
	lums.sort()
	var p90: float = lums[int(lums.size() * 0.9)] if not lums.is_empty() else 0.5
	var gain := clampf(0.5 / maxf(p90, 0.01), 0.85, 2.4)
	var out := Image.create_empty(target.x, target.y, false, Image.FORMAT_RGBA8)
	var ox := (target.x - w) / 2
	var oy := (target.y - h) / 2
	for y in h:
		for x in w:
			var c = cells[y * w + x]
			if c == null:
				continue
			var v: Vector3 = c * gain
			var lum := v.dot(Vector3(0.3, 0.59, 0.11))
			v = Vector3.ONE * lum + (v - Vector3.ONE * lum) * 1.2
			var th: float = (BAYER[(x & 3) + (y & 3) * 4] + 0.5) / 16.0
			for i in 3:
				v[i] = clampf(floorf(clampf(v[i], 0.0, 1.0) * 31.0 + th) / 31.0, 0.0, 1.0)
			out.set_pixel(ox + x, oy + y, Color(v.x, v.y, v.z, 1.0))
	var ink := Color8(8, 8, 8)
	var solid := out.duplicate() as Image
	for y in target.y:
		for x in target.x:
			if solid.get_pixel(x, y).a > 0.0:
				continue
			for n in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var q: Vector2i = Vector2i(x, y) + n
				if q.x >= 0 and q.y >= 0 and q.x < target.x and q.y < target.y and solid.get_pixel(q.x, q.y).a > 0.0:
					out.set_pixel(x, y, ink)
					break
	return out
