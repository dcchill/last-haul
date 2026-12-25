extends RefCounted
## Main Street single-clerk shop. Floor at zero, north wall on local +X.
## The valley has no supply roll. Keep the six paired wall runs and the
## orchard stack as dormant supports, independent of incidental merchandise.
const FIXTURES := preload("res://assets/terrain/cove/market.glb")
const PRINT := preload("res://assets/terrain/cove/market_print.png")
const PITCH := 1.16 # Includes the 38 mm levelling feet.
const WALL := AABB(Vector3(-PITCH,0,0),Vector3(PITCH*2,1.975,.54))
const BIN := AABB(Vector3(-.337,0,-.242),Vector3(.674,.316,.484))

var lot
var meshes := {}
var stock := RandomNumberGenerator.new()
# 1 cm texels, with a margin around each of the 18 bays for mip filtering.
var occlusion := Image.create_empty(18*128,5*64,false,Image.FORMAT_RGBA8)
var footprints: Array[Image] = []
var bay_count := 0
var scavenged := false


static func install(building,coop := false) -> void:
	var market = new()
	market.lot = building
	market.stock.seed = building.title.hash()
	market._unpack()
	market.occlusion.fill(Color.WHITE)
	# Half-width and depth at the base of each package, in cm.
	for size in [Vector2(7.75,2.8),Vector2(4.4,4.4),Vector2(5.3,1.5),Vector2(2.9,2.9)]:
		market.footprints.append(_footprint(size))
	if coop:
		# This site has a separate display from the occupied Main Street shop.
		# Preserve its shelf supports, labels and contact atlas.
		market.scavenged = true
		for i in 3:
			market._wall_pair(Vector3(6.958,0,-4.63+i*2.54),-PI/2,i)
		# Partial packets left on the sloping wooden trays.
		for row in [[11,6.14,-4.87,.55],[9,6.04,-4.63,-.74],[2,6.33,-1.52,.33],
				[7,6.29,-1.24,1.91],[4,6.03,-1.17,-.16]]:
			market._fallen(row[0],Vector3(row[1],.002,row[2]),row[3])
		for tray in [0,2,6]:
			for j in (3 if tray==2 else 1):
				var x: float = 2.72+tray%4*.87+(j%3-1)*.207
				var place := Vector3(x,1.112,-1.2+tray/4*1.12)
				var slope := Basis(Vector3.RIGHT,.24)
				var at := place+slope.z*(.219-.327*(j/3))
				market._place("sku_%02d"%(16+tray),Transform3D(slope,at))
	else:
		market._layout()
	market._shelves()


static func _footprint(size: Vector2) -> Image:
	var mask := Image.create_empty(24,24,false,Image.FORMAT_RGBA8)
	for y in 24:
		for x in 24:
			var p := (Vector2(x,y)-Vector2(11.5,11.5)).abs()
			var edge := p.length()-size.x
			if size.x!=size.y:
				edge = maxf(p.x-size.x,p.y-size.y)
			mask.set_pixel(x,y,Color(0,0,0,.79*(1.-smoothstep(-.9,4.2,edge))))
	return mask


func _shelves() -> void:
	# Bake the seeded layout once. Sample it on the existing enamel surfaces
	# so a picked shelf is clear and contacts never float or fight the depth buffer.
	occlusion.convert(Image.FORMAT_R8)
	occlusion.generate_mipmaps()
	var texture := ImageTexture.create_from_image(occlusion)
	for key in ["wall_bay","low_bay"]:
		var mesh: Mesh = meshes[key]
		for surface in mesh.get_surface_count():
			var paint: StandardMaterial3D = mesh.surface_get_material(surface)
			if paint.resource_name!="enamel":
				continue
			var mat := ShaderMaterial.new()
			mat.shader = preload("res://shaders/cove_shelf.gdshader")
			mat.set_shader_parameter("base",paint.albedo_texture)
			mat.set_shader_parameter("relief",paint.normal_texture)
			mat.set_shader_parameter("orm",paint.roughness_texture)
			mat.set_shader_parameter("enamel",paint.albedo_color)
			mat.set_shader_parameter("first_bay",0. if key=="wall_bay" else 12.)
			mat.set_shader_parameter("contact",texture)
			mesh.surface_set_material(surface,mat)


func _unpack() -> void:
	var hardware = lot.fittings("valley_props")
	var paper := StandardMaterial3D.new()
	paper.resource_name = "market_print"
	paper.albedo_texture = PRINT
	paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	paper.roughness = .54
	# Keep the original imported meshes and all other lots' finishes immutable.
	var source := FIXTURES.instantiate()
	for item: MeshInstance3D in source.find_children("*","MeshInstance3D",true,false):
		var mesh: Mesh = item.mesh.duplicate()
		mesh.resource_name = str(item.name)
		for surface in mesh.get_surface_count():
			var slot := mesh.surface_get_material(surface).resource_name
			mesh.surface_set_material(surface,paper if slot=="market_print" else hardware.finish(slot))
		meshes[str(item.name)] = mesh
	source.free()


func _place(id: String, xf: Transform3D) -> void:
	var mesh: Mesh = meshes[id]
	if not lot.prop_batches.has(mesh):
		lot.prop_batches[mesh] = []
	lot.prop_batches[mesh].append(xf)
	if lot.census.is_valid():
		lot.census.call(lot,"market/"+id,mesh,xf,null)


func _support(id: String, xf: Transform3D, bounds: AABB) -> void:
	lot.storage_locations.append({"fixture":id,"xf":xf,"bounds":bounds,"surface":false})


func _layout() -> void:
	var clerk := Vector3(-2.23,0,-.45)
	_place("till",Transform3D(Basis.IDENTITY,clerk))
	lot.solid("wood",clerk+Vector3(0,.4925,0),Vector3(1.033,.985,4.37))
	lot.prop("+chipped_ceramic_mug",clerk.x-.309,.985,clerk.z+.805,.18,false)
	# Counter display bins. One row of tins left beneath the price rail.
	for i in range(7):
		if i!=3:
			_product(9 if i<3 else 15,clerk+Vector3(.337,1.0215,(i-3)*.102+.048),PI*.5)
		if i<4:
			_product(18,clerk+Vector3(.29,1.1985,i*.157-.199),PI*.5)
	# Handles and glass remain accessible behind the till. Low drawers under
	# the two side windows, with the last delivery set out at the far end.
	lot.fitting("valley_props","shopbench",Vector3(-4.221,0,.928),Basis(Vector3.UP,PI*.5))
	lot.solid("wood",Vector3(-4.221,.45,.928),Vector3(.835,.9,2.45))
	lot.prop("+coffee_maker",-4.24,.9,1.72,PI*.5,false)
	lot.prop("+tackle_box",-4.27,.9,.33,.98,false)
	lot.prop("+torn_shipping_envelope",-4.14,.9,.96,.061,false)
	lot.prop("+seed_packet_display",-2.96,0,3.99,.84)
	lot.prop("+papers_caught_against_obstacles",-1.17,.001,1.57,.38,false)
	lot.prop("+crushed_food_tin",2.52,.001,.11,.38,false)
	# Three paired bays on each wall. The loading door stays clear at +3.51 X.
	for i in range(3):
		_wall_pair(Vector3(4.65,0,(i-1)*2*PITCH),-PI*.5,i)
	for i in range(3):
		_wall_pair(Vector3(-3.36+i*2*PITCH,0,-4.65),0,i+3)
	var center := Vector3(1.75,0,-.25)
	for side: int in [-1,1]:
		for i in range(3):
			_bay(Transform3D(Basis(Vector3.UP,side*PI*.5),
				center+Vector3(side*.003,0,(i-1)*PITCH)),true,i+7+(3 if side>0 else 0))
	lot.solid("metal",center+Vector3.UP*.808,Vector3(1.08,1.616,3*PITCH))
	var crates := Transform3D(Basis(Vector3.UP,.14),Vector3(2.98,0,3.89))
	_support("crate",crates.translated_local(Vector3.UP*.632),BIN)
	_crates(crates,3)
	_crates(Transform3D(Basis(Vector3.UP,-.26),Vector3(2.14,0,3.92)),2)
	_crates(Transform3D(Basis(Vector3.UP,.08),Vector3(-4.26,0,-2.04)),3)
	_interruptions()


func _interruptions() -> void:
	# The last shift never finished unloading. Keep the signed waybills with
	# the reserve stack and the daily roster pinned beside the coffee service.
	var south := Basis(Vector3.UP,PI*.5)
	_place("noticeboard",Transform3D(south,Vector3(-4.746,1.58,3.698)))
	_place("wheat",Transform3D(south,Vector3(-4.746,1.322,1.21)))
	_place("fair",Transform3D(Basis.IDENTITY,Vector3(-2.486,1.395,4.985)))
	_place("waybill",Transform3D(south,Vector3(-4.746,1.269,-.445)))
	_place("reserve",Transform3D(Basis.IDENTITY,Vector3(-1.061,2.318,-4.746)))
	for x: float in [-4.097,-3.432,-1.964,.93,1.644]:
		_place("case_pack",Transform3D(Basis(Vector3.UP,x*.026),Vector3(x,2.318,-4.473)))
	_place("case_pack",Transform3D(Basis.IDENTITY,Vector3(-3.838,2.608,-4.483)))
	_place("orchard",Transform3D(Basis.IDENTITY,Vector3(-.642,2.318,-4.46)))
	lot.prop("+folded_burlap_sack",.104,2.318,-4.471,.025,false)
	lot.prop("+folded_burlap_sack",.145,2.40635,-4.478,-.101,false)
	lot.prop("+discarded_disposable_glove",-4.211,.9,1.328,.321,false)
	lot.prop("+wash_bottle",-4.485,.9,1.08,-.394,false)
	lot.prop("+torn_refuse_sack",-4.25,0,-.916,.21,false)
	# Abandoned handbasket at the front of the island. Spill follows the fall
	# towards the register. These small loose props have no gameplay actions.
	var basket := Transform3D(Basis(Vector3.UP,.371),Vector3(1.054,0,1.855))
	_place("basket",basket)
	for i in 3:
		_product(25,basket*Vector3(-.106+.084*i,.016,.042),1.71+i*1.17)
	_fallen(12,Vector3(.573,0,1.741),-.928)
	_fallen(11,Vector3(.73,0,1.453),-1.271)
	_fallen(2,Vector3(.889,0,1.018),.584)
	_fallen(8,Vector3(1.033,0,-1.592),-2.3)
	_place("waybill",Transform3D(Basis(Vector3.UP,.73)*Basis(Vector3.RIGHT,-PI/2),Vector3(-.491,.001,1.293)))
	_place("waybill",Transform3D(Basis(Vector3.UP,-.436)*Basis(Vector3.RIGHT,-PI/2),Vector3(-1.291,.001,.946)))
	_place("basket",Transform3D(Basis(Vector3.UP,-.14),Vector3(-2.253,0,1.944)))
	lot.prop("+fertilizer_sacks_split",-4.149,0,3.412,.168)


func _fallen(id: int, at: Vector3, yaw: float) -> void:
	var axes := Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,-PI/2)
	var offset := Vector3(0,-.121,.0284) if id<8 else Vector3(0,-.0715,.044)
	_place("sku_%02d"%id,Transform3D(axes,at+axes*offset))


func _crates(xf: Transform3D, count: int) -> void:
	for j in count:
		_place("orchard",xf.translated_local(Vector3.UP*.316*j))
	lot.solid("wood",xf*Vector3.UP*.158*count,Vector3(.674,.316*count,.484),xf.basis)


func _wall_pair(at: Vector3, yaw: float, row: int) -> void:
	var xf := Transform3D(Basis(Vector3.UP,yaw),at)
	_support("store_shelf",xf,WALL)
	lot.solid("metal",xf*WALL.get_center(),WALL.size,xf.basis)
	for i in 2:
		_bay(xf.translated_local(Vector3.RIGHT*(i-.5)*PITCH),false,row*2+i)


func _product(id: int, at: Vector3, yaw: float) -> void:
	_place("sku_%02d"%id, Transform3D(Basis(Vector3.UP,yaw),at))


func _bay(xf: Transform3D, low: bool, index: int) -> void:
	_place("low_bay" if low else "wall_bay",xf)
	var column := bay_count
	bay_count += 1
	# Planograms keep similar goods together, including runs where a popular
	# product is gone and the next brand still extends several rows deep.
	for j in (4 if low else 5):
		var y := .165+j*.36
		var depth := .525 if j==0 else .467
		var family := (index/2 + j + (1 if low else 0))%3
		if (index in [2,3,6] or (low and index==8)) and j in [1,3]:
			family = 3
		var columns: int = [6,10,6,12][family]
		var spacing := 1.042/columns
		var stride: float = [.104,.109,.102,.093][family]
		var first := stock.randi_range(0,7)
		var picked := stock.randf()<(.035 if low else .08)
		if scavenged:
			# Canned food and the easiest rows to reach went first.
			picked = (family == 1 or (j in [1,2,3] and index != 4) or stock.randf()<.43)
		if (index==8 and j==3) or (index==10 and j==2):
			_place("ration",xf.translated_local(Vector3(.277,y-.013,depth+.018)))
		for side in 2:
			var id := family*8+(first+side)%(4 if family==3 else 8)
			var ticket := (id%8)+(8 if stock.randf()<.26 else 0)
			var ticket_at := Vector3(-.446+.525*side,y-.005,depth+.013)
			_place("ticket_%02d"%ticket,xf.translated_local(ticket_at))
			if picked or stock.randf()<(.35 if scavenged else .126):
				if j<3 and stock.randf()<(.12 if scavenged else .42):
					var p := Vector3(-.265+.529*side,y,.271)
					_fallen(10 if side==0 else 3,xf*p,xf.basis.get_euler().y+.472)
				continue
			var rows := 1 if scavenged else stock.randi_range(2 if low else 1,3)
			for col in range(columns/2):
				var n := stock.randi_range(1,rows)
				if stock.randf()<.126:
					continue
				var inset := stock.randf_range(.004,.049) if rows>1 else stock.randf_range(.018,.193)
				for k in n:
					var x := -.521+(side*columns/2+col+.5)*spacing
					var z := depth-.061-k*stride-inset
					var pixel := Vector2i(column*128+64+roundi(x*100),j*64+roundi(z*100+5.5))
					occlusion.blend_rect(footprints[family],Rect2i(0,0,24,24),pixel-Vector2i(12,12))
					var yaw := stock.randf_range(-.231,.231)
					if family==1 or family==3:
						yaw = stock.randf_range(-1.69,1.69)
					if stock.randf()<.162:
						yaw += PI
					if family==1 and k==0 and stock.randf()<.269:
						_place("sku_%02d"%id,xf*Transform3D(Basis(Vector3.UP,-yaw),Vector3(x,y+.143,z)))
					_place("sku_%02d"%id,xf*Transform3D(Basis(Vector3.UP,yaw),Vector3(x,y,z)))
