extends RefCounted
## The intake court shares the chord of Intake Road between the two labs.
const ORIGIN := Vector3(1301.64,0,-2057.36)
const FRAME := Basis(Vector3.UP,-.63181)
const TAR := "pbr_asphalt_worn@dirty"
const PAINT := "pbr_metal_painted_white@weathered"
const SLAB := "pbr_concrete@dirty"

# The survey is stored in ascending Z rows. Cut only the bank below the
# two deepened foundations, before either the visual or physics mesh exists.
static func grade(points: PackedVector3Array) -> void:
	var lo := 0
	var hi := points.size()
	while lo<hi:
		var mid := (lo+hi)>>1
		if points[mid].z < -2080:
			lo = mid+1
		else:
			hi = mid
	for i in range(lo,points.size()):
		if points[i].z > -2008:
			break
		var q := FRAME.transposed()*(points[i]-ORIGIN)
		if q.x>=-21 and q.x<=56 and q.z>=-6.5 and q.z<=12:
			points[i].y = minf(points[i].y,14.04+.0045*q.x)

# The road mesh includes a gravel skirt baked against the old hillside.
# Bed that skirt under the lot without touching either travel lane.
static func shoulder(points: PackedVector3Array) -> void:
	for i in points.size():
		if points[i].z < -2060 or points[i].z > -2010:
			continue
		var q := FRAME.transposed()*(points[i]-ORIGIN)
		if q.x>-13 and q.x<48 and q.z>10 and q.z<15.6:
			points[i].y = minf(points[i].y,_court(q.x,q.z).y-.05)

static func _court(x: float,z: float,offset := 0.) -> Vector3:
	return ORIGIN+FRAME*Vector3(x,14.42+.0045*x-.005*z+offset,z)

static func _strip(m: MeshKit,x: float,z: float,w: float,d: float) -> void:
	m.quad(PAINT,_court(x,z,.007),_court(x+w,z,.007),
		_court(x+w,z+d,.007),_court(x,z+d,.007),Vector3.UP)

static func install(parent: Node3D) -> void:
	var m := MeshKit.new()
	var corners: Array[Vector3] = [_court(-11,2.35),_court(46,2.35),_court(46,16.58),_court(-11,16.58)]
	m.poly(TAR,corners,Vector3.UP)
	for i in 4:
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[(i+1)%4]
		m.quad(TAR,a,b,b+Vector3.DOWN,a+Vector3.DOWN,(b-a).cross(Vector3.UP))
	# Leave the full width of each stair exit clear. The road side stays
	# open for turning, with a six metre aisle behind the parked cars.
	for row in [[-10.6,3],[2.,11],[37.,3]]:
		for i in row[1]+1:
			var x: float = row[0]+i*2.8
			_strip(m,x,3.92,.106,5.32)
			if i<row[1]:
				_strip(m,x+.106,3.92,2.694,.102)
				m.box(SLAB,_court(x+1.45,4.81,.072),Vector3(1.72,.154,.216),.026,Vector3(0,-36.2,0))
	mount(parent,m,"IntakeParking")

static func mount(parent: Node3D,m: MeshKit,title: String) -> void:
	var view := m.build_instance()
	view.name = title
	parent.add_child(view)
	view.create_trimesh_collision()
	view.get_child(0).set_meta("surface","concrete")
	view.visibility_range_end = 480.
	view.visibility_range_end_margin = 40.


# Project both sides of a driveway onto the actual curved street edge.
# The surveyed house axes and vehicle offsets come from frontages.py.
var drives: Array[PackedVector3Array] = []
var roads := {}

func _edge(p: Vector3,road: Dictionary) -> Vector3:
	var best := INF
	var result := Vector3.ZERO
	var prev: Vector3
	for r: Array in road.centreline_xyz:
		var q := Vector3(r[0],r[1],r[2])
		if prev!=Vector3.ZERO:
			var delta := (q-prev)*Vector3(1,0,1)
			var t := clampf((p-prev).dot(delta)/delta.length_squared(),0.,1.)
			var centre := prev.lerp(q,t)
			var across := (p-centre)*Vector3(1,0,1)
			if across.length_squared()<best:
				best = across.length_squared()
				result = centre+across.normalized()*(road.width_m*.5-.08)+Vector3.UP*(.17-.021*road.width_m*.5)
		prev = q
	return result

# Sample the same 8 m cells and diagonal as bend.py. Binary search keeps
# the survey local, without copying the terrain or waiting for physics.
func _sample(points: PackedVector3Array,p: Vector3) -> float:
	var lo := 0
	var hi := points.size()
	while lo<hi:
		var mid := (lo+hi)>>1
		var v := points[mid]
		if v.z<p.z or (v.z==p.z and v.x<p.x):
			lo = mid+1
		else:
			hi = mid
	return points[lo].y

func _height(points: PackedVector3Array,p: Vector3) -> float:
	var q := (p/8.).floor()*8.
	var f := (p-q)/8.
	var step := 8.
	if f.x+f.z>1.:
		q += Vector3(8,0,8)
		f = Vector3.ONE-f
		step = -8.
	return (_sample(points,q)*(1.-f.x-f.z)+_sample(points,q+Vector3.RIGHT*step)*f.x
		+_sample(points,q+Vector3.BACK*step)*f.z)

func survey(plan: Dictionary,points: PackedVector3Array) -> void:
	roads = plan.roads
	for house: Dictionary in plan.blocks.values():
		if house.family!="house":
			continue
		var basis := Basis(Vector3.UP,deg_to_rad(house.yaw))
		var side := 1. if int(house.serial)%2 else -1.
		var origin: Vector3 = Vector3(house.anchor[0],house.floor_y,house.anchor[1])+basis.z*house.d*.5
		var centre := origin+basis.x*side*maxf(3.66,house.w*.33)
		var lip := _edge(centre,roads[house.road])
		var length := (lip-centre).dot(basis.z)
		if length<10. or length>30. or absf((lip-centre).dot(basis.x))>3.:
			continue
		var start := centre+basis.z*3.1
		var obstructed := false
		for line: Array in plan.frontages.lines:
			for pole: Array in line[2]:
				var v := Vector3(pole[0],pole[1],pole[2])
				if Geometry3D.get_closest_point_to_segment(v,start,lip).distance_to(v)<2.2:
					obstructed = true
		if obstructed:
			continue
		var strip := PackedVector3Array()
		for s: float in [-1.,1.]:
			var at := start+basis.x*s*1.78
			var end := _edge(at,roads[house.road])
			at.y = _height(points,at)+.04
			var mid := at+basis.z*5.61
			mid.y = _height(points,mid)+.041
			if absf(end.y-mid.y)>.14*(length-8.71) or absf(at.y-mid.y)>.74:
				strip.clear()
				break
			strip.append_array(PackedVector3Array([at,mid,end]))
		if strip.size()!=6 or strip[2].distance_to(strip[5])<3.1:
			continue
		if absf(strip[0].y-strip[3].y)>.22 or absf(strip[1].y-strip[4].y)>.22:
			continue
		# Raise both edges together over convex breaks in the grade.
		for j in 2:
			var lift := 0.
			for t in [.25,.5,.75]:
				for i in [0,3]:
					var v := strip[i+j].lerp(strip[i+j+1],t)
					lift = maxf(lift,_height(points,v)+.022-v.y)
			if lift>.12:
				obstructed = true
			for i in [0,3]:
				strip[i+j].y += lift
				if j==0:
					strip[i+1].y += lift
		if not obstructed:
			drives.append(strip)

# Skip unrelated vegetation tiles. Remove scrub and loose rocks from
# the wheel paths before the transform buffers reach the renderer.
func clear_plants(data: PackedFloat32Array) -> PackedFloat32Array:
	if data.is_empty():
		return data
	var first := Vector2(data[3],data[11])
	var near: Array[PackedVector3Array] = []
	for strip in drives:
		if first.distance_squared_to(Vector2(strip[1].x,strip[1].z))<205.*205.:
			near.append(strip)
	var court := first.distance_to(Vector2(ORIGIN.x,ORIGIN.z))<250.
	if near.is_empty() and not court:
		return data
	var kept := PackedFloat32Array()
	var start := 0
	for i in range(0,data.size(),12):
		var v := Vector3(data[i+3],data[i+7],data[i+11])
		var remove := false
		if court:
			var q := FRAME.transposed()*(v-ORIGIN)
			remove = q.x>-15 and q.x<51 and q.z>-.5 and q.z<17
		for strip in near:
			if strip[1].distance_squared_to(v)>26.*26.:
				continue
			var a := (strip[0]+strip[3])*.5
			var b := (strip[2]+strip[5])*.5
			if Geometry3D.get_closest_point_to_segment(v,a,b).distance_squared_to(v)<2.55*2.55:
				remove = true
				break
		if remove:
			kept.append_array(data.slice(start,i))
			start = i+12
	if start==0:
		return data
	kept.append_array(data.slice(start))
	return kept

func build_drives(parent: Node3D) -> void:
	var batches := {}
	for strip in drives:
		var cell := Vector2i(floori(strip[0].x/100.),floori(strip[0].z/100.))
		if not batches.has(cell):
			batches[cell] = MeshKit.new()
		var m: MeshKit = batches[cell]
		for i in 2:
			var a := strip[i]
			var b := strip[i+3]
			var c := strip[i+4]
			var d := strip[i+1]
			m.quad(SLAB,a,b,c,d,Vector3.UP)
			m.quad(SLAB,a,d,d+Vector3.DOWN,a+Vector3.DOWN,a-b)
			m.quad(SLAB,b,c,c+Vector3.DOWN,b+Vector3.DOWN,b-a)
		m.quad(SLAB,strip[0],strip[3],strip[3]+Vector3.DOWN,strip[0]+Vector3.DOWN,strip[0]-strip[1])
	for m: MeshKit in batches.values():
		mount(parent,m,"Driveway")

func crossing(p: Vector3) -> bool:
	for strip in drives:
		var a := (strip[0]+strip[3])*.5
		var b := (strip[2]+strip[5])*.5
		if Geometry3D.get_closest_point_to_segment(p,a,b).distance_squared_to(p)<2.85*2.85:
			return true
	return false

func street(way: Array) -> Dictionary:
	var best := 4.
	var selected := {}
	var r: Array = way[way.size()>>1]
	var p := Vector3(r[2],r[4],r[3])
	for road: Dictionary in roads.values():
		var distance := _edge(p,road).distance_to(p)
		if distance<best:
			best = distance
			selected = road
	return selected

# Each three consecutive sidewalk panels accommodate one parallel bay.
# Keep short remainders unmarked and return exposed asphalt ends into soil.
func bays(m: MeshKit,way: Array,open: PackedByteArray) -> void:
	var road := street(way)
	if road.is_empty():
		return
	var kerb := PackedVector3Array()
	var edge := PackedVector3Array()
	var run := 0
	for i in way.size():
		var r: Array = way[i]
		var a := Vector3(r[2],r[4],r[3])
		var c := _edge(a,road)
		if a.distance_to(c)>3.3 or absf(a.y-c.y)>.32:
			open[i] = 0
			if i+1<way.size():
				open[i+1] = 0
		kerb.append(a-Vector3.UP*.068)
		edge.append(c)
	var lift := Vector3.UP*.007
	var down := Vector3.DOWN*.52
	for i in range(1,way.size()):
		if not open[i]:
			run = 0
			continue
		var a := kerb[i-1]
		var b := kerb[i]
		var c := edge[i-1]
		var d := edge[i]
		m.quad(TAR,a,b,d,c,Vector3.UP)
		if run==0:
			m.quad(TAR,a,c,c+down,a+down,a-b)
		if i+1==way.size() or not open[i+1]:
			m.quad(TAR,b,d,d+down,b+down,b-a)
		var inward := (a-c).normalized()*.12
		m.quad(PAINT,c+lift,d+lift,d+lift+inward,c+lift+inward,Vector3.UP)
		run += 1
		if run%3==0:
			var v := (b-a).normalized()*.094
			if run==3:
				var x := kerb[i-3]+lift
				var y := edge[i-3]+lift
				m.quad(PAINT,x,y,y+v,x+v,Vector3.UP)
			m.quad(PAINT,b+lift,d+lift,d+lift-v,b+lift-v,Vector3.UP)
