extends RefCounted
## West End only. Shells and their retail cells have independent lifetimes.
## No pickup IDs, search proxies or gameplay state on these meshes.
const History := preload("res://scripts/world/puas/city_history.gd")
const Library := preload("cove_fittings.gd")
const STEEL := "pbr_steel_dark@aged"
const RUST := "pbr_metal_painted_grey@rusted"
const OAK := "pbr_wood_oak@weathered"
const LIME := "pbr_drywall_white@aged"
const PAINT := "pbr_metal_painted_white@aged"
var banks := {}
var cold := {}
var stains: ShaderMaterial
var deane: Dictionary
var market_kit: Dictionary


func _mesh(key: String) -> Mesh:
	if "/" not in key:
		return History.prop(key)
	var bank := key.get_slice("/",0)
	if not banks.has(bank):
		banks[bank] = Library.acquire(bank)
	return banks[bank].meshes[key.get_slice("/",1)]


func _part(host: Node3D, mesh: Mesh, at: Vector3, basis: Basis, reach := 44.) -> MeshInstance3D:
	var item := MeshInstance3D.new()
	item.mesh = mesh
	item.transform = Transform3D(basis,at-basis*Vector3.UP*mesh.get_aabb().position.y)
	DistanceFade.settle(item,reach,6.)
	host.add_child(item)
	return item


func _place(host: Node3D, key: String, x: float, z: float, yaw: float, y := .001) -> void:
	_part(host,_mesh(key),Vector3(x,y,z),Basis(Vector3.UP,deg_to_rad(yaw)))


func blackout(host: Node3D, market := false) -> void:
	# Run before access readers are attached. Their power is independent.
	for lamp: Light3D in host.find_children("*","Light3D",true,false):
		lamp.visible = false
	for item: GeometryInstance3D in host.find_children("*","GeometryInstance3D",true,false):
		var mesh: Mesh
		if item is MeshInstance3D:
			mesh = item.mesh
		elif item is MultiMeshInstance3D and item.multimesh:
			mesh = item.multimesh.mesh
		if not mesh:
			continue
		for i in mesh.get_surface_count():
			var mat: Material = item.get_active_material(i) if item is MeshInstance3D else mesh.surface_get_material(i)
			# The stock contact shader is unique to each installed run.
			if market and mat is ShaderMaterial and mat.shader == preload("res://shaders/cove_shelf.gdshader"):
				mat.set_shader_parameter("sheltered",true)
			# The desk shade and range hood share a palette shader. Hiding
			# their lights alone leaves a bright luminous face after dark.
			if market and item is MeshInstance3D and mat == Mats.still("light_warm"):
				if not cold.has(mat):
					var lens: ShaderMaterial = mat.duplicate()
					lens.set_shader_parameter("emission_energy",0.)
					lens.set_shader_parameter("albedo",Color("b4b0a0"))
					cold[mat] = lens
				item.set_surface_override_material(i,cold[mat])
				continue
			if not mat is BaseMaterial3D or not mat.emission_enabled:
				continue
			if not cold.has(mat):
				var off: BaseMaterial3D = mat.duplicate()
				off.emission_enabled = false
				off.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
				off.albedo_color *= Color(.64,.66,.67)
				cold[mat] = off
			if item is MeshInstance3D:
				item.set_surface_override_material(i,cold[mat])
			elif mesh.get_surface_count()==1:
				item.material_override = cold[mat]
			else:
				if item.multimesh.mesh == mesh:
					item.multimesh.mesh = mesh.duplicate()
				item.multimesh.mesh.surface_set_material(i,cold[mat])


func _wear(layer: Node3D, patches: Array) -> void:
	if not stains:
		stains = ShaderMaterial.new()
		stains.shader = preload("res://shaders/cove_residue.gdshader")
		stains.set_shader_parameter("wear",preload("res://assets/materials/shared/wear_mask.jpg"))
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in patches:
		for uv: Vector2 in [Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.ZERO,Vector2.ONE,Vector2.DOWN]:
			var offset := Vector3((uv.x-.5)*p[2],0.,(uv.y-.5)*p[3])
			surface.set_uv(uv)
			surface.set_normal(Vector3.UP)
			surface.add_vertex(Vector3(p[0],.003,p[1])+offset.rotated(Vector3.UP,deg_to_rad(p[4])))
	var part := _part(layer,surface.commit(),Vector3.UP*.003,Basis.IDENTITY,26.)
	part.material_override = stains
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _ceiling(kit: MeshKit) -> void:
	# A 2 by 4 ft suspended grid below the old beams. The corner above
	# the displaced checkout tray has lost two tiles and a cross tee.
	var y := 3.61
	for i in 12:
		var x := -6.846+i*1.244
		kit.box(PAINT,Vector3(x,y,-5.05),Vector3(.027,.036,9.48))
		for j in [2,7,12]:
			kit.tube(STEEL,Vector3(x,y,-.31-j*.632),Vector3(x,4.05,-.31-j*.632),.004,.004,6)
		if i==11:
			break
		for j in 15:
			var z := -.31-j*.632
			var lost := i==8 and j in [5,6]
			if not lost:
				kit.box(PAINT,Vector3(x+.622,y,z),Vector3(1.238,.027,.023))
			if lost:
				continue
			if [i,j] in [[2,6],[7,11],[5,2]]:
				var center := Vector3(x+.622,y+.009,z-.316)
				kit.box(STEEL,center,Vector3(1.22,.027,.61))
				for k in 17:
					kit.box(RUST,center+Vector3(0,-.029,(k-8)*.034),Vector3(1.184,.027,.016),0.,Vector3(32,0,0))
			else:
				kit.box(LIME,Vector3(x+.622,y+.022,z-.316),Vector3(1.233,.029,.619))
	kit.tube(RUST,Vector3(3.16,y,-3.47),Vector3(4.28,3.09,-3.52),.014,.014,8)
	for k in 12:
		var a := k/12.
		var b := (k+1)/12.
		kit.tube(STEEL,Vector3(3.39+a*.76,3.71-sin(a*PI)*.53,-3.94),
			Vector3(3.39+b*.76,3.71-sin(b*PI)*.53,-3.94),.01,.01,8)


func retail(layer: Node3D, p: Dictionary) -> void:
	blackout(layer,p.id=="main_1801")
	if p.id!="main_1801":
		return
	var kit := MeshKit.new()
	_ceiling(kit)
	# The last basket return is stranded against the glazed corner.
	# Leave the open entrance and both sides of the till unobstructed.
	_part(layer,market_kit.cart,Vector3(5.43,.008,-1.57),Basis(Vector3.UP,1.24),38.)
	_part(layer,market_kit.baskets,Vector3(2.86,.008,-.99),Basis(Vector3.UP,-.19),31.)
	_end_rack(kit)
	_headers(layer,kit)
	# Rubber runner, fluted tread and two worn end bindings.
	kit.box("rubber",Vector3(1.15,.008,-.99),Vector3(1.72,.014,1.13),.006)
	for i in 32:
		kit.box("rubber",Vector3(1.15,.016,-.49-i*.032),Vector3(1.63,.004,.013))
	# Open cash tray on the operator's side. No duplicate register or loot.
	kit.box(STEEL,Vector3(4.57,1.011,-4.11),Vector3(.42,.05,.34),.012)
	for i in 6:
		kit.box(RUST,Vector3(4.37+i*.08,1.054,-4.11),Vector3(.008,.046,.32),.003)
	for side in [-1,1]:
		kit.box(STEEL,Vector3(4.57,1.053,-4.11+side*.16),Vector3(.41,.055,.011),.003)
	for i in 8:
		kit.box("pbr_paper_offwhite@aged",Vector3(4.11+.075*(i%4),.987+i*.0006,-3.43-.19*floorf(i/4.)),
			Vector3(.075,.001,.185),0.,Vector3(0,i*31,0))
	layer.add_child(kit.build_instance())
	_place(layer,"fallen_ceiling_panels",3.15,-3.72,18.)
	_place(layer,"broken_drywall_chunks",3.03,-4.51,-31.)
	_place(layer,"plaster_dust_wall_drift",3.69,-5.11,83.)
	_place(layer,"papers_caught_against_obstacles",4.45,-2.06,3.)
	_place(layer,"loose_shelf_bracket",1.26,-3.27,-21.)
	_place(layer,"torn_cardboard_packaging",-1.52,-5.15,77.)
	_place(layer,"market/orchard",-3.87,-1.02,9.)
	_place(layer,"market/orchard",-3.82,-1.02,2.,.317)
	_place(layer,"broken_produce_crate",-3.07,-.95,-23.)
	_place(layer,"fallen_leaf_drift",2.24,-.6,-28.)
	_place(layer,"folded_burlap_sack",6.15,-13.87,-15.)
	_place(layer,"torn_cardboard_packaging",5.32,-13.65,6.)
	_place(layer,"flattened_drink_carrier",-.09,-13.73,10.)
	_place(layer,"papers_caught_against_obstacles",-6.34,-11.35,79.)
	_wear(layer,[[1.12,-1.62,2.46,2.17,13],[.76,-2.42,.82,1.55,-17],
		[3.4,-4.28,2.12,3.67,9],[-1.29,-5.24,1.88,2.23,28],
		[-3.14,-4.9,1.5,5.25,1],[6.1,-12.26,2.2,1.45,7],[4.54,-12.11,2.39,1.23,-19],
		[-2.57,-12.16,1.74,3.08,0],[-5.68,-12.82,2.11,2.39,9]])


# Sample the installed pavement, including its crown and crossfall. The
# apron and sidewalk lie above the cut terrain, especially at Deane.
func _bearing(host: Node3D, ground: DemTerrain, x: float, z: float, yaw: float) -> Transform3D:
	var world := host.to_global(Vector3(x,0.,z))
	world.y = ground.height_at(world.x,world.z)
	var query := PhysicsRayQueryParameters3D.create(world+Vector3.UP*.66,world-Vector3.UP*.8,1)
	var hit := host.get_world_3d().direct_space_state.intersect_ray(query)
	var normal := Vector3.UP
	if hit and hit.normal.y>.92:
		world = hit.position
		normal = hit.normal
	var tilt := Basis(Quaternion(Vector3.UP,host.global_basis.inverse()*normal))
	return Transform3D(tilt*Basis(Vector3.UP,deg_to_rad(yaw)),host.to_local(world))


func _stand() -> Mesh:
	var m := MeshKit.new()
	# Pine produce bench with folding trestles, rear stops and steel ties.
	for x in [-1.19,0.,1.19]:
		for s in [-1.,1.]:
			m.box(OAK,Vector3(x,.412,s*.254),Vector3(.087,.846,.077),.006,Vector3(-s*10.,0,0))
			m.box(STEEL,Vector3(x,.068,s*.313),Vector3(.096,.095,.087),.005,Vector3(-s*10.,0,0))
		m.box(OAK,Vector3(x,.29,0.),Vector3(.071,.085,.672),.004)
		m.box(OAK,Vector3(x,.802,0.),Vector3(.099,.074,.78),.005)
		m.tube(STEEL,Vector3(x,.23,.299),Vector3(x-signf(x)*.59,.777,.199),.013,.013,10)
	for j in 5:
		m.box(OAK,Vector3(0.,.854,(j-2)*.159),Vector3(2.87,.032,.154),.004)
	m.box(OAK,Vector3(0.,.898,-.381),Vector3(2.87,.145,.037),.003)
	m.box("pbr_metal_painted_green@aged",Vector3(0.,.817,.389),Vector3(2.87,.119,.042),.006)
	for x in [-1.23,-.45,.34,1.09]:
		m.box(STEEL,Vector3(x,.833,.414),Vector3(.18,.096,.01),.002)
		m.box("pbr_paper_offwhite@aged",Vector3(x,.833,.421),Vector3(.168,.078,.003))
	return m.build()


func _market(host: Node3D, ground: DemTerrain) -> void:
	var frame: Transform3D = deane.produce
	_blade(host)
	_part(host,_stand(),frame.origin,frame.basis,75.)
	for slot in [[-1.04,3.,0.],[-.32,-6.,0.],[.43,7.,0.],[.45,-3.,.316]]:
		var box := frame*Transform3D(Basis(Vector3.UP,deg_to_rad(slot[1])),Vector3(slot[0],.872+slot[2],0))
		_part(host,_mesh("market/orchard"),box.origin,box.basis)
	# A boarded end light behind the cashier. Secure boards into the
	# mullions, leaving the corner, doors and operable glazing clear.
	var m := MeshKit.new()
	for board in [[.89,1.5],[1.21,-3.6],[1.68,5.],[2.11,-2.]]:
		m.push_at(Vector3(7.277,board[0],-7.39),Vector3(board[1],0,0))
		m.box(OAK,Vector3.ZERO,Vector3(.046,.201,3.58),.006)
		for end in [-1.66,1.66]:
			for off in [-.061,.061]:
				m.tube(STEEL,Vector3(.023,off,end),Vector3(.029,off,end),.011,.011,10)
		m.pop()
	# The old swing-out canopy has torn away above the stall. A remaining
	# cloth skirt, sprung arm and loose tension line hang from the returns.
	for x in [-4.98,-2.14]:
		m.tube(STEEL,Vector3(x,2.15,.07),Vector3(x,2.89,1.44),.025,.024,14)
		m.tube(STEEL,Vector3(x,2.15,.07),Vector3(x,3.09,.07),.027,.027,12)
		m.tube(STEEL,Vector3(x,2.88,1.43),Vector3(x,3.13,.12),.018,.018,12)
	m.tube(STEEL,Vector3(-4.98,2.89,1.44),Vector3(-2.14,2.89,1.44),.027,.027,14)
	for i in 16:
		var a := float(i)/16.
		var b := float(i+1)/16.
		m.tube(STEEL,Vector3(-4.98+2.84*a,2.89-.55*sin(a*PI),1.45),
			Vector3(-4.98+2.84*b,2.89-.55*sin(b*PI),1.45),.007,.007,8)
	var frame_mesh := m.build_instance()
	DistanceFade.settle(frame_mesh,88.,9.)
	host.add_child(frame_mesh)
	for entry in [
			["torn_cardboard_packaging",8.32,-10.55,4.],["torn_refuse_sack",7.74,-15.12,23.],
			["collapsed_plastic_bin",7.63,-15.86,-4.],["broken_produce_crate",-1.55,.62,10.],
			["folded_burlap_sack",-4.27,1.5,23.],["fallen_leaf_drift",-1.28,1.31,-23.],
			["fallen_leaf_drift",4.41,.41,-11.],["papers_caught_against_obstacles",2.99,.45,4.]]:
		var at := _bearing(host,ground,entry[1],entry[2],entry[3])
		_part(host,_mesh(entry[0]),at.origin,at.basis)
	var stack: Transform3D = deane.returns
	_part(host,_mesh("valley_props/pallet_stack"),stack.origin,stack.basis)
	var scene := preload("res://assets/terrain/cove/market/plastic_crate_02/plastic_crate_02.gltf").instantiate()
	var crate: Mesh = scene.find_children("*","MeshInstance3D")[0].mesh
	scene.free()
	for i in 4:
		_part(host,crate,stack*Vector3(-.31,.701+i*.254,.07),stack.basis)
	_part(host,crate,stack*Vector3(.27,.701,-.19),stack.basis)
	_part(host,_mesh("market/orchard"),stack*Vector3(.24,.701,.26),stack.basis)


func frontages(group: Dictionary,ground: DemTerrain,details: RefCounted) -> void:
	for key: String in group:
		var host: Node3D = group[key].host
		if key=="main_1801":
			_market(host,ground)
			_verges(ground,details)
		# Leaves and volunteer plants collect on the disturbed margins of
		# individual tree wells, against basket feet and around downspouts.
		var rng := RandomNumberGenerator.new()
		rng.seed = key.hash()
		for row: Dictionary in group[key].plan.get("streetscape",[]):
			if row.kind not in ["forked_maple","pasture_maple","bin","hydrant","lamp"]:
				continue
			var tree: bool = row.kind.ends_with("maple")
			if not tree and row.kind!="bin" and rng.randf()<.5:
				continue
			var a := Vector3(row.at[0],row.at[1],row.at[2])
			for i in (10 if tree else 4):
				var angle := rng.randf()*TAU
				var offset := Vector3.FORWARD.rotated(Vector3.UP,angle)*rng.randf_range(.28,.85)
				var plant := tree and i<6
				var mesh: Mesh = ground._plants.meshes["nettle1" if i%3==0 else "tuft0"] if plant else details._dry_leaves()
				if row.kind=="bin" and i==0:
					mesh = _mesh("torn_refuse_sack")
				elif i==1 and row.kind=="bin":
					mesh = _mesh("papers_caught_against_obstacles")
				var at := _bearing(host,ground,a.x+offset.x,a.z+offset.z,rad_to_deg(angle))
				details._queue(mesh,host.to_global(at.origin)+Vector3.UP*(-.032 if plant else .005),
					host.global_basis*at.basis,rng.randf_range(.77,1.34))
	if group:
		details._publish(group.values()[0].host.get_parent())


func _word(host: Node3D, words: String, frame: Transform3D, width: float, finish: String) -> void:
	var type := TextMesh.new()
	type.font = preload("res://assets/ui/type/chakrapetch/ChakraPetch-Bold.ttf")
	type.font_size = 96
	type.text = words
	type.depth = .009
	type.pixel_size = minf(.0044,width/type.font.get_string_size(words,HORIZONTAL_ALIGNMENT_LEFT,-1,96).x)
	type.material = PbrLib.get_mat(finish,PbrLib.Mapping.OBJECT)
	var part := MeshInstance3D.new()
	part.mesh = type
	part.transform = frame
	DistanceFade.settle(part,82.,9.)
	host.add_child(part)


func _blade(host: Node3D) -> void:
	# Project from the masonry band at the rounded corner. The two enamel
	# skins share a folded rim. The tube housings have no live circuit.
	var red := "pbr_metal_painted_red@damaged"
	var frame := Transform3D(Basis(Vector3.UP,-PI*.25),Vector3(6.29,4.47,.34))
	var m := MeshKit.new()
	m.push(frame)
	for y in [-1.05,1.05]:
		m.box(RUST,Vector3(-.79,y,0),Vector3(.52,.32,.38),.016)
		m.box(STEEL,Vector3(-.24,y,0),Vector3(1.39,.084,.11),.008)
		for side in [-1,1]:
			m.tube(STEEL,Vector3(-.84,y,side*.15),Vector3(-.1,y-.3,side*.069),.027,.027,12)
	m.box(RUST,Vector3(.43,0,0),Vector3(1.31,2.99,.172),.058)
	m.box(red,Vector3(.43,0,0),Vector3(1.247,2.93,.199),.047)
	m.box("pbr_metal_painted_green@aged",Vector3(.43,-.99,0),Vector3(1.49,.62,.218),.038)
	for side in [-1,1]:
		var panel := frame*Transform3D(Basis(Vector3.UP,PI if side<0 else 0.),Vector3(.43,0,side*.109))
		for i in 5:
			_word(host,"DEANE"[i],panel.translated_local(Vector3(0,1.108-i*.377,0)),.351,PAINT)
		_word(host,"MARKET",panel.translated_local(Vector3(0,-.99,.01)),1.26,PAINT)
		for x in [-.07,.93]:
			m.box(PAINT,Vector3(x,.349,side*.102),Vector3(.019,1.91,.011),.004)
			for i in 10:
				m.cyl(STEEL,Vector3(x-.085,.33+(i-4.5)*.212,side*.107),.02,.018,12,Vector3.BACK)
	m.pop()
	var part := m.build_instance()
	DistanceFade.settle(part,169.,12.)
	host.add_child(part)


func _headers(layer: Node3D, kit: MeshKit) -> void:
	# Small painted sheet-metal pennants clamped to alternate gondola uprights.
	for row in [[-.6,-3.25,"1"],[1.9,-5.58,"2"]]:
		var pos := Vector3(row[0],1.614,row[1])
		for x in [-.19,.19]:
			kit.tube(STEEL,pos+Vector3(x,-.03,0),pos+Vector3(x,.61,0),.012,.012,10)
		kit.box(RUST,pos+Vector3.UP*.47,Vector3(.47,.371,.043),.014)
		kit.box("pbr_metal_painted_green@aged",pos+Vector3.UP*.47,Vector3(.445,.344,.057),.011)
		for side in [-1,1]:
			_word(layer,row[2],Transform3D(Basis(Vector3.UP,PI if side<0 else 0.),pos+Vector3(0,.47,side*.038)),.131,PAINT)


func _verges(ground: DemTerrain,details: RefCounted) -> void:
	# Sheltered corners inside the old rail and the unmaintained strip
	# behind the alleys. Keep the break in the fence and road edges open.
	var rng := RandomNumberGenerator.new()
	for row in [[-2322.,161.,2.,3.2],[-2323.2,168.,.9,2.6],[-2321.5,182.,2.6,2.7],
			[-2315.,184.,3.5,1.2],[-2311.,174.,2.,3.2],[-2314.,160.,1.7,2.3],
			[-2301.,118.,1.4,3.],[-2290.,110.,2.,1.8],[-2368.,133.,2.1,1.6]]:
		rng.seed = hash(row)
		for i in 25:
			var p := Vector3(row[0]+row[2]*rng.randfn(0.,.54),0.,row[1]+row[3]*rng.randfn(0.,.54))
			p.y = ground.height_at(p.x,p.z)-.04
			var kind := "edge_brush" if i<5 else ("nettle1" if i<13 else "tuft0")
			var scale_by := rng.randf_range(.95,1.88)*(1.38 if i<3 else 1.)
			details._queue(ground._plants.meshes[kind],p,Basis(Vector3.UP,rng.randf()*TAU),scale_by)


func rural(lot: Node3D) -> void:
	blackout(lot)
	match lot.name:
		&"Small Town":
			_wear(lot,[[.23,2.9,2.78,5.8,-8.],[-3.31,2.4,2.63,1.4,3.],[6.11,-2.7,.89,4.1,6.]])
			_place(lot,"papers_caught_against_obstacles",-3.1,2.05,18.)
			_place(lot,"fallen_leaf_drift",1.91,3.59,22.)
			_place(lot,"fallen_leaf_drift",-1.88,-5.37,73.)
			_place(lot,"folded_burlap_sack",3.32,-3.49,-12.)
		&"Industrial Sawmill":
			_wear(lot,[[-3.2,12.4,3.8,6.5,-6.],[-.87,5.5,3.4,8.,1.],[2.05,3.4,1.9,2.8,-9.],
				[3.78,12.91,2.7,3.8,22.],[7.98,6.27,3.07,3.9,4.]])
			_place(lot,"tangled_wire_scraps",4.26,13.45,-51.)
			_place(lot,"folded_burlap_sack",6.89,5.52,17.)
			_place(lot,"broken_branches_and_twigs",-1.59,13.99,61.)
		&"Mountain Hotel":
			# Old luggage left beside the sealed entrance. Fit the cart to the
			# individual paving slab rather than the ground behind its riser.
			var mesh := _mesh("luggage_cart")
			var at := Vector3(-4.55,lot.land(-4.55,7.125)+.066,6.66)
			var axes := Basis(Vector3.UP,-.12)
			_part(lot,mesh,at,axes,74.)
			var bounds := mesh.get_aabb()
			var p := at+axes*Vector3(bounds.get_center().x,0.,bounds.get_center().z)
			_solid(lot,Transform3D(axes,p),bounds.size*Vector3(.94,.78,.94))
			_place(lot,"papers_caught_against_obstacles",-3.62,6.38,16.,at.y+.006)
			_place(lot,"fallen_leaf_drift",-4.42,7.29,38.,at.y+.003)
			_place(lot,"torn_refuse_sack",4.53,6.49,-22.,lot.land(4.55,7.125)+.066)
		&"Farmhouse":
			_place(lot,"papers_caught_against_obstacles",-.46,3.64,48.)
			_place(lot,"fallen_leaf_drift",.88,5.21,1.)
			_wear(lot,[[.21,4.62,2.1,1.66,14.],[-.64,3.23,1.06,1.84,33.]])


func _solid(host: Node3D,frame: Transform3D,size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.set_meta("surface","metal")
	body.transform = frame.translated_local(Vector3.UP*size.y*.5)
	var collision := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	collision.shape = box
	body.add_child(collision)
	host.add_child(body)


# A shallow impulse rack hooks onto the two standards at the aisle end.
# The opposite one was removed, leaving the screw tabs and a broken rail.
func _end_rack(kit: MeshKit) -> void:
	for x in [-.6,1.9]:
		kit.push_at(Vector3(x,0,-2.57))
		for y in [.36,.71,1.06,1.41]:
			for sign_x in [-1.,1.]:
				var p := Vector3(sign_x*.049,y,0)
				kit.box(STEEL,p,Vector3(.041,.077,.013),.004)
				kit.cyl(RUST,p+Vector3.BACK*.009,.007,.012,8,Vector3.BACK)
			if x>0:
				continue
			kit.box(PAINT,Vector3(0,y,.014),Vector3(.81,.048,.021),.003)
			for i in 12:
				var u := (i-5.5)*.071
				var a := Vector3(u,y,.022)
				var b := a+Vector3(0,-.018,.172)
				kit.tube(STEEL,a,b,.004,.004,6,false)
				kit.tube(STEEL,b,b+Vector3.UP*.095,.004,.004,6,false)
			for h in [-.018,.077]:
				kit.tube(STEEL,Vector3(-.4,y+h,.194),Vector3(.4,y+h,.194),.006,.006,8)
			kit.box(RUST,Vector3(0,y+.044,.2),Vector3(.81,.048,.012),.003)
			for index in (1 if y>1. else 3):
				kit.box("pbr_paper_offwhite@aged",Vector3(-.31+index*.273,y+.044,.207),
					Vector3(.089,.034,.001))
		kit.pop()
