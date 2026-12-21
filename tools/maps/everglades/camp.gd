extends "res://tools/maps/everglades/shells.gd"
## Blackwater, isolated from the generators which also use Shells. The loft
## splits are over actual room boundaries. Transverse ridges distinguish the
## main public rooms from the lower private quarters and service additions.
const PROGRAMS := ["family_cabin","bunkhouse","cook_shack","gulf_lodge","ranger_station","boat_shed","cold_store",
	"bait_marina","wreck_net_shed","wreck_smokehouse","wreck_tip_shack","wreck_roadside_shack"]
const ZINC := "pbr_steel_galvanised@weathered"
const DARK := "pbr_steel_dark@aged"
const WHITE := "pbr_planks_white@weathered"
const OAK := "pbr_wood_oak@weathered"
const GREEN := "pbr_metal_painted_olive@weathered"
const RED := "pbr_metal_painted_red@aged"
const TAR := "pbr_rubber_black@aged"
const PALE := "pbr_metal_painted_beige@weathered"

var m: MeshKit
var trim := WHITE
var board := WHITE
var porch_rim := 2.91
var porch_posts: Array
var porch_top := 0.
var porch_extension := false
var rails: Array

## Update the fixed body shapes in place. Room pieces, authored overrides,
## door leaves, loot, spawn transforms and static occluders remain in the scene.
func retrofit(key: String, check: bool) -> bool:
	var path := Gen.ROOT + "buildings/" + key + ".tscn"
	var saved := (load(path) as PackedScene).instantiate() as MapBuilding
	var plan: Dictionary = Specs.BUILDINGS[key].duplicate(true)
	if Exteriors.EXTERIORS.has(key):
		plan.exterior = Exteriors.EXTERIORS[key]
	outline(key,plan)
	preload("res://tools/maps/everglades/camp_fittings.gd").new().install(self,saved)
	var valid: bool = saved.footprint == root.footprint and saved.map_title == spec.title and warnings.is_empty()
	var count := 0
	for kind: String in shell.boxes:
		var body := saved.get_node_or_null("Body_"+kind)
		if not body:
			push_error("%s missing body %s"%[key,kind])
			valid = false
			continue
		var shapes: Array = shell.boxes[kind]
		if check and body.get_child_count()!=shapes.size():
			valid = false
		while body.get_child_count()>shapes.size():
			body.get_child(-1).free()
		for i in shapes.size():
			var dim: Vector3 = shapes[i][1]
			var tf: Transform3D = shapes[i][0]
			if dim[dim.min_axis_index()]<=0. or not tf.is_finite():
				valid = false
			var cs: CollisionShape3D
			if i==body.get_child_count():
				cs = Gen.node(body,CollisionShape3D.new(),"Box%d"%i)
				cs.shape = BoxShape3D.new()
			else:
				cs = body.get_child(i)
			var size_error := ((cs.shape as BoxShape3D).size-dim).length()
			if check and (size_error>.0005 or not tf.is_equal_approx(cs.transform)):
				valid = false
			if size_error>.00001:
				cs.shape.size = dim
			if not cs.transform.is_equal_approx(tf):
				cs.transform = tf
			count += 1
	for id: String in rooms:
		var piece := saved.get_node_or_null("Rooms/"+id.to_pascal_case()) as MapRoom
		if not piece or not piece.size.is_equal_approx(rooms[id].rect.size) or piece.recipe!=rooms[id].recipe:
			valid = false
	var finishes := rename()
	if key=="boat_shed":
		finishes.metal_galv = ZINC
	if check:
		valid = _matches(saved.get_node("Mesh").mesh,finishes) and valid
	if not valid:
		push_error("Review %s geometry, authored plan and collision before deploying"%key)
	elif not check:
		var mesh := shell.bake(Gen.ROOT+"meshes/"+key+"_mesh.res",finishes)
		saved.get_node("Mesh").mesh = mesh
		if kit!=null:
			kit._shadow(root,Gen.ROOT+"exteriors/meshes/"+key+"_shadow.res")
		var authored := FileAccess.get_file_as_string(path)
		Gen.save_scene(saved,path)
		# Godot float serialization can shift authored door widths. Keep
		# the original declaration when it still denotes the same value.
		var lines := FileAccess.get_file_as_string(path).split("\n")
		var widths := PackedStringArray()
		for line in authored.split("\n"):
			if line.begins_with("width = "):
				widths.append(line)
		var n := 0
		for i in lines.size():
			if lines[i].begins_with("width = "):
				if n<widths.size() and is_equal_approx(widths[n].substr(8).to_float(),lines[i].substr(8).to_float()):
					lines[i] = widths[n]
				n += 1
		var file := FileAccess.open(path,FileAccess.WRITE)
		file.store_string("\n".join(lines))
		file.close()
	print("CAMP ",key," ",count," collisions ",shell.mk.vertex_count()," vertices ",valid)
	saved.free()
	root.free()
	kit = null # release the exterior kit’s builder reference
	return valid

func _matches(saved: ArrayMesh,finishes: Dictionary) -> bool:
	var candidate := m.build()
	var renamed := candidate.get_surface_count()
	for skin: RefCounted in shell.skins:
		skin.add_to(candidate)
	if candidate.get_surface_count()!=saved.get_surface_count():
		return false
	for i in candidate.get_surface_count():
		var material := candidate.surface_get_name(i)
		if i<renamed:
			material = finishes.get(material,material)
		if saved.surface_get_name(i)!=material:
			return false
		var a := candidate.surface_get_arrays(i)
		var b := saved.surface_get_arrays(i)
		for attr in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_INDEX,Mesh.ARRAY_TEX_UV]:
			if a[attr]!=b[attr]:
				return false
	return true

func _roofs() -> void:
	m = shell.mk
	board = spec.wall
	match name_:
		"bait_marina":
			# The detached close-detail kit owns the siding, sign and
			# porch. Preserve its seating and structural collision.
			super._roofs()
			_slipway()
		"wreck_smokehouse":
			_breached(-10.,-3.,10.,4.5,5.79,[1,6],[4,5,6])
			_flue(-9.15,-1.48,6.37)
		"wreck_net_shed":
			_breached(-8.,2.,8.,5.,4.86,[6,8,9],[4,5,6,7,9])
			m.tube(OAK,Vector3(-6.25,2.428,-4.6),Vector3(-3.75,2.428,-4.6),.024)
			for x in [-5.86,-4.14]:
				m.tube(DARK,Vector3(x,2.428,-4.6),Vector3(x,2.85,-4.9),.015)
		"wreck_tip_shack":
			_breached(-7.5,0.,7.5,4.5,5.05,[0,1,6],[4,5,6,7])
			_dock(-3.,4.5,1.,3.34,2.52)
		"wreck_roadside_shack":
			trim = "pbr_planks_red@weathered"
			_breached(-6.,6.,6.,4.,4.21,[0,6],[0,1,2,10])
			porch_posts = [-5.84,-3.66,-1.2,.68,4.07,5.84]
			rails = [0,4]
		"family_cabin":
			# A fishing household packs in the old west parlor. Its high
			# gable covers the net porch. The bedroom side has a later roof.
			_cross_gable(-10,-2,-5.75,5.75,4.63,6.74,3.02,.76,ZINC)
			_side(-2,10,-5.75,5.75,4.18,3.27,ZINC)
			porch_extension = true
			porch_top = 4.45
			porch_posts = [-9.26,-7.18,-4.04,-2.14]
			rails = [0,2]
			_stack(1.32,-4.6,4.00,5.15,.105)
			_stack(-.84,4.47,4.12,4.78,.05)
		"bunkhouse":
			# Raised strip of breathing space above the two dormitories.
			trim = OAK
			_cross_gable(-5,7,-5.5,5.5,4.14,5.06,.78,.80,GREEN)
			_side(-11.5,-5,-5.5,5.5,3.32,3.84,ZINC)
			_side(7,11.5,-5.5,5.5,3.84,3.28,ZINC)
			porch_posts = [-4.36,-1.65,1.2,4.36,7.95,11.36]
			rails = [0,1,4]
			_stack(10.24,-3.77,3.42,4.27,.086)
		"cook_shack":
			trim = "pbr_planks_red@weathered"
			# Boarded public dining front. Kitchen, pantry and cold box sit
			# under the lower galvanized addition, with a hood and upblast.
			_cross_gable(-9,2,-5.5,5.5,4.38,6.48,.72,.69,RED)
			_side(2,9,-5.5,5.5,3.91,3.28,ZINC)
			porch_posts = [-8.86,-4.42,-1.25,1.86]
			rails = [1,2]
			_stack(2.97,0.,3.82,5.4,.19)
			_stack(6.28,-4.52,3.54,4.83,.21)
		"gulf_lodge":
			# Guest rooms and service wing have separate ridges terminating
			# against a tall arrivals hall. The sign stays on the guest wing.
			_cross_gable(-21.5,-11,-9,9,5.35,7.49,.68,3.2,RED)
			_wing(-43,-21.5,-10.5,1,3.25,4.63,ZINC,-1)
			_wing(-11,21.5,-9,9,3.27,5.,RED,1)
			porch_posts = [-21.35,-18.45,-14.06,-11.15,-8.25,-5.27,-.7,2.45,5.3,8.55,12.39,15.07,19.4,21.35]
			porch_top = 5.18
			_stack(-39.22,-5.43,4.44,5.94,.21)
			_stack(10.61,-7.9,3.48,4.32,.105)
		"ranger_station":
			# Dispatch entry is a lantern between the ward and field offices.
			board = "pbr_planks_green@weathered"
			trim = PALE
			_cross_gable(-3,2,-10,10,5.41,6.75,.62,3.02,GREEN)
			_wing(-15.5,-3,-10,10,3.53,5.08,GREEN,-1)
			_wing(2,15.5,-10,10,3.91,5.34,GREEN,1)
			_wing(15.5,31,1,10,3.43,4.32,ZINC,1)
			porch_posts = [-7.86,-5.52,-2.82,1.82,4.7,6.86]
			porch_top = 5.23
			porch_rim = 3.1
			_stack(28.,5.5,4.36,5.46,.24)
			_stack(22.,6.6,4.12,5.1,.16)
		"boat_shed":
			# Wide unobstructed repair bay with a stepped-down engine store.
			board = ZINC
			trim = DARK
			_cross_gable(-16,5,-9,9,6.08,8.92,.95,1.10,"pbr_steel_dark@weathered")
			_side(5,16,-9,9,5.72,4.65,ZINC)
			_stack(-8.32,-7.14,8.15,9.27,.27)
			_stack(-2.74,-7.14,8.1,9.27,.27)
			_dock(-10.75,9.,1.,5.64,3.74)
		"cold_store":
			board = ZINC
			trim = DARK
			_cross_gable(-18,18,-29.25,7.5,9.22,11.64,1.18,.82,ZINC)
			_side(-36,-18,-29.25,7.5,7.46,8.94,"pbr_steel_dark@weathered")
			_side(18,36,-29.25,7.5,8.94,6.91,"pbr_steel_dark@weathered")
			# Offices are outside the cold chain. Monopitch down to the
			# service yard, clear of the hall and its internal gutter.
			m.push_at(Vector3(-10.4,0,18.375),Vector3(0,-90,0))
			_side(-10.875,10.875,-25.6,25.6,7.22,6.84,PALE)
			m.pop()
			_dock(-7.2,-29.25,-1.,6.8,4.45)
			m.push_at(Vector3(36,0,0),Vector3(0,90,0))
			_dock(20.0625,0.,1.,6.3,4.28)
			_dock(3.525,0.,1.,6.3,4.28)
			m.pop()
			for x in [-32.,-28.,-24.]:
				_stack(x,-.84,7.46+(x+36.)*.082,9.31,.52)

## Torn standing-seam roofs over the surviving bays. The abandoned
## extension beyond the last truss has a wall plate and broken rafter feet.
## The open bays remain open to light, rain and projectiles.
func _breached(a: float,b: float,end: float,d: float,peak: float,north: Array,south: Array) -> void:
	var y: float = spec.h
	var span := b-a
	# Tie the splintered remains of the gap to their header. Some east
	# walls no longer have a roof to carry their torn top boards.
	for cut in openings:
		if cut.kind=="gap":
			var lintel := _edge_box(cut.edge,cut.lo-.18,cut.hi+.18,y-.048,y+.087,EXT_T-.04)
			m.box("char" if name_=="wreck_smokehouse" else "wood_dark",lintel[0],lintel[1],.003)
	var base := y+.29
	var slope := Vector2(d+.38,peak-base)
	var pitch := rad_to_deg(slope.angle())
	var bays := ceili(span)
	var w := span/bays
	var charred := name_=="wreck_smokehouse"
	var timber := "char" if charred else "wood_dark"
	var sheet: String = spec.roof
	var c := (a+b)*.5
	m.box(timber,Vector3(c,peak-.109,0),Vector3(span+.37,.182,.129))
	# Joist and truss intersections. Open gables reveal the seats and
	# the surviving half of a post-and-rail bay in section.
	for i in bays+1:
		var x := a+i*w
		if i%3==0 or i==bays:
			m.box(timber,Vector3(x,y+.067,0),Vector3(.113,.184,2*d+.173))
			m.box(timber,Vector3(x,(y+peak)*.5,0),Vector3(.112,peak-y-.18,.125))
		for s: float in [-1.,1.]:
			m.box(timber,Vector3(x,(base+peak)*.5-.112,s*(d+.38)*.5),Vector3(.086,.158,slope.length()),.003,Vector3(s*pitch,0,0))
			if i%3==0 or i==bays:
				m.box(ZINC if not charred else DARK,Vector3(x,y+.126,s*(d+.077)),Vector3(.109,.298,.045),.003)
				m.cyl(DARK,Vector3(x,y+.09,s*(d+.11)),.016,.027,8,Vector3.BACK)
	for side: float in [-1.,1.]:
		m.box(timber,Vector3((a+end)*.5,y+.117,side*d),Vector3(end-a+.23,.228,.193))
		m.box(timber,Vector3(c,y+.205,side*(d+.354)),Vector3(span+.32,.183,.076))
		for i in bays:
			if i in (north if side<0. else south):
				continue
			var u := a+(i+.5)*w
			var skin := ZINC if (i==1 or i==3) and not charred else sheet
			m.push_at(Vector3(u,(base+peak)*.5,side*(d+.38)*.5),Vector3(side*pitch,0,0))
			shell.solid(skin,Vector3.ZERO,Vector3(w,.049,slope.length()),"sheet")
			for k in 5:
				m.box(skin,Vector3(w*(k*.2-.499),.047,0),Vector3(.038,.052,slope.length()-.022))
			m.pop()
		for index in int((end-b)/1.08):
			var x := b+.72+index*1.08
			var stub := .79+float((index*7)%13)*.057
			m.box(timber,Vector3(x,y+.19+.18*stub,side*(d+.29-stub*.5)),Vector3(.087,.151,stub),.002,Vector3(side*19,0,0))
	# Windward end remains boarded. Leave the torn side exposed.
	var count := ceili(2*d/.192)
	for i in count:
		var z := ((i+.5)/count-.5)*2*d
		var h := peak-y-absf(z)*slope.y/slope.x-.114
		if (charred and i%7==1) or (name_=="wreck_net_shed" and i>count-10):
			continue
		m.box(board,Vector3(a-.103,y+h*.5,z),Vector3(.075,h,2*d/count-.007))
	if b==end:
		m.poly(board,[Vector3(b+.1,y,-d),Vector3(b+.1,base,d*-1.),Vector3(b+.1,peak,0),Vector3(b+.1,base,d),Vector3(b+.1,y,d)],Vector3.RIGHT)

func _flue(x: float,z: float,h: float) -> void:
	var masonry := "pbr_brick_painted@abandoned"
	# The blackened flue rises from the rack room stove.
	shell.solid(masonry,Vector3(x,(h+1.34)*.5,z),Vector3(.51,h-1.34,.51),"masonry")
	m.tube(DARK,Vector3(x,.98,z),Vector3(x,1.57,z),.189)
	m.tube(DARK,Vector3(x,.99,z),Vector3(-9.55,.99,0),.17)
	m.tube(DARK,Vector3(-9.55,.99,0),Vector3(-9.55,.57,0),.149)
	for i in 17:
		m.box("char",Vector3(x,h-i*.21,z),Vector3(.525,.016,.525))
	m.box(masonry,Vector3(x,h,z),Vector3(.69,.195,.69),.019)
	m.cyl(DARK,Vector3(x,h+.226,z),.189,.383,20)
	m.tube(ZINC,Vector3(x,h+.413,z),Vector3(x,h+.51,z),.26,.05,20)

func _slipway() -> void:
	# Loading shade over the workshop bay. A jib follows the centreline
	# of the two bollards. The projecting reach clears the skiff.
	var x := 10.7
	_dock(x,7.5,1.,5.21,3.39)
	for sign_: float in [-1.,1.]:
		var u := x+sign_*2.08
		# Posts align with the side bollards, outside the skiff lane.
		m.tube(DARK,Vector3(u,.12,8.85),Vector3(u,3.56,8.85),.062)
		shell.collide("sheet",Vector3(u,2.19,8.85),Vector3(.12,2.7,.12))
		m.tube(ZINC,Vector3(u,2.92,8.85),Vector3(u,3.452,9.85),.031)
		m.box(DARK,Vector3(u,3.507,8.85),Vector3(.216,.091,.221),.005)
		m.box(TAR,Vector3(u,3.39,7.72),Vector3(.167,.212,.198))
	# The block is parked above head height, clear of the approach.
	m.box(DARK,Vector3(x,3.249,8.505),Vector3(.139,.203,2.87),.006)
	m.box(ZINC,Vector3(x,3.337,8.505),Vector3(.241,.035,2.95))
	for z in [7.42,8.95]:
		m.box(DARK,Vector3(x,3.43,z),Vector3(.181,.253,.095))
	m.box(RED,Vector3(x,3.045,9.177),Vector3(.291,.224,.43),.022)
	for s: float in [-1.,1.]:
		m.tube(DARK,Vector3(x+s*.058,3.036,9.177),Vector3(x+s*.058,2.641,9.177),.013)
	m.cyl(ZINC,Vector3(x,2.642,9.177),.081,.048,18,Vector3.BACK)
	for i in 9:
		var p := Vector3(x,2.51,9.177)
		m.tube(RED,p+Vector3.UP.rotated(Vector3.BACK,i*.562)*.067,p+Vector3.UP.rotated(Vector3.BACK,(i+1)*.562)*.067,.013)
	# Roof monitor above the motor shop exhaust.
	var pos := Vector3(8.62,6.72,0)
	m.push_at(pos)
	shell.solid("pbr_planks_blue@weathered",Vector3(0,-.382,0),Vector3(6.17,2.154,2.26),"plank")
	for s: float in [-1.,1.]:
		for k in [-1,0,1]:
			_louvre(Vector3(k*1.81,.094,1.195*s),s,1.396,.788)
		m.box(WHITE,Vector3(s*3.055,.045,1.13),Vector3(.119,1.295,.125))
	m.box(WHITE,Vector3(0,.62,0),Vector3(6.58,.214,2.69))
	shell.solid(ZINC,Vector3(0,.801,0),Vector3(6.85,.145,2.85),"sheet",Vector3(4.,0,0))
	m.pop()

## Sheet falls along X, with a rolled drip, standing seams and projected
## shadow below the edge. The same plane generates the sheet collision.
func _fall(x0: float,x1: float,y0: float,y1: float,z0: float,z1: float,skin: String) -> void:
	var w := Vector2(x1-x0,y1-y0)
	var depth := z1-z0
	m.push_at(Vector3((x0+x1)*.5,(y0+y1)*.5,(z0+z1)*.5),Vector3(0,0,rad_to_deg(w.angle())))
	shell.solid(skin,Vector3.ZERO,Vector3(w.length(),.072,depth),"sheet")
	var n := ceili(depth/.48)
	# Repairs track individual seam bays, especially the first sheets
	# above gutters. The backing stays whole behind the folded edges.
	var seed_ := hash(name_+str(x0)+str(y1))
	for k in n:
		var streak := (seed_+k*17)%41
		if streak not in [0,6,12,23,35,40]:
			continue
		var cover := "pbr_steel_galvanised@rusted" if streak in [6,12] else "pbr_steel_dark@weathered" if skin==ZINC else ZINC
		var portion := .35 if streak==12 else .97
		var shift := (1.-portion)*w.length()*.5*(-1. if y0<y1 else 1.)
		m.box(cover,Vector3(shift,.042,depth*((k+.5)/n-.5)),Vector3(w.length()*portion,.009,depth/n-.022))
	for k in range(1,n):
		m.box(skin,Vector3(0,.054,depth*(float(k)/n-.5)),Vector3(w.length()-.025,.038,.026))
	for s: float in [-1.,1.]:
		m.box(trim,Vector3(0,-.065,s*(depth*.5-.012)),Vector3(w.length(),.181,.064),.004)
		m.box(ZINC,Vector3(0,.046,s*(depth*.5+.006)),Vector3(w.length(),.018,.071))
	# Eave, gutter and rafter tails.
	var side := -1. if y0<y1 else 1.
	var u := side*w.length()*.5
	m.box(trim,Vector3(u,-.086,0),Vector3(.061,.186,depth),.005)
	m.box(ZINC,Vector3(u+side*.079,-.085,0),Vector3(.106,.089,depth-.018),.012)
	m.tube(ZINC,Vector3(u+side*.13,-.036,-depth*.5),Vector3(u+side*.13,-.036,depth*.5),.012)
	if depth<30.:
		var count := ceili(depth/.85)
		for k in count:
			m.box(OAK,Vector3(u-side*.38,-.107,depth*((k+.5)/count-.5)),Vector3(.72,.14,.058))
	m.pop()

## Profile of a ventilated gable or a later shed. Extent is measured to
## wall centrelines. Roof lips project past the closure and end flashing.
func _cross_gable(a: float,b: float,n: float,s: float,h: float,peak: float,over_n: float,over_s: float,skin: String) -> void:
	var c := (a+b)*.5
	var fall := (peak-h)/(c-a)
	var eave := h-.56*fall
	_fall(a-.56,c,eave,peak,n-over_n,s+over_s,skin)
	_fall(c,b+.56,peak,eave,n-over_n,s+over_s,skin)
	var depth := s-n+over_s+over_n
	m.box(DARK,Vector3(c,peak+.053,n-over_n+depth*.5),Vector3(.23,.095,depth+.036),.018)
	var low: float = spec.h+.043
	for end: float in [-1.,1.]:
		var z := n-.143 if end<0 else s+.143
		var pts := [Vector3(a,low,z),Vector3(b,low,z),Vector3(b,h-.015,z),Vector3(c,peak-.015,z),Vector3(a,h-.015,z)]
		m.poly(board,pts,Vector3.BACK*end)
		m.box(trim,Vector3(c,low+.061,z+end*.036),Vector3(b-a,.124,.084))
		var bays := ceili((b-a)/.48)
		for k in range(1,bays):
			var x := lerpf(a,b,float(k)/bays)
			var top := peak-absf(x-c)*fall-.03
			m.box(board,Vector3(x,(low+top)*.5,z+end*.019),Vector3(.048,top-low,.043))
		var vents := maxi(1,floori((b-a)/6.))
		for k in vents:
			var x := c+(k-(vents-1)*.5)*3.7
			_louvre(Vector3(x,h-.21,z+end*.078),end,clampf((b-a)*.18,1.1,2.46),minf(1.18,h-low-.04))
		var x := a if end<0. else b
		m.box(board,Vector3(x+end*.001,(low+h)*.5,(n+s)*.5),Vector3(.29,h-low,s-n+.282))
		_drain(x,end,s,h,fall)

func _side(a: float,b: float,n: float,s: float,left: float,right: float,skin: String) -> void:
	var low: float = spec.h+.04
	var sign_ := 1. if right<left else -1.
	var x := b if sign_>0. else a
	var h := minf(left,right)
	var slope := absf(right-left)/(b-a)
	var u := a-.56 if sign_<0 else a+.12
	var v := b+.56 if sign_>0 else b-.12
	_fall(u,v,left+(u-a)*(right-left)/(b-a),right+(v-b)*(right-left)/(b-a),n-.56,s+.56,skin)
	for z: float in [n-.141,s+.141]:
		m.poly(board,[Vector3(a,low,z),Vector3(b,low,z),Vector3(b,right-.014,z),Vector3(a,left-.014,z)],Vector3.BACK if z>s else Vector3.FORWARD)
		m.box(trim,Vector3((a+b)*.5,low+.054,z+(.025 if z>s else -.025)),Vector3(b-a,.105,.058))
	m.box(board,Vector3(x,(low+h)*.5,(n+s)*.5),Vector3(.29,h-low,s-n+.28))
	m.box(ZINC,Vector3((a if sign_>0 else b)+sign_*.183,maxf(left,right)+.042,(n+s)*.5),Vector3(.13,.145,s-n+.98))
	_drain(x,sign_,s,h,slope)

## A wing runs perpendicular to the main volume. One verge is stopped
## under the high wall. Unused attic space is vented to the outer gable.
func _wing(a: float,b: float,n: float,s: float,h: float,peak: float,skin: String,outer: int) -> void:
	var low: float = spec.h+.046
	var c := (n+s)*.5
	var x := (a+b)*.5
	var w := (b-a)*.5
	var slope := (peak-h)/(c-n)
	var outside := w+.59
	var inside := w-.12
	var z0 := -outside if outer<0 else -inside
	var z1 := outside if outer>0 else inside
	m.push_at(Vector3(x,0,c),Vector3(0,90,0))
	var half := (s-n)*.5
	_fall(-half-.62,0,h-.62*slope,peak,z0,z1,skin)
	_fall(0,half+.62,peak,h-.62*slope,z0,z1,skin)
	m.box(DARK,Vector3(0,peak+.045,(z0+z1)*.5),Vector3(.198,.1,z1-z0),.015)
	var z := outer*(w+.144)
	m.poly(board,[Vector3(-half,low,z),Vector3(half,low,z),Vector3(half,h,z),Vector3(0,peak,z),Vector3(-half,h,z)],Vector3.BACK*outer)
	# At the lodge service court the kitchen projects 1.5 m north of
	# the arrivals hall. Close the short return under its inside verge.
	if name_=="gulf_lodge" and outer<0:
		var u := half-1.5
		m.poly(board,[Vector3(u,low,z1),Vector3(half,low,z1),Vector3(half,h,z1),Vector3(u,h+slope*1.5,z1)],Vector3.BACK)
	_louvre(Vector3(0,h+.28,z+outer*.079),outer,1.36,.59)
	for face: float in [-1.,1.]:
		m.box(board,Vector3(face*half,(low+h)*.5,0),Vector3(.29,h-low,2*w+.28))
	m.pop()

func _louvre(p: Vector3,face: float,w: float,h: float) -> void:
	m.push_at(p,Vector3(0,180 if face<0 else 0,0))
	m.box(trim,Vector3.ZERO,Vector3(w+.11,h+.11,.095),.006)
	m.box(TAR,Vector3(0,0,.052),Vector3(w,h,.021))
	for j in int(h/.098):
		m.box(trim,Vector3(0,h*.5-.06-j*.098,.109),Vector3(w,.021,.11),.003,Vector3(27,0,0))
	m.box(ZINC,Vector3(0,h*.5+.059,.072),Vector3(w+.177,.021,.209),.003,Vector3(9,0,0))
	m.pop()

func _drain(x: float,face: float,s: float,h: float,slope: float) -> void:
	var z := s-.34
	var a := Vector3(x+face*.64,h-.56*slope-.1,z)
	var b := Vector3(x+face*.26,a.y-.32,z)
	var foot := Vector3(b.x,.24,z)
	# A high gable over an addition collects on that lower roof.
	var inner := absf(x-root.footprint.position.x)>.6 and absf(x-root.footprint.end.x)>.6
	if inner:
		return
	m.tube(ZINC,a,b,.052)
	m.tube(ZINC,b,foot,.052)
	m.tube(ZINC,foot,foot+Vector3(.18*face,-.127,0),.052)
	for y: float in [.65,2.35]:
		m.box(DARK,Vector3(b.x-.045*face,y,z),Vector3(.18,.032,.039))
		m.cyl(DARK,Vector3(b.x,y,z),.058,.033,12)

func _stack(x: float,z: float,y: float,top: float,r: float) -> void:
	m.push_at(Vector3(x,y,z))
	var d := top-y
	m.tube(ZINC,Vector3.DOWN*.38,Vector3.UP*d,r,r,18)
	m.tube(DARK,Vector3.DOWN*.17,Vector3.UP*.29,r*1.75,r*1.12,18)
	m.cyl(DARK,Vector3.UP*(d-.11),r*1.05,.047,18)
	m.tube(TAR,Vector3.UP*d,Vector3.UP*(d+.073),r*.92,r*.92,18)
	m.tube(ZINC,Vector3.UP*(d+.07),Vector3.UP*(d+.128),r*1.39,r*.48,18)
	m.pop()

func _dock(x: float,z: float,f: float,w: float,h: float) -> void:
	m.push_at(Vector3(x,h,z+.16*f),Vector3(0,0 if f>0 else 180,0))
	var depth := 2.42
	shell.solid(ZINC,Vector3(0,.23,depth*.5),Vector3(w,.085,depth),"sheet",Vector3(6,0,0))
	m.box(DARK,Vector3(0,.025,depth),Vector3(w,.21,.093))
	for k in 4:
		var dx := (k/3.-.5)*(w-.32)
		m.box(DARK,Vector3(dx,.121,depth*.5),Vector3(.086,.148,depth),0,Vector3(6,0,0))
		if name_=="wreck_tip_shack" or name_=="bait_marina":
			if k==0 or k==3:
				m.tube(DARK,Vector3(dx,.047,depth*.68),Vector3(dx,-.55,-.06),.037)
		else:
			m.tube(DARK,Vector3(dx,.27,depth*.91),Vector3(dx,1.56,0),.032)
	m.pop()

## A beam and braced posts span the door route, with a timber bench or
## open rail only on the marked bays. No rail crosses an entrance.
func _porches() -> void:
	if kit!=null:
		super._porches()
		return
	_window_fit()
	if not spec.has("porches"):
		return
	spec = spec.duplicate(true)
	var plan: Array = spec.porches[0]
	spec.erase("porches") # the legacy fascia would hang under the new roof
	if name_=="family_cabin":
		spec.hang[1][0] = -2.84
	elif name_=="cook_shack":
		spec.hang[0][0] = -2.8
		porch_rim = 3.086
	var f := -1. if plan[0]=="N" else 1.
	var wall: float = plan[1]+f*.15
	var depth: float = plan[4]
	var front := wall+f*(depth-.14)
	var a: float = porch_posts.front()-.14
	var b: float = porch_posts.back()+.14
	var centre := (a+b)*.5
	var bearer := porch_rim-.32
	var skin := OAK if name_!="ranger_station" else PALE
	var middle := Vector3(centre,.021,wall+f*depth*.5)
	shell.collide("floor_wood",middle,Vector3(b-a,.17,depth))
	var planks := ceili((b-a)/.183)
	for i in planks:
		var u := lerpf(a,b,(i+.5)/planks)
		m.box(OAK if i%9 else "wood_dark",Vector3(u,.075,middle.z),Vector3((b-a)/planks-.008,.061,depth-.009),.003)
	m.box(OAK,Vector3(centre,.017,front+f*.164),Vector3(b-a,.156,.057))
	for hung: Array in spec.get("hang",[]):
		var width := 2.26 if hung[3]=="net" else .95
		hung[2] = front-.101*f
		var y: float = hung[1]+.024
		m.tube(OAK,Vector3(hung[0]-width*.5,y,hung[2]),Vector3(hung[0]+width*.5,y,hung[2]),.027)
		for s: float in [-1.,1.]:
			var x: float = hung[0]+width*.41*s
			m.tube(DARK,Vector3(x,y,hung[2]),Vector3(x,bearer,front),.013)
	for i in porch_posts.size():
		var x: float = porch_posts[i]
		var hi := _bent_height(x)
		shell.solid(trim,Vector3(x,hi*.5,front),Vector3(.157,hi,.157),"plank",Vector3.ZERO,.006)
		m.box("pbr_concrete_dark@abandoned",Vector3(x,.119,front),Vector3(.263,.352,.263),.015)
		for y in [.3,bearer-.49]:
			m.box(ZINC,Vector3(x,y,front),Vector3(.18,.071,.18),.005)
			m.cyl(DARK,Vector3(x,y,front+f*.093),.019,.019,8,Vector3.BACK)
		for sign_: float in [-1.,1.]:
			if (sign_<0. and i==0) or (sign_>0. and i==porch_posts.size()-1):
				continue
			m.box(trim,Vector3(x+.278*sign_,bearer-.316,front),Vector3(.099,.73,.107),.004,Vector3(0,0,-45*sign_))
		if i in rails:
			var next: float = porch_posts[i+1]
			var span := next-x-.156
			var c := (x+next)*.5
			shell.collide("plank",Vector3(c,.543,front),Vector3(span,.853,.084))
			for y in [.19,.944]:
				m.box(trim,Vector3(c,y,front),Vector3(span,.092,.109),.005)
			m.box(OAK,Vector3(c,.995,front),Vector3(span+.002,.031,.142),.006)
			for side: float in [-1.,1.]:
				m.box(trim,Vector3(c,.572,front+.022*side),Vector3(Vector2(span,.685).length(),.079,.041),.003,Vector3(0,0,side*rad_to_deg(atan2(.685,span))))
	m.box(skin,Vector3(centre,bearer,front),Vector3(b-a,.21,.165),.006)
	if porch_top>0.:
		var left := -9.26 if name_=="family_cabin" else -21.35 if name_=="gulf_lodge" else -2.82
		var right := -2.14 if name_=="family_cabin" else -11.15 if name_=="gulf_lodge" else 1.82
		var mid := (left+right)*.5
		var peak := 6.74 if name_=="family_cabin" else 7.49 if name_=="gulf_lodge" else 6.75
		m.box(trim,Vector3(mid,porch_top,front),Vector3(right-left+.45,.213,.188),.006)
		var rise := peak-porch_top-.14
		m.box(trim,Vector3(mid,porch_top+rise*.5,front),Vector3(.118,rise,.147),.004)
		for sign_: float in [-1.,1.]:
			var span := (right-left)*.5
			m.box(trim,Vector3(mid+sign_*span*.5,porch_top+rise*.5,front),Vector3(Vector2(span,rise).length(),.145,.161),.004,Vector3(0,0,-sign_*rad_to_deg(atan2(rise,span))))
			m.box(OAK,Vector3(mid+sign_*span,porch_top,wall+f*depth*.5),Vector3(.128,.192,depth),.006)
	if not porch_extension:
		if name_=="gulf_lodge":
			_veranda(-11.09,b,wall,depth,f)
		elif name_=="ranger_station":
			_veranda(a,-2.87,wall,depth,f)
			_veranda(1.87,b,wall,depth,f)
		else:
			_veranda(a,b,wall,depth,f)

func _bent_height(x: float) -> float:
	match name_:
		"family_cabin": return porch_top
		"gulf_lodge": return porch_top if x<=-11.1 else porch_rim-.32
		"ranger_station": return porch_top if x>=-2.82 and x<=1.82 else porch_rim-.32
	return porch_rim-.32

func _veranda(a: float,b: float,z: float,depth: float,f: float) -> void:
	var width := b-a
	var c := (a+b)*.5
	var slope := .252
	var angle := rad_to_deg(atan2(slope,depth+.26))
	var length := Vector2(depth+.26,slope).length()
	m.push_at(Vector3(c,porch_rim-slope*.5,z+f*(depth+.26)*.5),Vector3(f*angle,0,0))
	shell.solid(ZINC,Vector3.ZERO,Vector3(width+.12,.061,length),"sheet")
	m.box(trim,Vector3(0,-.038,f*length*.5),Vector3(width+.19,.165,.074))
	for k in ceili(width/.47):
		var x := width*((k+.5)/ceili(width/.47)-.5)
		m.box(ZINC,Vector3(x,.047,0),Vector3(.025,.036,length))
		m.box(OAK,Vector3(x,-.082,0),Vector3(.061,.114,length-.073))
	m.pop()

func _window_fit() -> void:
	for o: Dictionary in openings:
		var edge: Dictionary = o.edge
		if not _exterior(edge) or o.kind!="window":
			continue
		var outward := -1. if edge.low=="" else 1.
		var normal := (Vector3.BACK if edge.axis=="x" else Vector3.RIGHT)*outward
		var box := _edge_box(edge,o.lo,o.hi,SILL,HEAD,EXT_T)
		m.push(Transform3D(Basis(Vector3.UP.cross(normal),Vector3.UP,normal),box[0]))
		var frame := WHITE if Timber.is_timber(spec) else PALE
		m.box(frame,Vector3(0,0,-.067),Vector3(1.09,.062,.045),.003)
		m.box(frame,Vector3(0,.326,-.067),Vector3(.027,.625,.042))
		m.box(frame,Vector3(0,-.7,-.165),Vector3(1.38,.062,.139),.004)
		var recipe: String = rooms[o.a].recipe
		if recipe in ["living","kids","bedroom","dorm","ward","office","break","diner","meeting"]:
			var cloth := "pbr_fabric_tan@abandoned" if recipe in ["living","diner","break","bedroom"] else "pbr_fabric_blue@abandoned"
			var r := .872 if recipe=="living" else .737
			m.tube(DARK,Vector3(-r,.807,-.245),Vector3(r,.807,-.245),.019)
			for s: float in [-1.,1.]:
				m.tube(DARK,Vector3(s*(r-.042),.807,-.14),Vector3(s*(r-.042),.807,-.254),.023)
				m.sphere(OAK,Vector3(s*r,.807,-.245),Vector3(.035,.035,.035))
				var w := .29 if s<0 else .19
				var drop := 1.54 if recipe=="bedroom" else 1.42
				var last := Vector3(s*(r-.09),.775,-.238)
				for k in range(1,15):
					var next := Vector3(last.x-s*w/14.,.775,-.245+sin(1.54*k)*.043)
					var hem := next+Vector3(-s*.027,-drop+cos(k*.79)*.012,0.)
					var prev := last+Vector3(-s*.027,-drop+cos((k-1)*.79)*.012,0.)
					m.quad(cloth,last,next,hem,prev,Vector3.FORWARD)
					m.quad(cloth,last,next,hem,prev,Vector3.BACK)
					if k%3==1:
						m.tube(PALE,next,Vector3(next.x,.809,-.246),.009)
					last = next
		m.pop()
