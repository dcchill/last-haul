extends RefCounted
## Assemble the surveyed decks in local metres. Keep one solid per material
## family and separate the structural envelope from close-range fittings.
const WinterFinish := preload("res://scripts/world/whiteout/winter_finish.gd")
const Lining := preload("res://scripts/world/whiteout/lining.gd")
var lining: Lining
var host: Node3D
var exterior := MeshKit.new()
var intermediate := MeshKit.new()
var interior := MeshKit.new()
var detail := MeshKit.new()
var labels := preload("res://scripts/world/whiteout/paper.gd").new()
var solids := {}
var visual := DisplayServer.get_name() != "headless"
var buried := false
var collision := true

# Finish overrides stay local to the Whiteout envelope. Metal shelving,
# glass panes and furnishings use their original materials.
static var skins := {}
static var lens_material: ShaderMaterial
var lenses := PackedVector3Array()
var tints := PackedColorArray()
const COAT := {
	"metal_black":[0,"39414b"],"metal_blue":[1,"495969"],
	"glass_dirty":[2,"263b4c"],"paint_orange":[3,"d2692f"]
}

func cladding(mesh: MeshInstance3D) -> void:
	for key in COAT:
		var index: int = mesh.mesh.surface_find_by_name(key)
		if index<0:
			continue
		var stock: String = key
		var tint := Color.BLACK
		if key=="glass_dirty" and not host.code.left(1) in host.get_parent().conditions.facility.disabled:
			var cool: bool = host.code.left(1) in ["B","C","H"] or host.code=="F04"
			stock += "_cool" if cool else "_warm"
			tint = Color("83bde1") if cool else Color("ffbe79")
		if not skins.has(stock):
			var metal := ShaderMaterial.new()
			metal.shader = preload("res://shaders/whiteout_skin.gdshader")
			metal.set_shader_parameter("grain",Mats.texture("metal_worn"))
			metal.set_shader_parameter("relief",preload("res://assets/materials/metal_painted/metal_painted_normal.jpg"))
			metal.set_shader_parameter("pack",preload("res://assets/materials/metal_painted/metal_painted_orm.jpg"))
			metal.set_shader_parameter("paint",Color(COAT[key][1]))
			metal.set_shader_parameter("room_light",tint)
			metal.set_shader_parameter("finish",COAT[key][0])
			skins[stock] = metal
		mesh.set_surface_override_material(index,skins[stock])

func _init(parent: Node3D) -> void:
	host = parent
	var block := parent.get_parent() if parent.name=="Sector" else parent
	if block is MapBuilding:
		lining = Lining.new()
		lining.configure(interior,block.code)

func solid(p: Vector3, size: Vector3, rot := Vector3.ZERO, surface := "concrete") -> void:
	if not collision:
		return
	if not solids.has(surface):
		var body := StaticBody3D.new()
		body.name = "Solid_" + surface
		body.set_meta("surface",surface)
		body.collision_mask = 0
		solids[surface] = body
	Zone.add_boxes(solids[surface],[[p,size,rot]],Transform3D.IDENTITY)

func box(kit: MeshKit, mat: String, p: Vector3, size: Vector3, collides := true, rot := Vector3.ZERO) -> void:
	if visual:
		kit.box(mat,p,size,0.0,rot)
	if collides:
		solid(p,size,rot,"concrete" if mat.begins_with("concrete") else "metal")

func _batch(kit: MeshKit, label: String, distance: float, shadows: bool) -> void:
	if kit.is_empty():
		return
	var mesh := kit.build_instance(shadows)
	mesh.name = label
	Mats.make_still(mesh.mesh)
	if kit==detail:
		labels.apply(mesh.mesh)
	if lining or String(host.name) in WinterFinish.PLANT:
		var code := lining.code if lining else String(host.name)
		WinterFinish.bind(mesh,mesh.mesh,code,kit==interior)
	if kit==exterior and host is MapBuilding and not buried:
		cladding(mesh)
		var surface: int = mesh.mesh.surface_find_by_name("concrete_panel")
		if surface>=0:
			mesh.set_surface_override_material(surface,WinterFinish.cast_panel(host))
		var cover: int = mesh.mesh.surface_find_by_name("concrete_white")
		if cover>=0:
			mesh.set_surface_override_material(cover,host.get_parent().terrain.ledge)
	if distance > 0:
		mesh.visibility_range_end = distance
		mesh.visibility_range_end_margin = 8.0
	host.add_child(mesh,true)

func finish() -> void:
	for body in solids.values():
		host.add_child(body,true)
	if visual:
		_batch(exterior,"Envelope",130.0 if buried else 0.0,true)
		_batch(interior,"Partitions",125.0,true)
		_batch(intermediate,"Weather seals",165.0,false)
		_batch(detail,"Trim",80.0,false)
		if not lenses.is_empty():
			_lanterns()

func marker(p: Vector3, tint := Color(1,.54,.22,.87)) -> void:
	lenses.append(p)
	tints.append(tint)

func _lanterns() -> void:
	if not lens_material:
		lens_material = ShaderMaterial.new()
		lens_material.shader = preload("res://shaders/whiteout_lantern.gdshader")
	var verts := PackedVector3Array()
	var colors := PackedColorArray()
	var uv := PackedVector2Array()
	var indices := PackedInt32Array()
	for i in lenses.size():
		var base := verts.size()
		for corner in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN]:
			verts.append(lenses[i])
			uv.append(corner)
			colors.append(tints[i])
		for j in [0,1,2,0,2,3]:
			indices.append(base+j)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(0,lens_material)
	var node := MeshInstance3D.new()
	node.name = "Pilot lamps"
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 2.1
	node.visibility_range_end = 531
	host.add_child(node)

func slab(foot: Rect2, y: float, cuts: Array, thick := .26) -> void:
	var pieces := [foot]
	for cut in cuts:
		var aperture := Rect2(cut[0],cut[1],cut[2]-cut[0],cut[3]-cut[1])
		var next := []
		for rect: Rect2 in pieces:
			var overlap := rect.intersection(aperture)
			if not overlap.has_area():
				next.append(rect)
				continue
			var a := rect.position
			var b := rect.end
			var c := overlap.position
			var d := overlap.end
			next.append_array([Rect2(a.x,a.y,c.x-a.x,b.y-a.y),Rect2(d.x,a.y,b.x-d.x,b.y-a.y),
				Rect2(c.x,a.y,d.x-c.x,c.y-a.y),Rect2(c.x,d.y,d.x-c.x,b.y-d.y)])
		pieces = next
	for rect: Rect2 in pieces:
		if minf(rect.size.x,rect.size.y) < .001:
			continue
		var c := rect.get_center()
		box(exterior,"concrete_dark",Vector3(c.x,y-thick*.5,c.y),Vector3(rect.size.x,thick,rect.size.y))

static func along(axis: int, u: float, y: float, v: float) -> Vector3:
	return Vector3(u,y,v) if axis == 0 else Vector3(v,y,u)

func wall(deck: Dictionary, line: Array) -> void:
	if visual and lining:
		lining.course(deck,line)
	var axis := int(line[0])
	var v := float(line[1])
	var edge := float(line[2])
	var t := float(line[4])
	var y := float(deck.y)
	var height := float(deck.h)-.26
	var outside := t > .27
	var kit := exterior if outside else interior
	var mat := "concrete_panel" if outside else "concrete_white"
	if buried:
		mat = "concrete" if outside else "concrete_panel"
	for hole in line[5] + [[line[3],0,"end"]]:
		var u := float(hole[0])
		var span := float(hole[1])
		var start := u-span*.5
		if start-edge > .005:
			box(kit,mat,along(axis,(edge+start)*.5,y+height*.5,v),along(axis,start-edge,height,t))
		if span == 0:
			break
		edge = start+span
		var window: bool = hole[2] == "glass"
		var head := minf(height-.1,2.8 if window or hole[2]=="portal" else 2.34)
		box(kit,mat,along(axis,u,y+(height+head)*.5,v),along(axis,span,height-head,t))
		if window:
			var sill := 1.12
			box(kit,mat,along(axis,u,y+sill*.5,v),along(axis,span,sill,t))
			if collision:
				var glass := preload("res://scripts/world/whiteout/glazing.gd").new()
				glass.install(self,along(axis,u,y+(head+sill)*.5,v),along(axis,span,head-sill,.04))
			if visual:
				for x in [-.49,0,.49]:
					kit.box("steel_dark",along(axis,u+span*x,y+(head+sill)*.5,v),along(axis,.075,head-sill,.11))
				for level in [sill,head]:
					kit.box("steel_dark",along(axis,u,y+level,v),along(axis,span,.095,t+.11))
		elif visual:
			for side: int in [-1,1]:
				kit.box("steel_dark",along(axis,u+side*(span*.5-.03),y+head*.5,v),along(axis,.09,head,t+.045))
			kit.box("steel_dark",along(axis,u,y+head-.03,v),along(axis,span,.08,t+.06))

func guard(a: Vector3, b: Vector3, safety := true) -> void:
	var length := a.distance_to(b)
	var run := b-a
	var n := ceili(length/1.6)
	if safety:
		solid((a+b)*.5+Vector3.UP*.55,run.abs()+Vector3(.07,1.1,.07),Vector3.ZERO,"metal")
	if not visual:
		return
	for i in n+1:
		var post := a.lerp(b,float(i)/n)
		interior.box("paint_orange",post+Vector3.UP*.52,Vector3(.05,1.04,.05))
	for h in [.58,1.06]:
		interior.tube("paint_orange",a+Vector3.UP*h,b+Vector3.UP*h,.035)
	interior.box("steel_dark",a.lerp(b,.5)+Vector3.UP*.075,run.abs()+Vector3(.04,.15,.04))

func balcony(y: float, cut: Array) -> void:
	var p := Vector3(cut[0],y,cut[1])
	var q := Vector3(cut[2],y,cut[3])
	var r := Vector3(p.x,y,q.z)
	var s := Vector3(q.x,y,p.z)
	guard(p,r)
	if str(host.name)=="D01":
		guard(r,Vector3(-11.8,y,r.z))
		guard(Vector3(-10.2,y,r.z),q)
		_ladder(Vector3(-11,0,r.z-.18),y)
	else:
		guard(r,q)
	guard(q,s)
	guard(s,p)

func _ladder(at: Vector3, high: float) -> void:
	if collision:
		var ladder := preload("res://scripts/world/building_ladder.gd").new()
		ladder.climb_height = high
		ladder.position = at
		ladder.rotation.y = PI
		host.add_child(ladder)
	for sign_x in [-1,1]:
		var base := at+Vector3(.37*sign_x,0,0)
		box(interior,"paint_orange",base+Vector3.UP*(high+.95)*.5,Vector3(.06,high+.95,.07),false)
		box(interior,"metal_galv",base+Vector3(0,high-.13,.14),Vector3(.09,.16,.32),false)
	if visual:
		for j in ceili(high/.29):
			interior.box("metal_galv",at+Vector3.UP*(high-j*.29),Vector3(.72,.04,.05))

func flight(a: Vector3, b: Vector3, width: float, hillside := false) -> void:
	# The collision plane meets both finished floors exactly. Physical treads
	# are inset 8 cm around the slope, so neither landing needs a step-up.
	var slope := b-a
	var angle := -atan(slope.y/slope.z)
	var rot := Vector3(rad_to_deg(angle),0,0)
	var center := a.lerp(b,.5)
	var backing := center - Basis(Vector3.RIGHT,angle).y*.084
	solid(backing,Vector3(width,.18,slope.length()+.075),rot,"metal")
	if hillside:
		for side in [-1,1]:
			var rail := center+Vector3(side*(width*.5-.055),.5,0)
			solid(rail,Vector3(.08,cos(angle)*1.08,slope.length()),rot,"metal")
	if not visual:
		return
	var n := ceili(slope.y/.18)
	var rise := slope.y/n
	var going := absf(slope.z)/n
	for j in n:
		var foot := a.lerp(b,(j+.5)/n)
		var depth := .32 if hillside else rise
		interior.box("metal_galv",foot-Vector3.UP*depth*.5,Vector3(width,depth,going))
		var lip := foot-Vector3.BACK*signf(slope.z)*(going*.5-.025)
		if hillside:
			# Wrap the front edge so each step reads from below, too.
			var finish := "paint_orange" if j==0 or j==n-1 else "steel_dark"
			interior.box(finish,lip-Vector3.UP*.013,Vector3(width-.16,.04,.07))
			detail.box("rubber",lip+Vector3.BACK*.075,Vector3(width-.25,.012,.06))
		else:
			detail.box("paint_orange",lip-Vector3.UP*.012,Vector3(width,.025,.05))
	for side: int in [-1,1]:
		var beam := Vector3.RIGHT*side*(width*.5-.055)
		interior.box("steel_dark",backing+beam,Vector3(.095,.28,slope.length()),0.0,rot)
		var hand := beam+Vector3.UP*(1.06 if hillside else 1.0)
		interior.tube("paint_orange",a+hand,b+hand,.04)
		var intervals := ceili(slope.length()/1.55) if hillside else 3
		if hillside:
			var mid := beam+Vector3.UP*.58
			interior.tube("metal_galv",a+mid,b+mid,.025)
		for j in intervals+1:
			var p := a.lerp(b,float(j)/intervals)+beam
			var height := 1.08 if hillside else 1.0
			interior.box("steel_dark",p+Vector3.UP*(height*.5-.02),Vector3(.047,height,.047))
			if hillside:
				detail.box("metal_galv",p+Vector3.UP*.09,Vector3(.098,.2,.105),.009)
				detail.cyl("steel_dark",p+Vector3.UP*.13,.023,.117,6,Vector3.RIGHT)
				detail.cyl("metal_galv",p+Vector3.UP*1.06,.045,.095,10,slope.normalized())

func stair(y: float, spec: Array) -> void:
	var x := float(spec[0])
	var z := float(spec[1])
	var way := float(spec[2])
	var height := float(spec[3])
	var run := float(spec[4])
	var low := Vector3(x,y,z)
	var middle := low+Vector3(0,height*.5,run*way)
	var top := low+Vector3.UP*height
	flight(low-Vector3.RIGHT,middle-Vector3.RIGHT,1.91)
	flight(middle+Vector3.RIGHT,top+Vector3.RIGHT,1.91)
	box(interior,"steel_dark",middle+Vector3(0,-.085,way*.86),Vector3(4,.17,1.75))
	solid(low.lerp(middle,.5)+Vector3.UP*(height*.25+.4),Vector3(.085,height+.8,run),Vector3.ZERO,"metal")

func riser(spec: Array, ceiling: float, central: bool) -> void:
	var x := float(spec[0])
	var z := float(spec[1])
	var way := float(spec[2])
	var rise := float(spec[3])
	var count := int(spec[4])
	var length := float(spec[5])
	var step := rise/count
	var depth := length+1.72
	var cap := rise-.26
	var begin := 0.0 if central else ceiling-.26
	var high := cap-begin
	if high > 0.0:
		for side: float in [-1,1]:
			box(exterior,"concrete_panel",Vector3(x+side*2.06,begin+high*.5,z+way*depth*.5),Vector3(.14,high,depth))
		box(exterior,"concrete",Vector3(x,begin+high*.5,z+way*depth),Vector3(4,high,.16))
	# The back of each intermediate landing is sealed. The only openings
	# occur at the actual programme floors, never at the blind turnarounds.
	var width := 1.94
	for i in count:
		stair(i*step,[x,z,way,step,length])
		if collision:
			# Recast can erode the joint where a ramp covers the void below.
			# Confine the route to the centre of the real walkable flight.
			var foot := Vector3(x-1,i*step+.14,z-way*.7)
			var half := Vector3(x-1,(i+.5)*step+.14,z+way*(length+.76))
			if i == 0:
				_walk_link(foot,half)
			if i > 0:
				_walk_link(foot,foot+Vector3.RIGHT*2.0)
		if i == 0:
			continue
		var p := Vector3(x,i*step,z)
		box(interior,"concrete_dark",p-Vector3(0,.12,width*.5*way),Vector3(4,.24,width+.04))
		var h := step-.25 if i+1 == count else step-.24
		box(interior,"concrete",p+Vector3(0,h*.5,-way*width),Vector3(4,h,.16))
		for side: int in [-1,1]:
			box(interior,"concrete",p+Vector3(2.06*side,h*.5,-way*width*.5),Vector3(.14,h,width))
		if visual:
			interior.box("light_warm",p+Vector3(0,2.55,-way*(width-.11)),Vector3(1.1,.11,.11))
	# Downward return never opens onto a sheer drop at an intermediate floor.
	if central:
		label_at("UP",Vector3(x,2.75,z+way*(depth-.1)),PI if way>0 else 0.0,.55)

func _walk_link(a: Vector3, b: Vector3) -> void:
	var path := NavigationLink3D.new()
	path.start_position = a
	path.end_position = b
	path.bidirectional = true
	host.add_child(path)

func stair_head(offset: float) -> void:
	# Both grade entrances face east. The stairs descend towards the south.
	guard(Vector3(-6.72,0,offset-2),Vector3(-2,0,offset-2))
	guard(Vector3(-6.72,0,offset+2),Vector3(-2,0,offset+2))
	guard(Vector3(-6.72,0,offset-2),Vector3(-6.72,0,offset+2))
	guard(Vector3(-2,0,offset-2),Vector3(-2,0,offset))

func lift_enclosure(level: String) -> void:
	var upper := level == ""
	var h := 3.4 if upper else (16.0 if level=="B1" else 8.0)
	for side in [-1,1]:
		var p := Vector3(-4,h*.5,8+side*2) if upper else Vector3(8+side*2,h*.5,4)
		box(exterior,"concrete_dark",p,Vector3(4,h,.18) if upper else Vector3(.18,h,4))
	var rear := Vector3(-6,h*.5,8) if upper else Vector3(8,h*.5,6)
	var front := Vector3(-2,h*.5,8) if upper else Vector3(8,h*.5,2)
	box(exterior,"concrete_dark",rear,Vector3(.18,h,4) if upper else Vector3(4,h,.18))
	box(exterior,"steel_dark",front+Vector3.UP*1.25,Vector3(.16,h-2.5,4) if upper else Vector3(4,h-2.5,.16))
	for side in [-1,1]:
		var shift := Vector3(0,1.25-h*.5,side*1.69) if upper else Vector3(side*1.69,1.25-h*.5,0)
		box(exterior,"steel_dark",front+shift,Vector3(.27,2.5,.62) if upper else Vector3(.62,2.5,.27))

func label_at(text: String, at: Vector3, yaw: float, scale_m: float, distance := 95.0) -> void:
	if not visual:
		return
	var label := Label3D.new()
	label.text = text
	label.font_size = 96
	label.pixel_size = scale_m/96.0
	label.outline_size = 0
	label.modulate = Color(.94,.925,.86)
	label.shaded = true
	label.position = at
	label.rotation.y = yaw
	label.visibility_range_end = distance
	host.add_child(label)

func dress(code: String, foot: Rect2, height: float) -> void:
	if code in ["A01","D01"]:
		var landmark := preload("res://scripts/world/whiteout/landmarks.gd").new()
		landmark.setup(self,code,foot.size*.5,height)
		landmark.build()
	elif not buried:
		var campus := preload("res://scripts/world/whiteout/campus.gd").new()
		campus.setup(self,code,foot.size*.5,height)
		campus.build()
	if not buried:
		var site := preload("res://scripts/world/whiteout/apron.gd").new()
		site.setup(self,code,foot.size*.5,height)
		site.build()
	if visual and not buried:
		preload('res://scripts/world/whiteout/facade.gd').new().install(self,code,foot.size*.5,height)
		preload("res://scripts/world/whiteout/winter_front.gd").new().fit(self,height)
