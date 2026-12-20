extends RefCounted
## Finish only the authored districts, while the source pieces still exist.
## Axes run across the opening, up the jamb and out of the building.
const Supply := preload("res://scripts/world/environmental_loot.gd")
const TIMBER := "pbr_planks_white@weathered"
const BOARD := "pbr_planks_bare@weathered"
const GREEN := "pbr_metal_painted_olive@aged"
const SEAL := "pbr_rubber_black@aged"
const ZINC := "pbr_steel_galvanised@weathered"
const STEEL := "pbr_steel_dark@aged"
const WHITE := "pbr_metal_painted_beige@weathered"
const SAFETY := "pbr_metal_painted_yellow@damaged"
const SHADE := "pbr_metal_painted_blue@weathered"

var m := MeshKit.new()
var district: String
var domestic := false
var frontage := 0
var windows := 0
var doors := 0
var room_count := 0
var trim: String
var variant: int

func install(zone: Zone,building: MapBuilding) -> void:
	if building.ruin or building.has_meta("property_detail"):
		return
	district = zone.get_script().resource_path.get_file().get_basename().trim_prefix("zone_")
	if district not in ["perimeter","everglades","terminal","eidolon"]:
		return
	var sources: Array[MapPiece] = []
	for node in building.find_children("*","Node3D",true,false):
		if (node is MapDoor or node is MapRoom or node is MapFurniture) and node.building()==building:
			sources.append(node)
			if node is MapRoom and node.recipe in ["living","kids","bath","bedroom"]:
				domestic = true
	domestic = domestic and district in ["perimeter","everglades"]
	variant = hash(str(building.name))%3
	trim = [TIMBER,BOARD,TIMBER][variant] if domestic else WHITE if district=="eidolon" else ZINC
	for part in sources:
		if part is MapDoor:
			_door(building,part,part.host_xform(zone))
		elif part is MapRoom:
			_room(part,part.host_xform(zone))
		elif part is MapFurniture and part.kind in ["coffee_table","dining_table"]:
			_table(zone,building,part)
	if building.footprint.has_area() and district!="eidolon":
		_openings(building)
	building.set_meta("property_detail",[frontage,windows,doors,room_count])
	if m.is_empty():
		return
	var shell := m.build_instance()
	shell.name = "Joinery"
	DistanceFade.settle(shell,135.,9.)
	building.add_child(shell)

func _normal(building: MapBuilding,at: Vector3) -> Vector3:
	var outer := building
	while not outer.footprint.has_area() and outer.building():
		outer = outer.building()
	var r := outer.footprint
	var relative := outer.global_transform.affine_inverse()*building.global_transform
	var p := relative*at
	if not r.has_area() or p.y < -.4:
		return Vector3.ZERO
	for edge in [[p.x-r.position.x,Vector3.LEFT],[p.x-r.end.x,Vector3.RIGHT],
				[p.z-r.position.y,Vector3.FORWARD],[p.z-r.end.y,Vector3.BACK]]:
		if absf(edge[0])<.22:
			return relative.basis.inverse()*edge[1]
	return Vector3.ZERO

func _door(b: MapBuilding,leaf: MapDoor,frame: Transform3D) -> void:
	var centre := frame*Vector3(leaf.width*.5,0,0)
	var normal := _normal(b,centre)
	var outside := normal.length_squared()>.5 and absf(frame.basis.z.dot(normal))>.98
	var half := leaf.width*.5
	var height := leaf.height
	var reveal := .132 if outside else .084
	var skin := trim if outside or not domestic else BOARD
	m.push(Transform3D(frame.basis.rotated(Vector3.UP,PI) if outside and frame.basis.z.dot(normal)<0 else frame.basis,centre))
	# Hinge clearances stay inside the existing wall. No collision is
	# added to the swing, latch, lock reader, door stop or floor saddle.
	for s: float in [-1.,1.]:
		m.box(skin,Vector3(s*(half+.052),height*.5,0),Vector3(.087,height+.055,2.*reveal+.046),.005)
		m.box(SEAL,Vector3(s*(half+.009),height*.5,reveal),Vector3(.015,height,.052))
		m.box(ZINC,Vector3(0,.012,s*(reveal-.012)),Vector3(leaf.width,.018,.088),.003)
	m.box(skin,Vector3(0,height+.055,0),Vector3(leaf.width+.247,.105,2.*reveal+.054),.006)
	if not domestic:
		m.box(STEEL,Vector3(-half*.55,height+.05,-reveal-.045),Vector3(.28,.068,.082),.006)
		m.tube(ZINC,Vector3(-half*.57,height+.097,-reveal-.049),Vector3(.016,height+.102,-reveal-.12),.012)
	if outside:
		frontage += 1
		_shelter(b,half,height)
	doors += 1
	m.pop()

func _shelter(b: MapBuilding,half: float,height: float) -> void:
	var y := height+.27
	var depth := 1.39 if domestic else 1.12
	var width := half+.52
	# The camp already has deep pile-supported verandas. Give the frame
	# a folded head flashing and replaceable kick guard under that roof.
	if district=="everglades" or b.has_node("Porch"):
		m.box(ZINC,Vector3(0,height+.126,.169),Vector3(2.*half+.345,.049,.162),.005,Vector3(9,0,0))
		for s: float in [-1.,1.]:
			m.box(STEEL,Vector3(s*(half+.055),.176,.169),Vector3(.1,.345,.022),.004)
		return
	if district=="eidolon":
		width = half+.34
		depth = 1.56
	var pitched := domestic and variant!=1
	var cap := GREEN if domestic else SHADE if district=="eidolon" else STEEL
	var ridge := .524 if pitched else .09
	for s: float in [-1.,1.]:
		var bracket := Vector3(s*(half+.157),y,.161)
		m.box(trim,bracket+Vector3(0,-.29,.021),Vector3(.103,.658,.119),.005)
		m.box(trim,bracket+Vector3(0,0,depth*.5),Vector3(.091,.129,depth),.004)
		m.tube(trim,bracket+Vector3(0,-.499,.03),bracket+Vector3(0,-.032,depth*.68),.041)
		m.cyl(ZINC,bracket+Vector3(0,-.54,.09),.026,.038,8,Vector3.BACK)
		if pitched:
			var dim := Vector2(width,ridge).length()
			var angle := Vector3(0,0,-s*rad_to_deg(atan2(ridge,width)))
			m.box(cap,Vector3(s*width*.5,y+.114+ridge*.5,depth*.5+.12),Vector3(dim+.035,.086,depth+.09),.004,angle)
			m.box(trim,Vector3(s*width*.5,y+.054+ridge*.5,depth+.145),Vector3(dim+.031,.168,.068),.004,angle)
	if pitched:
		m.push_at(Vector3(0,y+.043,depth+.064))
		m.extrude(BOARD,PackedVector2Array([Vector2(-width,0),Vector2(width,0),Vector2(0,ridge)]),.079)
		m.pop()
		m.box(ZINC,Vector3(0,y+ridge+.167,depth*.5+.13),Vector3(.146,.057,depth+.156),.008)
	else:
		m.box(cap,Vector3(0,y+.125,depth*.5+.14),Vector3(2.*width,.115,depth),.007,Vector3(4,0,0))
		m.box(trim,Vector3(0,y+.044,depth+.143),Vector3(2.*width+.04,.153,.068),.006)
		for i in 9:
			m.box(ZINC,Vector3((i-4)*width*.222,y+.19,depth*.5+.14),Vector3(.027,.031,depth-.037),0,Vector3(4,0,0))
	# Sealed service light with cage and conduit. Leave power under the
	# authored switchgear and weather controller.
	var at := Vector3(half+.344,1.745,.197)
	m.box(STEEL,at,Vector3(.151,.256,.119),.017)
	m.cyl(WHITE,at+Vector3.BACK*.072,.055,.181,12)
	for i in 3:
		m.box(ZINC,at+Vector3(0,(i-1)*.069,.119),Vector3(.14,.012,.02),.002)
	m.tube(ZINC,at+Vector3.UP*.12,Vector3(at.x,y+.126,.174),.014)
	if district=="terminal":
		m.box(SAFETY,Vector3(0,y+.031,depth+.18),Vector3(width*2-.04,.067,.018))
		for i in 7:
			m.box(STEEL,Vector3((i-3)*width*.27,y+.031,depth+.193),Vector3(.081,.073,.009),0,Vector3(0,0,-28))

func _openings(b: MapBuilding) -> void:
	var pairs := {}
	for body in b.get_children():
		if not body is StaticBody3D or body.name.begins_with("Furn_"):
			continue
		for cs in body.get_children():
			if not cs is CollisionShape3D or not cs.shape is BoxShape3D:
				continue
			var xf: Transform3D = body.transform*cs.transform
			var size: Vector3 = (xf.basis*cs.shape.size).abs()
			if size.y>1.38 or size.y<.17 or minf(size.x,size.z)>.42 or maxf(size.x,size.z)<.52:
				continue
			var pos := xf.origin
			var key := Vector2(pos.x,pos.z).snapped(Vector2.ONE*.01)
			if not pairs.has(key):
				pairs[key] = []
			pairs[key].append([pos,size])
	for rows: Array in pairs.values():
		if rows.size()!=2:
			continue
		rows.sort_custom(func(a,c):return a[0].y<c[0].y)
		var lo: Vector3 = rows[0][0]
		var dim: Vector3 = rows[0][1]
		var base := lo.y+dim.y*.5
		var height: float = rows[1][0].y-rows[1][1].y*.5-base
		var face := _normal(b,lo)
		if height<.67 or height>2.25 or face.length_squared()<.5:
			continue
		var width := maxf(dim.x,dim.z)
		var t := minf(dim.x,dim.z)*.5
		m.push(Transform3D(Basis(Vector3.UP,atan2(face.x,face.z)),Vector3(lo.x,base,lo.z)))
		m.box(trim,Vector3(0,-.047,t),Vector3(width+.254,.087,.23),.006,Vector3(6,0,0))
		m.box(ZINC,Vector3(0,height+.09,t+.042),Vector3(width+.234,.037,.182),.004,Vector3(9,0,0))
		m.box(trim,Vector3(0,height+.036,t),Vector3(width+.184,.079,.121),.004)
		m.box(BOARD if domestic else WHITE,Vector3(0,-.038,-t),Vector3(width+.124,.05,.148),.004)
		for s: float in [-1.,1.]:
			m.box(trim,Vector3(s*(width*.5+.041),height*.5,t),Vector3(.075,height,.101),.003)
			if domestic and (variant!=0 or district=="everglades") and width<2.2:
				var x := s*(width*.5+.246)
				var board := SHADE if district=="everglades" else GREEN
				for k in 3:
					m.box(board,Vector3(x+(k-1)*.102,height*.5,t+.028),Vector3(.099,height+.07,.059),.002)
				for k in [.13,.84]:
					m.box(STEEL,Vector3(x,height*k,t+.066),Vector3(.326,.046,.022),.003)
		m.pop()
		windows += 1

func _room(room: MapRoom,xf: Transform3D) -> void:
	if room.recipe in ["","hall","courtyard","stairs"] or minf(room.size.x,room.size.y)<2.95:
		return
	room_count += 1
	# The residential ceiling is lower than the service and camp ceilings.
	# Surface-mounted flush fittings clear the entire usable room.
	if district not in ["perimeter","terminal"]:
		return
	var height := 2.775 if district=="perimeter" else 2.981
	m.push(xf)
	if domestic and room.recipe in ["living","bedroom","kitchen","kids"]:
		m.cyl(BOARD,Vector3(0,height-.037,0),.213,.079,20)
		m.cyl(WHITE,Vector3(0,height-.102,0),.173,.065,20)
		m.cyl(STEEL,Vector3(0,height-.134,0),.034,.016,12)
	elif district=="terminal":
		m.box(STEEL,Vector3(0,height-.079,0),Vector3(1.31,.15,.304),.015)
		for s: float in [-1.,1.]:
			m.cyl(WHITE,Vector3(0,height-.169,s*.063),.026,1.19,10,Vector3.RIGHT)
	m.pop()

func _table(zone: Zone,b: MapBuilding,table: MapFurniture) -> void:
	var room := table.get_parent() as MapRoom
	if not room or room.recipe not in ["living","kitchen","dining","break","staff"]:
		return
	var xf := table.host_xform(zone)
	var coffee := table.kind=="coffee_table"
	var at := xf*Vector3(-.287,.426 if coffee else .765,.045)
	var stand := xf*Vector3(-.287,0,.97 if coffee else 1.16)
	for prop in room.get_children():
		if prop is MapLoose or (prop!=table and prop is MapPiece and prop.position.distance_to(table.position)<.66):
			return
	for source in zone.containers:
		if source.locked or source.hidden or source.grid.entries.size()<2 or source.get_parent().get_parent()!=b:
			continue
		var point: Vector3 = room.global_transform.affine_inverse()*source.global_position
		if absf(point.y)>.5 or not room.rect().has_point(Vector2(point.x,point.z)):
			continue
		for stack: ItemStack in source.grid.stacks():
			if Supply.place_on(b,stack,Transform3D(xf.basis,at),stand,Vector3(.29,.3,.24)):
				source.grid.remove(stack)
				return
