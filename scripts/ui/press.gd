extends RefCounted
## Unedited in-engine captures. The map and its records have separate sources.
const SCENES := {
	"everglades": preload("res://assets/ui/press/everglades.jpg"),
	"woodlands": preload("res://assets/ui/press/woodlands.jpg"),
	"whiteout": preload("res://assets/ui/press/whiteout.jpg"),
	"badlands": preload("res://assets/ui/press/badlands.jpg"),
}
const PORTER := preload("res://assets/ui/press/porter.png")
const Design := preload("res://scripts/ui/instruments.gd")

static func horizon(id:String, h:int, captioned := false) -> TextureRect:
	var image := TextureRect.new()
	image.custom_minimum_size.y=h
	image.mouse_filter=Control.MOUSE_FILTER_IGNORE
	image.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image.texture = SCENES.get(id)
	if image.texture == null:
		image.hide()
	elif captioned:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/recon_plate.gdshader")
		image.material = mat
		image.resized.connect(func(): mat.set_shader_parameter("height", image.size.y))
	return image

static func additive() -> CanvasItemMaterial:
	var mat:=CanvasItemMaterial.new()
	mat.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD
	return mat

static func summary(parent:Control,id:String,title:String,col:Color,max_width:=660) -> void:
	var plate:=horizon(id,146,true)
	if not plate.visible:
		plate.free()
		parent.add_child(UITheme.label(title,36,col))
		return
	parent.add_child(plate)
	var px:=46
	while px>26 and Design.FACE.get_string_size(title.to_upper(),HORIZONTAL_ALIGNMENT_LEFT,-1,px).x>max_width:
		px-=2
	var face:=UITheme.label(title.to_upper(),px,Design.PAPER)
	face.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	face.offset_left=18
	face.offset_bottom=-10
	face.offset_top=-74
	face.clip_text=true
	plate.add_child(face)
