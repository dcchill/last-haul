class_name ItemIcons
extends RefCounted
## Pixelated item previews, baked from the item models by tools/icons/bake_item_icons.gd.

const DIR := "res://assets/ui/items/"
## Art pixels per inventory cell, and the rim kept clear inside an item's box.
const CELL_ART := 20
const RIM := 2

static var _cache: Dictionary = {}

static func grid_size(id: String) -> Vector2i:
	var d := ItemDB.get_def(id)
	return Vector2i(int(d.get("w", 1)), int(d.get("h", 1))) * CELL_ART - Vector2i.ONE * RIM * 2

## The item whose art this one uses: its own unless it shares another's.
static func art_id(id: String) -> String:
	return String(ItemDB.get_def(id).get("icon", id))

## Grid preview at 1x art size, or null when it has not been baked.
static func small(id: String, rot := false) -> Texture2D:
	return _tex_at(DIR + art_id(id) + ".png", rot)

## 96x96 examine preview.
static func large(id: String) -> Texture2D:
	return _tex_at(DIR + "large/" + art_id(id) + ".png", false)

static func _tex_at(path: String, rot: bool) -> Texture2D:
	var key := path + ("#r" if rot else "")
	if not _cache.has(key):
		var tex: Texture2D = load(path) if ResourceLoader.exists(path) else null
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
static func rect(id: String, box := Vector2(72, 36)) -> TextureRect:
	var t := TextureRect.new()
	t.texture = small(id)
	t.custom_minimum_size = box
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t
