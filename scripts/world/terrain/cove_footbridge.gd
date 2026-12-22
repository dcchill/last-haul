extends "res://scripts/world/terrain/cove_yard.gd"
## Surveyed streambed Y 224.23. The 12 m main span sits on two concrete
## bearing seats. Both 3 m approach panels follow the top of their bank.
const DECK_Y := 225.27
# Slight continuous drainage grade across the long span. Match both bearings
# and the visible deck to the surface seen by the foot probes.
const RISE := 0.095
const STOCK := "timber"
var lumber := SurfaceTool.new()

func build_site() -> void:
	position.y = DECK_Y
	terrain.reserve_plot(Rect2(-2723,1094.1,24,3.8))
	var finish_wood := ShaderMaterial.new()
	finish_wood.shader = preload("res://shaders/cove_footbridge.gdshader")
	finish_wood.set_shader_parameter("boards",preload("res://assets/materials/wood/wood_albedo.jpg"))
	finish_wood.set_shader_parameter("fibers",preload("res://assets/materials/wood/wood_normal.jpg"))
	finish_wood.set_shader_parameter("orm",preload("res://assets/materials/wood/wood_orm.jpg"))
	finish_wood.set_shader_parameter("wear",preload("res://assets/materials/shared/wear_mask.jpg"))
	finish_wood.set_shader_parameter("rain",terrain.rain)
	terrain.wet_materials.append(finish_wood)
	lumber.begin(Mesh.PRIMITIVE_TRIANGLES)
	lumber.set_material(finish_wood)
	batches[STOCK] = lumber
	_deck_panel(-9,land(-9,0)+0.045,-6,-RISE,2)
	_deck_panel(-6,-RISE,6,RISE,8)
	_deck_panel(6,RISE,9,land(9,0)+0.045,2)
	for side: int in [-1,1]:
		box("basalt",side*6,-0.79+side*RISE,0,0.66,0.82,2.42,true)
		for sign_z: int in [-1,1]:
			box("iron",side*6,-0.355+side*RISE,sign_z*0.78,0.55,0.05,0.38)
	lumber.generate_normals()
	lumber.generate_tangents()
	lumber.index()
	flush()

func _deck_panel(x0: float,h0: float,x1: float,h1: float,bays: int) -> void:
	var a := Vector3(x0,h0,0)
	var b := Vector3(x1,h1,0)
	var axes := Basis(Vector3.BACK,atan2(h1-h0,x1-x0))
	var span := a.distance_to(b)
	var boards := bays*8
	var center := (a+b)*0.5
	solid("wood",center-axes.y*0.042,Vector3(span,0.084,2.04),axes)
	for i in boards:
		var p := a.lerp(b,(i+0.5)/boards)-axes.y*0.042
		# A few light boards replaced after a flood.
		var shade := Color("dcc39c") if i==4 or (i==25 and bays>2) else Color("b69f83")
		_stock(p-axes.z*1.02,p+axes.z*1.02,span/boards-0.007,0.084,shade,0.004,axes)
		near = true
		for side: float in [-0.78,0.78]:
			var top := p+axes.z*side+axes.y*0.042
			tube("iron",top,top+axes.y*0.004,0.012,-1,8)
		near = false
	for s: int in [-1,1]:
		var side := Vector3.BACK*s
		# Twin edge girders with continuous flange and cross bearers.
		for y: float in [-0.098,-0.316]:
			emit("iron",cube,center+side*0.78+axes.y*y,Vector3(span,0.028,0.25),axes)
		emit("rust",cube,center+side*0.78-axes.y*0.207,Vector3(span,0.19,0.036),axes)
		solid("wood",center+side*0.96+axes.y*0.47,Vector3(span,1.1,0.16),axes)
		for j in range(bays+int(x1==9)):
			var post := a.lerp(b,float(j)/bays)
			if s==1:
				_stock(post-axes.y*0.17-axes.z*1.46,post-axes.y*0.17+axes.z*1.46,0.16,0.16,Color("75614e"),0.008)
			var foot := post+side*1.08
			_stock(foot-Vector3.UP*0.228,foot+Vector3.UP*1.028,0.136,0.129,Color("987857"),0.007)
			_stock(foot+side*0.32-axes.y*0.094,foot+Vector3.UP*0.52,0.10,0.10,Color("a48763"),0.005)
			for y: float in [0.35,0.699,-0.17]:
				var head := foot+Vector3.UP*y+side*0.074
				near = true
				tube("iron",head-side*0.015,head,0.025,-1,12)
				tube("zinc",head,head+side*0.012,0.014,-1,6)
				if y>0:
					var nut := foot+Vector3.UP*y-side*0.14
					tube("iron",nut,nut-side*0.006,0.023,-1,12)
					tube("zinc",nut-side*0.006,nut-side*0.018,0.014,-1,6)
				near = false
		for y: float in [0.35,0.699]:
			var offset := side*0.978+Vector3.UP*y
			_stock(a+offset,b+offset,0.072,0.103,Color("997955"),0.005)
		var rail := side*1.08+Vector3.UP*1.077
		_stock(a+rail,b+rail,0.17,0.102,Color("c5a67e"),0.019)

# True chamfered mill stock. Local U follows the grain on every member.
# Cross-section corners lighten along exposed edges, end grain darkens.
func _stock(a: Vector3,b: Vector3,width: float,height: float,color: Color,cut: float,roll := Basis.IDENTITY) -> void:
	var axis := a.direction_to(b)
	var side := roll*(axis.cross(Vector3.UP).normalized() if absf(axis.y)<0.98 else Vector3.BACK)
	var up := side.cross(axis)
	var x := width*0.5
	var y := height*0.5
	var ring := [Vector2(-x+cut,-y),Vector2(x-cut,-y),Vector2(x,-y+cut),Vector2(x,y-cut),
		Vector2(x-cut,y),Vector2(-x+cut,y),Vector2(-x,y-cut),Vector2(-x,-y+cut)]
	var start := rng.randf()
	var row := (rng.randi()%5+0.5)*0.2
	var tint := (color*rng.randf_range(0.85,1.13)).srgb_to_linear()
	for i in 8:
		lumber.set_smooth_group(i)
		var j := (i+1)%8
		var shade := tint*(1.11 if i in [3,5] else (0.79 if i<2 else 1.0))
		for indices in [[0,i],[0,j],[1,j],[0,i],[1,j],[1,i]]:
			var t: int = indices[0]
			var uv: Vector2 = ring[indices[1]]
			var p := (a if t==0 else b)+side*uv.x+up*uv.y
			lumber.set_color(shade)
			lumber.set_uv(Vector2(start+t*a.distance_to(b)*0.74,row+(uv.x if i in [0,4] else uv.y)*0.80))
			lumber.add_vertex(p)
		for end in [false,true]:
			lumber.set_smooth_group(8+int(end))
			var center := b if end else a
			for uv: Vector2 in [Vector2.ZERO,ring[i if end else j],ring[j if end else i]]:
				lumber.set_color(tint*0.72)
				lumber.set_uv(uv*0.82+Vector2(start,row))
				lumber.add_vertex(center+side*uv.x+up*uv.y)
