extends Node
var check_dispatch := OS.get_environment("LH_COOP_DISPATCH")=="1"
var restored_visit := false
var check_helix := OS.get_environment("LH_COOP_HELIX")=="1"
var check_ar := OS.get_environment("LH_COOP_AR")=="1"
var ar_pressed := false
var river := OS.get_environment("LH_COOP_RIVER")=="1"
var household := ""
var goods := ""
var saved_goods := 0
var claimed := false
var removed := false
var activated := false
var host := false
var count := 2
var once := false
var launched := false
var done := false
var timeout := 0
var start := 0
var full := false
var light := false
var ack := -1
var stress
var rejoin := false
var restart := OS.get_environment("LH_COOP_RESTART").to_int()
var currency := OS.get_process_id()
var trade := false
var sent_drop := false
var acquired := false
var offline_death := false
var death_verified := false
var seats := false
var car: Vehicle
var air: Aircraft
var stage := 0
var began := 0
var old_peer := -1
var original_player: Player
var raid: Raid
var frames := 0
var initial := Vector3.ZERO

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	host = args[0] == "host"
	Game.settings.start_third_person = false
	trade = OS.get_environment("LH_COOP_TRADE")=="1"
	offline_death = OS.get_environment("LH_COOP_OFFLINE_DEATH")=="1"
	seats = OS.get_environment("LH_COOP_SEATS")=="1"
	rejoin = OS.get_environment("LH_COOP_REJOIN")=="1"
	full = args.size()>3
	light = full and args[3]=="light"
	if light:
		Coop.gameplay.connect(func(_slot,msg):
			if msg.op=="frame" and msg.tick>ack and (msg.base==-1 or msg.base<=ack):
				ack = int(msg.tick))
	count = int(args[1])
	Profile.save_path = "user://coop_%d.json" % OS.get_process_id()
	if restart>0:
		Profile.save_path = "user://restart.json"
		currency = 7294
	if restart!=2:
		Profile.new_profile()
		if check_ar:
			var part := ItemStack.create(AROptic.SENTINEL if host else AROptic.SPECTRE)
			part.battery = 0.72
			part.optic = 0.81
			part.ar.power = not host
			if not Profile.stash.add_auto(part) or WeaponParts.fit(Profile.loadout.get_slot("primary"),part,[Profile.stash]) != "":
				fail("AR attachment")
				return
		if river and not host:
			Profile.character.traits = ["no_leaf_clover"]
			Profile.character._refresh()
		if check_helix:
			Profile.infection.severity=35
			Profile.adaptations=["overdrive"]
			Profile.genome.levels.overdrive=2
			Profile.helix_loadout[0].family="overdrive"
	if OS.get_environment("LH_COOP_IMPAIR")=="1":
		stress = preload("res://tests/coop/impairment.gd").new(host)
		if not check_helix:
			Coop.wire.impairment = stress
	Profile.currency = currency if restart!=2 else 0
	if check_dispatch and not host and restart!=2:
		if preload("res://scripts/campaign/career.gd").perform(Profile,"accept","count")!="":
			fail("personal order")
			return
	start = Time.get_ticks_msec()
	timeout = start + (450000 if full else 240000)
	if restart!=2 and not Coop.Manifest.valid(Coop.Manifest.pack(Profile)):
		fail("manifest")
		return
	Coop.deploy_requested.connect(func(c):
		if c.zone != ("badlands" if river else "everglades") or not Profile.coop_pending:
			fail("deployment")
		elif full and not light:
			print("COOP_BUILD ",Time.get_ticks_msec())
			raid = Raid.new()
			if check_dispatch:
				raid.ready_to_play.connect(func():
					raid.inventory_ui = preload("res://scripts/ui/inventory_screen.gd").new()
					raid.add_child(raid.inventory_ui)
					Raid.Fieldwork.connect_player(raid,raid.zone))
			raid.ready_to_play.connect(func(): print("COOP_INSERT ",Time.get_ticks_msec()," ",raid.player.global_position))
			raid.headless_test = true
			raid.setup(c)
			add_child(raid)
		else:
			Coop.loaded())
	Coop.returned.connect(func(outcome):
		if full and host:
			print("COOP_BUDGET ",JSON.stringify(Coop.world.budget.report()))
		if stress:
			print("COOP_IMPAIR ",JSON.stringify(stress.report()))
			if not stress.burst or stress.cases.size()!=24 or stress.high>128:
				fail("impairment coverage")
				return
		if light and ack<5:
			fail("missing snapshots")
			return
		var died := offline_death and not host
		var pay := 105 if check_dispatch and not host else 0
		if outcome.get("outcome") != ("died" if died else "extracted") or Profile.coop_pending or not Profile.load_save() or Profile.stats.extracts != int(not died) or Profile.currency != currency+pay:
			fail("settlement")
		elif check_dispatch and (Profile.career.jobs!=int(not host) or ("qw_tour_card" in Profile.tablet.evidence)==host or (not host and not restored_visit)):
			fail("guest field copy or personal credit")
		elif check_helix and not host and (Profile.genome.instability<=0 or Profile.genome.instability>6.01):
			fail("instability settlement")
		elif died and (not Profile.loadout.is_empty() or Profile.stats.deaths!=1):
			fail("offline loss")
		elif check_ar and not died and not _ar_restored():
			fail("AR state after settlement")
		elif river and (not removed or (host and Profile.loadout.count_item(goods)!=saved_goods)):
			fail("household transfer after reload")
		elif seats and stage!=3:
			fail("seat checks incomplete")
		elif seats and host and not _seat_hold_saved():
			fail("field aircraft cargo ownership after reload")
		elif trade and (Profile.loadout.count_item("med_bandage")!=(4 if host else 0) or (host and (outcome.get("delivered",0)!=1 or outcome.get("pending",-1)!=0))):
			fail("trade on disk "+str(Profile.loadout.count_item("med_bandage"))+" "+str(outcome.get("delivered")))
		else:
			if seats:
				print("COOP_SEAT ",JSON.stringify({"driver":true,"pilot":true,"released":true}))
			if offline_death:
				print("COOP_OFFLINE ",JSON.stringify({"result":outcome.outcome,"deaths":Profile.stats.deaths,"extracts":Profile.stats.extracts}))
			if trade:
				print("COOP_TRADE ",JSON.stringify({"after_reload":Profile.loadout.count_item("med_bandage"),"delivered":outcome.get("delivered",0)}))
			print("COOP_RESULT ", JSON.stringify({"count":count,"host":host,"ms":Time.get_ticks_msec()-start,"bytes":Coop.wire.sent,"received":Coop.wire.received,"passed":true}))
			done = true
			await get_tree().create_timer(0.6).timeout
			Coop.stop()
			# Let the mixer release extraction cues before the headless peer exits.
			for cue in Sfx.get_children():
				if cue is AudioStreamPlayer:
					cue.stop()
					cue.queue_free()
			await get_tree().create_timer(0.15).timeout
			get_tree().quit())
	if restart==2:
		if not Coop.resume_guest() or Profile.currency!=currency or OS.get_process_id()==OS.get_environment("LH_COOP_ORIGINAL").to_int():
			fail("cold resume")
		return
	Coop.local(host,int(args[2]))
	if host:
		print("COOP_LISTENING")

func fail(reason: String) -> void:
	done = true
	printerr("COOP_FAIL ",reason," ",Coop.phase," ",Coop.status," ",Coop.roster)
	get_tree().quit(1)

func _process(_dt: float) -> void:
	if done:
		return
	if Time.get_ticks_msec() > timeout or not Coop.active():
		fail("connection")
		return
	if Coop.phase == "bunker" and Coop.roster.size() == count:
		if river and Coop.zone!="badlands":
			if host:
				Coop.request("map",{"zone":"badlands"})
			return
		if not once:
			once = true
			Coop.toggle_ready()
		if host and not launched and Coop.plans.size() == count:
			launched = true
			Coop.request("launch")
	# Time the full impairment matrix on raid traffic, excluding map streaming.
	if check_helix and stress and Coop.phase=="active" and Coop.wire.impairment!=stress:
		Coop.wire.impairment = stress
	if river and Coop.phase=="active" and not removed:
		_observe_house()
		if done:
			return
	if host and Coop.phase == "active":
		if restart==1:
			if old_peer<0:
				old_peer = Coop.routes.find_key("2")
				if full:
					original_player = Coop.world.actors["2"]
					if check_dispatch:
						# Host focus fixture. The solo campaign route exercises the
						# raycast. Run the actual interaction and packet path here.
						var desk := raid.zone.get_node("FieldRecords/Evidence_visitor")
						raid.player.input_enabled = false
						if desk.get_prompt(original_player)=="":
							fail("guest locked behind host tablet")
							return
						raid.player.input_enabled = true
						original_player.focus = desk
						for tick in 160: Coop.world._actions("2",original_player,8)
						if "visitor" not in original_player.get_meta("visited_desks",[]):
							fail("host interaction")
							return
			if not Coop.roster["2"].live or not Coop.roster["2"].loaded or Coop.routes.find_key("2")==old_peer:
				return
			if full and original_player!=Coop.world.actors["2"]:
				fail("new pawn after restart")
				return
			print("COOP_REJOIN existing pawn" if full else "COOP_REJOIN existing slot")
			restart = 0
		if full:
			if not raid.started or Coop.world.actors.size() != count:
				fail("actors")
				return
			var guest: Player = Coop.world.actors["2"]
			frames += 1
			if frames == 1:
				initial = guest.global_position
				if guest.camera.current or not raid.player.camera.current or initial.distance_to(raid.player.global_position)<0.8:
					fail("formation or camera")
					return
				guest.apply_damage(DamageInfo.melee(250.0,initial,Vector3.RIGHT,raid.player))
				if guest.down or guest.dead or guest.survivor.health != 100.0:
					fail("friendly fire")
					return
			if trade and not acquired:
				for key in Coop.world.items.dynamic:
					var drop: LooseItem = Coop.world.items.loose[key]
					if drop.stack.id!="med_bandage" or drop.stack.raid_origin!="2":
						continue
					raid.player.global_position = drop.global_position+Vector3.RIGHT*0.55
					drop.interact(raid.player)
					drop.interact(guest)
					if not drop.is_queued_for_deletion() or guest.loadout.count_item("med_bandage")!=0 or raid.player.loadout.count_item("med_bandage")!=4:
						fail("contested drop")
						return
					acquired = true
					break
				return
			if Coop.world.inputs.size()<count-1 or guest.global_position.distance_to(initial)<0.4:
				return
			if check_helix and not activated:
				if guest.helix.activations==0:
					return
				if guest.helix.activations!=1 or guest.helix.slots[0].tier!=2 or guest.survivor.genome.instability<11:
					fail("guest mutation authority")
					return
				activated=true
				print("COOP_HELIX host accepted guest slot once")
			if frames < 150:
				return
			if check_ar and not death_verified and old_peer < 0:
				var part := AROptic.fitted(guest.weapons.stack)
				if not part or AROptic.mode(part) != AROptic.SCAN or part.ar.color != 1 or part.ar.labels or part.battery >= 0.72:
					fail("host AR controls or battery")
					return
			if seats and stage<3:
				_seat_host(guest)
				return
			if offline_death and not death_verified:
				if old_peer<0:
					original_player = guest
					old_peer = Coop.routes.find_key("2")
					Coop.wire.peer.disconnect_peer(old_peer)
					return
				if not Coop.roster["2"].live and not guest.dead:
					guest.condition.kill("exposure")
					guest.bleed_left = 0.01
					return
				if not Coop.receipts.has("2"):
					return
				if original_player!=guest or not guest.dead or Coop.roster["2"].state!="died" or not guest.loadout.is_empty():
					fail("offline resurrection")
					return
				var body := guest.body.get_parent()
				if not body is LootContainer or body.grid.is_empty() or Coop.world.items.remains.size()!=1:
					fail("missing casualty inventory")
					return
				death_verified = true
			if rejoin:
				# Finish both live links' impairment windows before replacing the guest wire.
				if stress and stress.max_age<28500:
					return
				if old_peer < 0:
					original_player = guest
					old_peer = Coop.routes.find_key("2")
					Coop.wire.peer.disconnect_peer(old_peer)
					return
				if not Coop.roster["2"].live or not Coop.roster["2"].loaded or Coop.routes.find_key("2")==old_peer or not Coop.world.ack.has("2"):
					return
				if original_player != guest:
					fail("duplicated pawn")
					return
				print("COOP_REJOIN existing pawn")
				rejoin = false
			if stress and (stress.max_age<27000 or Coop.world.ack.get("2",-1)<Coop.world.tick-35):
				return
			if river and not removed:
				if not claimed:
					_take_from_table(guest)
				return
			var exit: ExtractionPoint = raid.zone.extractions.filter(func(e):
				return e.extract_id=="wash_gate" if river else e.extract_id.begins_with("highway_"))[0]
			for member in raid.squad():
				if member.dead:
					continue
				member.global_position = exit.zone_pos()+Vector3.UP*0.1
			if exit.state=="available":
				exit.interact(raid.player)
			return
		for slot in Coop.roster:
			Coop.finish(slot,{"outcome":"extracted","kills":{},"duration":1.0},Coop.plans[slot])
	elif not host and Coop.phase=="active" and restart==1:
		if check_dispatch and "qw_tour_card" not in Profile.tablet.evidence:
			return
		frames += 1
		if frames>=30:
			print("COOP_RESTART")
			done = true
			get_tree().quit()
	elif full and not host and Coop.phase=="active":
		if check_dispatch and not restored_visit and raid and raid.player and "visitor" in raid.player.get_meta("visited_desks",[]):
			if raid.inventory_ui.is_open or "qw_tour_card" not in Profile.tablet.evidence:
				fail("silent guest restore")
				return
			print("COOP_FIELD restored guest evidence")
			restored_visit = true
		if check_helix and not activated:
			Coop.request("ability",{"index":0})
			activated = true
		if light:
			frames += 1
			if frames%2 == 0:
				Coop.request("input",{"axis":[0,-1,0,0],"flags":0,"edges":0,"ack":ack})
		else:
			if seats:
				_seat_guest()
			if check_ar and not ar_pressed and Coop.world and Coop.world.items.revision > 0:
				var unit := AROptic.fitted(raid.player.weapons.stack)
				if not unit:
					fail("guest sight")
					return
				for button in ["mode","color","labels"]:
					AROptic.press(unit,button)
				ar_pressed = true
			if trade and not sent_drop and Coop.world and Coop.world.items.revision>0:
				var s := raid.player.loadout.find_stack(func(item): return item.id=="med_bandage")
				if not s:
					fail("missing trade stack")
					return
				Coop.world.items.request(s,"drop")
				Coop.world.items.request(s,"drop")
				sent_drop = true
			Input.action_press("move_forward")

func _ar_restored() -> bool:
	var part := AROptic.fitted(Profile.loadout.get_slot("primary"))
	if not part:
		return false
	print("COOP_AR ",part.id," battery ",part.battery," condition ",part.optic," firmware ",part.ar)
	if host:
		return part.id == AROptic.SENTINEL and not part.ar.power and part.ar.color == 0 and part.ar.labels and is_equal_approx(part.battery,0.72)
	return part.id == AROptic.SPECTRE and part.ar.color == 1 and not part.ar.labels and AROptic.mode(part) == AROptic.RECOGNITION and part.battery < 0.72 and part.optic <= 0.81

# Index by the same stable network key on each peer. The guest receives
# no test messages. It must observe the real host-authoritative removal.
func _observe_house() -> void:
	var registry: Dictionary = Coop.world.items.loose
	if household.is_empty():
		var wash = raid.zone.washes
		var levels := {}
		for site: Dictionary in wash.survey.pans:
			var pool: Node3D = wash.get_node_or_null(site.name)
			if (pool != null) != (wash.stage>0.):
				fail("inconsistent seasonal water at "+str(site.name))
				return
			levels[site.name] = roundi(pool.position.y*1000.) if pool else null
		if levels.size()!=8:
			fail("missing seasonal basins")
			return
		print("COOP_WASH ",roundi(wash.stage*1000.)," ",JSON.stringify(levels))
		var personal := Profile.character.mod("rare_loot_mult")
		print("COOP_ALLOCATION personal ",personal," world ",raid.zone.rare_loot_mult)
		if raid.zone.rare_loot_mult!=1.0 or (not host and personal>=1.0):
			fail("guest trait altered host stock")
			return
		var keys := registry.keys().filter(func(k):return not k.begins_with("d/"))
		keys.sort()
		print("COOP_SURFACES ",keys.size()," ",hash(JSON.stringify(keys))," seed_type ",typeof(raid.conditions.seed))
		for key in keys:
			var li: LooseItem = registry[key]
			if li.has_meta("stand") and li.get_parent().home and li.stack.id!="med_bandage":
				household = key
				goods = li.stack.id
				print("COOP_PROPERTY ",li.get_parent().name," ",household)
				break
		if household.is_empty():
			fail("missing household surface")
	elif not registry.has(household):
		removed = true
		print("COOP_REMOVED ",household)

func _take_from_table(guest: Player) -> void:
	var li: LooseItem = Coop.world.items.loose[household]
	var p := raid.player
	p.global_position = li.get_parent().to_global(li.get_meta("stand"))+Vector3.UP*.07
	p.velocity = Vector3.ZERO
	var initial_guest := guest.loadout.count_item(goods)
	saved_goods = p.loadout.count_item(goods)+li.stack.count
	li.interact(p)
	li.interact(guest)
	if not li.is_queued_for_deletion() or p.loadout.count_item(goods)!=saved_goods or guest.loadout.count_item(goods)!=initial_guest:
		fail("contested household pickup")
		return
	claimed = true
	print("COOP_CLAIM ",goods," owned ",saved_goods)

func _seat_host(guest: Player) -> void:
	if stage>0 and Time.get_ticks_msec()-began>30000:
		fail("seat stage "+str(stage))
		return
	match stage:
		0:
			began = Time.get_ticks_msec()
			car = Vehicle.create("suv_utility")
			raid.add_child(car)
			car.global_position = guest.global_position+Vector3.RIGHT*4
			guest.board(car)
			raid.player.board(car,car.seat_ids()[1])
			stage = 1
		1:
			if car.input.throttle<0.5 or not car.lights_on:
				return
			if car.occupants.size()!=2 or car.occupant!=guest or not raid.player.vehicle_view.camera.current:
				fail("car ownership")
				return
			guest.leave_vehicle(true)
			raid.player.leave_vehicle(true)
			air = Aircraft.create("kestrel")
			raid.add_child(air)
			air.global_position = car.global_position+Vector3.RIGHT*12
			guest.board_aircraft(air)
			raid.player.board_aircraft(air,air.free_seat())
			stage = 2
		2:
			if not air.searchlight_on or not air.pilot_input.active():
				return
			if air.occupants.size()!=2 or air.pilot()!=guest:
				fail("aircraft ownership")
				return
			guest.leave_aircraft(true)
			raid.player.leave_aircraft(true)
			# Both players leave their actual sidearms aboard an owned
			# Kestrel and extract on foot. The host settles first.
			air.freeze = true
			air.set_physics_process(false)
			air.uid = AircraftHangar.store(Profile,air.type_id,air.to_dict())
			for rider: Player in [raid.player,guest]:
				var pistol := rider.loadout.unequip("secondary")
				if pistol==null or pistol.raid_origin!=Coop.world.actors.find_key(rider) or not air.cargo.add_auto(pistol):
					fail("seat cargo setup")
					return
				air.set_meta("pistol_"+pistol.raid_origin,pistol.market_id)
			currency = maxi(0,currency-int(AircraftHangar.cfg().abandon_fee_scrip))
			stage = 3

func _seat_hold_saved() -> bool:
	var record := AircraftHangar.record(Profile,air.uid)
	if record.is_empty() or record.status!=AircraftHangar.FIELD:
		return false
	var saved := InvGrid.from_dict(record.data.cargo).stacks()
	var live := air.cargo.stacks()
	if saved.size()!=1 or live.size()!=1 or not air.cargo.has_meta("recovery_hold"):
		return false
	if saved[0].market_id!=air.get_meta("pistol_1") or live[0].market_id!=air.get_meta("pistol_2"):
		return false
	print("COOP_FIELD_HOLD one owner weapon recoverable, one guest weapon in the live scene")
	return true

func _seat_guest() -> void:
	var p := raid.player
	if stage==0 and p.vehicle and p.seat_id=="driver":
		if not p.vehicle_view.camera.current:
			fail("driver camera")
			return
		Input.action_press("vehicle_throttle")
		Coop.request("switch",{"id":p.vehicle.get_meta("fleet_id"),"key":"vehicle_lights"})
		stage = 1
	elif stage==1 and p.piloting():
		Input.action_release("vehicle_throttle")
		Input.action_press("aircraft_pitch_down")
		Coop.request("switch",{"id":p.aircraft.get_meta("fleet_id"),"key":"aircraft_searchlight"})
		stage = 2
	elif stage==2 and not p.seated():
		Input.action_release("aircraft_pitch_down")
		if not p.camera.current:
			fail("camera after exit")
			return
		stage = 3
