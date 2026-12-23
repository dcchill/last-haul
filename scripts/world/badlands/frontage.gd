extends Node3D
## Valley utilities use the same metre coordinates as the kerb and parcel survey.
const WOOD := "pbr_wood_pine@silvered"
const RUST := "pbr_metal_painted_red@weathered"
const WHITE := "pbr_metal_painted_beige@weathered"
const IRON := "pbr_steel_dark@aged"
const STEEL := "pbr_steel_galvanised@weathered"
const RUBBER := "pbr_rubber_black@aged"
const SLAB := "pbr_concrete@dirty"
const KERB := "pbr_concrete_light@weathered"
const STREET := preload("res://scripts/world/badlands/street.gd")

const Parking := preload("res://scripts/world/badlands/parking.gd")
var parking: Parking
var fleet := preload("res://scripts/world/badlands/bend_fleet.gd").new()

func install(zone: Zone, plants: Node3D, plan: Dictionary, paving: Parking) -> void:
	parking = paving
	Parking.install(self)
	parking.build_drives(self)
	var groups := {}
	for tree: Array in plan.trees:
		var key := Vector2i(floori(tree[0]/190.),floori(tree[2]/190.))
		if not groups.has(key):
			groups[key] = PackedFloat32Array()
		var c: float = cos(tree[4])*tree[3]
		var s: float = sin(tree[4])*tree[3]
		groups[key].append_array(PackedFloat32Array([c,0,s,tree[0],0,tree[3],0,tree[1],-s,0,c,tree[2]]))
	for cell: PackedFloat32Array in groups.values():
		plants.populate(0,cell)
	for prop: Array in plan.props:
		var parked := zone.place(self,prop[0],Vector3(prop[1],prop[2],prop[3]),prop[4])
		fleet.fit(parked,prop[0])
	for tank: Array in plan.towers:
		_tower(Vector3(tank[0],tank[1],tank[2]),tank[3])
	for way: Array in plan.walks:
		_footway(way)
	for line: Array in plan.lines:
		_power(line)

func _footway(way: Array) -> void:
	var m := MeshKit.new()
	var a: Vector3
	var b: Vector3
	var count := 0
	var available := PackedByteArray()
	available.resize(way.size())
	var gap := true
	for r: Array in way:
		var c := Vector3(r[0],r[4],r[1])
		var d := Vector3(r[2],r[4],r[3])
		if count and parking.crossing((a+b+c+d)*.25):
			if not gap:
				var down := Vector3.DOWN*.48
				m.quad(SLAB,a,a+down,b+down,b,c-a)
			gap = true
		elif count:
			available[count] = 1
			var out := (b-a).normalized()
			var v := Vector3.DOWN*.48
			var joint := (c-a).normalized()*.013
			m.quad(SLAB,a,b,d,c,Vector3.UP)
			m.quad(KERB,b,b+v,d+v,d,out)
			m.quad(SLAB,c,c+v,a+v,a,-out)
			if gap:
				m.quad(SLAB,a,a+v,b+v,b,-joint.normalized())
			gap = false
			if count==way.size()-1:
				m.quad(SLAB,c,c+v,d+v,d,joint.normalized())
			var offset := Vector3.UP*.004
			m.quad(IRON,a+offset,b+offset,b+joint+offset,a+joint+offset,Vector3.UP)
			m.quad(KERB,b+offset,d+offset,d+offset-out*.151,b+offset-out*.151,Vector3.UP)
		a = c
		b = d
		count += 1
	parking.bays(m,way,available)
	if m.is_empty():
		return
	var view := m.build_instance()
	add_child(view)
	var body := StaticBody3D.new()
	body.set_meta("surface","concrete")
	view.add_child(body)
	var hit := CollisionShape3D.new()
	hit.shape = view.mesh.create_trimesh_shape()
	body.add_child(hit)

# Reuse the surveyed service poles at each end. The enamel blades sit
# over the footway, above head height and clear of the transformer.
const BLADES := {
	"Juniper drive":"JUNIPER DR", "Schoolhouse lane":"SCHOOLHOUSE LN",
	"Mesa circle":"MESA CIR", "Cider street":"CIDER ST",
	"Packinghouse lane":"PACKINGHOUSE LN", "Cottonwood road":"COTTONWOOD RD",
	"South quarters":"SOUTH QUARTERS", "Officers row":"OFFICERS ROW"
}

func _blade(m: MeshKit, title: String, angle: float) -> void:
	var w := maxf(1.44,.119*title.length()+.27)
	var paint := "pbr_metal_painted_green@weathered"
	m.cyl(STEEL,Vector3.UP*2.86,.175,.198,16)
	m.push_at(Vector3.UP*2.86,Vector3(0,angle,0))
	m.box(IRON,Vector3(-.184,0,0),Vector3(.217,.16,.097),.007)
	m.push_at(Vector3(-.218-w*.5,0,0))
	m.box(paint,Vector3.ZERO,Vector3(w,.337,.032),.009)
	for side: float in [-1.,1.]:
		m.box(WHITE,Vector3(0,side*.142,0),Vector3(w-.056,.014,.037),.002)
		m.cyl(STEEL,Vector3(w*.5-.044,side*.077,0),.016,.05,10,Vector3.BACK)
		var text := Label3D.new()
		text.transform = m.xform*Transform3D(Basis(Vector3.UP,PI if side<0. else 0.),Vector3(0,0,side*.021))
		text.text = title
		text.font_size = 86
		text.pixel_size = .0021
		text.shaded = true
		text.double_sided = false
		text.modulate = Color("f1ecd9")
		text.outline_size = 0
		text.visibility_range_end = 58.
		add_child(text)
	m.pop()
	m.pop()

func _power(line: Array) -> void:
	var m := MeshKit.new()
	var industrial: bool = line[0] in ["Medical row","Parade avenue","Billet street"]
	var wired: bool = not industrial and line[1]>0
	var previous := PackedVector3Array()
	var n := 0
	for spec: Array in line[2]:
		var p := Vector3(spec[0],spec[1],spec[2])
		var yaw: float = spec[3]
		m.push_at(p,Vector3(0,yaw,0))
		if wired:
			if line[0] in BLADES and (n==0 or n==line[2].size()-1):
				_blade(m,BLADES[line[0]],90.)
			elif line[0]=="Cottonwood road" and p.distance_to(Vector3(-164,12,1408))<12.:
				_blade(m,"SCHOOL CT",0.)
			m.tube(WOOD,Vector3.DOWN*.34,Vector3.UP*8.52,.171,.109,14)
			m.box(WOOD,Vector3(0,7.91,0),Vector3(.15,.19,3.14),.012)
			for side: float in [-1,1]:
				m.tube(STEEL,Vector3(0,7.16,0),Vector3(0,7.86,side*1.08),.021)
			if n%3==0:
				m.cyl(STEEL,Vector3(0,6.32,-.51),.324,1.21,20)
				for y in [5.744,6.719,6.94]:
					m.cyl(IRON,Vector3(0,y,-.51),.355,.068,20)
			var ends := PackedVector3Array()
			for i in 3:
				var z := [-1.27,-.426,1.24][i] as float
				for j in 4:
					m.cyl(WHITE,Vector3(0,8.064+j*.064,z),.096-j*.01,.061,10)
				var anchor := m.xform*Vector3(0,8.278,z)
				ends.append(anchor)
			m.pop()
			for i in previous.size():
				var last := previous[i]
				var length := last.distance_to(ends[i])
				if length>44.:
					continue
				for j in 10:
					var t := (j+1)*.1
					var q := previous[i].lerp(ends[i],t)-Vector3.UP*(length*.112*t*(1.-t))
					m.tube(RUBBER,last,q,.018,.018,6,false)
					last = q
			previous = ends
			STREET.body(self,p,.28,.28,8.11,"wood")
		else:
			STREET._light(m,self,p,false)
			m.pop()
			STREET.body(self,p,.249,.249,4.)
			if n%2==0:
				var lamp := OmniLight3D.new()
				lamp.position = p+Vector3(0,4.12,1.12).rotated(Vector3.UP,deg_to_rad(yaw))
				lamp.omni_range = 12.5
				lamp.light_color = Color("ffcd85")
				lamp.light_energy = 1.86
				lamp.distance_fade_enabled = true
				lamp.distance_fade_begin = 62.
				lamp.distance_fade_length = 13.
				add_child(lamp)
				lamp.add_to_group("river_streetlights")
		n += 1
	add_child(m.build_instance())

func _tower(p: Vector3, title: String) -> void:
	var root := Node3D.new()
	root.position = p
	add_child(root)
	var m := MeshKit.new()
	var tank := "pbr_metal_painted_olive@aged" if title=="ELLIS" else WHITE
	m.cyl(SLAB,Vector3.DOWN*.82,5.21,1.82,36)
	m.cyl(STEEL,Vector3.UP*8.7,.387,17.4,20)
	m.tube(tank,Vector3.UP*15.3,Vector3.UP*17.73,.74,4.13,48)
	m.cyl(tank,Vector3.UP*20.11,4.133,4.8,48)
	m.tube(RUST,Vector3.UP*22.477,Vector3.UP*23.45,4.31,.51,48)
	m.cyl(IRON,Vector3.UP*23.53,.51,.233,24)
	m.cyl(WHITE,Vector3.UP*23.681,.64,.128,24)
	for y in [17.75,18.03,18.14,21.82,22.412]:
		m.cyl(RUST,Vector3.UP*y,4.163,.102,48)
	for i in 8:
		var dir := Vector3.BACK.rotated(Vector3.UP,i*PI*.25)
		var next := Vector3.BACK.rotated(Vector3.UP,(i+1)*PI*.25)
		var at := dir*3.93
		m.cyl(SLAB,at+Vector3.UP*.354,.48,.62,16)
		m.cyl(IRON,at+Vector3.UP*.698,.382,.1,16)
		m.cyl(STEEL,at+Vector3.UP*9.11,.164,16.911,16)
		for y in [.77,6.14,11.52]:
			m.tube(IRON,at+Vector3.UP*y,next*3.93+Vector3.UP*(y+5.38),.043)
			m.tube(IRON,at+Vector3.UP*(y+5.38),next*3.93+Vector3.UP*y,.043)
			m.tube(STEEL,at+Vector3.UP*y,next*3.93+Vector3.UP*y,.085)
		m.tube(IRON,at+Vector3.UP*16.95,Vector3.UP*15.61,.119)
		if i%2==0:
			var label := Label3D.new()
			label.position = dir*4.17+Vector3.UP*20.
			label.rotation.y = i*PI*.25
			label.text = title
			label.shaded = true
			label.double_sided = false
			label.font_size = 104
			label.pixel_size = .0084
			label.modulate = Color("eee6cf" if title=="ELLIS" else "722d20")
			label.outline_size = 0
			label.visibility_range_end = 432.
			root.add_child(label)
	for s: float in [-1,1]:
		m.cyl(IRON,Vector3(s*.249,9.17,4.36),.036,17.61,10)
	for i in 57:
		m.cyl(STEEL,Vector3(0,.484+.31*i,4.36),.021,.532,10,Vector3.RIGHT)
	var view := m.build_instance()
	root.add_child(view)
	var body := StaticBody3D.new()
	body.set_meta("surface","steel")
	root.add_child(body)
	var shape := CollisionShape3D.new()
	shape.shape = view.mesh.create_trimesh_shape()
	body.add_child(shape)
