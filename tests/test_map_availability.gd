extends RefCounted
## Player availability is separate from preserved map loading for tools.

var t

class ScreenRecorder extends Node:
	var calls: Array = []
	func show_screen(screen: String, params: Dictionary) -> void:
		calls.append([screen, params])

func test_registry_and_preserved_scenes() -> void:
	t.eq(Raid.active_zone_ids(), ["everglades"], "only Everglades is active")
	t.check(not Raid.is_zone_active("unknown"), "unknown ids cannot deploy")
	t.eq(Raid.ZONE_IDS.size(), 4, "all four extraction maps remain registered")
	for id: String in Raid.ZONE_IDS:
		t.eq(Raid.ZONE_STATES[id], Raid.MapState.ACTIVE if id == "everglades" else Raid.MapState.FROZEN, "%s has its intended state" % id)
		var zone := Raid.make_zone(id)
		t.check(zone != null and zone.scene_file_path == Raid.zone_scene_path(id), "%s remains instantiable for tools" % id)
		zone.free()

func test_game_deployment_gate() -> void:
	var previous := Game.main
	var recorder := ScreenRecorder.new()
	Game.main = recorder
	for id in ["perimeter", "terminal", "eidolon", "unknown"]:
		Game.deploy({"zone": id})
	Game.deploy({})
	t.eq(recorder.calls.size(), 0, "frozen, unknown and missing ids cannot reach the raid screen")
	var cond := Raid.roll_conditions(1, [], Raid.PRIMARY_ZONE)
	Game.deploy(cond)
	t.eq(recorder.calls.size(), 1, "active deployment reaches the raid screen")
	t.eq(recorder.calls[0], ["raid", {"conditions": cond}], "active conditions are preserved")
	Game.main = previous if is_instance_valid(previous) else null
	recorder.free()

func test_hub_recovers_stale_selection_and_rejects_frozen_deployment() -> void:
	Profile.new_profile()
	var hub = load("res://scripts/ui/hub.gd").new()
	var previous: String = hub.picked_zone
	hub.picked_zone = "terminal"
	t.add_child(hub)
	t.eq(hub.picked_zone, "everglades", "stale frozen selection returns to Everglades")
	t.eq(hub.conditions.zone, "everglades", "hub rolls Everglades conditions")
	var picker: Node = hub.ops_box.get_child(0).get_child(0).get_child(1)
	t.eq(picker.get_child_count(), 1, "normal map picker has exactly one entry")
	t.check("Everglades" in picker.get_child(0).text, "the visible entry is Everglades")
	hub._pick_zone("eidolon")
	t.eq(hub.conditions.zone, "everglades", "direct frozen selection is rejected")
	hub.conditions = Raid.roll_conditions(1, [], "terminal")
	var counter := Profile.raid_counter
	hub._deploy()
	t.eq(Profile.raid_counter, counter, "rejected deployment does not begin a profile raid")
	hub.picked_zone = previous
	hub.free()
