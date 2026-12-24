extends Node3D
## Disused roadside survey office. One draw per finish and one body per surface tag.
var batches := {}
var bodies := {}
var materials := {}
var rng := RandomNumberGenerator.new()
var cube := BoxMesh.new()
var cylinder := CylinderMesh.new()
var bulb := SphereMesh.new()
static var census: Callable
## The overhead run follows the bend on the north shoulder. Keep the
## poles outside the 6.6 m carriageway and its usable verge.
const POLES := [Vector2(-31,-13.2),Vector2(-9,-12.5),Vector2(13,-11.9),Vector2(35,-17.5)]

func build(terrain: DemTerrain, marker := {}) -> void:
	name = "Station07"
	position = terrain.OFFICE
	rng.seed = 31415
	cube.size = Vector3.ONE
	cylinder.radial_segments = 18
	cylinder.rings = 1
	cylinder.height = 1
	cylinder.top_radius = 1
	cylinder.bottom_radius = 1
	bulb.radial_segments = 16
	bulb.rings = 9
	_finish("wall","metal_painted","aaa99b")
	_finish("blue","metal_painted","456362")
	_finish("frame","steel","535251",0.62)
	_finish("red","metal_painted","a43d24")
	_finish("rust","rust","ceab8c",0.18)
	_finish("slab","concrete","bfbaaa")
	_finish("timber","wood","957659")
	_finish("rubber","rubber","36322e")
	_finish("bone","drywall","e6dcb9")
	_finish("amber","metal_painted","e6ac42")
	_finish("growth","tissue","9b3121")
	materials.growth.roughness = 0.42
	var lit := StandardMaterial3D.new()
	lit.emission_enabled = true
	lit.emission = Color(1.0,0.62,0.28)
	lit.emission_energy_multiplier = 3.5
	materials.light = lit
	var sign_mat := StandardMaterial3D.new()
	sign_mat.albedo_texture = load("res://assets/terrain/cove/order.jpg")
	sign_mat.roughness = 0.79
	materials.order = sign_mat
	if marker.is_empty():
		_station_finishes()
		_shell()
		_inside()
		_roadside(terrain)
		_breach()
		_equipment(terrain)
	else:
		var page := StandardMaterial3D.new()
		page.albedo_texture = load("res://assets/terrain/cove/dispatch.jpg")
		materials.dispatch = page
		_outpost(terrain,marker)
	for key in batches:
		var mi := MeshInstance3D.new()
		mi.mesh = batches[key].commit()
		if marker.is_empty() and key in ["slab","deck","panel","plaster"]:
			mi.set_meta("peds_slot",key)
		DistanceFade.settle(mi,310.0 if key != "light" else 165.0,30.0)
		add_child(mi)

func _finish(key: String, family: String, tint: String, metal := 0.0) -> void:
	var mat := StandardMaterial3D.new()
	var path := "res://assets/materials/"+family+"/"+family
	mat.albedo_texture = load(path+"_albedo.jpg")
	mat.normal_enabled = true
	mat.normal_texture = load(path+"_normal.jpg")
	mat.roughness_texture = load(path+"_orm.jpg")
	mat.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	mat.ao_enabled = true
	mat.ao_texture = mat.roughness_texture
	mat.albedo_color = Color(tint)
	mat.metallic = metal
	if key in ["amber","red"]:
		mat.detail_enabled = true
		mat.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL
		mat.detail_mask = load("res://assets/materials/shared/wear_mask.jpg")
		mat.detail_albedo = load("res://assets/materials/rust/rust_albedo.jpg")
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3.ONE*0.66
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	materials[key] = mat

func _emit(key: String, mesh: Mesh, at: Vector3, size: Vector3, basis := Basis.IDENTITY) -> void:
	if census.is_valid():
		census.call(self,key,mesh,Transform3D(basis.scaled_local(size),at),null)
	if not batches.has(key):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_material(materials[key])
		batches[key] = st
	batches[key].append_from(mesh,0,Transform3D(basis.scaled_local(size),at))

func _box(key: String, at: Vector3, size: Vector3, solid := false, turn := 0.0) -> void:
	var basis := Basis(Vector3.UP,turn)
	_emit(key,cube,at,size,basis)
	if solid:
		_solid("concrete" if key == "slab" else ("wood" if key == "timber" else "metal"),at,size,basis)

func _solid(surface: String, at: Vector3, size: Vector3, basis := Basis.IDENTITY) -> void:
	if not bodies.has(surface):
		var body := StaticBody3D.new()
		body.set_meta("surface",surface)
		add_child(body)
		bodies[surface] = body
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	col.transform = Transform3D(basis,at)
	bodies[surface].add_child(col)
func _rod(key: String, a: Vector3, b: Vector3, radius: float) -> void:
	var dir := b-a
	_emit(key,cylinder,(a+b)*0.5,Vector3(radius,dir.length(),radius),Basis(Quaternion(Vector3.UP,dir.normalized())))

func _lamp(at: Vector3, energy: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = Color(1.0,0.69,0.38)
	l.light_energy = energy
	l.omni_range = reach
	l.position = at
	l.shadow_enabled = true
	l.distance_fade_enabled = true
	l.distance_fade_begin = 33
	l.distance_fade_length = 12
	add_child(l)

func set_rain(rate: float) -> void:
	# Only the exposed standing seams and upper sheet share this finish.
	var roof: StandardMaterial3D = materials.roof
	roof.roughness = lerpf(1.,.58,rate)
	roof.albedo_color = Color("535251").lerp(Color("414347"),rate)

func _shell() -> void:
	materials.roof = materials.frame.duplicate()
	_box("slab",Vector3(0,-0.41,0),Vector3(4.95,0.8,4.14),true)
	_box("deck",Vector3(0,-0.025,0),Vector3(4.72,0.05,3.92))
	_box("slab",Vector3(-1.43,-0.29,-2.35),Vector3(1.7,0.28,0.6),true)
	# Clear 1.25 m doorway, open service hatch, broken side glazing.
	_box("plaster",Vector3(0,1.38,2),Vector3(4.8,2.76,0.15),true)
	_box("plaster",Vector3(2.4,1.38,0),Vector3(0.15,2.76,4),true)
	_box("plaster",Vector3(-2.24,1.38,-2),Vector3(0.36,2.76,0.15),true)
	_box("plaster",Vector3(-1.43,2.51,-2),Vector3(1.26,0.5,0.15),true)
	_box("panel",Vector3(0.8,0.52,-2),Vector3(3.2,1.04,0.15),true)
	_box("plaster",Vector3(0.8,2.52,-2),Vector3(3.2,0.48,0.15),true)
	_box("panel",Vector3(-2.4,0.52,0),Vector3(0.15,1.04,4),true)
	_box("plaster",Vector3(-2.4,2.52,0),Vector3(0.15,0.48,4),true)
	for z in [-1.71,1.71]:
		_box("plaster",Vector3(-2.4,1.66,z),Vector3(0.15,1.24,0.58),true)
	for x in [-0.71,0.32,1.35,2.32]:
		_box("frame",Vector3(x,1.66,-2),Vector3(0.085,1.28,0.17),true)
	for z in [-1.42,-0.48,0.48,1.42]:
		_box("frame",Vector3(-2.4,1.66,z),Vector3(0.17,1.28,0.075),true)
	for y in [1.04,2.28]:
		_box("frame",Vector3(-2.4,y,0),Vector3(0.28,0.07,4.1))
		_box("frame",Vector3(0.81,y,-2),Vector3(3.24,0.07,0.28))
	for x in [-2.4,2.4]:
		for z in [-2,2]:
			_box("rust",Vector3(x,1.36,z),Vector3(0.19,2.8,0.19),true)
		_box("frame",Vector3(x,0.11,0),Vector3(0.18,0.19,4.1))
	# Sheet seams, flashings and roof ribs.
	for i in 25:
		_box("panel",Vector3(-2.49,0.51,-1.92+i*0.16),Vector3(0.04,0.95,0.036))
	for i in 20:
		_box("panel",Vector3(-0.72+i*0.16,0.51,-2.09),Vector3(0.04,0.95,0.04))
	_box("plaster",Vector3(0,2.8,0),Vector3(5.1,0.16,4.28),true)
	_box("roof",Vector3(0,2.96,-0.23),Vector3(5.83,0.18,5.22),true)
	_box("rust",Vector3(0,2.94,-2.85),Vector3(5.87,0.13,0.065))
	for i in 21:
		_box("roof",Vector3(i*0.28-2.8,3.07,-0.22),Vector3(0.036,0.065,5.15))
	_box("panel",Vector3(-0.74,1.1,-1.43),Vector3(0.09,2.2,1.11),true)
	for y in [0.126,1.12,2.112]:
		_rod("steel",Vector3(-0.787,y-0.067,-1.929),Vector3(-0.787,y+0.067,-1.929),0.024)
	_box("steel",Vector3(-0.791,0.135,-1.43),Vector3(0.019,0.24,1.099))
	_box("frame",Vector3(-0.797,1.019,-1.025),Vector3(0.026,0.222,0.116))
	for y in [0.28,1.92]:
		_box("frame",Vector3(-0.8,y,-1.43),Vector3(0.04,0.08,1.07))
	_rod("frame",Vector3(-0.88,1,-1.03),Vector3(-0.64,1,-1.03),0.044)
	_rod("alloy",Vector3(-0.877,1,-1.03),Vector3(-0.877,1,-1.194),0.021)
	_box("frame",Vector3(0,2.78,-2.53),Vector3(1.55,0.16,0.23))
	_box("light",Vector3(0,2.68,-2.53),Vector3(1.39,0.05,0.15))
	_lamp(Vector3(0,2.48,-2.53),3.4,5.0)

func _inside() -> void:
	_box("frame",Vector3(-0.5,2.68,0.31),Vector3(0.26,0.09,1.19))
	_box("light",Vector3(-0.5,2.62,0.31),Vector3(0.18,0.045,1.13))
	_lamp(Vector3(-0.5,2.42,0.31),0.82,3.4)
	_lamp(Vector3(1.6,1.32,0.35),1.65,2.6)
	_solid("wood",Vector3(1.8,0.81,0),Vector3(0.98,0.09,2.97))
	for z in [-1.23,1.23]:
		_solid("metal",Vector3(1.81,0.39,z),Vector3(0.77,0.78,0.49))
	for x in [-0.25,0.35,0.95]:
		_solid("metal",Vector3(x,1,1.6),Vector3(0.58,2,0.53))

	var office: Node3D = preload("res://assets/terrain/cove/station.glb").instantiate()
	office.name = "DispatchOffice"
	add_child(office)
	for mi: MeshInstance3D in office.find_children("*","MeshInstance3D",true,false):
		DistanceFade.settle(mi,125.0 if mi.name == &"shell" else 46.0,14.0 if mi.name == &"shell" else 8.0)
		if mi.name == &"shade":
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
			continue
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for slot in mi.mesh.get_surface_count():
			var key := mi.mesh.surface_get_material(slot).resource_name
			mi.set_surface_override_material(slot,materials[key])

	# Keep the breach stream at its original position after replacing the random sheets.
	for i in 30:
		rng.randf()

func _station_finishes() -> void:
	# Only this building gets clean interior finishes. Outposts retain the original set.
	_finish("plaster","drywall","eee8d4")
	_finish("panel","metal_painted","648480")
	_finish("deck","wood","ac937d")
	_finish("trim","metal_painted","999e92")
	_finish("enamel","metal_painted","49625e")
	_finish("sage","metal_painted","80a39b")
	_finish("black","plastic_moulded","383d3e")
	_finish("cloth","fabric_canvas","697464")
	_finish("walnut","wood","ca9465")
	_finish("edge","wood","8d5739")
	_finish("cork","fabric","b77f51")
	_finish("alloy","stainless_brushed","ecece0",0.78)
	_finish("paper","drywall","fff4d7")
	materials.steel = materials.frame
	materials.led = materials.light
	materials.plaster.albedo_color = Color(1.325,1.292,1.18)
	materials.deck.uv1_scale = Vector3.ONE*0.92
	for key in ["walnut","edge","cork","cloth"]:
		materials[key].uv1_triplanar = false
		materials[key].uv1_scale = Vector3(1.1,1.1,1)
	var ink := StandardMaterial3D.new()
	ink.albedo_texture = preload("res://assets/terrain/cove/station_print.png")
	ink.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	ink.roughness = 0.83
	materials.print = ink
	materials.stain = ink.duplicate()
	materials.stain.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

func _fixture(key: String,p: Vector3) -> void:
	if not materials.has("sitework"):
		materials.sitework = preload("res://scripts/world/terrain/cove_fittings.gd").acquire("sitework")
	var part := MeshInstance3D.new()
	part.mesh = materials.sitework.meshes[key]
	part.position = p
	DistanceFade.settle(part,86,10)
	add_child(part)
	if census.is_valid():
		census.call(self,"sitework/"+key,part.mesh,part.transform,null)

func _roadside(terrain: DemTerrain) -> void:
	# Deliberate stagger leaves a continuous driveable lane.
	for data in [[-7.0,-4.9,0.17],[-1.0,-9.1,-0.16],[3.1,-4.65,0.11]]:
		var p := Vector3(data[0],0,data[1])
		var w := position+p
		p.y = terrain.height_at(w.x,w.z)+DemTerrain.PAVED_LIFT-position.y
		var a: float = data[2]
		_box("slab",p+Vector3.UP*0.14,Vector3(2.83,0.35,0.68),true,a)
		_box("slab",p+Vector3.UP*0.55,Vector3(2.81,0.63,0.32),true,a)
		for i in 5:
			var off := Basis(Vector3.UP,a)*Vector3(-1.16+0.58*i,0.69,0)
			_box("red" if i%2==0 else "bone",p+off,Vector3(0.52,0.28,0.34),false,a)
	# Sign facing approaching traffic.
	var sign_at := Vector3(-5.42,1.28,-3.05)
	var yaw := -2.0
	var face := Basis(Vector3.UP,yaw)
	for side in [-0.86,0.86]:
		_box("rust",sign_at+face*Vector3(side,-0.82,0),Vector3(0.075,2.43,0.075),true,yaw)
	_box("frame",sign_at,Vector3(2.46,0.8,0.088),true,yaw)
	var panel := QuadMesh.new()
	panel.size = Vector2(2.39,0.74)
	_emit("order",panel,sign_at+face.z*0.05,Vector3.ONE,face)
	var previous := Vector3.ZERO
	for offset: Vector2 in POLES:
		var p := Vector3(offset.x,0,offset.y)
		p.y = terrain.height_at(position.x+p.x,position.z+p.z)-position.y
		_box("timber",p+Vector3.UP*3.98,Vector3(0.24,8.4,0.24),true)
		_box("frame",p+Vector3.UP*7.67,Vector3(0.15,0.15,2.31))
		for z in [-0.93,0.93]:
			_fixture("porcelain",p+Vector3(0,7.739,z))
			_rod("frame",p+Vector3.UP*7.04,p+Vector3(0,7.65,z),0.031)
			if previous != Vector3.ZERO:
				var last := previous+Vector3(0,7.94,z)
				for i in range(1,13):
					var t := i/12.0
					var pt := previous.lerp(p,t)+Vector3(0,7.94-sin(t*PI)*0.83,z)
					_rod("rubber",last,pt,0.022)
					last = pt
		previous = p

func _breach() -> void:
	# Split sample drum. The growth follows the wall joint into the sill.
	var drum := Vector3(-2.99,-0.32,-1.37)
	_rod("amber",drum,drum+Vector3.UP*0.93,0.33)
	_box("rubber",drum+Vector3.UP*0.47,Vector3(0.45,0.9,0.45),true)
	for h in [0.06,0.33,0.64,0.91]:
		_rod("rust",drum+Vector3.UP*h,drum+Vector3.UP*(h+0.035),0.35)
	_rod("rubber",drum+Vector3.UP*0.941,drum+Vector3.UP*0.951,0.301)
	_rod("amber",drum+Vector3(-0.102,0.951,0),drum+Vector3(-0.145,0.996,0),0.192)
	_rod("frame",drum+Vector3(-0.192,0.951,0.056),drum+Vector3(-0.206,1.067,0.055),0.045)
	_box("bone",drum+Vector3(-0.33,0.5,0),Vector3(0.015,0.14,0.16))
	_box("red",drum+Vector3(-0.341,0.553,0),Vector3(0.011,0.032,0.156))
	for i in 16:
		var p := drum+Vector3.UP*0.93
		var target := Vector3(-2.53,rng.randf_range(-0.18,1.29),rng.randf_range(-1.99,0.72))
		for j in 9:
			var q := p.lerp(target,1.0/(9-j))+Vector3(0,rng.randf_range(-0.073,0.073),rng.randf_range(-0.08,0.08))
			_rod("growth",p,q,0.051-j*0.005)
			if j < 3:
				_emit("growth",bulb,q,Vector3.ONE*rng.randf_range(0.08,0.21))
			p = q

func _prop(asset: String, p: Vector3, yaw: float) -> void:
	var item: Node3D = load("res://assets/realism_props/"+asset+".glb").instantiate()
	item.position = p
	item.rotation.y = yaw
	add_child(item)
	if not materials.has("copy_library"):
		materials.copy_library = preload("res://scripts/world/terrain/cove_fittings.gd").acquire("valley_props")
	# Each of these eight source GLBs has one visual Body child.
	var body := item.find_child("Body",true,false) as MeshInstance3D
	var replacement: Array = materials.copy_library.fit(asset,body.get_aabb())
	body.mesh = replacement[0]
	body.transform *= replacement[1]
	if census.is_valid():
		var parts := []
		for mi: MeshInstance3D in item.find_children("*","MeshInstance3D",true,false):
			parts.append([mi.mesh,item.global_transform.affine_inverse()*mi.global_transform])
		census.call(self,"res://assets/realism_props/"+asset+".glb",parts,item.transform,false)
	for mi: MeshInstance3D in item.find_children("*","MeshInstance3D",true,false):
		DistanceFade.settle(mi,46.0,8.0)

func _equipment(terrain: DemTerrain) -> void:
	_prop("chipped_ceramic_mug",Vector3(1.67,0.855,0.89),-0.72)
	_prop("specimen_bag_tray",Vector3(2.01,0.855,1.14),1.7)
	_prop("dry_bag",Vector3(0.86,0,0.85),1.15)
	_prop("tackle_box",Vector3(1.72,0,-0.7),-1.43)
	_prop("folded_camp_chair",Vector3(0.2,0,1.2),0.15)
	_prop("coiled_extension_cord",Vector3(1.12,0,-0.65),0.24)
	_prop("work_light_tripod",Vector3(2.93,-0.29,-2.1),2.7)
	_prop("collapsed_plastic_bin",Vector3(-2.91,-0.32,-2.1),0.6)
	# Utility conduit, junction box and interrupted mesh fencing.
	_box("frame",Vector3(-2.61,1.46,1.66),Vector3(0.24,0.69,0.42))
	_box("wall",Vector3(-2.75,1.46,1.66),Vector3(0.05,0.61,0.39))
	for z in [1.59,1.72]:
		_rod("rust",Vector3(-2.58,0,z),Vector3(-2.58,2.78,z),0.027)
	for i in 3:
		var x := 3.4+2.52*i
		var y := terrain.height_at(position.x+x,position.z-2.9)-position.y
		var p := Vector3(x,y,-2.9)
		_box("frame",p+Vector3.UP,Vector3(0.08,2.3,0.08),true)
		_box("trim",p+Vector3.UP*2.132,Vector3(0.108,0.056,0.108))
		for h in [0.097,1.86]:
			_box("steel",p+Vector3.UP*h,Vector3(0.104,0.079,0.102))
		if i == 2:
			break
		for h in [0.09,1.87,2.06]:
			_rod("frame",p+Vector3.UP*h,p+Vector3(2.52,h,0),0.022)
		for j in 19:
			var off := p+Vector3(j*0.14,0.1,0)
			_rod("frame",off,off+Vector3.UP*1.77,0.006)
		for j in 12:
			var off := p+Vector3(0,0.18+j*0.14,0)
			_rod("frame",off,off+Vector3.RIGHT*2.52,0.006)
		var panel := StaticBody3D.new()
		panel.set_meta("surface","metal")
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(2.52,1.91,0.035)
		col.shape = shape
		col.position = p+Vector3(1.26,0.95,0)
		panel.add_child(col)
		add_child(panel)

## A common survey network with a different job at each insertion. Leave the centreline clear.
func _outpost(terrain: DemTerrain, marker: Dictionary) -> void:
	name = "Survey_"+marker.id
	rotation.y = deg_to_rad(marker.yaw)
	position = marker.pos+transform.basis*Vector3(-3.4,0,-4.9)
	position.y = terrain.height_at(position.x,position.z)
	_box("timber",Vector3(0,0.85,0),Vector3(0.17,2.48,0.17),true)
	_box("red",Vector3(0,1.89,0),Vector3(0.18,0.14,0.18))
	# The repeater lid sits above the other boxes. Hang its dispatch
	# above the lid so the lower line can be read from the insertion.
	var notice_y := 1.682 if marker.id=="woodlands_northwest" else 1.43
	_box("frame",Vector3(0,notice_y,0.12),Vector3(0.5,0.64,0.07),true)
	_fixture("shoe",Vector3.ZERO)
	for s in [-1,1]:
		_box("bone",Vector3(0,notice_y+s*0.294,0.155),Vector3(0.47,0.022,0.029))
		_box("bone",Vector3(s*0.23,notice_y,0.155),Vector3(0.022,0.589,0.029))
		for t in [-1,1]:
			var pin := Vector3(0.228*t,notice_y+s*0.293,0.161)
			_rod("frame",pin,pin+Vector3.BACK*0.016,0.009)
	var notice := QuadMesh.new()
	notice.size = Vector2(0.42,0.56)
	_emit("dispatch",notice,Vector3(0,notice_y,0.161),Vector3.ONE)
	match marker.id:
		"woodlands_northwest":
			# Battery repeater and whip antenna.
			_box("blue",Vector3(-0.49,0.74,0),Vector3(0.82,1.03,0.52),true)
			_box("rubber",Vector3(-0.49,0.748,0.259),Vector3(0.764,0.961,0.02))
			_box("blue",Vector3(-0.49,0.748,0.269),Vector3(0.734,0.92,0.025))
			for x in [-0.81,-0.171]:
				_box("frame",Vector3(x,0.105,0),Vector3(0.063,0.267,0.434))
			for h in [0.369,1.036]:
				_rod("frame",Vector3(-0.855,h,0.291),Vector3(-0.855,h+0.107,0.291),0.017)
			_rod("bone",Vector3(-0.216,0.639,0.303),Vector3(-0.216,0.792,0.303),0.019)
			_rod("frame",Vector3(-0.441,1.297,0),Vector3(-0.441,1.475,0),0.076)
			_box("frame",Vector3(-0.49,1.29,0),Vector3(0.9,0.08,0.6))
			for i in 6:
				_box("rubber",Vector3(-0.57,0.68+0.06*i,0.29),Vector3(0.47,0.024,0.04))
			_rod("frame",Vector3(-0.44,1.3,0),Vector3(-0.44,4.95,0),0.04)
			for i in 4:
				_rod("frame",Vector3(-1,3.8+i*0.28,0),Vector3(0.12,3.8+i*0.28,0),0.015)
			_box("light",Vector3(-0.22,1.1,0.29),Vector3(0.055,0.038,0.028))
		"woodlands_northeast":
			# Ridge weather vane and anemometer.
			_rod("frame",Vector3.UP*2.02,Vector3.UP*5.9,0.061)
			for y in [2.067,3.17,4.72,5.806]:
				_rod("rubber",Vector3.UP*y,Vector3.UP*(y+0.092),0.082)
			_rod("frame",Vector3(0,2.09,0),Vector3(0.079,2.46,0),0.026)
			_rod("amber",Vector3(-0.55,4.8,0),Vector3(0.69,4.8,0),0.034)
			_box("red",Vector3(-0.48,4.8,0),Vector3(0.38,0.27,0.04))
			for i in 3:
				var pt := Vector3.UP*5.86+Vector3.RIGHT.rotated(Vector3.UP,i*TAU/3)*0.43
				_rod("frame",Vector3.UP*5.86,pt,0.016)
				_emit("bone",bulb,pt,Vector3(0.16,0.1,0.16))
		"woodlands_southeast":
			_sample_bench(terrain)
		"woodlands_southwest":
			_rod("frame",Vector3.UP*1.97,Vector3.UP*2.48,0.037)
			_box("amber",Vector3(0,2.5,0),Vector3(0.57,0.29,0.21))
			_fixture("lit_frame",Vector3(0,2.5,0.026))
			_rod("rubber",Vector3(0,2.43,-0.103),Vector3(0,1.669,-0.122),0.016)
			_rod("rubber",Vector3(0,1.669,-0.122),Vector3(0.045,0.04,-0.084),0.016)
			_box("light",Vector3(0,2.5,0.11),Vector3(0.47,0.22,0.032))
			_lamp(Vector3(0,2.41,0.37),2.0,5.0)
			_prop("coiled_extension_cord",Vector3(0.25,0.035,0),0.72)

# Keep the sample tray and case on the downhill side of the marker. The
# ground rises through the opposite end of a level 1.21 m work surface.
func _sample_bench(terrain: DemTerrain) -> void:
	var worktop := transform*Vector3(.789,0,0)
	terrain.reserve_plot(Rect2(Vector2(worktop.x,worktop.z),Vector2.ZERO).grow(1.37))
	_box("blue",Vector3(.789,.736,0),Vector3(1.21,.048,.66),true)
	for z in [-.301,.301]:
		_box("frame",Vector3(.789,.69,z),Vector3(1.195,.066,.042))
		_box("bone",Vector3(.789,.741,z*1.095),Vector3(1.21,.019,.011))
		for x in [.266,1.312]:
			var p := Vector3(x,0,z*.84)
			var world := transform*p
			var base := terrain.height_at(world.x,world.z)-position.y
			var height := .684-base+.096
			_box("frame",p+Vector3.UP*(.684-height*.5),Vector3(.061,height,.061),true)
			_box("rust",p+Vector3.UP*base,Vector3(.119,.032,.121))
			_rod("bone",Vector3(x,.691,z),Vector3(x,.691,z*1.104),.013)
			_rod("frame",p+Vector3.UP*.387,Vector3(lerpf(x,.789,.52),.694,p.z),.017)
	_prop("specimen_bag_tray",Vector3(.51,.76,0),-.12)
	_prop("tackle_box",Vector3(1.065,.76,-.032),-.12)
