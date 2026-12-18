extends Node
## Inspect every issue ID using the inventory's own camera and lights.
const Preview := preload("res://scripts/field_os/preview.gd")
const FONT := preload("res://assets/ui/type/chakrapetch/ChakraPetch-Bold.ttf")
const SMALL := preload("res://assets/ui/type/ibmplexmono/IBMPlexMono-Medium.ttf")
var folder := "res://Documentation/Loot/jcc/"
const ROWS := {
	"01   /   HEAD PROTECTION & OPTICS": ["helmet_jcc_h7","helmet_jcc_h7e","helmet_jcc_h9","jcc_gpn14","jcc_r4","jcc_g2"],
	"02   /   ARMOR & CHEST RIGS": ["armor_jcc_pc2","armor_jcc_pc3","armor_jcc_pc4","jcc_a3","jcc_s2","rig_jcc_cr1","rig_jcc_cr2","rig_jcc_cr3"],
	"03   /   FIELD CARRY": ["bag_jcc_bp1","bag_jcc_bp2","bag_jcc_bp3","bag_jcc_bp4","jcc_h2","jcc_pouches"],
	"04   /   TACTICAL EQUIPMENT": ["jcc_r7","jcc_tablet","med_jcc_mk3","med_jcc_tq1","jcc_chem_yellow","jcc_chem_red"]
}

const FIELD := {
	"01   /   HELMETS": ["helmet_steel","helmet_ballistic","helmet_haha","helmet_redline","helmet_overseer"],
	"02   /   BODY ARMOR": ["armor_soft","armor_plate","armor_leather","armor_redline_field","armor_redline_heavy"],
	"03   /   RIGS": ["rig_chest","rig_outlaw","rig_trader","rig_hunter","rig_militia","rig_survivalist","rig_scavenger","rig_redline_field","rig_redline_recon","rig_redline_heavy"],
	"04   /   PACKS": ["bag_sling","bag_hiker","bag_frame","bag_trader","bag_militia","bag_survivalist","bag_scavenger","bag_collector","bag_redline"]
}

var page := SubViewport.new()
var preview := Preview.new()

func text_line(s: String, area: Rect2, size: int, color: Color, small := false, centered := false) -> void:
	var title := Label.new()
	title.add_theme_font_override("font", SMALL if small else FONT)
	title.add_theme_font_size_override("font_size",size)
	title.add_theme_color_override("font_color",color)
	title.text = s
	title.position = area.position
	title.size = area.size
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if centered:
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	page.add_child(title)

func panel(rect: Rect2, color: String) -> void:
	var bg := ColorRect.new()
	bg.position = rect.position
	bg.size = rect.size
	bg.color = Color(color)
	page.add_child(bg)

func _ready() -> void:
	var field := OS.get_cmdline_user_args().has("field")
	if field:
		folder = "res://Documentation/Loot/field/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	page.size = Vector2i(3040, 2210)
	page.disable_3d = true
	page.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(page)
	var frame := Control.new()
	frame.size = Vector2(900,900)
	add_child(frame)
	frame.add_child(preview)
	var args := OS.get_cmdline_user_args()
	if args.has("before") or args.has("stitching"):
		await stitching(frame,"stitching-before.jpg" if args.has("before") else "stitching.jpg")
		get_tree().quit()
		return
	for turn in 3:
		panel(Rect2(Vector2.ZERO,page.size),"141b22")
		text_line("FIELD EQUIPMENT" if field else "JCC    /    JOINT CONTAINMENT COMMAND",Rect2(48,12,1950,76),48,Color("e6eaed"))
		var title := ["STANDARD ISSUE     /     INSPECTION", "STANDARD ISSUE     /     REVERSE",
			"HEAD PROTECTION     /     DETAILS"][turn] as String
		if field:
			title = title.replace("STANDARD ISSUE","FIELD EQUIPMENT")
		text_line(title,Rect2(2316,16,690,76),27,Color("b4bdc3"),true,true)
		var rows := FIELD if field else ROWS
		var angles := [Vector3(.075,.47,0), Vector3(.01,1.55,0), Vector3(.36,-2.59,0)]
		var height := 512
		if turn == 2:
			height = 686
			var helmets: Array = rows.values()[0].slice(0,5 if field else 3)
			rows = {"01   /   FRONT MOUNT": helmets, "02   /   SIDE RAIL": helmets,
				"03   /   CROWN & NAPE": helmets}
		var top := 102
		var row_index := 0
		for heading in rows:
			panel(Rect2(34,top,2972,height),"202931")
			panel(Rect2(34,top,2972,2),"536068")
			text_line(heading,Rect2(56,top+4,1200,52),25,Color("d5b280"),true)
			var row: Array = rows[heading]
			var cell := 2972.0 / row.size()
			for i in row.size():
				var id: String = row[i]
				var stack := ItemStack.create(id)
				preview.inspect(stack)
				if turn:
					preview.pivot.rotation = Vector3(.25,2.45,0) if turn == 1 else angles[row_index]
					preview._frame()
				await RenderingServer.frame_post_draw
				var img := preview.vp.get_texture().get_image()
				var used := img.get_used_rect()
				if not used.has_area() or not Rect2i(Vector2i.ONE,img.get_size()-Vector2i(2,2)).encloses(used):
					push_error("Empty or clipped render "+id)
					get_tree().quit(1)
					return
				var tile := TextureRect.new()
				tile.texture = ImageTexture.create_from_image(img.get_region(used))
				tile.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tile.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				tile.position = Vector2(34+cell*i+15,top+64)
				tile.size = Vector2(cell-30,height-139)
				page.add_child(tile)
				var name_line := "HAHA" if id=="helmet_haha" else ItemDB.display_name(id).trim_prefix("JCC ")
				text_line(name_line,Rect2(34+cell*i,top+height-72,cell,66),21 if field else 25,Color("e6eaed"),false,true)
			top += height+10
			row_index += 1
		page.render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		var file: String = ["issue.jpg","reverse.jpg","helmets.jpg"][turn]
		if page.get_texture().get_image().save_jpg(folder+file,.97) != OK:
			push_error(file)
			get_tree().quit(1)
			return
		for child in page.get_children():
			child.free()
	await stitching(frame,"stitching.jpg")
	print("Captured ",folder," front, reverse, helmets and seam details")
	get_tree().quit()

## Matched close views of the actual inventory meshes. Camera targets are in
## model space, so a change to bounds cannot move the stitching in the crops.
func stitching(frame: Control, file: String) -> void:
	var field := OS.get_cmdline_user_args().has("field")
	var views := [
		["rig_outlaw",Vector3(-.050,.089,.209),.184,.25],
		["rig_militia",Vector3(0,.095,.245),.192,-.14],
		["rig_trader",Vector3(.005,.096,.242),.204,-.24],
		["rig_chest",Vector3(-.124,.349,.122),.201,.42],
		["armor_redline_field",Vector3(0,.283,.170),.198,-.12],
		["armor_leather",Vector3(0,.168,.182),.246,.23],
	] if field else [
		["rig_jcc_cr1",Vector3(-.050,.089,.209),.184, .25],
		["rig_jcc_cr2",Vector3(0,.095,.245),.192,-.14],
		["rig_jcc_cr3",Vector3(.005,.096,.242),.204,-.24],
		["rig_jcc_cr1",Vector3(-.124,.349,.122),.201,.42],
		["armor_jcc_pc3",Vector3(0,.283,.170),.198,-.12],
		["armor_jcc_pc4",Vector3(-.124,.168,.182),.246,.53],
	]
	frame.size = Vector2(960,612)
	page.size = Vector2i(2960,1504)
	panel(Rect2(Vector2.ZERO,page.size),"141b22")
	text_line("FIELD EQUIPMENT    /    RIGS & VESTS" if field else "JCC    /    RIGS & CARRIERS",Rect2(36,5,1520,78),45,Color("e6eaed"))
	text_line("CONSTRUCTION    /    STITCHING",Rect2(2350,6,570,78),27,Color("d5b280"),true,true)
	for i in views.size():
		var view: Array = views[i]
		var id: String = view[0]
		preview.inspect(ItemStack.create(id))
		preview.pivot.rotation = Vector3(.12, view[3],0)
		var center: Vector3 = preview.pivot.basis * (preview.pivot.get_child(0).position + view[1])
		preview.camera.position = Vector3(center.x,center.y,3)
		preview.camera.size = view[2]
		preview._refresh()
		await RenderingServer.frame_post_draw
		var img := preview.vp.get_texture().get_image()
		if not img.get_used_rect().has_area():
			push_error("Missing stitching detail on "+id)
			get_tree().quit(1)
			return
		var pos := Vector2(24+(i%3)*976,90+floori(i/3.0)*702)
		panel(Rect2(pos,Vector2(960,677)),"202931")
		var tile := TextureRect.new()
		tile.position = pos
		tile.texture = ImageTexture.create_from_image(img)
		page.add_child(tile)
		var title := ItemDB.display_name(id).trim_prefix("JCC ")
		if i==3:
			title += "   /   Shoulder"
		text_line(title,Rect2(pos+Vector2(0,612),Vector2(960,64)),28,Color("e6eaed"),false,true)
	page.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	if page.get_texture().get_image().save_jpg(folder+file,.98) != OK:
		push_error("Could not write "+file)
		get_tree().quit(1)
		return
	print("Captured ",folder,file)
