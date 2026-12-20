extends RefCounted

const Evidence := preload("res://scripts/lore/evidence.gd")
const Sites := preload("res://scripts/lore/sites.gd")
const Fieldwork := preload("res://scripts/lore/fieldwork.gd")
const FieldTest := preload("res://tests/test_field_os.gd")
var t

func test_sites_and_imports() -> void:
	var registry := Evidence.catalogue()
	for id: String in registry:
		var row: Dictionary = registry[id]
		t.check(row.site in Sites.PLACEMENTS.get(row.zone, {}), id+" has a physical placement")
		t.check(not RecordNote.RECORDS.has(id), id+" is independent of mission progress")
		if row.kind == "radio":
			t.check(Evidence.voiced(id), id+" has imported audio")
			var take := load(Evidence.AUDIO % id) as AudioStreamOggVorbis
			t.check(take != null and not take.loop and take.get_length() > 1, id+" non-looping take")
	for map: String in Sites.PLACEMENTS:
		var world := Zone.new()
		if map == "woodlands":
			for spec in Sites.PLACEMENTS[map].values():
				world.landmarks[spec[2]] = Vector3.ZERO
		Fieldwork.dress(world, map)
		var collection := world.get_node("FieldRecords")
		t.eq(collection.get_child_count(), Sites.PLACEMENTS[map].size(), map+" sites")
		for station in collection.get_children():
			var art := station.get_child(0)
			t.check(art.has_node("PrintedEvidence"), station.site+" built artwork")
			var display := art.get_node("PrintedEvidence") as MeshInstance3D
			var papers := PackedStringArray()
			for row in station.records:
				if row.kind == "document":
					papers.append(row.id)
			t.eq(display.mesh.get_meta("documents"), papers, station.site+" matches physical print")
			t.check(display.material_override.get_shader_parameter("artwork") != null, station.site+" imported stock")
			t.check(not station.radio_ids.is_empty() and not papers.is_empty(), station.site+" recording and paper")
		world.free()

func test_badlands_cargo() -> void:
	var world := Zone.new()
	world.rng = RandomNumberGenerator.new()
	world.rng.seed = 2035
	var plan: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(
		"res://data/terrain/badlands_plan.json"))
	var used := {}
	for site in plan.sites:
		world.poi(site[0], Vector2(site[1], site[3]))
	for index in plan.units.size():
		var row: Array = plan.units[index]
		if not row[9]:
			continue
		var district := int(row[0])
		var first := not used.has(district)
		var before := world.containers.size()
		var xf := Transform3D(Basis(Vector3.UP, -deg_to_rad(row[8])), Vector3(row[2], row[3], row[4]))
		Sites.Badlands.place(world, world, district, row[1], xf, plan.rooms[index], first)
		var household: bool = row[1] in ["Cottage","Home","Duplex","Trailer"]
		t.eq(world.containers.size()-before, (5 if household else 1)+int(first), row[1]+" supply count")
		if household:
			for n in 5:
				t.check(world.containers[before+n].has_meta("fixture"),"house supplies resolve to fittings")
		t.check(ItemDB.loot_tables.has(world.containers[before].table_id), row[1]+" supplies")
		if first and Sites.Badlands.CARGO.has(district):
			var id: String = Sites.Badlands.CARGO[district]
			var contents: Array = world.containers.back().grid.stacks()
			t.check(contents.any(func(s): return s.id == id and s.found_in_raid), id+" in courier cargo")
		used[district] = true
	t.eq(used.size(), plan.sites.size(), "every district has searchable stores")
	t.eq(plan.stops.size(), Sites.Badlands.STOPS.size(), "roadside equipment list")
	for stop in plan.stops:
		var kit: Array = Sites.Badlands.STOPS[stop[0]]
		t.check(ItemDB.loot_tables.has(kit[1]), stop[0]+" supplies")
	for id: String in ItemDB.items:
		if id.begins_with("bl_"):
			t.check(ResourceLoader.exists(ItemModels.LOOT+id+".res"), id+" has a pickup mesh")
			t.check(ItemIcons.small(id) != null and ItemIcons.large(id) != null, id+" has both icons")
	world.free()

func test_spatial_and_manual_playback() -> void:
	Profile.new_profile()
	Profile.loadout = Loadout.new()
	var pockets := Profile.loadout.pockets
	for x in pockets.width:
		t.check(pockets.place(ItemStack.create("med_bandage"), Vector2i(x, 0), false), "fill pockets")
	t.check(pockets.find_space(ItemStack.create("med_bandage")).is_empty(), "no free cells")
	var raid := FieldTest.FieldRaid.new()
	raid.setup(Raid.roll_conditions(Profile.begin_raid(), [], "everglades"))
	t.add_child(raid)
	Fieldwork.dress(raid.zone, "everglades")
	Fieldwork.connect_player(raid, raid.zone)
	var device := Evidence.receiver()
	var station := raid.zone.get_node("FieldRecords/Evidence_visitor")
	var id: String = station.radio_ids[0]
	var before: Dictionary = Profile.loadout.to_dict()
	var subtitles: bool = Game.settings.radio_subtitles
	var volume: float = Game.settings.radio_volume
	Game.settings.radio_subtitles = true
	raid.player.position = station.position + Vector3.BACK * 3
	await t.get_tree().physics_frame
	device._physics_process(.5)
	t.eq(Evidence.current(), id, "walk into range for public recording")
	t.eq(device.strip.caption, Evidence.record(id).body, "spatial transcript")
	t.check(device.spatial.playing and not device.archive.playing, "one physical receiver")
	t.check(Evidence.discovered().is_empty(), "overhearing a transmission grants no copy")
	raid.player.position += Vector3.BACK * 20
	device._physics_process(.5)
	t.eq(Evidence.current(), "", "out of range stops the recording")
	raid.player.position = station.position + Vector3.BACK * 2
	device._physics_process(30)
	t.eq(Evidence.current(), "", "no unsolicited repeat on returning")
	station.interact(raid.player)
	station.interact(raid.player)
	t.eq(Evidence.discovered().size(), station.records.size(), "rapid inspection is idempotent")
	t.eq(Profile.loadout.to_dict(), before, "field copies take no inventory cells")
	t.check(raid.pending_discoveries.is_empty(), "no extraction or objective changes")
	Evidence.play(id)
	t.check(device.archive.playing and not device.spatial.playing, "manual replay")
	Game.settings.radio_volume = .25
	Game.settings_changed.emit()
	t.check(is_equal_approx(device.archive.volume_db, linear_to_db(.25) - 4.0), "radio volume follows settings")
	raid.receiver().active = {"id": "priority"}
	device._physics_process(.01)
	t.eq(Evidence.current(), "", "existing mission audio preempts field audio")
	raid.radio.active.clear()
	Evidence.play(id)
	device._combat()
	t.eq(Evidence.current(), "", "combat takes priority")
	Game.settings.radio_volume = volume
	Game.settings.radio_subtitles = subtitles
	Game.settings_changed.emit()
	Evidence.play(id)
	raid.headless_test = true
	raid.abandon()
	t.eq(Evidence.current(), "", "abandonment stops even a manually replayed transmission")
	Profile.apply_raid_result(raid.get_meta("result"))
	t.check(id in Evidence.discovered(), "field copies survive abandonment")
	raid.free()
	t.eq(Evidence.receiver(), null, "receiver released on map exit")
