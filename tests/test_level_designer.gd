extends RefCounted
## Comprehensive test suite for the Procedural Level Designer plugin.

var t

func test_ld_layout_data_structure() -> void:
	var layout := LDLayout.new()
	layout.building_name = "TestFacility"
	layout.generation_seed = 42

	var f0 := layout.get_active_floor()
	t.check(f0 != null, "Layout initializes with default ground floor")
	t.eq(f0.floor_index, 0, "Ground floor has index 0")

	# Add room
	var r := LDRoom.new("", Rect2(0, 0, 6, 8), "lab")
	f0.add_room(r)
	t.eq(f0.rooms.size(), 1, "Floor has 1 room")
	t.check(f0.get_room(r.id) != null, "Can retrieve room by id")

	# Add opening
	var op := LDOpening.new("", LDTypes.OpeningType.DOOR)
	op.room_a_id = r.id
	op.wall_start = Vector2(0, 0)
	op.wall_end = Vector2(6, 0)
	f0.add_opening(op)
	t.eq(f0.openings.size(), 1, "Floor has 1 opening")

	# Add corridor
	var cor := LDCorridor.new("", PackedVector2Array([Vector2(0, -1), Vector2(10, -1)]), 2.0)
	f0.add_corridor(cor)
	t.eq(f0.corridors.size(), 1, "Floor has 1 corridor")

	# Serialization roundtrip
	var dict := layout.to_dict()
	var restored := LDLayout.from_dict(dict)
	t.eq(restored.building_name, "TestFacility", "Building name restored")
	t.eq(restored.floors.size(), 1, "Floor count restored")
	var restored_f0 := restored.floors[0]
	t.eq(restored_f0.rooms.size(), 1, "Room count restored")
	var restored_r: LDRoom = restored_f0.rooms.values()[0]
	t.eq(restored_r.room_type, "lab", "Room type restored")
	t.eq(restored_r.rect.size, Vector2(6, 8), "Room size restored")

func test_ld_history_undo_redo() -> void:
	var layout := LDLayout.new()
	var history := LDHistory.new(layout)

	history.record_state()
	var r1 := LDRoom.new("", Rect2(0, 0, 5, 5), "office")
	layout.get_active_floor().add_room(r1)
	t.eq(layout.get_active_floor().rooms.size(), 1, "Room added")

	# Undo
	t.check(history.can_undo(), "History can undo")
	var undone := history.undo()
	t.check(undone, "Undo succeeded")
	t.eq(layout.get_active_floor().rooms.size(), 0, "Room reverted on undo")

	# Redo
	t.check(history.can_redo(), "History can redo")
	var redone := history.redo()
	t.check(redone, "Redo succeeded")
	t.eq(layout.get_active_floor().rooms.size(), 1, "Room restored on redo")

func test_ld_procedural_generator_determinism() -> void:
	var p1 := LDGeneratorParams.new()
	p1.seed_value = 777
	p1.building_width = 40.0
	p1.building_depth = 30.0
	p1.wing_layout = LDGeneratorParams.WingLayout.CENTRAL_SPINE

	var layout_a := LDLayoutGenerator.generate(p1)
	var layout_b := LDLayoutGenerator.generate(p1)

	var rooms_a := layout_a.get_all_rooms()
	var rooms_b := layout_b.get_all_rooms()
	t.eq(rooms_a.size(), rooms_b.size(), "Deterministic room count")

	for i in range(rooms_a.size()):
		t.eq(rooms_a[i].rect, rooms_b[i].rect, "Deterministic room rect at index %d" % i)
		t.eq(rooms_a[i].room_type, rooms_b[i].room_type, "Deterministic room type at index %d" % i)

func test_ld_connectivity_validator() -> void:
	var params := LDGeneratorParams.new()
	params.seed_value = 12345
	params.num_floors = 1
	var layout := LDLayoutGenerator.generate(params)

	var result := LDConnectivityValidator.validate(layout)
	t.check(result.is_valid, "Generated layout passes connectivity validation")
	t.check(result.accessible_rooms_count > 0, "Generated layout has accessible rooms")
	t.eq(result.errors.size(), 0, "No accessibility errors on generated spine layout")

func test_ld_3d_architecture_mesh_builder() -> void:
	var params := LDGeneratorParams.new()
	params.seed_value = 999
	params.num_floors = 2
	var layout := LDLayoutGenerator.generate(params)

	var builder_params := LDBuilderParams.new()
	builder_params.generate_collisions = true
	builder_params.generate_ceilings = true

	var root_3d := LDMeshBuilder.build_layout_3d(layout, builder_params)
	t.check(root_3d != null, "3D root node generated")
	t.eq(root_3d.get_child_count(), 3, "Root contains Floor 1, Floor 2, and Stairwells")

	# Check presence of StaticBody3D collision nodes
	var bodies := root_3d.find_children("*", "StaticBody3D", true, false)
	t.check(bodies.size() > 10, "Procedural architecture generates solid collision bodies")
	root_3d.free()

func test_ld_gameplay_and_dressing_pass() -> void:
	var params := LDGeneratorParams.new()
	params.seed_value = 456
	var layout := LDLayoutGenerator.generate(params)

	var full_level := LDSceneConstructor.construct_full_level(layout)
	t.check(full_level != null, "Full level constructed")

	var gameplay := full_level.find_child("GameplayElements", true, false)
	t.check(gameplay != null, "Gameplay elements node present")

	var dressing := full_level.find_child("DressingAndProps", true, false)
	t.check(dressing != null, "Dressing & props node present")

	# Verify presence of tactical markers
	var markers := full_level.find_children("*", "Marker3D", true, false)
	t.check(markers.size() > 0, "Tactical loot/ambush markers placed")

	full_level.free()

func test_ld_export_scene() -> void:
	var params := LDGeneratorParams.new()
	params.seed_value = 888
	var layout := LDLayoutGenerator.generate(params)

	var full_level := LDSceneConstructor.construct_full_level(layout, null, null, true)
	var test_export_path := "user://test_export_level.tscn"
	var err := LDSceneConstructor.export_to_scene_file(full_level, test_export_path)
	t.eq(err, OK, "Scene export returns OK")
	t.check(FileAccess.file_exists(test_export_path), "Exported scene file exists on disk")

	# Verify loading the exported scene
	var loaded_scene := load(test_export_path) as PackedScene
	t.check(loaded_scene != null, "Exported scene loads cleanly as PackedScene")
	var instance := loaded_scene.instantiate()
	t.check(instance != null, "Exported scene instantiates properly")

	full_level.free()
	instance.free()

func test_ld_web_scene_importer() -> void:
	const LDWebImporter := preload("res://tools/scene_editor/ld_web_importer.gd")

	var sample_web_json := """{
  "version": 1,
  "generator": "Godot 3D Scene Designer",
  "objects": [
    {
      "id": "obj_rock_1",
      "name": "Boulder_North",
      "type": "prop",
      "category": "nature",
      "kind": "rock",
      "position": { "x": 10.0, "y": 0.0, "z": -15.0 },
      "rotation": { "y": 0.5 },
      "scale": { "x": 1.5, "y": 1.5, "z": 1.5 },
      "extra": {}
    },
    {
      "id": "obj_scav_1",
      "name": "Scavenger_Patrol",
      "type": "character",
      "category": "characters",
      "kind": "scavenger",
      "position": { "x": 5.0, "y": 0.0, "z": -5.0 },
      "rotation": { "y": 0.0 },
      "scale": { "x": 1.0, "y": 1.0, "z": 1.0 },
      "extra": { "squad_id": "patrol_alpha", "chance": 1.0 }
    },
    {
      "id": "obj_door_1",
      "name": "Armory_Security_Door",
      "type": "door",
      "category": "triggers",
      "kind": "metal_door",
      "base_size": [ 1.2, 2.2, 0.2 ],
      "position": { "x": 0.0, "y": 0.0, "z": 0.0 },
      "rotation": { "y": 1.57 },
      "scale": { "x": 1.0, "y": 1.0, "z": 1.0 },
      "extra": { "key_id": "key_armory", "material": "metal", "open": false }
    },
    {
      "id": "obj_crate_1",
      "name": "Ammo_Supply_Crate",
      "type": "container",
      "category": "containers",
      "kind": "crate",
      "position": { "x": -4.0, "y": 0.0, "z": 2.0 },
      "rotation": { "y": 0.0 },
      "scale": { "x": 1.0, "y": 1.0, "z": 1.0 },
      "extra": { "label": "Military Ammo Crate", "table": "weapon_crate" }
    },
    {
      "id": "obj_extract_1",
      "name": "Rooftop_Extraction",
      "type": "extraction",
      "category": "triggers",
      "kind": "extract_beacon",
      "position": { "x": 20.0, "y": 5.0, "z": 20.0 },
      "rotation": { "y": 0.0 },
      "scale": { "x": 1.0, "y": 1.0, "z": 1.0 },
      "extra": { "title": "Rooftop Heli", "countdown": 10.0 }
    },
    {
      "id": "obj_wall_brick",
      "name": "Armory_Brick_Wall",
      "type": "wall",
      "category": "walls",
      "kind": "brick",
      "position": { "x": 0.0, "y": 1.6, "z": -4.0 },
      "rotation": { "y": 0.0 },
      "scale": { "x": 6.0, "y": 3.2, "z": 0.25 },
      "extra": { "material": "brick" }
    }
  ]
}"""

	var scene_root := LDWebImporter.import_web_scene_json(sample_web_json)
	t.check(scene_root != null, "Scene root successfully parsed")
	t.eq(scene_root.get_child_count(), 6, "All 6 objects instantiated as nodes")

	var brick_wall := scene_root.find_child("Armory_Brick_Wall", true, false)
	t.check(brick_wall is MapProp, "Wall is MapProp")
	t.eq((brick_wall as MapProp).kind, "wall_brick", "Wall material kind matches")

	var rock := scene_root.find_child("Boulder_North", true, false)
	t.check(rock is MapProp, "Rock is MapProp")
	t.eq((rock as MapProp).kind, "rock", "Rock kind matches")

	var scav := scene_root.find_child("Scavenger_Patrol", true, false)
	t.check(scav is MapSpawn, "Scavenger is MapSpawn")
	t.check("scavenger" in (scav as MapSpawn).kinds, "Scavenger spawn kind matches")
	t.eq((scav as MapSpawn).squad_id, "patrol_alpha", "Squad ID matches")

	var door := scene_root.find_child("Armory_Security_Door", true, false)
	t.check(door is MapDoor, "Door is MapDoor")
	t.eq((door as MapDoor).key_id, "key_armory", "Door key_id matches")
	t.eq((door as MapDoor).material, "metal", "Door material matches")

	var cont := scene_root.find_child("Ammo_Supply_Crate", true, false)
	t.check(cont is MapContainer, "Container is MapContainer")
	t.eq((cont as MapContainer).table, "weapon_crate", "Container loot table matches")

	var ext := scene_root.find_child("Rooftop_Extraction", true, false)
	t.check(ext is MapExtraction, "Extract is MapExtraction")
	t.eq((ext as MapExtraction).title, "Rooftop Heli", "Extract title matches")

	var out_path := "user://test_web_imported_scene.tscn"
	var save_err := LDWebImporter.save_imported_scene(scene_root, out_path)
	t.eq(save_err, OK, "Saving imported scene returned OK")
	t.check(FileAccess.file_exists(out_path), "Exported file exists on disk")

	var loaded_scene := load(out_path) as PackedScene
	t.check(loaded_scene != null, "Exported scene loaded as PackedScene")
	var instance := loaded_scene.instantiate()
	t.check(instance != null, "Exported scene instantiates properly")

	scene_root.free()
	instance.free()

