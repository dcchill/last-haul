extends RefCounted
## Count a herd once. Count its bodies separately for the scheduler.
const Habitat := preload("res://scripts/wildlife/habitat.gd")
const Director := preload("res://scripts/wildlife/director.gd")
const Animal := preload("res://scripts/wildlife/animal.gd")
const SEEDS := 4096
var t

func test_region_and_stage_rules() -> void:
	for key in ["woodlands","badlands","whiteout","everglades"]:
		t.check(Habitat.eligible({"zone":key}), key + " supports outdoor encounters")
		t.check(not Habitat.eligible({"zone":key,"population":"none"}), key + " empty population stays empty")
	for key in ["perimeter","terminal","unknown"]:
		t.check(not Habitat.eligible({"zone":key}), key + " has no habitat")
	t.check(not Habitat.eligible({"zone":"whiteout","whiteout_clear":true}), "clear Whiteout fixture")
	var sources := PackedVector3Array([Vector3.RIGHT*500, Vector3.ZERO])
	t.eq(Habitat.exposure_at(Vector3.ZERO, sources), 1., "nearest active source")
	t.eq(Habitat.exposure_at(Vector3.BACK*Habitat.cfg.limits.source_m, sources), 0., "exposure ends at configured range")
	var names := []
	for stage in Habitat.cfg.stages:
		names.append(stage.name)
	t.eq(names, ["ordinary","early","advanced","extreme"], "stage order matches encounter records")

func test_seeded_population() -> void:
	var stages := [0,0,0,0]
	for key in Habitat.cfg.regions:
		var sites: Array = Habitat.cfg.regions[key].sites
		var counts := [0,0,0,0]
		var bodies := 0
		var ordinary := 0
		var quiet := 0
		var apex := 0
		var first := -1
		var valid := true
		var conditions := {"zone":key,"time":"day","seed":0}
		for seed_no in SEEDS:
			conditions.seed = seed_no
			var rare := 0
			var altered := 0
			for site in sites:
				var pack := Habitat.roll(conditions, site, 0.)
				if seed_no < 4:
					t.eq(Habitat.roll(conditions, site, 0.), pack, key + " repeat includes all individual identities")
				if pack.is_empty():
					continue
				var leader: Dictionary = pack.members[0]
				valid = valid and leader.stage == pack.stage and Habitat.cfg.habitats[site[1]].has(leader.species)
				if pack.stage:
					altered += 1
				counts[pack.stage] += 1
				if leader.apex:
					valid = valid and pack.stage == 3 and leader.species == "wolf" and pack.members.size() == 1 and site[1] == "den"
					rare += 1
					if first < 0:
						first = seed_no
				else:
					stages[pack.stage] += 1
				for i in pack.members.size():
					var member: Dictionary = pack.members[i]
					valid = valid and member.group == pack.group and member.id == pack.group+"/%d"%i
					valid = valid and member.stage in [0,1,2,3] and member.species == leader.species
					if member.stage == 0:
						ordinary += 1
					bodies += 1
			valid = valid and rare <= 1
			apex += rare
			if not altered:
				quiet += 1
		var groups: int = counts[0]+counts[1]+counts[2]+counts[3]
		var share := float(counts[0])/maxi(1,groups)
		print("WILDLIFE ", key, " seeds=", SEEDS, " stages=", counts, " bodies=", bodies, " ordinary=", ordinary, " no_altered=", quiet, " apex=", apex, " first_apex=", first)
		t.check(valid, key + " legal species, stage, identities and maximum one apex per seed")
		t.check(share >= .85 and share <= .95, key + " ordinary groups dominate low exposure sites")
		t.check(ordinary >= .85*bodies and bodies >= groups, key + " ordinary individuals dominate")
		t.check(quiet > 0 and quiet < SEEDS, key + " altered wildlife is optional")
		if key == "whiteout":
			t.check(apex >= SEEDS*.02 and apex <= SEEDS*.05, "apex frequency across eligible raid seeds")
		else:
			t.eq(apex, 0, key + " excludes apex")
	var total: int = stages[1]+stages[2]+stages[3]
	t.check(total > 0, "non-apex altered groups sampled")
	for i in range(1,4):
		t.check(absf(float(stages[i])/maxi(1,total)-Habitat.cfg.stages[i].weight/100.) < .025, "stage %d frequency outside the apex roll"%i)
	print("WILDLIFE non_apex=", stages)

func _site(zone: String, name: String) -> Array:
	for site in Habitat.cfg.regions[zone].sites:
		if site[0] == name:
			return site
	return []

func _sample(site: Array, exposure: float, climate: Dictionary, time := "day") -> Vector2i:
	var counts := Vector2i.ZERO
	var cond := {"zone":"everglades","seed":0,"climate":climate,"time":time}
	for seed_no in SEEDS:
		cond.seed = seed_no
		var pack := Habitat.roll(cond, site, exposure)
		if not pack.is_empty():
			counts.x += 1
			counts.y += int(pack.stage > 0)
	return counts

func test_activity_and_exposure() -> void:
	var site := _site("everglades", "eden_margin")
	var clear := _sample(site,0.,{})
	var rain := _sample(site,0.,{"precip_rate":1.})
	var hot := _sample(site,0.,{"base_c":32.})
	var dusk := _sample(site,0.,{},"dusk")
	var exposed := _sample(site,1.,{})
	t.check(rain.x < clear.x and hot.x < clear.x and dusk.x > clear.x, "weather and time change activity")
	t.eq(clear.x, exposed.x, "a contamination source leaves the site occupancy draw intact")
	t.check(exposed.y > 2*clear.y and exposed.y < .5*exposed.x, "elevated local risk still leaves an ordinary majority")
	print("WILDLIFE eden (occupied, altered) clear=", clear, " rain=", rain, " hot=", hot, " dusk=", dusk, " full_exposure=", exposed)

func _raid(key: String, seed_no: int) -> Raid:
	Profile.new_profile()
	if key=="whiteout":
		t.check(Profile.begin_raid(key)>0, "admitted for the field recovery")
	var raid := Raid.new()
	raid.headless_test = true
	var conditions := Raid.roll_conditions(1, [], key)
	conditions.merge({"wildlife":true, "seed":seed_no, "weather":"clear", "time":"day", "drifter_count":4}, true)
	if key == "everglades":
		conditions.climate.base_c = 20.
		conditions.climate.precip_rate = 0.
	raid.setup(conditions)
	t.add_child(raid)
	var start := Time.get_ticks_msec()
	while not raid.started and Time.get_ticks_msec()-start < 180000:
		await t.get_tree().process_frame
	t.check(raid.started and raid.wildlife != null, key + " raid created its director")
	if not raid.started or not raid.wildlife:
		raid.free()
		return null
	raid.player.condition.god_mode = true
	raid.player.set_physics_process(false)
	raid.wildlife.set_physics_process(false)
	raid.clear_infected()
	raid.clear_scavengers()
	# Only the observer moves between probes. Retire any group already near insertion.
	raid.player.global_position = Vector3(0,0,0)
	raid.wildlife._survey()
	await t.get_tree().physics_frame
	await t.get_tree().physics_frame
	return raid

func _finish(raid: Raid) -> void:
	raid.queue_free()
	await t.get_tree().process_frame
	await t.get_tree().physics_frame
	t.eq(t.get_tree().get_nodes_in_group("wildlife").size(), 0, "teardown removed wildlife bodies")
	t.check(not Stimuli.listeners.any(func(actor): return actor is Animal), "teardown removed hearing listeners")

func _select(raid: Raid, name: String) -> Dictionary:
	var d: Director = raid.wildlife
	for pack in d.groups:
		if pack.group.ends_with("/"+name):
			d.groups = [pack]
			return pack
	t.check(false, "missing seeded site " + name)
	return {}

func _wake(raid: Raid, pack: Dictionary) -> Animal:
	var d: Director = raid.wildlife
	var at: Vector3 = pack.center
	if raid.conditions.zone == "whiteout":
		at.y = raid.zone.terrain.height_at(at.x, at.z)
	raid.player.global_position = at
	d._survey()
	t.check(not d.active.has(pack.members[0].id), "no spawn on top of player")
	raid.player.global_position = at + Vector3.BACK * 148.
	d._survey()
	var a: Animal = d.active.get(pack.members[0].id)
	t.check(a != null, "activation in outer ring")
	if a:
		t.check(a.collision_layer == 0 and a.hitboxes[0].collision_layer == 0, "no invisible bullet target")
		raid.player.global_position = a.global_position + Vector3.BACK * 20.
		d._survey()
		t.check(a.collision_layer == 4 and a.hitboxes[0].collision_layer == 8, "approach restores physical contact")
	return a

func test_whiteout_apex() -> void:
	var raid: Raid = await _raid("whiteout", 4)
	if not raid:
		return
	var pack := _select(raid,"fir_hollow")
	if not pack.is_empty():
		var wolf := _wake(raid,pack)
		if wolf:
			t.check(wolf.apex and wolf.stage == 3 and wolf.species == "wolf", "den seed activates a single extreme wolf")
			wolf.think([], 1., 1., null)
			t.check(wolf.signalled and wolf.action == "call", "first nearby warning is a howl")
			raid.player.global_position = wolf.global_position + Vector3.FORWARD*3.
			wolf.rotation.y = 0.
			wolf.think([raid.player], 1., 1., null)
			t.eq(wolf.action, "watch", "apex observes before committing")
			wolf.remaining = 0.
			wolf.think([raid.player], 1., 1., null)
			t.eq(wolf.action, "circle", "apex circles even at close quarters")
			wolf.remaining = 0.
			wolf.think([raid.player], 1., 1., null)
			t.check(wolf.action=="warn" and wolf.threat==raid.player, "apex gives a separate attack warning")
			wolf.memory = 0.
			wolf.think([], 1., 1., null)
			t.check(wolf.action=="recover" and not wolf.threat, "losing contact ends the warning")
			print("WILDLIFE apex=", wolf.record.id, " at=",wolf.home)
			await _recover_apex(raid,wolf)
	await _finish(raid)

func _recover_apex(raid: Raid, wolf: Animal) -> void:
	var p := raid.player
	p.global_position = wolf.global_position + Vector3.BACK*1.1
	var hit := DamageInfo.melee(80.,wolf.eye_pos(),Vector3.FORWARD,p)
	wolf.apply_hit(hit,wolf.hitboxes[1])
	t.check(wolf.dead and not wolf.has_node("WildlifeEvidence"), "no pickup during the fall")
	for i in 90:
		raid.wildlife._physics_process(1./60.)
	await t.get_tree().physics_frame
	var evidence := wolf.get_node_or_null("WildlifeEvidence")
	t.check(evidence != null, "seeded apex left a harvestable body")
	if evidence==null:
		return
	var id := "bio_wildlife_apex"
	evidence.interact(p)
	t.eq(p.loadout.count_item(id),1,"harvested the den specimen")
	for beacon: ExtractionPoint in raid.zone.extractions:
		if beacon.state!="available":
			continue
		p.global_position = beacon.zone_pos()
		beacon.interact(p)
		beacon._process(beacon.countdown+.1)
		break
	t.check(raid.finished and raid.has_meta("result"), "held an available Whiteout exit")
	if not raid.has_meta("result"):
		return
	var result: Dictionary = raid.get_meta("result")
	t.check(result.found.any(func(s): return s.id==id), "specimen on Whiteout extraction manifest")
	Profile.apply_raid_result(result)
	t.check(Profile.load_save() and Profile.loadout.count_item(id)==1,"one apex sample after reloading")
	print("WILDLIFE return=",result.extract_name," found=",result.found)

func test_everglades_return() -> void:
	var site := _site("everglades", "pond_bank")
	var key := -1
	for seed_no in SEEDS:
		var group := Habitat.roll({"zone":"everglades","seed":seed_no}, site, 0.)
		if group.get("stage",0)==2 and group.members.size()==1:
			key = seed_no
			break
	t.check(key >= 0, "advanced boar sample exists")
	var raid: Raid = await _raid("everglades", key)
	if not raid:
		return
	var d: Director = raid.wildlife
	var rng_state := raid.rng.state
	var again := Habitat.plan(raid)
	t.eq(raid.rng.state,rng_state,"planning leaves the raid RNG alone")
	t.check(again.size()==d.groups.size() and not again.is_empty(), "seeded group count stable")
	var margin := _site("everglades","eden_margin")
	var exposure := Habitat.exposure_at(Vector3(margin[2],0,margin[3]), Habitat.sources(raid))
	t.check(exposure > 0., "authored contamination source affects the outdoor margin")
	print("WILDLIFE real_eden exposure=",exposure," counts=", _sample(margin, exposure, {}))
	var pack := _select(raid,"pond_bank")
	if not pack.is_empty():
		var boar := _wake(raid,pack)
		if boar:
			t.check(boar.stage==2 and boar.species=="boar", "seeded boar staged as planned")
			print("WILDLIFE boar=",boar.record.id," at=",boar.home)
			await _return(raid, boar)
	await _finish(raid)

func _return(raid: Raid, animal: Animal) -> void:
	var d: Director = raid.wildlife
	var origin := animal.home
	var record := animal.record
	var wound := DamageInfo.new()
	wound.amount = 4.
	animal.apply_damage(wound)
	var hp := animal.hp
	var was := animal.get_instance_id()
	raid.player.global_position = origin + Vector3.BACK*(d.limits.sleep_m+10.)
	d._survey()
	t.check(not d.active.has(record.id) and record.has("position"), "distant animal sleeps")
	await t.get_tree().physics_frame
	await t.get_tree().physics_frame
	t.check(not is_instance_id_valid(was), "retired body released")
	raid.elapsed += 2.
	raid.player.global_position = origin + Vector3.BACK*60.
	raid.player.camera.make_current()
	raid.player.camera.look_at(origin+Vector3.UP*.7)
	d._survey()
	t.check(not d.active.has(record.id), "no return in full view")
	raid.elapsed += 2.
	raid.player.global_position = origin + Vector3.BACK*148.
	d._survey()
	var back: Animal = d.active.get(record.id)
	t.check(back != null, "record wakes once out of view")
	if not back:
		return
	t.check(back.hp == hp and back.home == origin and back.global_position.distance_to(record.position)<.1, "position, home and injury persist")
	raid.player.global_position = back.global_position + Vector3.BACK*8.
	d._survey()
	_behavior(raid, back)
	wound.amount = back.hp+1.
	back.apply_damage(wound)
	d._survey()
	t.check(record.dead and back in d.remains and not d.active.has(record.id), "dead member leaves the active set")
	back.step(1.5,0.)
	t.check(back.has_node("WildlifeEvidence"), "altered remains yield a claim after settling")
	back.remaining = -float(d.limits.remains_s)-1.
	raid.player.global_position = origin + Vector3.BACK*148.
	d._physics_process(1./60.)
	d._survey()
	t.check(back not in d.remains and not d.active.has(record.id), "expired remains never recreate the animal")

func _behavior(raid: Raid, boar: Animal) -> void:
	var d: Director = raid.wildlife
	var at := boar.global_position
	raid.player.global_position = at + Vector3.FORWARD * 6.
	boar.rotation.y = 0.
	boar.think([raid.player],1.,1.,null)
	t.eq(boar.action, "watch", "boar assesses the intruder")
	boar.step(boar.remaining+.01, 0.)
	boar.think([raid.player],1.,1.,null)
	t.check(boar.action=="warn" and boar.threat==raid.player, "territorial response starts with warning")
	var line := boar.last_seen
	var deer := d._spawn({"id":"herd/0","group":"herd","species":"deer","stage":0,"apex":false}, at + Vector3.LEFT*2.)
	boar.think([deer],1.,1.,null)
	t.check(boar.focus == raid.player and boar.last_seen == line, "a bystander cannot redirect the warning")
	deer.think([boar],1.,1.,null)
	t.check(deer.action=="flee" and not deer.threat, "ordinary deer avoids altered wildlife")
	raid.player.global_position = at + Vector3.RIGHT * 5.
	d.routes_left = 0
	boar.step(boar.remaining+.01,0.)
	t.check(boar.action=="rush" and boar.goal == line, "rush follows the last visible point")
	var before := raid.player.condition.damage_taken
	raid.player.condition.god_mode = false
	for tick in 150:
		d.routes_left = 1
		boar.step(1./60.,0.)
		if boar.action != "rush":
			break
	t.check(boar.action=="recover" and not boar.threat, "a missed rush ends in recovery")
	t.eq(raid.player.condition.damage_taken,before,"sidestepping avoids damage")
	print("WILDLIFE charge_m=",boar.global_position.distance_to(at)," path_requests=",d.paths)
	t.check(boar.global_position.distance_to(at)>4., "rush continues beyond a single path segment")
	# Present exactly the same close intruder, this time across the territory
	# boundary. A fresh watch decision isolates the leash from the cooldown.
	var original_home := boar.home
	boar.home = boar.global_position + Vector3.BACK*(float(boar.profile.territory)-2.)
	raid.player.global_position = boar.global_position + Vector3.FORWARD*6.
	boar._enter("watch",0.)
	boar._notice(raid.player)
	t.check(not boar.threat and boar.action!="warn", "boar declines pursuit outside home range")
	boar.home = original_home
	_hearing_and_budget(raid, at)

func _hearing_and_budget(raid: Raid, at: Vector3) -> void:
	var d: Director = raid.wildlife
	var listener := d._spawn({"id":"herd/1","group":"herd","species":"deer","stage":0,"apex":false}, at + Vector3.RIGHT*2.)
	raid.player.global_position = listener.global_position + Vector3.FORWARD*6.
	Stimuli.emit(raid.player.global_position, 8., "footstep", raid.player)
	listener.think([],1.,.52,null)
	t.eq(listener.action,"feed","a footstep is masked in severe weather")
	Stimuli.emit(raid.player.global_position, 8., "footstep", raid.player)
	listener.think([],1.,1.,null)
	t.check(listener.action=="flee" and listener.focus==null,"the same footstep in calm air gives a direction only")
	for crowded in [true,false]:
		var quota := 1 if crowded else 2
		for a in d.animals:
			a.next_check = 0.
		var decisions := d.decisions
		var paths := d.paths
		d.routes_left = quota
		d._simulate(1./60.,crowded)
		t.eq(d.decisions-decisions,quota,"decision allowance when crowded=%s"%crowded)
		t.check(d.paths-paths<=quota,"path allowance when crowded=%s"%crowded)
