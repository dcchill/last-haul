extends "res://scripts/world/terrain/cove_building.gd"
## Bind the existing closed Woodlands frontage parts to study solids only.
## Bake in place. Never run the settlement generator, install a POI, issue
## searches or clone any of the qualified Richmond / historic assemblies.
var cell := Vector3.ZERO
var parts := {}
var fittings_by_cell := {}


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
		FRONTAGE.new(self).house(h,paint)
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
	front._face(0,d,0.)
	var span := minf(3.04,w-1.65)
	var mid := .5*(w+.68)
	front._wall(w,0,3.9,[[-mid,.81,span,1.72],[0.,0.,1.6,2.48],[mid,.81,span,1.72]])
	_board_door()
	var trim: String = ["green","slate","tar"][rng.randi_range(0,2)]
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
