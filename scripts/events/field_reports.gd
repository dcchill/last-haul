extends RefCounted
## Reservations point at the actual object. They never lock its contents,
## create contacts for AI or grant an item for finding the place.
const FILE := "res://data/field_reports.json"
const Evidence := preload("res://scripts/lore/evidence.gd")
const Station := preload("res://scripts/lore/field_station.gd")
const PREFIX := "report/"
static var _catalogue := {}
var host: Node
var raid: Raid
var region := {}
var anchors := {}
var issued := {}
var next_at := 0.0

static func catalogue() -> Dictionary:
	if _catalogue.is_empty():
		_catalogue = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	return _catalogue

static func connected(r: Raid) -> bool:
	if r.finished or not r.inventory_ui or not r.is_valid_combatant(r.player):
		return false
	var svc = r.inventory_ui.svc
	return svc and not svc.jammed and not svc.underground and svc.gain() > 0.0

# Network clients receive a catalogue key only. Validate the local map and
# receiver before a contact can appear in the inbox or on the FIELD strip.
static func receive(r: Raid, key: String) -> bool:
	var row: Dictionary = catalogue().entries.get(key, {})
	if row.is_empty() or row.get("zone",r.conditions.zone) != r.conditions.zone or not connected(r):
		return false
	var svc = r.inventory_ui.svc
	var id := "%s%s/%s/%s" % [PREFIX,r.conditions.zone,int(r.conditions.seed),key]
	if id in svc.data.events:
		return true
	svc.message(id, row.sender, row.text)
	r.receiver().burst(id,r,row.sender,row.text,svc.gain())
	return true

func bind(d: Node, memory: Dictionary) -> void:
	host = d
	raid = d.raid
	region = memory.duplicate(true)
	if host.locations.is_empty():
		return
	var boxes := {}
	for box in raid.zone.containers:
		if box is LootContainer:
			# Never silently choose between two similarly labelled caches.
			boxes[box.label] = null if boxes.has(box.label) else box
	for key: String in catalogue().entries:
		var row: Dictionary = catalogue().entries[key]
		if row.get("zone",raid.conditions.zone) != raid.conditions.zone:
			continue
		var source: Node3D
		if row.has("station"):
			source = raid.zone.get_node_or_null("FieldRecords/Evidence_"+row.station)
			if not source is Station or not source.records.any(func(record): return record.id == row.record):
				continue
			if row.event == "receiver_fault" and (row.record not in source.radio_ids or not Evidence.voiced(row.record)):
				continue
		elif row.has("label"):
			source = boxes.get(row.label)
			if not is_instance_valid(source) or source.table_id != row.table:
				continue
		else:
			source = raid.player
		_register(row.event,key,source)
	for a in raid.infected:
		if a is Stalker or a is Brute:
			_register("sighting",a.kind,a)

func _register(id: String, key: String, source: Node3D) -> void:
	var site: Dictionary = host.nearest(source.global_position)
	var bucket: Dictionary = anchors.get_or_add(id,{})
	bucket.get_or_add(site.id,[]).append({"key":key,"source":source})

func blocked(id: String, manual: bool) -> String:
	if not anchors.has(id):
		return "no authored target"
	if not manual and (issued.has(id) or issued.size() >= catalogue().limit or host.now < next_at):
		return "report limit"
	var recent: Array = region.get("recent",[])
	if not manual and not recent.is_empty() and id == recent.front():
		return "last regional report"
	if id == "logistics" and not _interruption():
		return "collections unrestricted or unavailable"
	return ""

func _interruption() -> bool:
	if not DeCay.allowed() or DeCay.d.get("events",[]).is_empty():
		return false
	return DeCay.collection_interrupted(raid)

func _available(id: String, candidate: Dictionary) -> bool:
	var source = candidate.source
	if not is_instance_valid(source) or not source.is_inside_tree() or source.is_queued_for_deletion():
		return false
	for e in host.active.values():
		if e.get("anchor") == source:
			return false
	if source is LootContainer:
		if source.hidden or source.locked or source.searched or not source.grid or source.grid.is_empty():
			return false
		# Relief was left before the call. Never introduce a new flight
		# during a storm, promise another roll or expose protected cargo.
		if id == "supply_drop" and (raid.thermal.state.wind>10 or raid.thermal.state.severity>=2):
			return false
		return true
	if source is Station:
		var row: Dictionary = catalogue().entries[candidate.key]
		if row.record in Profile.tablet.evidence:
			return false
		if id == "receiver_fault":
			var device := Evidence.receiver()
			if (device and device.played(source.site)) or raid.field_distance(source.global_position)<10:
				return false
		return true
	if source is Infected:
		return raid.is_valid_combatant(source) and source.state != Infected.S.REST and raid.field_distance(source.global_position) <= 95
	return id == "logistics" and _interruption()

func eligible(id: String, site: int) -> Array:
	var options: Array = []
	for a in anchors.get(id,{}).get(site,[]):
		if _available(id,a):
			options.append(a)
	return options

func weight(id: String, base: float) -> float:
	if id in region.get("recent",[]):
		base *= .22
	if id in ["distress","supply_drop","receiver_fault"]:
		base *= 1.0 + .4 * clampi(int(region.get("pressure",0)),0,3)
	return base

func begin(e: Dictionary) -> bool:
	var possible := eligible(e.id,e.site)
	if possible.is_empty():
		return false
	var selected: Dictionary = possible[host.rng.randi_range(0,possible.size()-1)]
	e.anchor = selected.source
	e.key = selected.key
	e.p = e.anchor.global_position
	e.phase = "listening"
	e.observed = false
	e.recipients = {}
	e.pulse = 0.0
	if e.id == "receiver_fault":
		e.anchor.set_meta("receiver_fault",e.serial)
		if Coop.phase=="active" and Coop.world:
			Coop.world.receiver_state(e.anchor.site,true)
	if e.id == "logistics":
		e.result = "interruption"
	issued[e.id] = e.key
	next_at = host.now + catalogue().spacing
	return true

func release(e: Dictionary) -> void:
	if e.id == "receiver_fault" and is_instance_valid(e.anchor) and e.anchor.get_meta("receiver_fault",0) == e.serial:
		e.anchor.remove_meta("receiver_fault")
		if Coop.phase=="active" and Coop.world and Coop.world.scene==raid:
			Coop.world.receiver_state(e.anchor.site,false)

func _burst(e: Dictionary) -> void:
	if not e.observed and receive(raid,e.key):
		e.observed = true
		e.phase = "received"
		if e.id in ["signal","survivor_site"]:
			e.result = "heard"
	if Coop.phase=="active" and Coop.world and Coop.authority():
		Coop.world.announce(PREFIX+e.key,e.recipients)

func tick(e: Dictionary) -> void:
	if e.category != "report":
		if not e.get("observed",false) and host.cfg.events[e.id].has("family"):
			e.observed = _witness(e)
		return
	if not is_instance_valid(e.anchor) or not e.anchor.is_inside_tree():
		host.finish(e,"unavailable")
		return
	if e.id == "sighting":
		if not raid.is_valid_combatant(e.anchor):
			host.finish(e,"gone")
			return
		e.p = e.anchor.global_position
		if host.now >= e.pulse and e.anchor.state in [Infected.S.PATROL,Infected.S.IDLE,Infected.S.INVESTIGATE]:
			e.anchor._vocal("click" if e.anchor is Stalker else "grunt",2.0)
			e.pulse = host.now + 17
		if _visible(e.anchor.eye_pos(),e.anchor,65):
			e.observed = true
			host.finish(e,"sighted")
		return
	if e.has("count"):
		if connected(raid):
			_reply(e)
		return
	if e.anchor is LootContainer and (e.anchor.searched or e.anchor.grid.is_empty()):
		host.finish(e,"picked over")
		return
	if e.id == "logistics" and not _interruption():
		host.finish(e,"resumed")
		return
	if host.now >= e.pulse:
		_burst(e)
		e.pulse = host.now + 13
		if e.anchor is Station and raid.field_distance(e.p)<35:
			Sfx.play_at("relay_click",e.anchor.to_global(e.anchor.speaker),-2,28)

func interacted(target, actor: Player) -> void:
	if not Coop.authority() or raid.finished or not raid.is_valid_combatant(actor) or actor not in raid.squad():
		return
	for e in host.active.values():
		if e.id == "blackout" and target == e.get("machine") and target.running:
			e.observed = actor == raid.player
			host.finish(e,"restored")
			continue
		if e.category != "report" or e.anchor != target or e.has("count"):
			continue
		var local := actor == raid.player
		if target is LootContainer and target.searched:
			if target.first_searcher != actor.get_instance_id():
				continue
			var sent: bool = e.observed if local else Coop.world != null and e.recipients.has(Coop.world.actors.find_key(actor))
			if e.id == "distress" and sent:
				e.helper = local
				e.observed = local
				if not local:
					actor.set_meta("distress_assists",int(actor.get_meta("distress_assists",0))+1)
					host.finish(e,"assisted")
					continue
				# Keep the original count if the player opens the box again
				# or transfers its contents before a signal returns.
				e.count = target.grid.stacks().size()
				if connected(raid):
					_reply(e)
				else:
					e.phase = "awaiting signal"
					raid.inventory_ui.svc.notify("Count recorded. Waiting for a signal.")
			else:
				e.observed = local
				host.finish(e,"searched")
		elif target is Station:
			var record: String = catalogue().entries[e.key].record
			if local and record not in Profile.tablet.evidence:
				continue
			e.observed = local
			if e.id == "receiver_fault":
				host.finish(e,"restored")
				if local:
					Evidence.play(record)
			else:
				host.finish(e,"copied" if local else "visited")

func _reply(e: Dictionary) -> void:
	var key := "receipt/%s/%s" % [int(raid.conditions.seed),e.key]
	var reply := "Count received. We'll tell the driver."
	raid.inventory_ui.svc.message(key,catalogue().entries[e.key].sender,
		"%s   /   %d lots on your first check.\n%s" % [e.anchor.label,e.count,reply])
	host.finish(e,"assisted")

# Observation requires a rendered, unobstructed subject. In particular a
# horde center on the abstract graph is not proof of a sighting.
func _visible(at: Vector3, subject: Node3D, radius: float) -> bool:
	var p := raid.player
	if not raid.is_valid_combatant(p) or p.ui_open or p.eye_pos().distance_to(at)>radius:
		return false
	var cam := p.get_viewport().get_camera_3d()
	if not cam or not cam.is_position_in_frustum(at):
		return false
	var query := PhysicsRayQueryParameters3D.create(cam.global_position,at,65,[p.get_rid()])
	var hit := p.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.collider == subject or subject.is_ancestor_of(hit.collider)

func _witness(e: Dictionary) -> bool:
	if e.category == "weather":
		return raid.thermal.state.wind>=10 and raid.thermal.innermost(raid.player.eye_pos()) == null
	if e.category == "horde" and raid.drifters:
		var pop = raid.drifters.pop
		for group in e.members:
			if not pop.groups.has(group):
				continue
			var g = pop.groups[group]
			if raid.player.global_position.distance_to(g.center) > 70 + g.extent:
				continue
			for i in mini(4,g.members.size()):
				var body = raid.drifters.proxies.get(g.members[i])
				if is_instance_valid(body) and _visible(body.global_position+Vector3.UP,body,70):
					return true
	else:
		# Halted cars and wrecks stay in the raid after leaving the
		# temporary node list. They are still visible to a late arrival.
		var subjects: Array = e.get("cars",e.get("jets",e.nodes))
		if e.category=="ambient":
			subjects = [e.get("machine")]
		for n in subjects:
			if is_instance_valid(n) and n is Node3D and n.is_visible_in_tree() and _visible(n.global_position,n,240):
				return true
	return false
