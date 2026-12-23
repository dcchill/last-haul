extends RefCounted
## Construction exceptions in the five occupied shells. Coordinates are relative
## to room centres. Never substitute or remove a searchable or quest piece.
const Gen := preload("res://tools/maps/everglades/gen.gd")
const Parlor := preload("res://scripts/world/terrain/blackwater_parlor.gd")
const MOVES := {
	"boat_shed":{"Office/Boxes8":[.36,2.17,-7.]},
	"bait_marina":{
		"Gear/FishingNetRack7":[-3.29,-2.83,90.],
		"Gear/PalletStack10":[1.27,-2.52,0.],
		"Gear/Barrel12":[4.19,3.45,0.],
		"Gear/Barrel13":[3.25,3.33,0.],
		"Store/ShoppingCart14":[-.91,2.39,13.],
		"Workshop/ToolTrolley2":[1.35,-.51,0.],
		"Workshop/CableSpool9":[4.94,-1.55,0.],
	}
}

static func _fixture(r: Node,kind: String,x: float,z: float,yaw := 0.0) -> void:
	for p in r.get_children():
		if p is MapFurniture and p.kind==kind:
			p.transform = Gen.at(Vector3(x,0,z),yaw)
			return
	Gen.piece(r,"map_furniture",kind.to_pascal_case()+"Fixed",Gen.at(Vector3(x,0,z),yaw),
		{"kind":kind,"remat":"abandoned","solid":kind!="privacy_curtain"})

static func fit(root: Node,key: String) -> void:
	var rooms := root.get_node_or_null("Rooms")
	if not rooms:
		return
	# Camp retrofits preserve the scene's pieces. Keep a fresh room build
	# on the same scripts without changing any searchable or loose item.
	if key in ["family_cabin","gulf_lodge","ranger_station","bait_marina","cold_store"]:
		for room in rooms.get_children():
			for item in room.get_children():
				if item is MapFurniture and Parlor.PROFILES.has("%s/%s" % [room.name,item.kind]):
					var kind: String = item.kind
					var solid: bool = item.solid
					var remat: String = item.remat
					item.set_script(Parlor)
					item.kind = kind
					item.solid = solid
					item.remat = remat
	if key=="gulf_lodge":
		for i in range(1,8):
			var bath := rooms.get_node("Bath%d"%i)
			# The east side opens into the lodging vestibule. All seven
			# bathrooms share the service riser on the north return.
			for p in bath.get_children():
				if p is MapFurniture and p.kind in ["boxes","food_box","duffel_bag"]:
					p.free()
			_fixture(bath,"bathtub",-.774,-.418)
			_fixture(bath,"toilet",-.129,-.994)
			_fixture(bath,"bathroom_cabinet",.628,-1.026)
			_fixture(bath,"bathroom_sink",-.53,1.009,180.)
		_fixture(rooms.get_node("Room6"),"nightstand",.04,-1.67)
		_fixture(rooms.get_node("Room7"),"nightstand",-.54,-1.67)
	elif key=="ranger_station":
		_fixture(rooms.get_node("Isolation"),"privacy_curtain",-.971,-3.216,90.)
	elif key=="cook_shack":
		_fixture(rooms.get_node("Dining"),"stove",4.97,1.379,-90.)
	for path: String in MOVES.get(key,{}):
		var node := rooms.get_node_or_null(path)
		if node is MapFurniture:
			var v: Array = MOVES[key][path]
			node.transform = Gen.at(Vector3(v[0],0,v[1]),v[2])
