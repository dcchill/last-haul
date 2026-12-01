extends Node
## Naturalizes the Outbreak Perimeter's open land: drainage and low rises, habitat-based
## vegetation, irregular ground patches, culvert inlets and the county road evacuation.
##   godot --headless --path . res://tools/maps/perimeter/naturalize.tscn
##   godot --headless --path . res://tools/maps/drape.tscn -- --write        (always after)
## In districts/wilderness.tscn it owns the Vegetation, Story and Culverts groups, the
## terrain channels named in CHANNELS and the ground patch mesh, and rewrites only those
## (the first run also removes the old Trees and Scatter groups they replace). The same
## seed gives the same result. Close the map in the editor first.

const MAP := "res://scenes/maps/outbreak_perimeter/outbreak_perimeter.tscn"
const SCENE := "res://scenes/maps/outbreak_perimeter/districts/wilderness.tscn"
## Names keep "ground_patches" so tools/maps/relief.gd knows they follow the terrain.
const PATCHES := "res://scenes/maps/outbreak_perimeter/meshes/natural_ground_patches.res"
const PATCHES_DRAPED := "res://scenes/maps/outbreak_perimeter/meshes/natural_ground_patches_draped.res"
const CULVERTS := "res://scenes/maps/outbreak_perimeter/meshes/culvert_inlets.res"
const OWNED := ["Vegetation", "Story", "Culverts"]
const REPLACED := ["Trees", "Scatter"]
const SEED := 5209
const BOUNDS := Vector2(350.0, 210.0)

# ------------------------------------------------------------------ relief

## Drainage and rises. {pts, then RiverChannel fields}. An entry replaces any channel of
## the same name.
const CHANNELS := {
	# The two field ditches now join the road ditches, so the water has somewhere to go.
	"WoodsGully": {"pts": [Vector2(-318, -92), Vector2(-304, -85), Vector2(-297, -72), Vector2(-283, -63), Vector2(-277, -57.5)], "width": 8.0, "depth": 1.4, "bank": 3.2},
	"FieldDitchSouth": {"pts": [Vector2(-224, -100), Vector2(-222, -68), Vector2(-218, -58.5), Vector2(-214, -57)], "width": 6.0, "depth": 1.1, "bank": 2.4},
	# The west boundary ditch, running south into the storm drain.
	"WestDrainNorthA": {"pts": [Vector2(-346.2, -152), Vector2(-345.6, -134), Vector2(-346.4, -118)], "width": 5.0, "depth": 0.9, "bank": 2.2},
	"WestDrainNorthB": {"pts": [Vector2(-346.0, -82), Vector2(-345.4, -68), Vector2(-346.2, -48), Vector2(-345.8, -32)], "width": 5.0, "depth": 0.9, "bank": 2.2},
	"WestDrainSouth": {"pts": [Vector2(-344.2, 52), Vector2(-345.2, 78), Vector2(-343.4, 104), Vector2(-344.8, 132), Vector2(-343.2, 156), Vector2(-341.6, 173)], "width": 5.4, "depth": 1.05, "bank": 2.35},
}
## Low rises in the north woods: {centre, half, height}.
const RISES := {
	"NorthWoodsRiseA": [Vector2(-318, -197), Vector2(11, 6), 0.9], "NorthWoodsRiseB": [Vector2(-168, -196), Vector2(14, 6), 1.1],
	"NorthWoodsRiseC": [Vector2(-46, -197), Vector2(12, 5.5), 0.8], "NorthWoodsRiseD": [Vector2(44, -195), Vector2(10, 6), 1.0],
	"NorthWoodsRiseE": [Vector2(252, -197), Vector2(13, 5.5), 0.9],
}
## Where a ditch passes under a road: [end of the ditch, direction out of that end].
const INLETS := [
	[Vector2(-317, -57), Vector2(-1, 0)], [Vector2(-286, 4), Vector2(-0.93, -0.37)],
	[Vector2(-344.2, 52), Vector2(0.04, -1)],
]

# ------------------------------------------------------------------ vegetation

const GREEN := ["tree_spruce_a", "tree_spruce_b", "tree_spruce_c", "tree_fir_a", "tree_fir_b"]
const SPRUCE := ["tree_spruce_a", "tree_spruce_b", "tree_spruce_c"]
const FIR := ["tree_fir_a", "tree_fir_b"]
const AUTUMN := ["tree_spruce_orange", "tree_fir_amber", "tree_spruce_orange", "tree_spruce_a"]
const SNAGS := ["tree_dead_a", "tree_dead_a", "tree_spruce_c"]

## Groves inside the walls: [centre, half, trees, species]. Everything between them is
## open on purpose.
const GROVES := [
	# North woods strip between the wire and North Road, broken into stands.
	[Vector2(-336, -198), Vector2(13, 11), 17, SPRUCE], [Vector2(-304, -193), Vector2(15, 9), 14, GREEN],
	[Vector2(-232, -197), Vector2(18, 11), 20, FIR], [Vector2(-196, -190), Vector2(9, 7), 6, SNAGS],
	[Vector2(-150, -197), Vector2(21, 11), 24, SPRUCE], [Vector2(-96, -190), Vector2(10, 7), 7, AUTUMN],
	[Vector2(-58, -199), Vector2(19, 10), 20, GREEN], [Vector2(8, -196), Vector2(14, 10), 12, FIR],
	[Vector2(50, -199), Vector2(17, 9), 15, SPRUCE], [Vector2(98, -192), Vector2(10, 8), 8, GREEN],
	[Vector2(198, -196), Vector2(17, 10), 17, AUTUMN], [Vector2(250, -199), Vector2(18, 9), 16, GREEN],
	[Vector2(300, -193), Vector2(14, 9), 11, SPRUCE], [Vector2(340, -196), Vector2(9, 11), 7, SNAGS],
	# West Woods.
	[Vector2(-341, -138), Vector2(7, 17), 14, SPRUCE], [Vector2(-342, -80), Vector2(6.5, 10), 7, GREEN],
	[Vector2(-342, -38), Vector2(6.5, 14), 9, FIR],
	# West strip woodlots: on the rises and around the gully head, never mid-field.
	[Vector2(-312, -152), Vector2(10, 11), 13, AUTUMN], [Vector2(-310, -83), Vector2(14, 9), 12, GREEN],
	[Vector2(-238, -147), Vector2(17, 11), 17, SPRUCE], [Vector2(-306, 2), Vector2(13, 10), 12, AUTUMN],
	[Vector2(-262, -4), Vector2(13, 7), 7, SNAGS], [Vector2(-232, -22), Vector2(8, 8), 5, FIR],
	[Vector2(-212, -122), Vector2(5, 14), 7, GREEN], [Vector2(-284, 14), Vector2(8, 4), 4, FIR],
	# Neighbourhood back strip, inside the wire.
	[Vector2(-298, 203), Vector2(16, 5), 7, SNAGS], [Vector2(-208, 204), Vector2(20, 4.5), 8, GREEN],
	[Vector2(8, 203), Vector2(22, 5), 9, GREEN], [Vector2(92, 204), Vector2(12, 4), 4, SNAGS],
	# Banks of the west drain.
	[Vector2(-336, 78), Vector2(3.5, 13), 4, SNAGS], [Vector2(-335.5, 128), Vector2(3.5, 16), 5, SNAGS],
	# Ring road verge.
	[Vector2(342, -152), Vector2(6, 16), 8, GREEN], [Vector2(343, -64), Vector2(5, 12), 5, FIR],
	[Vector2(342, 106), Vector2(5.5, 18), 8, GREEN], [Vector2(341, 168), Vector2(6, 12), 5, SNAGS],
	# Volunteer growth and old plantings on unused lots.
	[Vector2(92, -128), Vector2(13, 21), 11, GREEN], [Vector2(96, -40), Vector2(10, 10), 6, AUTUMN],
	[Vector2(-194, -100), Vector2(6, 26), 8, FIR], [Vector2(-192, -22), Vector2(7, 8), 4, GREEN],
	[Vector2(178, -118), Vector2(9, 26), 8, SPRUCE], [Vector2(180, -34), Vector2(9, 14), 5, GREEN],
	[Vector2(176, 96), Vector2(10, 22), 7, AUTUMN], [Vector2(182, 176), Vector2(11, 16), 6, GREEN],
	[Vector2(88, 12), Vector2(14, 4), 3, SNAGS],
]
## Groves just past the walls, thickening what the backdrop plants. No collision.
const OUTER_GROVES := [
	[Vector2(-318, -224), Vector2(26, 11), 18, SPRUCE], [Vector2(-247, -222), Vector2(21, 10), 13, GREEN],
	[Vector2(-166, -226), Vector2(24, 12), 17, GREEN], [Vector2(-46, -224), Vector2(26, 10), 17, FIR],
	[Vector2(28, -222), Vector2(18, 9), 10, GREEN], [Vector2(240, -224), Vector2(24, 11), 15, SPRUCE],
	[Vector2(318, -230), Vector2(17, 13), 10, GREEN],
	[Vector2(-362, -146), Vector2(9, 24), 14, SPRUCE], [Vector2(-366, -70), Vector2(11, 17), 9, GREEN],
	[Vector2(-362, 68), Vector2(8, 15), 6, SNAGS], [Vector2(-366, 128), Vector2(11, 24), 13, GREEN],
	[Vector2(-362, 190), Vector2(9, 14), 7, SNAGS],
	[Vector2(-228, 224), Vector2(22, 8), 8, SNAGS], [Vector2(162, 226), Vector2(14, 9), 5, GREEN],
	[Vector2(362, -176), Vector2(8, 16), 5, GREEN], [Vector2(363, 186), Vector2(8, 14), 4, SNAGS],
]
## Overgrown field boundaries: shrubs with the odd tree, with gaps.
const HEDGES := [
	[Vector2(-316, -138), Vector2(-304, -141)], [Vector2(-316, -66), Vector2(-318, -30)],
	[Vector2(-302, -18), Vector2(-268, -20)], [Vector2(-250, -22), Vector2(-212, -19)],
	[Vector2(-209, -158), Vector2(-208, -112)], [Vector2(-209, -96), Vector2(-210, -62)],
	[Vector2(-300, -148), Vector2(-262, -151)], [Vector2(-286, 16), Vector2(-232, 15)],
]
## Open ground that stays open: [rect]. The ballfield and the working farmyards.
const CLEARINGS := [Rect2(-300, -142, 74, 66), Rect2(-296, -48, 62, 30), Rect2(-326, -136, 26, 24)]

# ------------------------------------------------------------------ story

## The county road jam. People leaving west met the closed barrier, left their cars and
## walked south along the drain. [kind, x, z, yaw, solid]
const STORY := [
	["car_white", -338.2, 35.3, 93.0, true], ["car", -331.4, 36.2, 84.0, true], ["car_green", -310.6, 34.2, 95.0, true],
	["utility_trailer#load", -305.9, 34.5, 4.0, true], ["pickup_truck#load", -324.2, 40.3, 152.0, true],
	["truck_box", -297.0, 37.2, 72.0, true],
	["road_barrier", -343.6, 36.8, 82.0, true], ["road_barrier", -343.0, 32.4, 103.0, true],
	["traffic_cone", -340.9, 39.0, 0.0, false], ["traffic_cone#dent,rust", -339.4, 32.0, 40.0, false],
	["trash_bags", -334.8, 38.9, 20.0, false], ["trash_bags", -321.6, 37.9, 118.0, false], ["trash_bags", -293.4, 36.4, 61.0, false],
	["bicycle#break,dent", -336.2, 40.9, 31.0, false], ["shopping_cart#topple,dent", -329.0, 40.6, 140.0, false],
	["debris", -334.9, 32.2, 15.0, false],
	["body_bag", -340.6, 40.6, 76.0, false], ["body_bag", -342.4, 40.1, 88.0, false],
]
## Worn and driven tracks: [points, half width, material].
const TRACKS := [
	# From the jam out to the drain and down it to the culvert.
	[[Vector2(-336, 39), Vector2(-338, 45), Vector2(-340.4, 50), Vector2(-338.6, 64), Vector2(-339.6, 90), Vector2(-338.2, 112), Vector2(-339.4, 140), Vector2(-338.4, 164), Vector2(-340, 180), Vector2(-341, 186)], 0.7, "dirt"],
	[[Vector2(-331, 180), Vector2(-335, 181), Vector2(-340, 182)], 0.6, "dirt"],
	# Hunter's camp and the West Woods insertion.
	[[Vector2(-273, -204), Vector2(-268, -196), Vector2(-269, -189), Vector2(-262, -183)], 0.7, "dirt"],
	[[Vector2(-343, -106), Vector2(-340, -100), Vector2(-338, -95), Vector2(-334.5, -90)], 0.8, "dirt"],
	[[Vector2(-343, -16), Vector2(-338, -11), Vector2(-334, -8)], 0.7, "dirt"],
	# The way in through the south fence and the East Wall Breach.
	[[Vector2(-60, 205), Vector2(-60, 197), Vector2(-57, 189), Vector2(-66, 180), Vector2(-70, 170)], 0.65, "dirt"],
	[[Vector2(108, -61), Vector2(119, -57), Vector2(128, -58), Vector2(137, -54)], 0.9, "dirt"],
	# Farm drives.
	[[Vector2(-282, -34), Vector2(-284, -45), Vector2(-283, -53)], 1.7, "gravel"],
	[[Vector2(-244, -34), Vector2(-242, -45), Vector2(-243, -53)], 1.7, "gravel"],
	[[Vector2(-312, -124), Vector2(-317, -118), Vector2(-323, -116)], 1.6, "gravel"],
	# Kids' short cut from the ballfield to the road.
	[[Vector2(-258, -74), Vector2(-252, -64), Vector2(-256, -54)], 0.5, "dirt"],
]
## Land uses: [centre, half, turn, material].
const PLOTS := [
	# The ballfield: tired outfield and a bare infield.
	[Vector2(-261, -108), Vector2(34, 28), 4.0, "grass_dry"], [Vector2(-268, -96), Vector2(12, 12), 45.0, "dirt"],
	# Old fields.
	[Vector2(-304, -141), Vector2(10, 12), -8.0, "dirt"], [Vector2(-262, -6), Vector2(24, 11), -6.0, "grass_dry"],
	[Vector2(-300, -34), Vector2(14, 12), 9.0, "dirt"], [Vector2(-224, -2), Vector2(14, 9), 6.0, "grass_dry"],
	[Vector2(-232, -84), Vector2(8, 20), -3.0, "grass_dry"],
	# Farmyards.
	[Vector2(-283, -33), Vector2(13, 9), 6.0, "gravel"], [Vector2(-243, -33), Vector2(12, 9), -9.0, "gravel"],
	[Vector2(-311, -124), Vector2(11, 10), 14.0, "gravel"],
]
## Ragged shoulders beside roads: [from, to].
const VERGES := [
	[Vector2(-348, -183.4), Vector2(330, -183.4)], [Vector2(-348, -160.6), Vector2(-323, -160.6)],
	[Vector2(-322, -160.6), Vector2(-208, -160.6)], [Vector2(-322, -53.2), Vector2(-206, -53.2)],
	[Vector2(-322, -42.8), Vector2(-206, -42.8)], [Vector2(-348, 18.8), Vector2(-206, 18.8)],
	[Vector2(-348, 43.2), Vector2(-332, 43.2)], [Vector2(-336.2, -158), Vector2(-336.2, 18)],
]
const LAYER := {"grass_dry": 0.003, "dirt": 0.0055, "gravel": 0.008}

var _rng := RandomNumberGenerator.new()
var _noise := FastNoiseLite.new()
## Fixed things from tools/maps/relief.gd, with their full margin and trimmed close.
var _wide: RefCounted
var _close: RefCounted
## Gameplay points that need room: [Vector2, radius].
var _keep: Array = []
var _footprints: Array[PackedVector2Array] = []
var _fences: Array = []
var _channels: Array = []
var _taken: Dictionary = {}
var _plants: Dictionary = {}
var _counts: Dictionary = {}
var _terrain: MapRiverTerrain

func _ready() -> void:
	_rng.seed = SEED
	_noise.seed = SEED
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 0.045
	_survey()
	var root: Node = (load(SCENE) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_MAIN)
	for name_: String in OWNED + REPLACED:
		var old := root.get_node_or_null(NodePath(name_))
		if old:
			root.remove_child(old)
			old.free()
	_terrain = root.get_node("Terrain") as MapRiverTerrain
	_relief()
	_story(root)
	_culverts(root)
	_vegetation(root)
	_patches(root)
	var packed := PackedScene.new()
	var err := packed.pack(root)
	if err == OK:
		err = ResourceSaver.save(packed, SCENE)
	print("saved %s (%d)" % [SCENE.get_file(), err])
	print("planted ", _counts)
	root.free()
	get_tree().quit(1 if err != OK else 0)

# ================================================================== survey

func _survey() -> void:
	var Relief: GDScript = load("res://tools/maps/relief.gd")
	var map: Node = (load(MAP) as PackedScene).instantiate()
	# What this tool made last time must not steer where it plants this time.
	var wild := map.get_node("Wilderness")
	for name_: String in OWNED + REPLACED:
		var old := wild.get_node_or_null(NodePath(name_))
		if old:
			wild.remove_child(old)
			old.free()
	_wide = Relief.new()
	_wide.collect(map)
	_close = Relief.new()
	for a: Dictionary in _wide.areas:
		for poly: PackedVector2Array in Geometry2D.offset_polygon(a.poly, -1.35):
			_close._add(a.kind, a.label, poly)
	for n: Node in map.find_children("*", "Node3D", true, false):
		var xf: Transform3D = Relief.xform_in(map, n)
		var at := Vector2(xf.origin.x, xf.origin.z)
		if n is MapSpawn:
			_keep.append([at, 3.0])
			var last := at
			for p: Vector3 in (n as MapSpawn).patrol:
				var w := xf * p
				var next := Vector2(w.x, w.z)
				for k in int(last.distance_to(next) / 2.0) + 1:
					_keep.append([last.lerp(next, k / (last.distance_to(next) / 2.0 + 1.0)), 1.8])
				_keep.append([next, 2.2])
				last = next
		elif n is MapContainer or n is MapCatalogContainer or n is MapLoose or n is MapRecord:
			if (n as MapPiece).building() == null:
				_keep.append([at, 2.6])
		elif n is MapInsertion:
			_keep.append([at, 8.0])
		elif n is MapBuilding and (n as MapBuilding).footprint.has_area():
			var r := (n as MapBuilding).footprint.grow(0.3)
			var poly := PackedVector2Array()
			for c: Vector2 in [r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]:
				var w := xf * Vector3(c.x, 0, c.y)
				poly.append(Vector2(w.x, w.z))
			_footprints.append(poly)
		elif n is MapFence:
			var end := xf * Vector3((n as MapFence).length, 0, 0)
			_fences.append([at, Vector2(end.x, end.z)])
		elif n is MapProp and String(n.kind).begins_with("tree"):
			_take(at)
	for s: Array in STORY:
		_keep.append([Vector2(s[1], s[2]), 4.0])
	map.free()

func _near_keep(p: Vector2, extra: float) -> bool:
	return _keep.any(func(k: Array): return p.distance_to(k[0]) < k[1] + extra)

func _take(p: Vector2) -> void:
	var cell := Vector2i((p / 4.0).floor())
	if not _taken.has(cell):
		_taken[cell] = []
	_taken[cell].append(p)

func _crowded(p: Vector2, space: float) -> bool:
	var cell := Vector2i((p / 4.0).floor())
	for x in range(-1, 2):
		for y in range(-1, 2):
			for q: Vector2 in _taken.get(cell + Vector2i(x, y), []):
				if p.distance_to(q) < space:
					return true
	return false

func _height(p: Vector2) -> float:
	return _terrain.height_at(p - Vector2(_terrain.position.x, _terrain.position.z))

# ================================================================== relief

func _channel(name_: String) -> RiverChannel:
	var c := _terrain.get_node_or_null(NodePath(name_)) as RiverChannel
	if c == null:
		c = RiverChannel.new()
		c.name = name_
		_terrain.add_child(c)
		c.owner = _terrain.owner
	return c

static func _curve(pts: Array, closed := false) -> Curve3D:
	var curve := Curve3D.new()
	for p: Vector2 in pts:
		curve.add_point(Vector3(p.x, 0, p.y))
	if closed:
		curve.add_point(Vector3(pts[0].x, 0, pts[0].y))
	return curve

func _relief() -> void:
	for name_: String in CHANNELS:
		var d: Dictionary = CHANNELS[name_]
		var c := _channel(name_)
		c.curve = _curve(d.pts)
		c.width = d.width
		c.depth = d.depth
		c.bank = d.bank
		c.dry = true
		c.smooth = true
	for name_: String in RISES:
		var d: Array = RISES[name_]
		var c := _channel(name_)
		var pts: Array = []
		for p in _blob(d[0], d[1], _rng.randf_range(-14.0, 14.0), 0.2, 7):
			pts.append(p)
		c.curve = _curve(pts, true)
		c.depth = d[2]
		c.bank = maxf(3.2, float(d[2]) * 3.0)
		c.filled = true
		c.raised = true
		c.smooth = true
	_terrain.compute_heights()
	_channels = _terrain.channels().map(func(c: RiverChannel): return {"c": c, "pts": c.outline_points()})

func _blob(centre: Vector2, half: Vector2, turn: float, jitter := 0.2, corners := 11, squarish := 1.0) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in corners:
		var a := TAU * (i + _rng.randf_range(-0.28, 0.28)) / corners
		var v := Vector2(cos(a), sin(a))
		v = v.sign() * Vector2(pow(absf(v.x), squarish), pow(absf(v.y), squarish))
		out.append(centre + (v * half * (1.0 + _rng.randf_range(-jitter, jitter))).rotated(deg_to_rad(turn)))
	return out

# ================================================================== helpers for nodes

func _group(root: Node, name_: String) -> Node3D:
	var g := Node3D.new()
	g.name = name_
	root.add_child(g)
	g.owner = root
	return g

func _baked(parent: Node, root: Node, name_: String, mesh: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.set_script(load("res://scripts/world/map/map_mesh.gd"))
	mi.name = name_
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	mi.owner = root
	return mi

## Saves a MeshKit build without materials and returns it as a resource on disk.
static func _store(built: ArrayMesh, path: String) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for i in built.get_surface_count():
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, built.surface_get_arrays(i))
		mesh.surface_set_name(i, built.surface_get_name(i))
	ResourceSaver.save(mesh, path)
	mesh.take_over_path(path)
	return mesh

func _story(root: Node) -> void:
	var group := _group(root, "Story")
	var script: Script = load("res://scripts/world/map/map_prop.gd")
	var index := 0
	for s: Array in STORY:
		var node := Node3D.new()
		node.set_script(script)
		index += 1
		node.name = "%s%d" % [String(s[0]).get_slice("#", 0).to_pascal_case(), index]
		node.set("kind", s[0])
		node.set("solid", s[4])
		node.transform = Transform3D(Basis.from_euler(Vector3(0, deg_to_rad(s[3]), 0)), Vector3(s[1], 0, s[2]))
		group.add_child(node)
		node.owner = root

## Grated inlet slabs lying in the end of a ditch where it goes under a road. They follow
## the slope, so they need no collision.
func _culverts(root: Node) -> void:
	var kit := MeshKit.new()
	for inlet: Array in INLETS:
		var end: Vector2 = inlet[0]
		var out: Vector2 = (inlet[1] as Vector2).normalized()
		var side := out.orthogonal()
		var at := func(t: float, s: float, lift: float) -> Vector3:
			var p: Vector2 = end + out * t + side * s
			return Vector3(p.x, _height(p) + lift, p.y)
		var sheet := func(key: String, t0: float, t1: float, s0: float, s1: float, lift: float) -> void:
			var nt := maxi(1, ceili((t1 - t0) / 0.3))
			var ns := maxi(1, ceili((s1 - s0) / 0.4))
			for i in nt:
				for j in ns:
					var a := lerpf(t0, t1, float(i) / nt)
					var b := lerpf(t0, t1, float(i + 1) / nt)
					var c := lerpf(s0, s1, float(j) / ns)
					var d := lerpf(s0, s1, float(j + 1) / ns)
					kit.poly(key, [at.call(a, c, lift), at.call(b, c, lift), at.call(b, d, lift)], Vector3.UP)
					kit.poly(key, [at.call(a, c, lift), at.call(b, d, lift), at.call(a, d, lift)], Vector3.UP)
		sheet.call("concrete", 0.4, 2.2, -1.35, 1.35, 0.05)
		sheet.call("char", 0.7, 1.7, -0.7, 0.7, 0.075)
		for i in 7:
			var s := -0.66 + i * 0.22
			for k in 4:
				kit.tube("rust", at.call(0.7 + k * 0.25, s, 0.12), at.call(0.95 + k * 0.25, s, 0.12), 0.028, 0.028, 4, false)
		for s: float in [-1.42, 1.42]:
			for k in 6:
				kit.tube("concrete_dark", at.call(0.4 + k * 0.3, s, 0.08), at.call(0.7 + k * 0.3, s, 0.08), 0.09, 0.09, 5, false)
	var group := _group(root, "Culverts")
	_baked(group, root, "Inlets", _store(kit.build(), CULVERTS))

# ================================================================== vegetation

func _plant(kind: String, p: Vector2, scale_: float, solid: bool) -> void:
	var cell := Vector2i((p / 80.0).floor())
	var key := "%s|%d|%d|%d" % [kind, cell.x, cell.y, int(solid)]
	if not _plants.has(key):
		_plants[key] = []
	_plants[key].append([p, _rng.randf() * 360.0, scale_])
	var group := "tree" if kind.begins_with("tree") else kind
	_counts[group] = int(_counts.get(group, 0)) + 1

## Room for a trunk inside the walls: clear of everything built, of the ditches' beds and
## of the places the raid uses.
func _tree_fits(p: Vector2, space: float) -> bool:
	if absf(p.x) > BOUNDS.x - 1.6 or absf(p.y) > BOUNDS.y - 1.6:
		return false
	for off: Vector2 in [Vector2.ZERO, Vector2(1.2, 0), Vector2(-1.2, 0), Vector2(0, 1.2), Vector2(0, -1.2)]:
		if _wide.blocked(p + off) >= 0:
			return false
	if CLEARINGS.any(func(r: Rect2): return r.has_point(p)):
		return false
	return _height(p) > -0.45 and not _near_keep(p, 0.8) and not _crowded(p, space) and _track_dist(p) > 1.8

func _loose_fits(p: Vector2, keep_extra := 0.0) -> bool:
	return _close.blocked(p) < 0 and not _near_keep(p, keep_extra - 1.2) and absf(p.x) < BOUNDS.x + 40.0 and absf(p.y) < BOUNDS.y + 40.0

func _track_dist(p: Vector2) -> float:
	var best := INF
	for t: Array in TRACKS:
		for i in t[0].size() - 1:
			best = minf(best, p.distance_to(Geometry2D.get_closest_point_to_segment(p, t[0][i], t[0][i + 1])) - t[1])
	return best

func _grove(g: Array, inside: bool) -> void:
	var centre: Vector2 = g[0]
	var half: Vector2 = g[1]
	var species: Array = g[3]
	# A grove has a main species and a few of the others in it.
	var main: String = species[_rng.randi() % species.size()]
	var placed := 0
	for attempt in int(g[2]) * 14:
		if placed >= int(g[2]):
			break
		var a := _rng.randf() * TAU
		var r := pow(_rng.randf(), 0.68)
		# The outline bulges and pinches.
		var reach := 1.0 + 0.45 * _noise.get_noise_2d(centre.x + cos(a) * 30.0, centre.y + sin(a) * 30.0)
		var p := centre + Vector2(cos(a), sin(a)) * r * half * reach
		var space := _rng.randf_range(2.7, 4.2)
		if inside:
			if not _tree_fits(p, space):
				continue
		elif (absf(p.x) < BOUNDS.x + 2.5 and absf(p.y) < BOUNDS.y + 2.5) or _crowded(p, space) or _wide.blocked(p) >= 0:
			continue
		var kind: String = main if _rng.randf() < 0.55 else species[_rng.randi() % species.size()]
		# Big in the middle, young growth at the edge.
		var size := _rng.randf_range(0.85, 1.22) * (1.0 - 0.38 * r * r)
		if _rng.randf() < 0.08:
			size *= 0.65
		_plant(kind, p, size, inside)
		_take(p)
		placed += 1
	# Shrubs and long grass in a broken fringe.
	var area := half.x + half.y
	for i in int(area * 0.5):
		var a := _rng.randf() * TAU
		var p := centre + Vector2(cos(a), sin(a)) * half * _rng.randf_range(0.8, 1.35)
		if _noise.get_noise_2d(p.x * 2.0, p.y * 2.0) < -0.12 or not _loose_fits(p, 0.6) or _track_dist(p) < 1.0:
			continue
		_plant("bush", p, _rng.randf_range(0.55, 1.25), false)
		_tufts(p + Vector2(_rng.randf_range(-1.6, 1.6), _rng.randf_range(-1.6, 1.6)), 2, 1.1)
	# Deadfall where the ground is level.
	if inside and half.x > 9.0 and _rng.randf() < 0.65:
		var p := centre + Vector2(_rng.randf_range(-0.6, 0.6), _rng.randf_range(-0.6, 0.6)) * half
		var flat := true
		for off: Vector2 in [Vector2.ZERO, Vector2(3, 0), Vector2(-3, 0), Vector2(0, 3), Vector2(0, -3)]:
			flat = flat and absf(_height(p + off)) < 0.02 and _wide.blocked(p + off) < 0
		if flat and not _near_keep(p, 2.0) and _track_dist(p) > 3.0:
			_plant("stump", p + Vector2(3.8, 1.0), _rng.randf_range(0.6, 0.9), true)

## A small irregular cluster of grass.
func _tufts(at: Vector2, count: int, spread: float) -> void:
	for i in count:
		var p := at + Vector2.from_angle(_rng.randf() * TAU) * spread * sqrt(_rng.randf())
		if _loose_fits(p) and _track_dist(p) > 0.25:
			_plant("grass_tuft", p, _rng.randf_range(0.7, 1.5), false)

## Clumps strung along a line, offset to either side, with bare gaps.
func _strip(line: Array, offset: Vector2, every: float, count: int, spread: float) -> void:
	for i in line.size() - 1:
		var a: Vector2 = line[i]
		var b: Vector2 = line[i + 1]
		var dir := (b - a).normalized()
		var along := _rng.randf() * every
		while along < a.distance_to(b):
			var s := 1.0 if _rng.randf() < 0.5 else -1.0
			var p := a + dir * along + dir.orthogonal() * s * _rng.randf_range(offset.x, offset.y)
			if _noise.get_noise_2d(p.x * 1.7, p.y * 1.7) > -0.18:
				_tufts(p, count + _rng.randi_range(-1, 2), spread)
			along += every * _rng.randf_range(0.5, 1.6)

func _vegetation(root: Node) -> void:
	for g: Array in GROVES:
		_grove(g, true)
	for g: Array in OUTER_GROVES:
		_grove(g, false)
	for h: Array in HEDGES:
		var a: Vector2 = h[0]
		var b: Vector2 = h[1]
		var d := 0.0
		while d < a.distance_to(b):
			d += _rng.randf_range(1.3, 2.6)
			var p := a.move_toward(b, d) + Vector2(_rng.randf_range(-1.2, 1.2), _rng.randf_range(-1.2, 1.2))
			if _noise.get_noise_2d(p.x * 3.0, p.y * 3.0) < -0.25 or not _loose_fits(p, 0.8) or _track_dist(p) < 1.2:
				continue
			_plant("bush", p, _rng.randf_range(0.7, 1.45), false)
			_tufts(p, 2, 1.3)
			if _rng.randf() < 0.13 and _tree_fits(p, 3.0):
				_plant(FIR[_rng.randi() % 2], p, _rng.randf_range(0.5, 0.85), true)
				_take(p)
	# Wet places grow thickest: ditch and gully sides, with stones in their beds.
	for entry: Dictionary in _channels:
		var c: RiverChannel = entry.c
		var line: Array = Array(entry.pts)
		if c.raised or c.filled:
			continue
		_strip(line, Vector2(0.5, c.width * 0.5 + 0.4), 2.8, 3, 1.1)
		for i in line.size() - 1:
			if _rng.randf() < 0.45:
				var p: Vector2 = (line[i] as Vector2).lerp(line[i + 1], _rng.randf()) + Vector2(_rng.randf_range(-0.8, 0.8), _rng.randf_range(-0.8, 0.8))
				if _loose_fits(p, 0.6):
					_plant("rock", p, _rng.randf_range(0.25, 0.65), false)
			if _rng.randf() < 0.3:
				var p: Vector2 = (line[i] as Vector2).lerp(line[i + 1], _rng.randf()) + Vector2.from_angle(_rng.randf() * TAU) * (c.width * 0.5 + 1.0)
				if _loose_fits(p, 0.8) and _track_dist(p) > 1.0:
					_plant("bush", p, _rng.randf_range(0.5, 1.0), false)
	# Crowns of the rises: stones and a few shrubs.
	for entry: Dictionary in _channels:
		var c: RiverChannel = entry.c
		if not (c.raised and c.filled):
			continue
		var mid := Vector2.ZERO
		for p: Vector2 in entry.pts:
			mid += p
		mid /= entry.pts.size()
		for i in 3:
			var p := mid + Vector2(_rng.randf_range(-7, 7), _rng.randf_range(-4, 4))
			if _loose_fits(p, 0.8):
				_plant("rock", p, _rng.randf_range(0.4, 0.9), false)
	# Unmown strips along fences and road shoulders.
	for f: Array in _fences:
		_strip([f[0], f[1]], Vector2(0.45, 1.3), 7.5, 3, 0.8)
	for v: Array in VERGES:
		_strip([v[0], v[1]], Vector2(0.3, 2.2), 8.0, 2, 1.0)
	for x: float in [-348.4, 348.4]:
		_strip([Vector2(x, -208), Vector2(x, 208)], Vector2(0.2, 1.1), 11.0, 3, 0.9)
	for z: float in [-208.4, 208.4]:
		_strip([Vector2(-348, z), Vector2(348, z)], Vector2(0.2, 1.1), 11.0, 3, 0.9)
	# Sparse meadow patches in the old fields.
	for plot: Array in PLOTS:
		if plot[3] != "grass_dry":
			continue
		for i in int(plot[1].x * plot[1].y / 85.0):
			var p: Vector2 = plot[0] + Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * (plot[1] as Vector2)
			if _noise.get_noise_2d(p.x, p.y) > 0.12:
				_tufts(p, 5, 1.8)
	_write_plants(root)

func _write_plants(root: Node) -> void:
	var group := _group(root, "Vegetation")
	var script: Script = load("res://scripts/world/map/map_scatter.gd")
	var keys := _plants.keys()
	keys.sort()
	for key: String in keys:
		var parts := key.split("|")
		var node := Node3D.new()
		node.set_script(script)
		node.name = "%s_%s_%s%s" % [parts[0].to_pascal_case(), parts[1], parts[2], "" if parts[3] == "1" else "_Soft"]
		var points := PackedVector3Array()
		var yaws := PackedFloat32Array()
		var scales := PackedFloat32Array()
		for t: Array in _plants[key]:
			points.append(Vector3(snappedf(t[0].x, 0.01), 0.0, snappedf(t[0].y, 0.01)))
			yaws.append(snappedf(t[1], 0.1))
			scales.append(snappedf(t[2], 0.01))
		node.set("kind", parts[0])
		node.set("solid", parts[3] == "1")
		node.set("points", points)
		node.set("yaws", yaws)
		node.set("scales", scales)
		group.add_child(node)
		node.owner = root

# ================================================================== ground patches

## Adds a flat polygon in 6 m pieces, leaving building floors alone.
func _fill(tools_: Dictionary, key: String, poly: PackedVector2Array, ragged := true) -> void:
	if ragged:
		poly = _ragged(poly)
	var box := Rect2(poly[0], Vector2.ZERO)
	for p in poly:
		box = box.expand(p)
	var pieces: Array = [poly]
	for floor_: PackedVector2Array in _footprints:
		var next: Array = []
		for piece: PackedVector2Array in pieces:
			var cut := Geometry2D.clip_polygons(piece, floor_)
			# A hole means the building sits wholly inside the patch: drop the patch.
			if cut.any(func(c: PackedVector2Array): return Geometry2D.is_polygon_clockwise(c) != Geometry2D.is_polygon_clockwise(piece)):
				continue
			next.append_array(cut)
		pieces = next
	var y: float = LAYER[key]
	for piece: PackedVector2Array in pieces:
		var idx := Geometry2D.triangulate_polygon(piece)
		for k in range(0, idx.size(), 3):
			var a := piece[idx[k]]
			var b := piece[idx[k + 1]]
			var c := piece[idx[k + 2]]
			if absf((b - a).cross(c - a)) < 0.02:
				continue
			# Clockwise from above, so the front faces up.
			if (b - a).cross(c - a) < 0.0:
				var swap := b
				b = c
				c = swap
			for v: Vector2 in [a, b, c]:
				tools_[key].append(Vector3(v.x, y, v.y))

## Breaks an outline's straight runs into a frayed edge. The same edge always frays alike.
func _ragged(poly: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var n := maxi(1, ceili(a.distance_to(b) / 1.5))
		var normal := (b - a).normalized().orthogonal()
		for k in n:
			var p := a.lerp(b, float(k) / n)
			var coarse := _noise.get_noise_2d(p.x * 2.1 + 17.0, p.y * 2.1)
			var fine := _noise.get_noise_2d(p.x * 7.3, p.y * 7.3 + 41.0)
			var reach := minf(1.6, 0.15 + poly[0].distance_to(poly[poly.size() / 2]) * 0.09)
			out.append(p + normal * (coarse * 1.4 + fine * 0.7) * reach)
	# Fraying can fold a narrow shape over itself; keep the plain one then.
	return out if not Geometry2D.triangulate_polygon(out).is_empty() else poly

## A strip with a wandering width, broken into lengths.
func _worn(tools_: Dictionary, key: String, line: Array, half: float, gaps: bool) -> void:
	var pts := PackedVector2Array()
	for i in line.size() - 1:
		var a: Vector2 = line[i]
		var b: Vector2 = line[i + 1]
		var n := maxi(1, ceili(a.distance_to(b) / 2.6))
		for k in n:
			pts.append(a.lerp(b, float(k) / n))
	pts.append(line[line.size() - 1])
	var prev: Array = []
	for i in pts.size():
		var dir := (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var p := pts[i]
		var wobble := _noise.get_noise_2d(p.x * 2.4, p.y * 2.4)
		var w := half * clampf(1.0 + wobble * 1.3 + _rng.randf_range(-0.22, 0.22), 0.3, 1.9)
		var shift := dir.orthogonal() * _noise.get_noise_2d(p.y * 3.1, p.x * 3.1) * half * 0.6
		var cur := [p + shift + dir.orthogonal() * w, p + shift - dir.orthogonal() * w * _rng.randf_range(0.7, 1.15)]
		if not prev.is_empty() and not (gaps and _noise.get_noise_2d(p.x * 0.9 + 57.0, p.y * 0.9) < -0.2):
			var quad := Geometry2D.convex_hull(PackedVector2Array([prev[0], prev[1], cur[0], cur[1]]))
			quad.resize(quad.size() - 1)
			_fill(tools_, key, quad, false)
		prev = cur

func _patches(root: Node) -> void:
	var tris := {"dirt": PackedVector3Array(), "grass_dry": PackedVector3Array(), "gravel": PackedVector3Array()}
	# Soil and moisture variation over the open land, drawn out along the fall of the
	# ground to the south-west, in drifts with bare lawn between.
	var broad := FastNoiseLite.new()
	broad.seed = SEED + 1
	broad.frequency = 0.012
	var x := -392.0
	while x < 392.0:
		var z := -252.0
		while z < 252.0:
			var p := Vector2(x, z) + Vector2(_rng.randf_range(-7, 7), _rng.randf_range(-7, 7))
			var density := broad.get_noise_2d(p.x, p.y)
			if density > 0.02 and _rng.randf() < 0.4 + density:
				var damp := broad.get_noise_2d(p.x + 400.0, p.y - 250.0)
				var key := "dirt" if damp > 0.18 else "grass_dry"
				var long_ := _rng.randf_range(3.0, 11.0)
				_fill(tris, key, _blob(p, Vector2(long_, long_ * _rng.randf_range(0.3, 0.65)), -24.0 + _rng.randf_range(-18, 18), 0.38, 11))
			z += 13.0
		x += 13.0
	for plot: Array in PLOTS:
		_fill(tris, plot[3], _blob(plot[0], plot[1], plot[2], 0.13, 15, 0.6 if plot[3] != "dirt" else 0.8))
	# Bare, needle-strewn floors under the woods.
	for g: Array in GROVES + OUTER_GROVES:
		for i in 3:
			var half: Vector2 = g[1]
			var p: Vector2 = g[0] + Vector2(_rng.randf_range(-0.55, 0.55), _rng.randf_range(-0.55, 0.55)) * half
			_fill(tris, "dirt", _blob(p, half * _rng.randf_range(0.3, 0.62), _rng.randf_range(-40, 40), 0.34, 11))
	for entry: Dictionary in _channels:
		var c: RiverChannel = entry.c
		if not c.raised and not c.filled:
			_worn(tris, "dirt", Array(entry.pts), 0.85, false)
	for t: Array in TRACKS:
		_worn(tris, t[2], t[0], t[1], false)
	for v: Array in VERGES:
		_worn(tris, "gravel", [v[0], v[1]], 0.75, true)
	var mesh := ArrayMesh.new()
	var total := 0
	for key: String in tris:
		var verts: PackedVector3Array = tris[key]
		var normals := PackedVector3Array()
		normals.resize(verts.size())
		normals.fill(Vector3.UP)
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_name(mesh.get_surface_count() - 1, key)
		total += verts.size() / 3
	ResourceSaver.save(mesh, PATCHES)
	# drape.gd rewrites this copy along the terrain.
	ResourceSaver.save(mesh, PATCHES_DRAPED)
	mesh.take_over_path(PATCHES_DRAPED)
	var node := root.get_node("Paving/GroundPatches") as MeshInstance3D
	node.mesh = mesh
	print("ground patches: %d triangles" % total)
