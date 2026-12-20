extends RefCounted
## Session service. Runs on the controller clock even when both displays sleep.
const Store := preload("res://scripts/field_os/store.gd")
const Station := preload("res://scripts/field_os/station.gd")
const BASE_MB := 2048.0
const MAX_TASKS := 12
const INSTALL_SECONDS := {"Plan reader": 3.0}
const SIGNALS := {"terminal": {"gps": false, "gain": 0.5}, "eidolon": {"gain": 0.65}}
signal notice(text: String, critical: bool)
signal changed
var data: Dictionary
var player: Player
var raid: Raid
var hub
var station
var nearby := []
var active_id := ""
var jobs := {}
var commands := {}
var readings := {}
var fixes := {}
var observed := {}
var link := ""
var pc_id := ""
var _pc_port
var _last_nodes := []
var zone_id := ""
var chart: Dictionary
var jammed := false
var underground := false
var radio_blocked := false
var volumes := {}
var vehicle_live := false
var providers := {}
var _objectives:Dictionary={}
var _quest_source:WeakRef
const Displays := preload("res://scripts/field_os/display_feeds.gd")
var editing_inventory: Callable
var _clock := 0.0
var _sample := 0.0

func setup(p: Player, r: Raid, bunker) -> void:
	player = p
	raid = r
	hub = bunker
	data = Profile.tablet
	data.guide["Survival / Field records"] = "Field Guide keeps copies of the notes and transmissions you find. Open Records to read them again.\n\nFiles in Intelligence are at risk until you bring them home and synchronize them at a completed personal computer."
	data.guide["World systems / Positioning"] = "Underground positioning requires a local beacon and a compatible module. A grey marker retains the last valid reading."
	data.guide["Field notes / JCC"] = "Joint Containment Command   /   Regional contacts\n\nEast (JCC-E) · General Rowan · Containment and outbreak investigation\nCentral (JCC-C) · General Reyes · Freight, farms and civilian relief\nWest (JCC-W) · General Harlow · Continuity sites and research recovery\n\nEast and West have exchanged fire. Central still talks to both. All three wear the Federal Shield. Check who issued a pass before you count on it."
	data.guide["Field notes / Redline"] = "Foreign military contractors. Teams from several countries work for the same company. Aircraft and supplies still come in from outside the quarantine.\n\nRedline claims American research and equipment. No JCC command recognizes that claim. Treat their patrols as hostile, even if they wave you off."
	Store.bind_keys(data.prefs)
	zone_id = str(r.conditions.get("zone", "perimeter")) if r else "bunker"
	if not data.maps.has(zone_id):
		data.maps[zone_id] = {"pois": {}, "notes": [], "plans": {}, "detail": false}
	chart = data.maps[zone_id]
	if r and zone_id=="whiteout":
		providers["quests"] = r.zone.archive
	if r and zone_id=="badlands":
		providers["quests"] = preload("res://scripts/world/badlands/dispatch.gd").new(Profile)
	if r and r.zone is ZoneWoodlands and r.zone.school:
		providers["quests"] = r.zone.school
	if r:
		underground = not SIGNALS.get(zone_id, {}).get("gps", true)
		if r.machines and r.thermal:
			for i in r.machines.machines.size():
				var machine: ThermalMachine = r.machines.machines[i]
				if machine.needs_power():
					_power_port(machine,i)
		if r.zone.switchgear:
			var gear := r.zone.switchgear
			var node := Station.new()
			node.sector = "Grid"
			node.station_id = zone_id + "/switchgear"
			node.wired = true
			node.power_check = func(): return is_instance_valid(gear) and gear.powered_on
			gear.add_child(node)
			node.register("Supply", func(): return "Online" if gear.powered_on else "Off", {})
			if r.thermal:
				var climate := r.thermal
				node.register("Outside", func(): return "%.1f °C" % climate.state.ambient_c, {})
			node.catalog["survey/" + zone_id] = {"title": r.zone.display_name + " survey", "type": "map", "zone": zone_id, "mb": 64.0, "seconds": 5.0}
	scan()

func stamp() -> String:
	return Time.get_datetime_string_from_system(false, true)

var _feedback := preload("res://scripts/ui/feedback.gd").new()

func notify(text: String, critical := false) -> void:
	if not _feedback.accept(text,"danger" if critical else "info"):
		return
	data.alerts.push_front(stamp() + "   " + text)
	data.alerts.resize(mini(48, data.alerts.size()))
	notice.emit(text, critical)

func message(id: String, sender: String, body: String, anomaly := false) -> void:
	if id in data.events:
		return
	data.events.append(id)
	if data.events.size() > 256:
		data.events.pop_front()
	data.mail.push_front({"from": sender, "body": body, "time": stamp(), "unread": true, "anomaly": anomaly})
	data.mail.resize(mini(data.mail.size(), 96))
	notify("New message  /  " + sender)
	changed.emit()

func computer(id := "") -> bool:
	if raid or not hub:
		return false
	for key in Profile.bunker.instances:
		var inst: Dictionary = Profile.bunker.instances[key]
		if (id == "" or key == id) and inst.def == "personal_computer" and inst.phase == "completed":
			return true
	return false

func at_pc() -> bool:
	if pc_id == "" or not computer(pc_id):
		return false
	var piece = hub.build_world.pieces.get(pc_id)
	return is_instance_valid(piece) and player.global_position.distance_to(piece.global_position) <= player.interaction_range

func sync() -> void:
	if not at_pc():
		notify("Connect at your completed bunker PC", true)
		return
	var count := 0
	for f in data.files.values():
		if f.state == "recovered" and f.type != "credential":
			f.state = "archive"
			count += 1
	save()
	notify("%d files synchronized" % count)
	changed.emit()

func save() -> void:
	# A bunker drag temporarily removes a stack. The close path saves after it lands.
	if not raid and editing_inventory.is_valid() and editing_inventory.call():
		return
	if not (Profile.checkpoint_character() if raid else Profile.save()):
		notify("Could not write profile", true)

func module(slot: String) -> Dictionary:
	var id: String = data.modules.get(slot, {}).get("id", "")
	return ItemDB.get_def(id).get("field_module", {}) if id != "" else {}

func tier(slot: String) -> int:
	return int(module(slot).get("tier", 0))

func capacity() -> float:
	return BASE_MB + float(module("storage").get("mb", 0))

func used() -> float:
	var total := 0.0
	for f in data.files.values():
		total += f.mb
	for j in jobs.values():
		total += j.file.get("mb", 0)
	return total

func fit(slot: String, item: ItemStack = null) -> String:
	var spec: Dictionary = item.def().get("field_module", {}) if item else {}
	var old := module(slot)
	if item == null and old.is_empty():
		return "Bay already empty"
	if item and (not player.loadout.holds(item) or spec.get("slot") != slot or item.count != 1):
		return "Incompatible module or item no longer carried"
	if raid and (old.get("major", false) or spec.get("major", false)):
		return "Bunker installation required"
	if slot == "storage" and used() > BASE_MB + float(spec.get("mb", 0)):
		return "Storage in use. Delete files or cancel transfers first."
	if not old.is_empty():
		var removed := ItemStack.from_dict(data.modules[slot])
		if not player.loadout.add_auto(removed):
			return "Make space for the removed module"
	if item:
		player.loadout.remove_stack(item)
		data.modules[slot] = item.to_dict()
	else:
		data.modules.erase(slot)
	save()
	changed.emit()
	return ""

func _cordon() -> bool:
	return is_instance_valid(raid) and raid.zone and raid.zone.play_limit and is_instance_valid(player) and raid.zone.play_limit.distance(player.global_position)<18.0

func gain() -> float:
	if radio_blocked or _cordon():
		return 0.0
	var base := float(SIGNALS.get(zone_id, {}).get("gain", 1.0))
	for volume in volumes.values():
		if is_instance_valid(volume):
			if volume.deny_radio:
				return 0.0
			base = minf(base, volume.radio_factor)
	return base * float(module("communications").get("gain", 1.0))

func connected(node) -> bool:
	return is_instance_valid(node) and node == station and (node.wired or gain() > 0) and node.in_range(player, gain())

func online() -> bool:
	return computer() or (connected(station) and station.uplink)

func allowed(node, rules: Dictionary) -> bool:
	if not connected(node) or tier("interface") < int(rules.get("interface", 0)):
		return false
	var level := int(node.authorized.get(player.get_instance_id(), 0))
	for file in data.files.values():
		if file.type == "credential" and file.get("sector") == node.sector and file.get("station") == node.station_id:
			level = maxi(level, int(file.level))
	return level >= int(rules.get("level", 0))

func access_tool(item: ItemStack) -> String:
	if not connected(station) or not player.loadout.holds(item):
		return "No connection or tool"
	var tool: Dictionary = item.def().get("field_access", {})
	if tool.is_empty() or station.sector != tool.sector or station.station_id != tool.station or not allowed(station, tool.get("requires", {})):
		return "Tool not authorized here"
	if not station.authorize_terminal(player, tool.level):
		return "Use at the terminal"
	if tool.get("consume", false):
		if item.count > 1:
			item.count -= 1
			player.loadout.changed.emit()
		else:
			player.loadout.remove_stack(item)
	return "Access granted"

func valid_device(node, id: String) -> bool:
	if not connected(node) or not node.devices.has(id):
		return false
	var dev: Dictionary = node.devices[id]
	if not allowed(node, dev.rules) or not dev.read.is_valid():
		return false
	var check: Callable = dev.rules.get("available", Callable())
	return not dev.rules.has("available") or (check.is_valid() and check.call())

func command(id: String) -> void:
	if commands.has(id):
		return
	if not valid_device(station, id) or not station.devices[id].command.is_valid():
		if connected(station) and station.denied.is_valid():
			station.denied.call(id)
		notify("Command unavailable", true)
		return
	commands[id] = {"node": station, "time": station.command_delay, "action": station.devices[id].command}
	notify("Command pending  /  " + id)

func _pc_network() -> void:
	if hub == null:
		return
	if is_instance_valid(_pc_port) and _pc_port.live():
		return
	for id in Profile.bunker.instances:
		if not computer(id):
			continue
		var piece = hub.build_world.pieces.get(id)
		if not is_instance_valid(piece):
			continue
		var port := Station.new()
		port.station_id = "Bunker PC / " + id
		port.sector = "Quarters"
		port.uplink = true
		port.coverage_m = 14
		port.power_check = func(): return computer(id)
		port.catalog["software/plans"] = {"type":"software","title":"Plan reader","app":"Plan reader","mb":9,"seconds":3}
		piece.add_child(port)
		_pc_port = port
		break

func scan() -> void:
	_pc_network()
	nearby.clear()
	for id in volumes.keys():
		if not is_instance_valid(volumes[id]):
			volumes.erase(id)
	var was := link
	var reachable := []
	station = null
	for node in player.get_tree().get_nodes_in_group("field_stations"):
		if node.wired and node.live() and node.global_position.distance_to(player.global_position) <= 2.4:
			reachable.append(node.station_id)
		if node.in_range(player, gain()) and (node.wired or gain() > 0):
			reachable.append(node.station_id)
			nearby.append(node)
			if station == null or node.station_id == active_id:
				station = node
	link = station.station_id if station else ("Bunker LAN" if computer() else "")
	if reachable != _last_nodes:
		_last_nodes = reachable
		changed.emit()
	if was != link:
		if not commands.is_empty():
			notify("Connection lost. Commands cancelled.",true)
		commands.clear()
		if link != "":
			readings.clear()
		changed.emit()
	if pc_id != "" and not at_pc():
		pc_id = ""
		changed.emit()
	if raid:
		_update_position()

func positioning(floor_id := "") -> bool:
	if jammed or not raid or _cordon():
		return false
	var local_only := underground
	if zone_id=="whiteout":
		local_only = raid.zone.survey.below
	for volume in volumes.values():
		if is_instance_valid(volume):
			if volume.deny_gps:
				return false
			local_only = local_only or volume.local_position_only
	if not local_only and floor_id == "":
		return true
	return connected(station) and station.positioning and tier("positioning") > 0 and (floor_id == "" or station.sector == chart.plans.get(floor_id, {}).get("sector"))

func _update_position() -> void:
	var pos := player.global_position
	var here := Vector2(pos.x, pos.z)
	if positioning():
		var yaw: float = player.seat_view().camera.global_rotation.y if player.seat_view() else player.global_rotation.y
		fixes.you = {"pos": here, "heading": -yaw, "time": stamp(), "sector": station.sector if station else ""}
	vehicle_live = false
	if positioning() and gain() > 0 and Profile.deployed_vehicle != "":
		for car in raid.spawned_vehicles:
			if is_instance_valid(car) and car.get_meta("garage_uid", "") == Profile.deployed_vehicle:
				vehicle_live = true
				fixes.car = {"pos": Vector2(car.global_position.x, car.global_position.z), "time": stamp()}
	var index := raid.zone.current_building
	if index >= 0 and index < raid.zone.map_data.buildings.size():
		var building: String = raid.zone.map_data.buildings[index].name
		if building != "" and not chart.pois.has(building):
			chart.pois[building] = true
			data.guide["Locations / " + building] = raid.zone.display_name
	for poi in raid.zone.map_data.pois:
		if zone_id=="whiteout" and raid.zone.survey.below:
			continue
		if not chart.pois.has(poi.name) and here.distance_squared_to(poi.pos) <= 225.0:
			chart.pois[poi.name] = true
			data.guide["Locations / " + poi.name] = raid.zone.display_name
	for exit in raid.zone.extractions:
		if player.focus == exit or exit.zone_pos().distance_to(pos) <= exit.radius:
			observed[exit.extract_id] = {"status": exit.state + " " + exit.requirement, "time": stamp(), "at": raid.elapsed}

func request(id: String) -> String:
	if not connected(station) or not station.catalog.has(id):
		return "Source unreachable"
	var file: Dictionary = station.catalog[id]
	if not allowed(station, file.get("requires", {})):
		return "Authorization required"
	if jobs.has(id) or data.files.has(id) or id in data.sold:
		return "Transfer already registered"
	if jobs.size() >= MAX_TASKS or float(file.mb) <= 0 or used() + file.mb > capacity():
		return "Storage or transfer queue full"
	jobs[id] = {"file": file.duplicate(true), "source": link, "elapsed": 0.0, "paused": false}
	changed.emit()
	return ""

func install(app: String) -> String:
	if jobs.size() >= MAX_TASKS or app not in data.licenses or app in data.software or app not in INSTALL_SECONDS or jobs.has("install/" + app):
		return "Installation unavailable"
	jobs["install/" + app] = {"file": {"app": app, "title": app, "seconds": INSTALL_SECONDS[app]}, "source": "", "elapsed": 0.0, "paused": false}
	changed.emit()
	return ""

func accept(id: String, file: Dictionary) -> bool:
	if jobs.has(id) or data.files.has(id) or id in data.sold or file.mb <= 0 or used() + file.mb > capacity():
		return false
	var f := file.duplicate(true)
	f.state = "local" if raid else "recovered"
	f.time = stamp()
	data.files[id] = f
	var map: Dictionary = chart
	if f.type in ["floorplan", "map"]:
		map = data.maps.get_or_add(f.get("zone", zone_id), {"pois": {}, "notes": [], "plans": {}, "detail": false})
	match f.type:
		"map": map.detail = true
		"floorplan":
			if map.has("plans"):
				if f.get("zone")=="whiteout" and map.plans.has(id):
					f["surveyed"] = map.plans[id].get("surveyed",{})
				map.plans[id] = f.duplicate(true)
		"software":
			if f.app not in data.licenses:
				data.licenses.append(f.app)
	if f.has("knowledge"):
		data.guide.merge(f.knowledge, true)
	notify("Stored  /  " + f.title)
	changed.emit()
	return true

## Observe previously visible goals. Do not query hidden assignments or generate
## game events. Forget the old snapshot on disconnect and provider replacement.
func _assignment_changes() -> void:
	var quests = providers.get("quests")
	if not is_instance_valid(quests) or not quests.has_method("visible_assignments"):
		_objectives.clear()
		_quest_source=null
		return
	var same:bool = _quest_source!=null and _quest_source.get_ref()==quests
	var current := {}
	for assignment in quests.visible_assignments():
		var state := [assignment.state]
		for row in assignment.objectives:
			state.append(row.progress)
		current[assignment.id]=state
		if same and _objectives.get(assignment.id)!=state:
			var message:String = "Objective updated   /   "+assignment.title
			if raid and raid.hud and not player.tablet_active:
				raid.hud.notify(message)
			notify(message)
	if same and current!=_objectives:
		changed.emit()
	_objectives=current
	if not same:
		_quest_source=weakref(quests)

func tick(dt: float) -> void:
	_clock -= dt
	_sample -= dt
	if _clock <= 0.0:
		_clock = 0.4
		scan()
		if providers.has("quests") or _quest_source:
			_assignment_changes()
	if _sample <= 0.0:
		_sample = 15.0
		data.samples.append([stamp(), Infection.level(Profile.infection)])
		if data.samples.size() > 48:
			data.samples.pop_front()
	if commands.is_empty() and jobs.is_empty():
		return
	for id in commands.keys():
		var c: Dictionary = commands[id]
		c.time -= dt
		if not valid_device(c.node, id) or not c.action.is_valid() or c.action != c.node.devices[id].command:
			commands.erase(id)
			notify("Command interrupted", true)
		elif c.time <= 0.0:
			commands.erase(id)
			var error: String = c.action.call(player)
			notify(error if error != "" else "Confirmed  /  " + id, error != "")
	for id in jobs.keys():
		var job: Dictionary = jobs[id]
		var f: Dictionary = job.file
		job.paused = job.source != "" and (link != job.source or not allowed(station, f.get("requires", {})) or station.catalog.get(id) != f)
		if job.paused:
			continue
		job.elapsed += dt
		if job.elapsed < f.get("seconds", 3.0):
			continue
		jobs.erase(id)
		if job.source == "":
			if f.app in data.licenses and f.app not in data.software:
				data.software.append(f.app)
				notify("Installed  /  " + f.app)
				save()
		elif not accept(id, f):
			notify("Transfer refused", true)
		changed.emit()

func trade(id: String) -> String:
	if not computer() or not providers.has("trader") or id in data.sold or not data.files.has(id):
		return "Trader unavailable"
	var f: Dictionary = data.files[id]
	if f.state != "archive" or not f.has("trade"):
		return "Synchronize an eligible file first"
	# Provider owns quest, file-type, price and ownership checks and the transaction.
	data.sold.append(id)
	var why: String = providers.trader.exchange(id, f.duplicate(true))
	if why != "":
		data.sold.erase(id)
		return why
	if f.trade.get("original",true):
		data.files.erase(id)
	save()
	return ""

func observe_record(id: String) -> bool:
	var file_id := "record/" + id
	if data.files.has(file_id):
		return true
	if not RecordNote.RECORDS.has(id):
		return false
	var r: Dictionary = RecordNote.RECORDS[id]
	if not accept(file_id, {"type":"document","mb":0.12,"title":r.title,"body":r.body}):
		notify("Cannot store record. Check available capacity.",true)
		return false
	return true

## Narrative calls only change the presentation record. Events are authored upstream.
func narrative(event_id: String, body: String, file_id := "", alternate_title := "") -> void:
	if ("eidos/"+event_id) in data.events:
		return
	if data.files.has(file_id) and alternate_title != "":
		data.files[file_id].display_title = alternate_title
	message("eidos/"+event_id,"EIDOS",body,true)

func _power_port(machine: ThermalMachine, number: int) -> void:
	var node := Station.new()
	node.station_id = "%s/%s/%d" % [zone_id,machine.type_id,number]
	node.sector = machine.building if machine.building != "" else machine.type_id
	node.wired = true
	node.power_check = func(): return is_instance_valid(machine) and machine.has_power() and machine.running
	machine.add_child(node)
	node.register_machine(machine.display_name(),machine,{},false)
	node.register("Local circuit",func(): return "Online" if machine.circuit.is_powered(machine.building) else "Offline",{})
	var climate := raid.thermal
	node.register("Ambient",func(): return "%.1f °C" % climate.state.ambient_c,{})
