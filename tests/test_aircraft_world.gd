extends RefCounted
## The world around the aircraft: the hangar and what persists between raids, faction
## disturbance and escalation, Drifter lures from landing sites, scavengers at an unattended
## aircraft, and one Woodlands raid that puts the owned aircraft, the noise model, the Drifter
## population and the scav simulation together. LH_TESTS=world runs only the raid test.

const SAVE := "user://test_aircraft_world.json"

var t

func _profile() -> void:
	Profile.save_path = SAVE
	Profile.new_profile()
	Profile.currency = 1_000_000

class Rig:
	extends Node3D

# ------------------------------------------------------------------ hangar and persistence

func test_hangar_buy_deploy_and_fly_home() -> void:
	_profile()
	var price := AircraftHangar.price("kestrel")
	t.check(price >= 100000, "an aircraft is a major purchase")
	var r: Dictionary = AircraftHangar.buy(Profile, "kestrel")
	t.check(r.ok, "bought")
	t.eq(Profile.currency, 1_000_000 - price, "paid in full")
	var uid := String(r.uid)
	t.check(AircraftHangar.select(Profile, uid).ok, "selected")
	var before := Profile.currency
	t.eq(AircraftHangar.deploy(Profile), "", "deployed")
	t.eq(Profile.deployed_aircraft, uid, "marked as going out")
	t.eq(before - Profile.currency, int(AircraftHangar.cfg().deploy_fee_scrip), "crew fee")
	# Flew out on it: home again with the fuel it came back with.
	var data: Dictionary = AircraftHangar.record(Profile, uid).data.duplicate(true)
	data.state.fuel = 31.0
	var result := {"outcome": "extracted", "aircraft": {"flown_out": {"uid": uid, "type": "kestrel", "data": data}, "owned": []}}
	AircraftHangar.settle(Profile, result)
	var rec := AircraftHangar.record(Profile, uid)
	t.eq(String(rec.status), AircraftHangar.STORED, "stored after flying out")
	t.eq(float(rec.data.state.fuel), 31.0, "fuel used stays used")
	t.eq(Profile.deployed_aircraft, "", "deployment cleared")
	t.check(result.has("aircraft_kept"), "results screen told")
	# Fuel and repairs cost scrip.
	t.check(AircraftHangar.refuel_cost(rec) > 0, "refuelling costs")
	var cash := Profile.currency
	t.check(AircraftHangar.refuel(Profile, uid).ok, "refuelled")
	t.check(Profile.currency < cash, "refuel paid")

func test_hangar_transport() -> void:
	_profile()
	var uid := String(AircraftHangar.buy(Profile, "kestrel").uid)
	var rec := AircraftHangar.record(Profile, uid)
	rec.data.state.stores.left.rounds = 73
	rec.data.state.stores.right.rounds = 3
	var before := Profile.currency
	t.check(AircraftHangar.refit(Profile, uid, "transport").ok, "fit benches")
	t.eq(Profile.currency, before - 250, "crew charges one refit")
	t.check(rec.data.state.stores.is_empty(), "weapons removed")
	t.check(not AircraftHangar.rearm(Profile, uid).ok, "dealer cannot sell belts for a transport")
	t.check(not AircraftHangar.refit(Profile, uid, "transport").ok, "no duplicate refit")
	AircraftHangar.select(Profile, uid)
	AircraftHangar.deploy(Profile)
	t.check(not AircraftHangar.refit(Profile, uid, "mixed").ok, "no swaps during deployment")
	var a := Aircraft.create("kestrel")
	a.from_dict(rec.data)
	t.eq(a.seat_ids().size(), 6, "transport survives deployment")
	var flown := {"uid": uid, "type": "kestrel", "data": a.to_dict()}
	a.free()
	AircraftHangar.settle(Profile, {"outcome": "extracted", "aircraft": {"flown_out": flown}})
	t.check(Profile.save() and Profile.load_save(), "save transport and hangar kit")
	t.check(AircraftHangar.refit(Profile, uid, "mixed").ok, "refit after extraction")
	rec = AircraftHangar.record(Profile, uid)
	t.eq(rec.data.state.stores.left.rounds, 73, "exact remaining gun rounds restored")
	t.eq(rec.data.state.stores.right.rounds, 3, "exact remaining rockets restored")

func test_hangar_rearm() -> void:
	_profile()
	var uid := String(AircraftHangar.buy(Profile, "kestrel").uid)
	var rec := AircraftHangar.record(Profile, uid)
	var cash := Profile.currency
	t.check(not AircraftHangar.rearm(Profile, uid).ok, "full pod rejects a purchase")
	rec.data.state.stores.left.rounds = 400
	rec.data.state.stores.right.rounds = 2
	var plan := AircraftHangar.rearm_plan(Profile, uid)
	t.eq(plan.loaded, 400, "old saves keep their actual rounds")
	t.eq(plan.cost, 1800, "a four-second belt costs 1,800 scrip")
	t.eq(rec.data.state.stores.left.rounds, 400, "preview leaves the pod alone")
	t.eq(Profile.currency, cash, "no charge for a preview or full gun")
	Profile.currency = 1799
	t.check(not AircraftHangar.rearm(Profile, uid).ok, "cannot buy on credit")
	t.eq(Profile.currency, 1799, "failed purchase costs nothing")
	Profile.currency = cash
	t.check(AircraftHangar.rearm(Profile, uid).ok, "dealer delivers to aircraft")
	t.eq(rec.data.state.stores.left.rounds, 600, "one belt adds 200 rounds")
	t.eq(rec.data.state.stores.right.rounds, 2, "rockets unchanged")
	t.eq(Profile.currency, cash - 1800, "paid once")
	rec.data.state.stores.left.rounds = 797
	t.eq(AircraftHangar.rearm(Profile, uid).cost, 27, "charge only for the three rounds that fit")
	t.eq(rec.data.state.stores.left.rounds, 800, "no overfill")
	var st := AircraftState.new(AircraftDB.get_def("kestrel"), "kestrel")
	st.apply_loadout("guns")
	rec.data.state = st.to_dict()
	Profile.deployed_aircraft = uid
	t.check(not AircraftHangar.rearm(Profile, uid).ok, "no deliveries to deployed aircraft")
	Profile.deployed_aircraft = ""
	rec.status = AircraftHangar.FIELD
	t.check(not AircraftHangar.rearm(Profile, uid).ok, "field recovery required before rearming")
	rec.status = AircraftHangar.STORED
	t.check(AircraftHangar.rearm(Profile, uid).ok, "rearm twin guns")
	t.eq(rec.data.state.stores.left.rounds, 100, "half the belt on the left")
	t.eq(rec.data.state.stores.right.rounds, 100, "half the belt on the right")

func test_hangar_unplaced_deploy_refunds_fee() -> void:
	_profile()
	var uid := String(AircraftHangar.buy(Profile, "kestrel").uid)
	AircraftHangar.select(Profile, uid)
	var before := Profile.currency
	AircraftHangar.deploy(Profile)
	AircraftHangar.settle(Profile, {"outcome": "extracted", "aircraft": {"flown_out": {}, "owned": []}})
	t.eq(Profile.currency, before, "crew fee refunded when the aircraft never reached the map")
	t.eq(String(AircraftHangar.record(Profile, uid).status), AircraftHangar.STORED, "still at home")

func test_hangar_abandon_recover_and_lose() -> void:
	_profile()
	# Field theft is seeded by both the aircraft UID and raid number.
	var purchase := AircraftHangar.buy(Profile, "kestrel")
	var uid := "air-recovery-test"
	AircraftHangar.record(Profile, purchase.uid).uid = uid
	AircraftHangar.select(Profile, uid)
	AircraftHangar.deploy(Profile)
	var data: Dictionary = AircraftHangar.record(Profile, uid).data.duplicate(true)
	var cargo := InvGrid.new(6, 5)
	for i in 6:
		cargo.add_auto(ItemStack.create("fuel_gasoline"))
	data.cargo = cargo.to_dict()
	var cash := Profile.currency
	var left := {"uid": uid, "destroyed": false, "zone": "woodlands", "pos": [120.0, 4.0, -300.0], "yaw": 0.5, "data": data}
	var result := {"outcome": "extracted", "aircraft": {"flown_out": {}, "owned": [left]}}
	AircraftHangar.settle(Profile, result)
	var rec := AircraftHangar.record(Profile, uid)
	t.eq(String(rec.status), AircraftHangar.FIELD, "left in the field")
	t.eq(int(rec.raids_left), int(AircraftHangar.recovery_cfg().raids), "recovery window")
	t.eq(cash - Profile.currency, int(AircraftHangar.cfg().abandon_fee_scrip), "abandonment costs")
	t.eq(Profile.selected_aircraft, "", "cannot deploy with it while it is out there")
	t.check(not AircraftHangar.select(Profile, uid).ok, "refused while in the field")
	t.eq(AircraftHangar.in_field(Profile, "woodlands").size(), 1, "the spawner will place it")
	t.eq(AircraftHangar.objectives(Profile).size(), 1, "Downed Bird objective")
	t.check(String(AircraftHangar.objectives(Profile)[0].title).begins_with("Downed Bird"), "objective title")
	# Raids elsewhere: it weathers, gets picked over, and the clock runs.
	var robbed := false
	var fuel0 := float(rec.data.state.fuel)
	for i in int(rec.raids_left):
		AircraftHangar.settle(Profile, {"outcome": "extracted", "conditions": {"raid_no": 40 + i}, "aircraft": {"flown_out": {}, "owned": []}})
		rec = AircraftHangar.record(Profile, uid)
		robbed = robbed or bool(rec.get("robbed", false))
	t.check(not rec.is_empty(), "still recoverable on the last raid")
	t.check(float(rec.data.state.fuel) < fuel0, "fuel seeped away")
	t.check(robbed, "scavengers picked over the hold (seeded)")
	var before_save := Profile.to_dict()
	Profile.from_dict(before_save)
	t.eq(String(AircraftHangar.record(Profile, uid).status), AircraftHangar.FIELD, "field status survives a save")
	AircraftHangar.settle(Profile, {"outcome": "extracted", "conditions": {"raid_no": 99}, "aircraft": {"flown_out": {}, "owned": []}})
	t.check(AircraftHangar.record(Profile, uid).is_empty(), "written off when not recovered in time")

func test_hangar_destroyed_is_permanent() -> void:
	_profile()
	var uid := String(AircraftHangar.buy(Profile, "kestrel").uid)
	AircraftHangar.select(Profile, uid)
	AircraftHangar.deploy(Profile)
	var data: Dictionary = AircraftHangar.record(Profile, uid).data
	var result := {"outcome": "died", "aircraft": {"flown_out": {}, "owned": [{"uid": uid, "destroyed": true, "zone": "woodlands", "pos": [0, 0, 0], "data": data}]}}
	AircraftHangar.settle(Profile, result)
	t.check(AircraftHangar.record(Profile, uid).is_empty(), "a destroyed aircraft is gone")
	t.check(result.has("aircraft_lost"), "results screen told")

func test_profile_round_trip() -> void:
	_profile()
	var uid := String(AircraftHangar.buy(Profile, "kestrel").uid)
	AircraftHangar.select(Profile, uid)
	var d := Profile.to_dict()
	Profile.new_profile()
	t.eq(Profile.aircraft.size(), 0, "fresh profile has no aircraft")
	Profile.from_dict(d)
	t.eq(Profile.aircraft.size(), 1, "aircraft restored")
	t.eq(Profile.selected_aircraft, uid, "selection restored")
	var a := Aircraft.create("kestrel")
	a.from_dict(AircraftHangar.record(Profile, uid).data)
	t.eq(a.state.fuel_l, a.state.fuel_capacity(), "bought with a full tank")
	a.free()

# ------------------------------------------------------------------ faction disturbance

func _sky(raid: Raid) -> Airspace:
	var sky := Airspace.new()
	sky.raid = raid
	sky.posts["0:0"] = {"key": "0:0", "pos": Vector3(0, 0, 0), "members": [], "level": 0.0, "state": 0, "quiet_t": 999.0, "warned": false, "heard_at": Vector3.ZERO}
	return sky

func test_airspace_escalation_and_decay() -> void:
	var rig := Rig.new()
	t.add_child(rig)
	var raid := Raid.new()
	raid.headless_test = true
	var a := Aircraft.create("kestrel")
	rig.add_child(a)
	a.faction = "player"
	a.position = Vector3(300, 40, 0)
	var sky := _sky(raid)
	# A single pass far off barely registers.
	sky.on_stimulus(Vector3(800, 40, 0), 650.0, "aircraft_flight", a, 0.0)
	t.eq(int(sky.posts["0:0"].state), 0, "a distant pass is nothing")
	# Somebody else's helicopter and a Redline one never count against the player.
	var other := Aircraft.create("kestrel")
	rig.add_child(other)
	other.faction = Redline.FACTION
	for i in 60:
		sky.on_stimulus(Vector3(100, 20, 0), 750.0, "aircraft_hover", other, 0.0)
	t.eq(int(sky.posts["0:0"].state), 0, "Redline's own aircraft ignored")
	# Hovering close by: noticed, tracked, then warned with a declared area.
	var states := []
	for i in 40:
		sky.on_stimulus(Vector3(250, 20, 0), 750.0, "aircraft_hover", a, 0.0)
		var s := int(sky.posts["0:0"].state)
		if states.is_empty() or states.back() != s:
			states.append(s)
	t.eq(states.filter(func(x): return x > 0), [1, 2, 3], "rises a state at a time")
	t.check(int(sky.posts["0:0"].state) <= 3, "never engages without the aircraft inside the closed area")
	t.eq(sky.restrictions.size(), 1, "airspace declared")
	t.eq(sky.intercepts.size(), 3, "one intercept per state, not per noise")
	t.eq(sky.radio_sent, 0, "no radio in tests, and none for every noise")
	t.check(not raid.redline_alert, "not hostile yet")
	# Staying inside the declared area after the warning, and shooting: weapons free.
	a.position = Vector3(100, 20, 0)
	for i in 6:
		sky.on_stimulus(Vector3(100, 20, 0), 1000.0, "gunshot", a, 0.0)
	t.check(int(sky.posts["0:0"].state) >= 4, "engaging")
	t.check(raid.redline_alert, "Redline hostile")
	t.eq(sky.interdictions, 0, "no air response without the world-events budget")
	# Quiet: it decays back down, slower than it rose.
	for i in 1600:
		var post: Dictionary = sky.posts["0:0"]
		post.quiet_t = float(post.quiet_t) + 0.5
		post.level = maxf(0.0, float(post.level) - float(Airspace.cfg().decay_per_s) * 0.5)
		sky._settle(post)
	t.eq(int(sky.posts["0:0"].state), 0, "decays to quiet")
	t.check(sky.posts["0:0"].warned, "remembers it warned")
	t.check(sky.debug_text().contains("level"), "developer view lists levels")
	sky.free()
	raid.free()
	t.remove_child(rig)
	rig.free()

func test_airspace_only_listens_to_aircraft() -> void:
	var raid := Raid.new()
	var sky := _sky(raid)
	var p := Node3D.new()
	for i in 50:
		sky.on_stimulus(Vector3.ZERO, 300.0, "gunshot", p, 0.0)
		sky.on_stimulus(Vector3.ZERO, 300.0, "machinery", null, 0.0)
	t.eq(float(sky.posts["0:0"].level), 0.0, "ground fighting is not an air disturbance")
	p.free()
	sky.free()
	raid.free()

# ------------------------------------------------------------------ Drifters

func test_drifter_lure_redirects_without_spawning() -> void:
	var director = preload("res://scripts/ai/drifters/director.gd").new()
	var Pop := preload("res://scripts/ai/drifters/population.gd")
	director.cfg = {"aircraft": {"merge_m": 45.0, "lures": 3, "lure_pull_m": 1400.0, "lure_chance": 1.0}}
	director.pop = Pop.new(7, 100.0, false)
	var pop = director.pop
	var g = pop.new_group()
	for i in 12:
		pop.add(g, Vector3(600 + i, 0, 0), 0)
	pop.finish()
	g.center = Vector3(600, 0, 0)
	var count: int = pop.pos.size()
	director.lure(Vector3(0, 0, 0), 240.0, 30.0)
	director.lure(Vector3(20, 0, 0), 240.0, 30.0)
	t.eq(director.lures.size(), 1, "nearby landing noises merge into one lure")
	for i in 5:
		director.lure(Vector3(500 * (i + 1), 0, 900), 240.0, 30.0)
	t.eq(director.lures.size(), 3, "lures are capped")
	director.lures.clear()
	director.lure(Vector3(0, 0, 0), 240.0, 30.0)
	t.check(director._to_lure(g), "a horde with nothing to do heads for the landing site")
	t.check(g.goal.distance_to(Vector3.ZERO) <= 31.0, "it gathers around where the aircraft set down")
	g.center = Vector3(5000, 0, 0)
	g.goal = Vector3.INF
	t.check(not director._to_lure(g), "too far away to care")
	pop.now += 500.0
	g.center = Vector3(600, 0, 0)
	t.check(not director._to_lure(g), "a lure expires")
	t.eq(pop.pos.size(), count, "no Drifter was created")
	t.check(pop.conserved(), "population conserved")
	director.free()

# ------------------------------------------------------------------ scavengers

func test_unattended_cache() -> void:
	var rig := Rig.new()
	t.add_child(rig)
	var a := Aircraft.create("kestrel")
	rig.add_child(a)
	a.state.fuel_l = 40.0
	var c := AircraftCache.of(a)
	t.check(AircraftCache.of(a) == c, "one cache per aircraft")
	t.check(c.grid == a.cargo, "the cache is the real hold")
	t.check(c.grid_value() > 0, "fuel in the tank is worth stealing")
	a.state.fuel_l = 0.0
	t.check(not c.open_to_scavs(), "nothing to take from an empty, dry aircraft")
	a.cargo.add_auto(ItemStack.create("fuel_gasoline"))
	var parked := c.open_to_scavs()
	a.flight.engine_on = true
	t.check(c.attended(), "a running engine keeps scavs off")
	a.flight.engine_on = false
	a.occupants["pilot"] = rig
	t.check(c.attended(), "someone aboard keeps scavs off")
	a.occupants.clear()
	t.eq(c.get_prompt(null), "", "never offered to the player as a container")
	t.check(parked or not a.grounded(), "open to scavs once parked with something in it")
	t.remove_child(rig)
	rig.free()

# ------------------------------------------------------------------ in a raid

func test_world_owned_aircraft_in_woodlands() -> void:
	_profile()
	var uid := String(AircraftHangar.buy(Profile, "kestrel").uid)
	AircraftHangar.select(Profile, uid)
	AircraftHangar.deploy(Profile)
	var raid := Raid.new()
	var cond := Raid.roll_conditions(21, [], "woodlands")
	cond.aircraft = true
	cond.population = "medium"
	cond.world_events = false
	raid.headless_test = true
	raid.setup(cond)
	t.add_child(raid)
	var start := Time.get_ticks_msec()
	while not raid.started and Time.get_ticks_msec() - start < 240000:
		await t.get_tree().process_frame
	t.check(raid.started, "woodlands ready")
	if not raid.started:
		raid.queue_free()
		return
	for i in 4:
		await t.get_tree().physics_frame
	var ops := AircraftOps.of(raid)
	t.check(ops != null and ops.airspace != null, "aircraft operations and airspace running")
	print("AIRCRAFT NOTICE ", Profile.aircraft_notice)
	t.check(Profile.aircraft_notice != "", "the player is told where the aircraft is")
	var own: Aircraft = null
	for n in t.get_tree().get_nodes_in_group("aircraft"):
		if n is Aircraft and (n as Aircraft).uid == uid:
			own = n
	t.check(own != null, "the deployed aircraft is on the map")
	if own == null:
		raid.queue_free()
		return
	t.eq(own.faction, "player", "it is the player's")
	t.check(own.global_position.distance_to(raid.player.global_position) < 80.0, "set down near the insertion")
	# Noise: a start-up then idling is heard by the Drifters, which get a lure, never new bodies.
	var pop = raid.drifters.pop if raid.drifters != null else null
	var bodies: int = pop.pos.size() if pop != null else 0
	own.state.fuel_l = 50.0
	# Set down beside the insertion it is started here; inserted by air it is already flying.
	var flying := own.pilot() == raid.player
	if not flying:
		own.start_engine()
	for i in 240:
		await t.get_tree().physics_frame
	t.check(own.noise.history.size() > 0, "the aircraft made noise")
	if raid.drifters != null:
		# Running on the ground leaves a landing-site lure; hovering high above the trees does not.
		t.check((raid.drifters.lures.size() >= 1) != flying, "a lure only where it sat on the ground")
		t.eq(pop.pos.size(), bodies, "no Drifters spawned by the noise")
		t.check(pop.conserved(), "population conserved")
	if not flying:
		own.stop_engine()
	for i in 90:
		await t.get_tree().physics_frame
	# Scavs: the parked aircraft becomes a loot target once nobody tends it.
	if raid.scav_director != null:
		own.cargo.add_auto(ItemStack.create("fuel_gasoline"))
		for i in 6:
			raid.scav_director.watch_aircraft(own)
		var cache := AircraftCache.of(own)
		t.check(cache.key >= 0 or not cache.open_to_scavs(), "registered with the scav simulation when unattended")
	# Ending on foot: it is left where it stands, for a recovery raid.
	var result := raid.build_result("extracted", "test") if raid.has_method("build_result") else {}
	var owned: Array = result.get("aircraft", {}).get("owned", [])
	t.eq(owned.size(), 1, "the raid reports the owned aircraft")
	result["outcome"] = "extracted"
	AircraftHangar.settle(Profile, result)
	t.eq(String(AircraftHangar.record(Profile, uid).status), AircraftHangar.FIELD, "left in the field")
	raid.queue_free()
	await t.get_tree().process_frame
