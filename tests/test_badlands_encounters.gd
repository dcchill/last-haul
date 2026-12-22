extends RefCounted

const Dispatch := preload("res://scripts/world/badlands/dispatch.gd")
const Encounters := preload("res://scripts/world/badlands/encounters.gd")
var t

func _carry(id: String) -> ItemStack:
	var stack := ItemStack.create(id)
	stack.found_in_raid = true
	t.check(Profile.loadout.add_auto(stack), "carry " + id)
	return stack

func test_dispatch_extraction() -> void:
	Profile.new_profile()
	var desk := Dispatch.new(Profile)
	var success := {"outcome": "extracted", "conditions": {"zone": "badlands"}}
	for task: Dictionary in Dispatch.CASES:
		for id: String in task.items:
			t.check(ItemDB.has(id), "registered issue " + id)
	var orders := _carry("bl_west_orders")
	t.eq(desk.visible_assignments()[0].state, "Extract", "orders in hand")
	Profile.loadout.remove_stack(orders)
	t.eq(desk.visible_assignments()[0].state, "Open", "discarding orders cancels ready state")
	_carry("bl_ellis_records")
	Profile.apply_raid_result(success.duplicate(true))
	t.eq(desk.visible_assignments()[1].location, "Camp Haven", "unresolved stop moves to Haven")
	Profile.tablet.tracked = "ellis_manifest"
	_carry("bl_haven_triage")
	t.eq(desk.visible_assignments()[1].state, "Extract", "partial progress carries over")
	Profile.apply_raid_result(success.duplicate(true))
	t.eq(Profile.tablet.tracked, "", "filed task no longer tracked")
	Profile.new_profile()
	t.check(Profile.load_save(), "load saved custody")
	t.eq(desk.visible_assignments()[1].state, "Filed", "both items filed across saves")
	t.check(Profile.tablet.guide.has("Ellis AFB / Seats on the last bus"), "guide debrief")
	_carry("bl_prototype")
	Profile.apply_raid_result({"outcome": "died", "conditions": {"zone": "badlands"}})
	t.eq(desk.visible_assignments()[2].location, "Proving Grounds", "death forfeits pending item")
	t.eq(desk.visible_assignments()[1].state, "Filed", "death preserves prior filing")
	Profile.new_profile()
	_carry("bl_west_orders")
	Profile.apply_raid_result({"outcome": "extracted", "conditions": {"zone": "everglades"}})
	Profile.apply_raid_result(success.duplicate(true))
	t.eq(desk.visible_assignments()[0].state, "Open", "neither another zone nor redeployed cargo counts")
	for id: String in Dispatch.CASES[3].items:
		_carry(id)
	Profile.apply_raid_result(success.duplicate(true))
	t.eq(desk.visible_assignments()[3].state, "Filed", "salvage filed in one trip")

func test_west_watch() -> void:
	Profile.new_profile()
	var raid := Raid.new()
	raid.setup(Raid.roll_conditions(4, [], "badlands"))
	Encounters._deploy_watch(raid, Vector3.ZERO)
	var recruit := Player.new()
	var other := Player.new()
	var watch := raid.scavengers
	t.eq(watch.size(), 2, "two sentries")
	for guard: Scavenger in watch:
		t.check(not raid.are_hostile(guard, recruit), "quiet approach")
		t.eq(guard.helmet_stack.id, "helmet_jcc_h7e", "issue helmet")
		t.eq(guard.gear_stacks[0].id, "armor_jcc_pc3", "issue carrier")
	raid.redline_alert = true
	raid.provoke_redline(recruit, watch[0])
	t.check(raid.are_hostile(recruit, watch[0]), "attacker can damage guard")
	t.check(raid.are_hostile(watch[1], recruit), "second sentry recognizes attacker")
	t.check(not raid.are_hostile(watch[1], other), "uninvolved player remains neutral")
	t.check(not raid.are_hostile(watch[1], watch[0]), "sentries allied")
	recruit.free()
	other.free()
	raid.free()

func test_badlands_deployment() -> void:
	Profile.new_profile()
	var raid := Raid.new()
	raid.headless_test = true
	var conditions := Raid.roll_conditions(4, [], "badlands")
	conditions.insertion = "ellis_apron"
	raid.setup(conditions)
	t.add_child(raid)
	var start := Time.get_ticks_msec()
	while not raid.started and Time.get_ticks_msec() - start < 90000:
		await t.get_tree().process_frame
	t.check(raid.started, "deployment started")
	if not raid.started:
		raid.free()
		return
	var svc := preload("res://scripts/field_os/service.gd").new()
	svc.setup(raid.player, raid, null)
	t.eq(svc.providers.quests.visible_assignments().size(), Dispatch.CASES.size(), "dispatches in Operations")
	var z := raid.zone
	var home: Array = z.plan.sites[0]
	var center := Vector3(home[1], home[2], home[3])
	var nav := raid.get_world_3d().navigation_map
	var cargo := {}
	for container: LootContainer in z.containers:
		if container.table_id != "bl_courier":
			continue
		for stack: ItemStack in container.grid.stacks():
			if stack.found_in_raid:
				cargo[stack.id] = container.label
	for task: Dictionary in Dispatch.CASES.slice(0, 3):
		for id: String in task.items:
			var label := " driver's suitcase" if id == "bl_ellis_records" else " courier crate"
			t.eq(cargo.get(id, ""), task.items[id][0] + label, "dispatch spawn " + id)
	var patrols := 0
	for marker: Dictionary in z.enemy_spawns:
		if marker.kinds == [Redline.FACTION]:
			patrols += 1
		for p: Vector3 in [marker.pos] + marker.patrol:
			t.check(raid.routes.closest(nav,p).distance_to(p)<1.0, "on navmesh " + marker.area + " " + str(p))
	t.eq(patrols, 4, "two recovery teams")
	t.check(raid.redline_alert, "Redline contests the claims")
	if raid.scav_director:
		var director := raid.scav_director
		t.check(director.config_issues.is_empty(), "valid AI configuration " + str(director.config_issues))
		t.check(director.graph.issues.is_empty(), "connected district routes " + str(director.graph.issues))
	var sentries := raid.scavengers.filter(func(a): return a.kind == "west_jcc")
	t.eq(sentries.size(), 2, "watch on duty")
	for tick in 35:
		await t.get_tree().physics_frame
	for guard: Scavenger in sentries:
		t.check(guard.is_on_floor(), "sentry stands on court")
		t.check(guard.position.distance_to(guard.patrol[1]) > .5, "sentry can patrol")
	for p: Vector3 in raid.drifters.habitat.destinations:
		t.check(center.distance_to(p) > 300, "hordes prefer the outer districts")
	t.check(raid.drifters.pop.conserved(), "drifter population conserved")
	# The watch can share local alarm without identifying a distant attacker.
	var sentry: Scavenger = sentries.front()
	var shooter := raid.player
	var hit := DamageInfo.melee(1.0,sentry.global_position,Vector3.RIGHT,shooter)
	shooter.global_position = sentry.global_position+Vector3.RIGHT*500.0
	sentry.apply_damage(hit)
	t.check(not shooter.has_meta("west_witness"),"no identification outside vision")
	shooter.global_position = sentry.global_position+Vector3.RIGHT*1.6
	sentry.apply_damage(hit)
	t.eq(shooter.get_meta("west_witness",0),1,"visible hit identified once")
	sentry.apply_damage(hit)
	t.eq(raid.build_result("mia","").west_witness,2,"repeat report through real raid result")
	var empty := Zone.new()
	empty.conditions = {"population": "none"}
	Encounters.new().place(empty, z.plan)
	t.check(empty.enemy_spawns.is_empty(), "empty deployment stays clear")
	empty.free()
	raid.free()
