extends "res://scripts/world/terrain/cove_building.gd"
## Bind the existing closed Woodlands frontage parts to study solids only.
## Bake in place. Never run the settlement generator, install a POI, issue
## searches or clone any of the qualified Richmond / historic assemblies.
var cell := Vector3.ZERO
var parts := {}
var fittings_by_cell := {}
const DESIGNS := {"house_395_1055":1,"house_474_1063":2,"house_429_978":3,"house_373_916":4,
	"block_2152_89":2,"block_2185_91":1,"block_2370_8":0,"block_2169_142":3}
var style := -1
var works := false


func emit(key: String, mesh: Mesh, at: Vector3, size: Vector3, axes: Basis) -> void:
	# Batch in local metres so the timber and brick scans retain their
	# scale across variable spans. Keep distant detail independently culled.
	var xf := transform * Transform3D(axes.scaled_local(size),at)
	xf.origin -= cell
	# Thin glazing bars and fascia trim cease to resolve well before
	# the wall, glazing, porch posts or roof silhouette.
	var narrow := int(size.x<.092)+int(size.y<.092)+int(size.z<.092)
	var detail := mesh==cube and (size.length()<.88 or narrow>=2)
	var band := "trim" if detail else "shell"
	var group: Dictionary = parts.get_or_add(band,{})
	if not group.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(finish(key))
		group[key] = st
	group[key].append_from(mesh,0,xf)


func solid(_tag: String, _at: Vector3, _size: Vector3, _axes := Basis.IDENTITY) -> CollisionShape3D:
	# The original volume stays sealed. Only exterior porch / rail solids
	# extend beyond that footprint.
	return null


func study(ground: DemTerrain, id: String, pin: Array, s: Dictionary, level: float,
		finishes: Dictionary, batches_: Dictionary, kit: Dictionary) -> void:
	terrain = ground
	title = id
	style = DESIGNS.get(id,id.hash()%6)
	works = s.street in ["Works Road","Works Yard"]
	materials = finishes
	cube.size = Vector3.ONE
	rng.seed = id.hash()
	w = s.width*.5
	d = s.depth*.5
	rotation.y = deg_to_rad(s.face)
	position = Vector3(pin[0],level,pin[1])
	cell = Vector3(floor(position.x/96)*96+48,224.,floor(position.z/96)*96+48)
	parts = batches_.get_or_add(cell,{})
	var local_cell := Vector3(floor(position.x/64)*64+32,224.,floor(position.z/64)*64+32)
	fittings_by_cell = kit.get_or_add(local_cell,{})
	var h: float = (3.05 if pin[6] else 3.9)*pin[5]
	var base := minf(-1.,minf(land(-w,-d),land(w,-d))-.55)
	base = minf(base,minf(land(-w,d),land(w,d))-.55)
	box("stone",0,base*.5,0,2*w,-base,2*d)
	if pin[6]:
		# Closed, street-facing gable with the regional service entrance,
		# post shoes, weather head, roof flashings and exterior millwork.
		var paint: String = ["cream","sage","aged","red","cream"][rng.randi_range(0,4)]
		var residence := FRONTAGE.new(self)
		residence.study = style
		residence.house(h,paint)
		if w>3.:
			_veranda(style,paint)
			if style in [1,3] and d>=3.5:
				_dormer(h if pin[5]>1 else 3.24,.61 if pin[5]>1 else .55,paint)
		box("stone",0,-.37,d+1.43,w*2-.92,.48,.15)
		for side in [-1,1]:
			box("aged",side*(w-.5),-.37,d+.72,.12,.48,1.42)
	else:
		_closed_front(h,int(pin[5]),s.sides,id=="block_2169_142")
	for mesh: Mesh in prop_batches:
		var instances: Array = fittings_by_cell.get_or_add(mesh,[])
		for xf: Transform3D in prop_batches[mesh]:
			instances.append(transform*xf)


func _closed_front(h: float, floors: int, exposed: Array, yard: bool) -> void:
	# Use existing sash, boarded entrance, roof and weather head details.
	# Fit to the study's wall spans. Keep shared side walls blind.
	var front := COMMERCE.new(self)
	var wall: String = ["brick","umber","wash"][rng.randi_range(0,2)]
	front.paint = wall
	front.study = style
	front._face(0,d,0.)
	var span := minf(3.04,w-1.65)
	var mid := .5*(w+.68)
	var bay := works and (style not in [4,5] or w>7.5)
	var trim: String = ["green","slate","tar"][rng.randi_range(0,2)]
	if bay:
		_loading(front,trim)
	else:
		front._wall(w,0,3.9,[[-mid,.81,span,1.72],[0.,0.,1.6,2.48],[mid,.81,span,1.72]])
		_board_door()
		box(trim,0,2.923,d+.072,w*2,.482,.18)
		box("zinc",0,3.205,d+.119,2*w,.057,.36,false,Basis(Vector3.RIGHT,.094))
	for side in [-1,1]:
		box(trim,side*(w-.21),1.364,d+.072,.318,2.728,.235)
		box("stone",side*(w-.21),.267,d+.1,.401,.534,.29)
		front._face(w*side,0,side*PI/2.)
		if float(side) in exposed:
			# The large Road 34 loading property faces its service apron
			# on the south. Its truck opening is locked and unpowered.
			if yard and side==-1:
				front._wall(d-.18,0.,3.9,[[-7.,1.6,2.74,.91],[-1.,1.6,2.74,.91],[5.,0.,4.14,3.32]])
				front._part("slate",5.,1.66,-.1,4.15,3.32,.073)
				for i in 26:
					front._part("iron",5.,.096+i*.126,-.049,4.14,.029,.032)
				front._shed(5.,5.19,1.32,3.56,.115)
				for u: float in [2.7,7.3]:
					beam("iron",front.face*Vector3(u,2.58,.06),front.face*Vector3(u,3.28,1.183),.089,.071)
			else:
				front._wall(d-.18,0.,3.9,[[d*.28,1.73,2.14,.84]])
			for j in range(1,floors):
				front._wall(d-.18,3.9*j,3.9*(j+1),[[-d*.53,j*3.9+1.02,1.44,1.51],[d*.4,j*3.9+1.02,1.44,1.51]])
			front._part("zinc",-d+.43,h*.5,.095,.093,h,.11)
			for j in ceili(h/1.8):
				front._part("iron",-d+.43,.419+j*1.8,.093,.149,.048,.162)
		else:
			front._wall(d-.18,0,h,[])
		box("stone",side*(w-.09),h+.061,0,.235,.122,d*2)
	for side in [-1,1]:
		front._face(0,d*side,PI if side==-1 else 0.)
		if side==-1:
			front._wall(w,0.,3.9,[[-w+1.49,0.,1.32,2.305],[w*.34,1.62,1.94,.82]])
			front._part("iron",1.49-w,1.16,-.021,1.32,2.32,.134)
			front._part("zinc",1.49-w,.165,.063,1.32,.295,.062)
			front._part("tar",1.49-w,1.67,.071,.48,.53,.066)
			front._part("zinc",1.99-w,1.08,.091,.062,.273,.085)
			front._service()
		for storey in range(1,floors):
			var n := maxi(2,roundi(w*.62))
			var apertures := []
			for i in n:
				apertures.append([w*((2.*i+1)/n-1),storey*3.9+.88,1.34,1.72])
			front._wall(w,3.9*storey,3.9*(storey+1),apertures)
		box("stone",0,h+.061,side*(d-.09),2*w,.122,.285)
		box("umber",0,h-.156,side*d,2*w,.3,.18)
	front._roof_deck(h)


static func publish(root: Node3D, cells: Dictionary) -> void:
	for anchor: Vector3 in cells:
		for band: String in cells[anchor]:
			var part := MeshInstance3D.new()
			var mesh := ArrayMesh.new()
			for key: String in cells[anchor][band]:
				var st: SurfaceTool = cells[anchor][band][key]
				st.index()
				st.commit(mesh)
				mesh.surface_set_name(mesh.get_surface_count()-1,key)
			part.mesh = mesh
			part.position = anchor
			part.visibility_range_end = 135. if band=="trim" else 710.
			if band=="trim":
				part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			part.visibility_range_end_margin = 8.
			part.name = band+"_"+str(int(anchor.x))+"_"+str(int(anchor.z))
			root.add_child(part)
			part.owner = root


# A locked entrance may have a storm panel or a temporary closure. Keep
# the study solid and its approach unchanged in both cases.
func _board_door() -> void:
	if style==2:
		super()
		return
	var trim := "cream" if style in [1,4] else "green"
	box("tar",0,1.24,d-.087,1.6,2.48,.15)
	for side in [-1.,1.]:
		box(trim,.781*side,1.24,d+.045,.132,2.48,.105)
		box("oak",side*.615,1.16,d+.038,.122,2.26,.091)
		for y in [.43,1.1]:
			box(trim,side*.288,y,d+.006,.484,.536,.069)
		box("glass",side*.274,1.88,d-.002,.508,.734,.026)
	for y in [.083,.768,1.43,2.315,2.463]:
		box(trim,0,y,d+.052,1.45,.117,.067)
	box("zinc",0,2.527,d+.049,1.842,.062,.225)
	box("iron",.501,1.031,d+.093,.082,.245,.038)
	tube("zinc",Vector3(.5,1.04,d+.111),Vector3(.5,1.04,d+.192),.042,.052)
	if style in [0,3,5]:
		for i in 2:
			box("aged",0,1.28+i*.47,d+.172,1.84,.178,.06,false,Basis(Vector3.BACK,.13-i*.22))


func shade(front,x: float,sill: float,width: float,height: float,kind: int) -> void:
	var roll := hash([title,front.face.origin,x,sill])%11
	var y := sill+height*.5
	if sill<2. and (kind==2 or roll<2):
		for i in 1+roll%3:
			var tilt := Basis(Vector3.BACK,(-.147 if i%2 else .063)+roll*.007)
			front._part("oak" if i==1 else "aged",x,y-.24+i*.314,.155,width+.251,.155,.054,false,tilt)
	elif not works and front.face.origin.z==d and width<1.62 and kind in [1,3,4]:
		var color := "green" if kind==1 else "oxide" if kind==3 else "slate"
		for side in [-1.,1.]:
			var u: float = x+side*(width*.5+.321)
			front._part(color,u,y,.077,.419,height+.063,.06)
			for j in 12:
				front._part(color,u,y+height*(j-5.5)*.075,.116,.33,.068,.031,false,Basis(Vector3.RIGHT,.42))
			for dy in [-.35,.35]:
				front._part("iron",u,y+dy*height,.137,.291,.031,.013)
	elif roll<7 and not works:
		for j in 3+roll:
			front._part("aged",x,sill+height-.084-j*.069,.006,width-.08,.054,.021,false,Basis(Vector3.RIGHT,.37))


func _veranda(kind: int,paint: String) -> void:
	var trim := "cream" if paint!="cream" else "sage"
	var z := d+1.44
	for side in [-1.,1.]:
		for x in [side*1.21,side*(w-.59)]:
			for y in [.29,.81,2.23,2.321]:
				box(trim,x,y,z,.237,.048,.238)
			if kind%2:
				box(trim,x,.535,z,.214,.569,.218)
				box(trim,x,1.52,z,.183,1.352,.181)
			var toward: float = side if absf(x)<1.3 else -side
			beam(trim,Vector3(x,1.96,z),Vector3(x+.45*toward,2.402,z),.075,.083)
		box(trim,side*(w+.62)*.5,.948,z,w-1.76,.047,.164)
		box(trim,side*(w+.62)*.5,.116,z,w-1.76,.088,.092)
		for j in 4:
			box("aged",side*(w+.62)*.5,-.179-j*.092,z+.088,w-1.61,.063,.046)
	box(trim,0,2.47,z+.114,w*2-.73,.164,.065)
	box("zinc",0,2.488,z+.247,w*2-.48,.103,.132)
	var edge := (w-.572)*(1. if kind%2 else -1.)
	tube("zinc",Vector3(edge,2.46,z+.246),Vector3(edge,2.17,z+.162),.048)
	tube("zinc",Vector3(edge,2.17,z+.162),Vector3(edge,-.073,z+.162),.048)
	tube("zinc",Vector3(edge,-.073,z+.162),Vector3(edge,-.166,z+.44),.048)
	for y in [.29,1.18,2.06]:
		box("iron",edge,y,z+.16,.117,.038,.107)


func _dormer(h: float,pitch: float,paint: String) -> void:
	# Cheeks die into the standing seam roof on the uphill side.
	var z := d-.62
	var bottom := h+pitch*.56
	var span := minf(2.45,w*.55)
	var top := bottom+1.17
	box(paint,0,bottom+.585,z,span,1.17,.14)
	box("glass",0,bottom+.573,z+.082,span-.39,.813,.042)
	for s in [-1.,1.]:
		box(paint,s*(span*.5-.063),bottom+.56,z-1.01,.119,1.135,2.09)
		box("cream",s*(span*.5-.193),bottom+.572,z+.129,.086,.862,.085)
		box("cream",0,bottom+.573+s*.417,z+.133,span-.168,.082,.097)
	for i in range(-2,3):
		box("cream",i*(span-.39)/6,bottom+.573,z+.134,.043,.799,.059)
	box("cream",0,bottom+.58,z+.135,span-.38,.042,.063)
	box("zinc",0,bottom+.102,z+.14,span+.05,.062,.243)
	box("tar",0,top+.126,z-1.165,span+.36,.136,2.91,false,Basis(Vector3.RIGHT,.114))
	box("tin",0,top+.2,z-1.165,span+.423,.063,2.968,false,Basis(Vector3.RIGHT,.114))


func _loading(front, trim: String) -> void:
	var bay_width := minf(4.31,w-.64)
	var left := -w*.49
	var right := w*.46
	var shop_width := minf(w-.95,3.87)
	front._wall(w,0.,3.9,[[left,0.,bay_width,3.18],[right,1.22,shop_width,1.38]])
	box("tar",left,1.59,d-.095,bay_width,3.18,.092)
	var finish: String = ["oxide","slate","green","tin","tar","red"][style]
	for j in 21:
		var y := .077+j*.151
		box(finish,left,y,d-.016,bay_width-.055,.145,.059)
		box("iron",left,y-.05,d+.013,bay_width-.086,.015,.022)
	for s in [-1.,1.]:
		var x: float = left+s*bay_width*.5
		box("iron",x,1.607,d+.062,.134,3.218,.171)
		box("zinc",x,1.572,d+.156,.063,3.144,.044)
		box("tar",x,.396,d+.19,.221,.792,.159)
		for j in 3:
			box("aged",x,.208+j*.219,d+.278,.192,.085,.027)
		beam("iron",Vector3(x,2.75,d+.152),Vector3(x,3.357,d+1.244),.072,.058)
	box("iron",left,3.228,d+.108,bay_width+.39,.219,.344)
	box("tar",left,.051,d+.055,bay_width,.078,.122)
	front._shed(left,bay_width+.292,1.46,3.661,.116)
	box(trim,right,2.918,d+.079,shop_width+.41,.427,.159)
	box("zinc",right,3.17,d+.143,shop_width+.53,.064,.349)
	# Conduit, fused isolator and weather hood on the pier between bays.
	var x := (right-shop_width*.5+left+bay_width*.5)*.5
	tube("iron",Vector3(x,1.49,d+.12),Vector3(x,3.855,d+.12),.029)
	box("iron",x,1.277,d+.134,.352,.588,.218)
	box("zinc",x,1.62,d+.153,.421,.061,.316)
	box("tar",x+.105,1.292,d+.261,.029,.127,.046)
