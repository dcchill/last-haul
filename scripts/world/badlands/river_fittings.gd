extends RefCounted
## Fixed River Bend fittings in the measured floor frame. Real searches still
## belong to the street plan. No extra pickups, moving fronts or floor boxes.
const Diner := preload("res://scripts/world/badlands/diner.gd")
const Parlor := preload("res://scripts/world/regional/parlor.gd")
const Library := preload("res://scripts/world/terrain/cove_fittings.gd")
const CAFE := preload("res://assets/terrain/bend/coffee_print.png")
const PARTS := preload("res://assets/terrain/bend/service_print.png")
const HOME := "homestead"
const DINER := "lunch_room"
const MARKET := "market"
const SIDES := [-1.,1.]
# Separate cycles keep adjacent addresses from buying matching suites.
const CHAIRS := [Parlor.CLUB,Parlor.ROCKER,Parlor.SWIVEL,Parlor.CLUB,Parlor.ROCKER,Parlor.SWIVEL,Parlor.OVAL]
const COUCHES := [
	Parlor.TUFTED,Parlor.ROLL_ARM,Parlor.SETTEE,Parlor.QUILT,Parlor.ROLL_ARM,Parlor.TUFTED,
	Parlor.QUILT,Parlor.TUFTED,Parlor.SETTEE,Parlor.ROLL_ARM,Parlor.ROLL_ARM]
const TABLES := [
	Parlor.WALNUT,Parlor.INLAY,Parlor.WALNUT,Parlor.PAINTED,Parlor.WALNUT,Parlor.INLAY,Parlor.INLAY,
	Parlor.WALNUT,Parlor.PAINTED,Parlor.WALNUT,Parlor.PAINTED,Parlor.INLAY,Parlor.WALNUT]

# Share the imported arrays for the life of the street. Duplicate only the
# material slots that carry regional printing.
class Stock:
	var table: Mesh
	var parlor := Parlor.new()
	var libraries := {}
	var variants := {}

	func library(source: String):
		if not libraries.has(source):
			libraries[source] = Library.acquire(source)
		return libraries[source]

	func finish(mesh: Mesh, variant: String) -> Mesh:
		if variant.is_empty():
			return mesh
		if not variants.has(variant):
			variants[variant] = {}
		if not variants[variant].has(mesh):
			var copy: Mesh = mesh.duplicate()
			for i in mesh.get_surface_count():
				var base := mesh.surface_get_material(i) as StandardMaterial3D
				if not base:
					continue
				if variant=="service" and base.resource_name!="market_print":
					continue
				if variant=="coffee" and base.resource_name!="imprint":
					continue
				var material: StandardMaterial3D = base.duplicate()
				match variant:
					"coffee": material.albedo_texture = CAFE
					"service": material.albedo_texture = PARTS
				copy.surface_set_material(i,material)
			variants[variant][mesh] = copy
		return variants[variant][mesh]

static var current: WeakRef
var stock: Stock
var batches := {}
var block

func _init(building) -> void:
	block = building
	if current:
		stock = current.get_ref()
	if not stock:
		stock = Stock.new()
		current = weakref(stock)

func _add(mesh: Mesh, xf: Transform3D) -> void:
	if not batches.has(mesh):
		batches[mesh] = []
	batches[mesh].append(xf)

func _place(source: String, id: String, xf: Transform3D, variant := "") -> void:
	var mesh: Mesh = stock.library(source).meshes[id]
	_add(stock.finish(mesh,variant),xf)

func finish() -> void:
	if batches.is_empty():
		return
	var group := Node3D.new()
	group.name = "RoomFittings"
	group.set_meta("_stock",stock)
	block.add_child(group)
	# Batch the dozens of identical packages within a shop. Preserve the
	# imported automatic LODs and keep culling independent between shops.
	for mesh: Mesh in batches:
		var positions: Array = batches[mesh]
		var piece: GeometryInstance3D
		if positions.size()==1:
			var single := MeshInstance3D.new()
			single.mesh = mesh
			single.transform = positions[0]
			piece = single
		else:
			var batch := MultiMeshInstance3D.new()
			var copies := MultiMesh.new()
			copies.transform_format = MultiMesh.TRANSFORM_3D
			copies.mesh = mesh
			copies.instance_count = positions.size()
			for i in positions.size():
				copies.set_instance_transform(i,positions[i])
			batch.multimesh = copies
			piece = batch
		DistanceFade.settle(piece,56. if block.home else 95.,5.)
		group.add_child(piece)

func install(kind: String, n: int) -> bool:
	var xf: Transform3D = block.m.xform
	match kind:
		"store_shelf":
			_aisle(xf)
		"dining_table":
			if block.home:
				_supper(xf)
			else:
				_lunch(n)
		"coffee_table","armchair","sofa","sofa_red":
			_parlor(kind,xf,n)
		_:
			return false
	block.furnish_body(kind,xf,true)
	return true

func parlor_model(kind: String, n: int) -> String:
	var address: int = block.serial
	if not block.home:
		# Contract purchases stay together through the waiting rooms and
		# motel wings. The day room has two generations of seating.
		if kind=="coffee_table":
			return Parlor.WALNUT if block.tenant=="rec" and n<2 else Parlor.INLAY
		if kind=="armchair":
			return Parlor.CLUB if block.tenant=="rec" or (block.tenant=="motel" and address%2==0) else Parlor.SWIVEL
		return Parlor.TUFTED if n<2 else Parlor.ROLL_ARM
	if kind=="coffee_table":
		return TABLES[address%TABLES.size()]
	if kind=="armchair":
		var chair: String = CHAIRS[address%CHAIRS.size()]
		if n>0:
			# A second reading chair lives in the ranch bedroom.
			if chair!=Parlor.ROCKER and address%3!=0:
				return Parlor.ROCKER
			return Parlor.OVAL if chair==Parlor.CLUB else Parlor.CLUB
		return chair
	if kind=="sofa_red":
		return Parlor.SETTEE if address%3==0 else Parlor.ROLL_ARM
	return COUCHES[address%COUCHES.size()]

func _parlor(kind: String, xf: Transform3D, n: int) -> void:
	var id := parlor_model(kind,n)
	var dye := ""
	if id in [Parlor.CLUB,Parlor.ROLL_ARM,Parlor.OVAL,Parlor.SETTEE]:
		dye = ["edcfad","e5f0ea","acbdba",""][int(block.serial+n)%4]
	if kind=="sofa_red":
		dye = "bf6658" if id==Parlor.SETTEE else "f38e79"
	for part: Array in stock.parlor.parts(id,dye):
		_add(part[0],xf*part[1])

func open_book() -> void:
	var at := Transform3D(Basis(Vector3.UP,-.12),Vector3(-.18,.426,0))
	_place(HOME,"loose_pages",block.m.xform*at)

func _supper(xf: Transform3D) -> void:
	var story: int = block.serial%5
	_place(HOME,"breakfast" if story in [0,2] else "dining",xf)
	# Preserve the 300 x 260 mm loose search at (-300, +80). A second
	# place at the far corner and the lidded pot leave its sightline open.
	_place(HOME,"place",xf*Transform3D(Basis(Vector3.UP,-.09),Vector3(.384,.765,.204)))
	if story!=1:
		_place(HOME,"place",xf*Transform3D(Basis(Vector3.UP,3.23),Vector3(-.482,.765,-.228)))
	if story in [0,3]:
		_place(HOME,"stockpot",xf.translated_local(Vector3(.079,.765,-.164)))

func cafe(id: String, offset: Vector3, yaw := 0.) -> void:
	var printed := id in ["clean_setting","last_check","closed_menu","counter_stock","cruet"]
	_place(DINER,id,block.m.xform*Transform3D(Basis(Vector3.UP,yaw),offset),"coffee" if printed else "")

func _lunch(n: int) -> void:
	if not stock.table:
		stock.table = Diner.four_top()
	_add(stock.table,block.m.xform)
	var variant: int = (block.serial+n)%3
	for side: float in SIDES:
		for end: float in SIDES:
			var turn := .052*side+.047*end
			var drift := .012*(variant-1)
			cafe("cafe_chair",Vector3(side*.405+drift,0,end*(.531+drift)),(PI if end>0 else 0.)+turn)
	if block.tenant!="cafe":
		# Institutional dining shares the contract chairs and pedestals,
		# with the mug, paperwork and actual pickup left on the staff side.
		if variant!=2:
			_place(HOME,"place",block.m.xform.translated_local(Vector3(.41,.765,.187)))
		if variant==1:
			cafe("napkins",Vector3(.582,.765,-.094),1.63)
		return
	cafe("last_check" if variant!=0 else "clean_setting",Vector3(-.082,.765,.006))
	cafe("cruet",Vector3(.581,.765,.065),1.51)
	cafe("napkins",Vector3(.597,.765,-.192),1.38)
	if variant==2:
		cafe("closed_menu",Vector3(.269,.765,-.119),-.15)
	elif variant==0:
		_place(HOME,"place",block.m.xform.translated_local(Vector3(.317,.765,.19)))

# Products stay in contiguous runs interrupted by depletion, with price
# strips left in place. Each side serves a different part of the department.
const STOCK := {
	"market":[[0,2,3,7],[11,12,10,14],[16,17,18,21],[24,25,26,27]],
	"outfitter":[[23,22,20,21],[9,11,10,15],[2,1,4,6],[16,18,19,20]],
	"tire":[[19,17,23,16],[8,11,13,12],[3,6,5,2],[18,20,22,21]],
	"parts":[[16,19,20,21],[10,9,8,14],[0,1,4,7],[2,6,3,5]],
	"pharmacy":[[4,10,6,12],[0,1,9,2],[14,11,7,13],[5,3,8,15]]
}

func _aisle(xf: Transform3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = block.serial*109+31
	var use: String = block.tenant
	var medical := use=="pharmacy"
	var service := use in ["parts","tire"]
	const DEPTH := .819
	for side: float in SIDES:
		for bay in 2:
			var at := Vector3((bay-.5)*1.16,0,side*.002)
			var frame := xf*Transform3D(Basis(Vector3.UP,PI if side<0 else 0.),at)
			_place(MARKET,"low_bay",frame.scaled_local(Vector3(1,1,DEPTH)))
			for row in 4:
				var level := .165+row*.36
				var edge := (.525 if row==0 else .467)*DEPTH
				var sparse := rng.randf()<.13
				for lane in 2:
					var slot := (bay*2+lane+int(block.serial)+(2 if side<0 else 0))%4
					var sku: int = STOCK[use][row][slot]
					var product := "sundry%d"%sku if medical else "sku_%02d"%sku
					var library := "merchants" if medical else MARKET
					var mesh: Mesh = stock.library(library).meshes[product]
					var size := mesh.get_aabb().size
					var ticket := sku%8+(8 if rng.randf()<.15 else 0)
					var price := Vector3(-.447+.523*lane,level-.005,edge+.011)
					_place(MARKET,"ticket_%02d"%ticket,frame.translated_local(price),"service")
					if sparse or rng.randf()<.17:
						continue
					var count := floori(.524/(size.x+.011))
					var gap := .524/count
					for column in count:
						if rng.randf()<.18:
							continue
						var x := -.524+.524*lane+gap*(column+.5)
						var z := edge-size.z*.5-rng.randf_range(.019,.081)
						var depth := size.z+.02
						var capacity := clampi(1+floori((z-.11)/depth),1,3)
						for copy in rng.randi_range(1,capacity):
							var p := Vector3(x,level,z-copy*depth)
							var turn := rng.randf_range(-.097,.097)
							if not medical and sku>=8 and sku<16:
								turn *= 7.
							var offset := Transform3D(Basis(Vector3.UP,turn),p)
							_place(library,product,frame*offset,"service" if service else "")
