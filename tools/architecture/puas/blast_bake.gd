extends SceneTree
## Offline, using the unchanged survey as the height and street surface source.
const Streets := preload("res://scripts/world/puas/streets.gd")
const OUT := "res://assets/puas/downtown/baked/east_damage.scn"
const LAYOUT := preload("res://data/puas/richmond/blasts.json")
var world: PhysicsDirectSpaceState3D
var packet := Node3D.new()
var center: Vector3
var radius: float
var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()
var batches := {}
var mats := {}
var sites: Array = []
var group: Node3D
var count := 0
var bowls := [{},{},{}]

func _initialize() -> void:
	build.call_deferred()

func attach(n: Node, parent: Node) -> void:
	parent.add_child(n,true)
	n.owner = packet

func ground(p: Vector3) -> Vector3:
	var hit := world.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x,85,p.z),Vector3(p.x,-15,p.z),1))
	assert(not hit.is_empty(),str(p))
	return hit.position

func build() -> void:
	for row: Dictionary in LAYOUT.data:
		sites.append(Vector3(row.x,row.radius,row.z))
	var survey := (load(Streets.PATH) as PackedScene).instantiate() as Node3D
	root.add_child(survey)
	await physics_frame
	await physics_frame
	world = survey.get_world_3d().direct_space_state
	packet.name = "BlastSites"
	packet.set_meta("sites",sites)
	packet.set_meta("source",FileAccess.get_sha256(Streets.PATH))
	noise.frequency = .29
	noise.fractal_octaves = 4
	for tile in survey.get_children():
		if tile.name.begins_with("Tile_"):
			cut(tile)
	for i in sites.size():
		var site: Vector3 = sites[i]
		center = ground(site)
		radius = site.y
		rng.seed = 80419+i
		group = Node3D.new()
		group.name = ["Mill","Shops","Warehouse"][i]
		attach(group,packet)
		print(group.name," ",center," radius ",radius)
		batches = bowls[i]
		var soil := MeshInstance3D.new()
		var earth: SurfaceTool = batches.earth
		earth.generate_normals()
		earth.generate_tangents()
		earth.index()
		soil.mesh = earth.commit()
		attach(soil,group)
		var floor_body := StaticBody3D.new()
		floor_body.add_to_group("city_surface",true)
		floor_body.set_meta("surface","dirt")
		attach(floor_body,soil)
		var floor_hit := CollisionShape3D.new()
		floor_hit.shape = soil.mesh.create_trimesh_shape()
		attach(floor_hit,floor_body)
		batches = {}
		dress(i)
		var mesh := ArrayMesh.new()
		for key: String in batches:
			var st: SurfaceTool = batches[key]
			st.generate_normals()
			st.generate_tangents()
			st.index()
			st.commit(mesh)
		batches.clear()
		var shell := MeshInstance3D.new()
		shell.mesh = mesh
		attach(shell,group)
		var solid := StaticBody3D.new()
		solid.set_meta("surface","concrete")
		attach(solid,group)
		var shape := CollisionShape3D.new()
		shape.shape = mesh.create_trimesh_shape()
		attach(shape,solid)
	var scene := PackedScene.new()
	var ok := scene.pack(packet)==OK and ResourceSaver.save(scene,OUT,ResourceSaver.FLAG_COMPRESS)==OK
	print("BLAST ",ok," triangles ",count)
	packet.free()
	quit(0 if ok else 1)

func cut(tile: MeshInstance3D) -> void:
	var bounds := tile.get_aabb()
	var close := false
	for s: Vector3 in sites:
		if bounds.intersects(AABB(Vector3(s.x-1.4*s.y,-30,s.z-1.4*s.y),Vector3(s.y*2.8,150,s.y*2.8))):
			close = true
	if not close:
		return
	var mesh := ArrayMesh.new()
	var changed := false
	for k in tile.mesh.get_surface_count():
		var data := tile.mesh.surface_get_arrays(k)
		var pos: PackedVector3Array = data[Mesh.ARRAY_VERTEX]
		var indices: PackedInt32Array = data[Mesh.ARRAY_INDEX]
		var keep := PackedInt32Array()
		for j in range(0,indices.size(),3):
			var a := pos[indices[j]]
			var b := pos[indices[j+1]]
			var c := pos[indices[j+2]]
			var moved := false
			for s: Vector3 in sites:
				var nearest := Vector3(s.x,0,s.z).clamp(a.min(b).min(c),a.max(b).max(c))*Vector3(1,0,1)
				if nearest.distance_to(Vector3(s.x,0,s.z)) < s.y*1.22:
					center = Vector3(s.x,0,s.z)
					radius = s.y
					split(a,b,c,sites.find(s))
					moved = true
					changed = true
					break
			if not moved:
				keep.append_array(indices.slice(j,j+3))
		if keep.size():
			data[Mesh.ARRAY_INDEX] = keep
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
			mesh.surface_set_name(mesh.get_surface_count()-1,tile.mesh.surface_get_name(k))
	if changed:
		var replacement := MeshInstance3D.new()
		replacement.name = tile.name
		replacement.mesh = mesh
		attach(replacement,packet)
		var body := StaticBody3D.new()
		body.add_to_group("city_surface",true)
		body.set_meta("surface","concrete")
		attach(body,replacement)
		var hit := CollisionShape3D.new()
		hit.shape = mesh.create_trimesh_shape()
		attach(hit,body)

func grade(p: Vector3) -> Vector3:
	var offset := Vector2(p.x-center.x,p.z-center.z)
	var d := offset.length()/radius
	var n := noise.get_noise_2d(p.x,p.z)
	var t := d+.086*n+.042*sin(offset.angle()*5.)+.028*sin(offset.angle()*9.)
	var rim := smoothstep(.72,.97,t)*(1.-smoothstep(.97,1.19,t))
	p.y += (-.31*radius*(1.-smoothstep(.22,.94,t)) + rim*(1.92+n*1.95+.51*sin(offset.angle()*3.))+.63*n)* (1.-smoothstep(1.1,1.22,d))
	return p

func split(a: Vector3,b: Vector3,c: Vector3,i: int) -> void:
	var ab := a.distance_squared_to(b)
	var bc := b.distance_squared_to(c)
	var ca := c.distance_squared_to(a)
	if maxf(ab,maxf(bc,ca)) > .84:
		if bc >= ab and bc >= ca:
			split(b,(b+c)*.5,a,i)
			split((b+c)*.5,c,a,i)
		elif ca >= ab:
			split(c,(c+a)*.5,b,i)
			split((c+a)*.5,a,b,i)
		else:
			split(a,(a+b)*.5,c,i)
			split((a+b)*.5,b,c,i)
		return
	var q := (a+b+c)/3.
	var d := Vector2(q.x-center.x,q.z-center.z).length()/radius
	batches = bowls[i]
	tri("earth",grade(a),grade(b),grade(c),lerpf(.26,.98,smoothstep(.42,1.18,d))+.15*noise.get_noise_2d(q.x,q.z))

func paint(key: String) -> StandardMaterial3D:
	if mats.has(key):
		return mats[key]
	var mat := StandardMaterial3D.new()
	var path: String = {"earth":Streets.RECOVERY+"stony_dirt_path","brick":Streets.MARKET+"brick_wall_001",
		"slab":Streets.MARKET+"cracked_concrete_02","stone":Streets.RECOVERY+"gravel_ground_01",
		"tar":Streets.MARKET+"asphalt_02","wood":Streets.MARKET+"wood_floor_worn","iron":"res://assets/materials/rust/rust"}[key]
	mat.albedo_texture = load(path+("_albedo.jpg" if key=="iron" else "_diffuse.jpg"))
	mat.normal_enabled = true
	mat.normal_texture = load(path+("_normal.jpg" if key=="iron" else "_nor_gl.jpg"))
	mat.roughness_texture = load(path+("_orm.jpg" if key=="iron" else "_arm.jpg"))
	mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	mat.metallic = .55 if key=="iron" else 0.
	mat.vertex_color_use_as_albedo = true
	mat.albedo_color = Color("c89e89") if key=="brick" else Color("c2ae96") if key=="earth" else Color("dfd7ce")
	mats[key] = mat
	return mat

func tri(key: String,a: Vector3,b: Vector3,c: Vector3,shade: float) -> void:
	var n := (c-a).cross(b-a)
	if n.length_squared() < .0000000001:
		return
	if not batches.has(key):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(paint(key))
		tool.set_smooth_group(-1)
		batches[key] = tool
	var st: SurfaceTool = batches[key]
	var axis := n.abs().max_axis_index()
	var scale := 2. if key=="brick" else 2.65
	st.set_color(Color(shade,shade,shade))
	for p: Vector3 in [a,b,c]:
		var uv := Vector2(p.x,p.z) if axis==1 else Vector2(p.z if axis==0 else p.x,-p.y)
		st.set_uv(uv/scale)
		st.add_vertex(p)
	count += 1

func panel(key: String,a: Vector3,b: Vector3,c: Vector3,d: Vector3,value: float) -> void:
	tri(key,a,b,c,value)
	tri(key,c,d,a,value)

# Extrude a clockwise profile in local XY. Fractured slabs lose both corners.
func piece(key: String,xf: Transform3D,dim: Vector3,value: float,chip := 0.) -> void:
	var s := dim*.5
	var loop := [Vector3(-s.x,s.y,s.z),Vector3(s.x,s.y,s.z),Vector3(s.x,-s.y,s.z),Vector3(-s.x,-s.y,s.z)]
	if chip>0.:
		loop = [Vector3(-s.x,s.y*(1.-chip),s.z),Vector3(-s.x*(1.-chip),s.y,s.z),
			Vector3(s.x*.65,s.y*.96,s.z),Vector3(s.x,s.y*.4,s.z),Vector3(s.x*.86,-s.y,s.z),
			Vector3(-s.x*.7,-s.y*.81,s.z),Vector3(-s.x,-s.y*.62,s.z)]
	var v := xf.basis.z*dim.z
	var first: Vector3 = xf*loop[0]
	for j in loop.size():
		var a: Vector3 = xf*loop[j]
		var b: Vector3 = xf*loop[(j+1)%loop.size()]
		panel(key,b,a,a-v,b-v,value*.86)
		if j>0 and j<loop.size()-1:
			tri(key,first,a,b,value)
			tri(key,first-v,b-v,a-v,value)

func beam(a: Vector3,b: Vector3,width: float,key := "iron") -> void:
	var dir := (b-a).normalized()
	var basis := Basis.looking_at(dir,Vector3.RIGHT if absf(dir.y)>.97 else Vector3.UP)
	var xf := Transform3D(basis,(a+b)*.5)
	var size := a.distance_to(b)
	if width < .05 or key=="wood":
		piece(key,xf,Vector3(width,width,size),.48)
	else:
		piece(key,xf,Vector3(.027,width,size),.62)
		for signum: int in [-1,1]:
			piece(key,xf.translated_local(Vector3(0,signum*width*.5,0)),Vector3(width*.68,.038,size),.82)

func block(xf: Transform3D,size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.transform = xf
	body.set_meta("surface","concrete")
	attach(body,group)
	var hit := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	hit.shape = box
	attach(hit,body)

func rand(a: float,b: float) -> float:
	return rng.randf_range(a,b)

func facade(at: Vector3,yaw: float,bays: int,levels: int,pitch: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP,yaw),ground(at))
	var lintel := 3.65
	var span := pitch*bays
	for j in bays+1:
		var x := pitch*j-span*.5
		var stories := maxi(1,levels-int(float(j)*levels/(bays+1)))
		var col := xf.translated_local(Vector3(x,0,0))
		var top := stories*lintel
		piece("brick",col.translated_local(Vector3(0,top*.5-.8,0)),Vector3(.94,top+1.6,.63),rand(.49,.92))
		piece("slab",col.translated_local(Vector3(0,.26,0)),Vector3(1.06,.52,.74),.66)
		block(col.translated_local(Vector3(0,top*.5,0)),Vector3(.93,top,.62))
		for row in rng.randi_range(2,9):
			for k in 4-int(row*.38):
				piece("brick",col.translated_local(Vector3(-.345+k*.23+.045*(row%2),top+.045+row*.09,0)),Vector3(.227,.087,.57),rand(.34,.98),.16)
		if j==bays:
			break
		for floor_id in stories:
			var y := lintel*floor_id
			var base := col.translated_local(Vector3(pitch*.5,y,0))
			var h := .98 if floor_id else .46
			if floor_id or pitch < 3.6:
				piece("brick",base.translated_local(Vector3(0,h*.5,0)),Vector3(pitch-.94,h,.49),.79)
				piece("slab",base.translated_local(Vector3(0,h,0)),Vector3(pitch-.85,.15,.68),.91)
			if j==bays-1 or (floor_id==stories-1 and j>0 and rng.randf()<.45):
				beam(base*Vector3(-pitch*.5,3.14,0),base*Vector3(.23,2.5,.59),.19)
				continue
			piece("brick",base.translated_local(Vector3(0,3.32,0)),Vector3(pitch-.94,.66,.54),.77)
			piece("slab",base.translated_local(Vector3(0,3.02,0)),Vector3(pitch-.72,.18,.69),.76)
			for side: int in [-1,1]:
				var u := (pitch-.99)*.5*side
				beam(base*Vector3(u,h,.02),base*Vector3(u,3,.02),.085,"wood")
			for bar in 3:
				var u := (bar-1)*(pitch-.94)*.25
				beam(base*Vector3(u,3.,0),base*Vector3(u,rand(h,2.78),rand(-.09,.12)),.033)
			beam(base*Vector3(-pitch*.5,3.55,0),base*Vector3(pitch*.5,3.55,0),.2)
			for k in 4:
				var dx := (k*.25-.38)*pitch
				beam(base*Vector3(dx,3.48,-.2),base*Vector3(dx,rand(2.75,3.5),rand(-2.9,-.64)),.155,"wood")
			if floor_id==0:
				# The collapsed floor chokes the surviving openings at street level.
				var sill := grade(ground(base.origin))
				var fall := Transform3D(base.basis,sill)
				var lean := fall.rotated_local(Vector3.RIGHT,rand(.86,1.12))
				piece("slab",lean.translated_local(Vector3(0,.2,-.53)),Vector3(pitch-.55,.31,2.93),.59,.66)
				block(fall.translated_local(Vector3(0,.55,0)),Vector3(pitch-.94,1.35,.48))
				for fragment in 47:
					var offset := Vector3(rand(-pitch*.54,pitch*.54),0,rand(-3.61,.8))
					var point := grade(ground(base*offset))
					var scale := rand(.1,.39)*(1.-absf(offset.z)*.16)
					var debris := Transform3D(Basis.from_euler(Vector3(rand(-.45,.85),rand(-PI,PI),rand(-.31,.3))),point)
					piece("brick" if fragment%4 else "stone",debris,Vector3(scale*1.6,scale*.82,scale),rand(.36,.84),.29)
	# Return wall, torn floor and broken supply riser at the surviving corner.
	var corner := xf.translated_local(Vector3(-span*.5,0,0))
	piece("brick",corner.translated_local(Vector3(0,1.24,-2.6)),Vector3(.62,5.1,5.2),.66)
	block(corner.translated_local(Vector3(0,1.24,-2.6)),Vector3(.62,5.1,5.2))
	beam(corner*Vector3(.62,.12,.38),corner*Vector3(.62,3.92,.38),.09)
	beam(corner*Vector3(.62,3.92,.38),corner*Vector3(.88,4.3,.7),.078)
	beam(corner*Vector3(0,3.8,-4.9),corner*Vector3(2.4,.12,-3.7),.31)

func dress(i: int) -> void:
	var heading: float = LAYOUT.data[i].heading
	var span: float = [3.36,2.87,4.18][i]
	var outward := Vector3.BACK.rotated(Vector3.UP,heading)
	facade(center-outward*(radius*1.17),heading,[6,4,4][i],[4,3,2][i],span)
	var front := Transform3D(Basis(Vector3.UP,heading),ground(center-outward*(radius*1.17)))
	if i==0:
		# Mill chimney with a stepped shoulder and two iron retaining bands.
		var stack := front.translated_local(Vector3(-9.,0,-2.))
		for course in 4:
			var width := 2.25-.25*course
			piece("brick",stack.translated_local(Vector3(0,course*4.+2.,0)),Vector3(width,4.,width),.61-.08*course)
			piece("iron",stack.translated_local(Vector3(0,course*4.+3.75,0)),Vector3(width+.04,.17,width+.04),.43)
		block(stack.translated_local(Vector3(0,8,0)),Vector3(1.7,16,1.7))
	elif i==1:
		# Torn storefront fascia, folded awning ribs and a surviving shop cornice.
		piece("wood",front.translated_local(Vector3(-2.64,3.21,.42)),Vector3(6.25,.59,.2),.42)
		for h in [2.89,3.55]:
			piece("slab",front.translated_local(Vector3(-2.64,h,.46)),Vector3(6.4,.11,.35),.85)
		for j in 7:
			var joint := front*Vector3(-5.45+j*.87,2.9,.48)
			var tip := joint+outward*rand(.76,1.48)-Vector3.UP*rand(.35,1.38)
			beam(joint,tip,.038)
			beam(tip,joint-Vector3.UP*.82,.026)
	else:
		# Bent loading bay truss and twisted diagonal webs.
		for j in 6:
			var x := -8.+j*2.5
			var heel := front*Vector3(x,4.-j*.19,.42)
			var ridge := front*Vector3(x+1.25,5.7-j*.31,.42)
			var toe := front*Vector3(x+2.5,3.81-j*.19,.42)
			beam(heel,ridge,.16)
			beam(ridge,toe,.16)
			beam(heel,toe,.23)
	var side := heading+1.59
	facade(center-Vector3.BACK.rotated(Vector3.UP,side)*radius*1.16,side,3,1,span)
	var segments := ceili(TAU*radius/2.4)
	for j in segments:
		var yaw := TAU*j/segments
		var dir := Vector3.BACK.rotated(Vector3.UP,yaw)
		var bank := grade(ground(center+dir*(radius*.97)))
		var spread := rand(.6,1.52)
		var xf := Transform3D(Basis(Vector3.UP,yaw),bank)
		block(xf.translated_local(Vector3(0,-1.65,0)),Vector3(2.73,4.,1.6))
		var deck := xf.rotated_local(Vector3.RIGHT,rand(-1.24,.35)).rotated_local(Vector3.BACK,rand(-.62,.62)).rotated_local(Vector3.UP,rand(-.61,.61))
		piece("stone",xf.translated_local(Vector3(0,-.73,0)),Vector3(3.24,2.1,2.45),rand(.27,.52),.63)
		if j%7 in [2,3]:
			continue
		piece("slab",deck,Vector3(2.35*spread,.42,rand(1.4,2.6)),rand(.45,.88),.43)
		piece("tar",deck.translated_local(Vector3(0,.24,0)),Vector3(2.14*spread,.13,1.44),.64,.57)
		if j%3==0:
			for k in 5:
				var start := deck*Vector3(k*.3-.65,.04,.68)
				var elbow := start+dir*rand(.46,.95)
				beam(start,elbow,.027)
				beam(elbow,elbow+Vector3(.16,rand(-.36,.8),.11),.026)
		if j%5==1:
			beam(bank+Vector3.UP*.43,grade(ground(center+dir*radius*.68)),.32)
	for j in int(radius*53):
		var yaw := rand(-PI,PI)
		var distance := rand(.7,1.32) if j%6 else rand(.13,1.04)
		var p := grade(ground(center+Vector3.BACK.rotated(Vector3.UP,yaw)*distance*radius))
		var size := rand(.095,.43) if j%4 else rand(.34,1.13)
		p.y -= size*.14
		var xf := Transform3D(Basis.from_euler(Vector3(rand(-1.,1.),yaw*3.,rand(-.79,.79))),p)
		piece(["brick","slab","stone","tar","stone"][j%5],xf,Vector3(size*1.43,size*.83,size),rand(.27,.89),rand(.35,.88))
