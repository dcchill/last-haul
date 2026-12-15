extends Control
## Host analysis scan. Cosmetic only: the picture follows the infection stage data
## (Infection.stage_index and is_critical) and changes nothing.

const SCAN := preload("res://assets/ui/press/scan.png")
var stage := 0
var critical := false
var _t := 0.0
var print_mat := ShaderMaterial.new()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	print_mat.shader=preload("res://shaders/radiograph.gdshader")
	material=print_mat

func show_infection(s: int, crit: bool) -> void:
	stage=s
	critical=crit
	print_mat.set_shader_parameter("infection",clampf(stage/4.0,0.0,1.0))
	print_mat.set_shader_parameter("distort",Game.settings.ui_distortion and Game.settings.ui_quality>0)
	set_process(stage>=3 and not Game.settings.ui_reduce_motion)
	queue_redraw()

func _process(dt: float) -> void:
	if is_visible_in_tree():
		_t+=dt
		print_mat.set_shader_parameter("pulse",0.5+0.5*sin(_t*3.0))

func scan_size() -> Vector2:
	var dim := SCAN.get_size()
	return dim * minf(size.x / dim.x * 1.13, size.y / dim.y)

func _draw() -> void:
	var extent := scan_size()
	draw_texture_rect(SCAN, Rect2((size - extent) * 0.5, extent), false)
	if stage < 2:
		return
	# Veins along the shoulder, the lower branches reach toward the ribs.
	var k := extent.y / SCAN.get_height()
	var start := size * 0.5 + Vector2(0.07, -0.29) * extent
	for i in range(stage*4):
		var path:=PackedVector2Array([start])
		var v:=Vector2.from_angle(i*0.35-1.55)
		for n in 36:
			var a:=sin(3.0*i+n*8.7)*0.74+0.45*cos(n*0.4)
			path.append(path[-1]+v.rotated(a)*k*(5.0+stage))
		draw_polyline(path,Color(0.83,0.1,0.27,0.42 if critical else 0.22),1.25,true)
