extends Node
## Generates the Eidolon scenes:
##   godot --headless --path . res://tools/maps/eidolon/build.tscn
## It OVERWRITES scenes/maps/eidolon, so change the generator and rebuild rather than
## hand-editing those scenes. layout.gd holds positions, specs.gd the floor plans,
## landscape.gd the land, structures.gd and core_hall.gd the one-off geometry, dressing.gd the rest.
## Brief: docs/development/eidolon/brief.md.

const L := preload("res://tools/maps/eidolon/layout.gd")
const Specs := preload("res://tools/maps/eidolon/specs.gd")
const Gen := preload("res://tools/maps/everglades/gen.gd")
const Shells := preload("res://tools/maps/eidolon/shells.gd")
const Land := preload("res://tools/maps/eidolon/landscape.gd")
const CoreHall := preload("res://tools/maps/eidolon/core_hall.gd")
const Structures := preload("res://tools/maps/eidolon/structures.gd")
const Dressing := preload("res://tools/maps/eidolon/dressing.gd")
const ROOT := "res://scenes/maps/eidolon/"

var failed := false
var warned := 0

func _ready() -> void:
	for dir in ["districts", "meshes", "buildings"]:
		var path := ProjectSettings.globalize_path(ROOT + dir)
		DirAccess.make_dir_recursive_absolute(path)
		# everything here is generator output, so nothing stale may survive a rebuild
		for f in DirAccess.get_files_at(path):
			DirAccess.remove_absolute(path.path_join(f))

	var land: RefCounted = Land.new()
	_district("ground", func(root: Node3D):
		land.ground(root)
		land.roads(root))
	_district("barriers", func(root: Node3D):
		land.forest(root)
		land.bounds(root)
		land.backdrop(root))
	_district("buildings", _buildings)
	_district("dressing", func(root: Node3D): Dressing.new().build(root))
	_district("encounters", _encounters)

	var zone: Node3D = (load("res://scripts/world/zone_eidolon.gd") as GDScript).new()
	zone.name = "Eidolon"
	var first: Array = L.INSERTIONS[0]
	zone.dev_spawn = Gen.at(Vector3(first[1], 0.1, first[2]), first[3])
	for id in ["ground", "barriers", "buildings", "dressing", "encounters"]:
		zone.add_child((load(ROOT + "districts/%s.tscn" % id) as PackedScene).instantiate())
	Gen.save_scene(zone, ROOT + "eidolon.tscn")
	zone.free()
	print("BUILD eidolon %s, %d placement warnings" % ["FAILED" if failed else "done", warned])
	get_tree().quit(1 if failed else 0)

func _district(id: String, fill: Callable) -> void:
	var root := Node3D.new()
	root.name = id.to_pascal_case()
	fill.call(root)
	Gen.save_scene(root, ROOT + "districts/%s.tscn" % id)
	root.free()

func _buildings(parent: Node3D) -> void:
	var specs := Specs.buildings()
	var fixtures := {"hq": [Structures.hq_sign], "sub": [Structures.sub_stair, CoreHall.build]}
	for key: String in specs:
		var b: RefCounted = Shells.new()
		b.out_root = ROOT
		for f: Callable in fixtures.get(key, []):
			b.fixtures.append(f)
		b.build(key, specs[key])
		for w: String in b.warnings:
			warned += 1
			print("  building: ", w)
		if not FileAccess.file_exists(ROOT + "buildings/%s.tscn" % key):
			failed = true
			continue
		parent.add_child((load(ROOT + "buildings/%s.tscn" % key) as PackedScene).instantiate())
	Structures.garage(parent)
	Structures.skybridge(parent)
	Structures.trench(parent)

func _encounters(parent: Node3D) -> void:
	var ins := Gen.group(parent, "Insertions")
	for def: Array in L.INSERTIONS:
		Gen.piece(ins, "map_insertion", String(def[0]).to_pascal_case(), Gen.at(Vector3(def[1], 0.1, def[2]), def[3]), {"id": def[0]})
	var ex := Gen.group(parent, "Extracts")
	for def: Array in L.EXTRACTS:
		Gen.piece(ex, "map_extraction", String(def[0]).to_pascal_case(), Gen.at(def[2]),
			{"id": def[0], "title": def[1], "radius": def[3], "countdown": def[4], "noise_radius": def[5], "needs_power": def[6]})
	Gen.piece(ex, "map_switchgear", "SubSwitchgear", Gen.at(L.SWITCHGEAR), {})
