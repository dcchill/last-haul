class_name ItemIcons
extends RefCounted
## Transparent studio renders. Counts and condition remain live ItemDraw overlays.

const DIR := "res://assets/ui/items/"
## Art pixels per inventory cell, and the rim kept clear inside an item's box.
const CELL_ART := 40
const RIM := 2

static var _cache: Dictionary = {}
static var _assemblies: Dictionary = {}
static var _requests: Array = []
static var _running := false

static func grid_size(id: String) -> Vector2i:
	var d := ItemDB.get_def(id)
	return Vector2i(int(d.get("w", 1)), int(d.get("h", 1))) * CELL_ART - Vector2i.ONE * RIM * 2

## Legacy aliases collapse distinct modules, book volumes and packages.
static func art_id(id: String) -> String:
	return id

static func for_stack(s: ItemStack, rot := false) -> Texture2D:
	var key := s.id
	if DisplayServer.get_name() != "headless" and _custom(s):
		return _assembly(s,rot)
	if s.finish != "" and s.finish in s.def().get("part",{}).get("finishes",[]):
		key += "__"+s.finish
	elif WeaponModels.hd and s.id == "rifle_ak47":
		key += "__hd"
	var t := _tex_at(DIR+"large/"+key+".png",rot)
	return t if t else _tex_at(DIR+"large/"+s.id+".png",rot)

static func _custom(stack: ItemStack) -> bool:
	var definition := stack.def()
	if definition.has("mounts") and stack.parts:
		return true
	if stack in Profile.loadout.slots.values() and (definition.has("mounts") or stack.id.begins_with("armor_jcc_") or stack.id == "helmet_jcc_h9"):
		return not Profile.wardrobe.get("dyes",{}).is_empty()
	if not (definition.has("weapon") or definition.has("part")):
		return false
	if WeaponModels.condition_key(stack) != "":
		return true
	if not WeaponParts.moddable(stack):
		return false
	if stack.finish != "" or not stack.rail_positions.is_empty():
		return true
	var factory := WeaponParts.factory(stack.id)
	if stack.parts.size() != factory.size():
		return true
	for slot in stack.parts:
		var part: ItemStack = stack.parts[slot]
		if part.id != factory.get(slot,"") or part.finish != "" or WeaponStats.depleted(part):
			return true
	return false

## Cosmetic changes should only invalidate renders, never a pending gameplay action.
static func preview_key(stack: ItemStack) -> String:
	if stack.def().has("mounts") or stack.id.begins_with("armor_jcc_") or stack.id == "helmet_jcc_h9":
		var key := stack.id
		for mount in stack.parts:
			key += "|"+stack.parts[mount].id
		if stack in Profile.loadout.slots.values():
			key += str(Profile.wardrobe.get("dyes",{}))
		return key
	var hd := stack.id == "rifle_ak47" and WeaponModels.hd
	return WeaponParts.signature(stack) + ("#hd" if hd else "") + ":" + WeaponModels.condition_key(stack)

## Only configurations that cannot be baked ahead enter this bounded, serial queue.
## Update the same Texture RID so controls need no callbacks after a switch or close.
static func _assembly(s: ItemStack, rot: bool) -> Texture2D:
	var variant := preview_key(s)
	var key := s.id + variant + ("#r" if rot else "")
	if _assemblies.has(key):
		return _assemblies[key]
	var base := _tex_at(DIR+"large/"+s.id+".png",rot)
	if not base:
		return null
	var texture := ImageTexture.create_from_image(base.get_image())
	if _assemblies.size() >= 64:
		var oldest = _assemblies.keys()[0]
		_used.erase(_assemblies[oldest])
		_assemblies.erase(oldest)
	_assemblies[key] = texture
	_requests.append([s,variant,rot,texture,key])
	if not _running:
		_running = true
		_render_queue.call_deferred()
	return texture

static func _render_queue() -> void:
	var frame := Control.new()
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.position = Vector2(-600,-600)
	frame.size = Vector2(256,256)
	var preview = load("res://scripts/field_os/preview.gd").new()
	frame.add_child(preview)
	(Engine.get_main_loop() as SceneTree).root.add_child(frame)
	while not _requests.is_empty():
		var job: Array = _requests.pop_front()
		if _assemblies.get(job[4]) != job[3]:
			continue
		if preview_key(job[0]) != job[1]:
			# A rapid second change invalidated the pending view.
			_used.erase(job[3])
			_assemblies.erase(job[4])
			continue
		preview.inspect(job[0])
		preview._refresh()
		await RenderingServer.frame_post_draw
		var image: Image = preview.vp.get_texture().get_image()
		image.convert(Image.FORMAT_RGBA8)
		var target: ImageTexture = job[3]
		if job[2]:
			image.rotate_90(CLOCKWISE)
		var rect := image.get_used_rect()
		if rect.has_area() and _assemblies.get(job[4]) == target:
			var crop := image.get_region(rect)
			# Keep the original draw region stable for already-submitted CanvasItems.
			var box := Rect2i(used(target))
			var k := minf(float(box.size.x)/rect.size.x,float(box.size.y)/rect.size.y)
			crop.fix_alpha_edges()
			crop.resize(maxi(1,roundi(rect.size.x*k)),maxi(1,roundi(rect.size.y*k)),Image.INTERPOLATE_LANCZOS)
			var out := Image.create_empty(96,96,false,Image.FORMAT_RGBA8)
			out.blit_rect(crop,Rect2i(Vector2i.ZERO,crop.get_size()),box.position+(box.size-crop.get_size())/2)
			target.update(out)
	frame.queue_free()
	_running = false

## Grid preview at 1x art size, or null when it has not been baked.
static func small(id: String, rot := false) -> Texture2D:
	return _tex_at(DIR + art_id(id) + ".png", rot)

## 96x96 examine preview.
static func large(id: String) -> Texture2D:
	return _tex_at(DIR + "large/" + art_id(id) + ".png", false)

## The stash inspection pane is wider than the small inventory tiles.
static func inspection(s: ItemStack) -> Texture2D:
	if AROptic.is_ar(s.id):
		var detail := _tex_at(DIR + "inspect/" + s.id + ".png", false)
		if detail:
			return detail
	return for_stack(s)

static func _tex_at(path: String, rot: bool) -> Texture2D:
	var key := path + ("#r" if rot else "")
	if not _cache.has(key):
		var tex: Texture2D
		if path.get_file() == ItemDB.AR15.ID+".png" and ItemDB.AR15.installed():
			var local := path.replace(DIR, ItemDB.AR15.DIR)
			if FileAccess.file_exists(local):
				tex = ImageTexture.create_from_image(Image.load_from_file(local))
		elif ResourceLoader.exists(path):
			tex = load(path)
		if tex and rot:
			var img := tex.get_image()
			img.rotate_90(CLOCKWISE)
			tex = ImageTexture.create_from_image(img)
		_cache[key] = tex
	return _cache[key]

static var _used: Dictionary = {}

## The drawn part of a preview, without its clear margins.
static func used(tex: Texture2D) -> Rect2:
	if not _used.has(tex):
		_used[tex] = Rect2(tex.get_image().get_used_rect())
	return _used[tex]

## A small preview for lists, in a fixed-size box.
static func rect(id: String, box := Vector2(72, 36), stack: ItemStack = null) -> TextureRect:
	var t := TextureRect.new()
	t.texture = for_stack(stack) if stack else large(id)
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	t.custom_minimum_size = box
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t
