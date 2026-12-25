extends Node
## Capture the real FIELD OS preview into both established texture interfaces.
## Pass a comma-separated ID list for a proof or --weapons for the full armory.
## --attachments covers every loose ID and finish. Optionally append host IDs.
## Omit arguments for a clean rebuild.
const Preview := preload("res://scripts/field_os/preview.gd")
const PROOFS := "res://.tmp/loot_proofs/"
var preview
var failed := 0
var rendered := 0

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var ids := ItemDB.items.keys()
	if "--attachments" in args:
		ids = ids.filter(func(id): return ItemDB.items[id].has("part") or (id in args and ItemDB.items[id].has("weapon")))
		ids.sort()
	elif "--weapons" in args:
		ids = ids.filter(func(id): return ItemDB.items[id].has("weapon") or ItemDB.items[id].has("part"))
	elif not args.is_empty():
		ids = Array(args[0].split(","))
	for dir in [ItemIcons.DIR,ItemIcons.DIR+"large/",PROOFS]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var frame := Control.new()
	frame.size = Vector2(512,512)
	add_child(frame)
	preview = Preview.new()
	frame.add_child(preview)
	WeaponModels.hd = false
	for id in ids:
		var s := ItemStack.create(id)
		await _bake(s,id)
		for finish in s.def().get("part",{}).get("finishes",[]):
			s.finish = finish
			await _bake(s,id+"__"+finish)
		if id == "rifle_ak47":
			WeaponModels.hd = true
			await _bake(ItemStack.create(id),id+"__hd")
			WeaponModels.hd = false
	print("Baked ",ids.size()," IDs, ",rendered," views. Errors ",failed)
	get_tree().quit(int(failed>0))

func _bake(s: ItemStack,key: String) -> void:
	preview.inspect(s)
	if s.def().has("part"):
		# Keep even small bevels and thin glass at inspection detail.
		preview.vp.mesh_lod_threshold = 0.01
	else:
		preview.vp.mesh_lod_threshold = 0.25
	await RenderingServer.frame_post_draw
	var image: Image = preview.vp.get_texture().get_image()
	image.convert(Image.FORMAT_RGBA8)
	var used := image.get_used_rect()
	if not used.has_area() or not Rect2i(Vector2i.ONE,image.get_size()-Vector2i.ONE*2).encloses(used):
		push_error("Empty or clipped preview "+key)
		failed += 1
		return
	var crop := image.get_region(used)
	if key == ItemDB.AR15.ID:
		var folder := ItemDB.AR15.DIR
		DirAccess.make_dir_recursive_absolute(folder+"large/")
		_save(crop,Vector2i(96,96),folder+"large/"+key+".png")
		_save(crop,ItemIcons.grid_size(key),folder+key+".png")
		rendered += 1
		return
	_save(crop,Vector2i(256,256),PROOFS+key+".png")
	_save(crop,Vector2i(96,96),ItemIcons.DIR+"large/"+key+".png")
	if key == s.id:
		_save(crop,ItemIcons.grid_size(key),ItemIcons.DIR+key+".png")
	rendered += 1

func _save(crop: Image, size: Vector2i, path: String) -> void:
	var room := Vector2(size-Vector2i(4,4))
	var k := minf(room.x/crop.get_width(),room.y/crop.get_height())
	var img := crop.duplicate() as Image
	img.fix_alpha_edges()
	img.resize(maxi(1,roundi(img.get_width()*k)),maxi(1,roundi(img.get_height()*k)),Image.INTERPOLATE_LANCZOS)
	var out := Image.create_empty(size.x,size.y,false,Image.FORMAT_RGBA8)
	out.blit_rect(img,Rect2i(Vector2i.ZERO,img.get_size()),(size-img.get_size())/2)
	if out.save_png(path)!=OK:
		push_error("Cannot write "+path)
		failed += 1
