extends RefCounted
## A pass is a standard FIELD OS file carried between two real stations.
## Only the latch is released. Opening, closing, panel collision, thermal
## leakage, noise and pathfinding all follow the ordinary physical door.
const Layout := preload("runtime.gd")
const Finish := preload("city_finish.gd")
const Station := preload("res://scripts/field_os/station.gd")
## The four pilot plans predate embedded issuers. For subsequent plans the
## credential belongs to the destination plan and names an installed fixture.
const PILOT := preload("res://data/puas/richmond/issuers.json")


static func is_terminal(f: Dictionary) -> bool:
	return f.id == "till" or f.has("terminal")


static func node_name(f: Dictionary) -> String:
	return "ShopRegister" if f.id == "till" else "Terminal_" + f.id


static func terminal_label(plan: Dictionary, f: Dictionary) -> String:
	return plan.title + " / " + ("Register" if f.id == "till" else str(f.id).capitalize())


static func screen(f: Dictionary) -> Vector3:
	var point := Layout.point(f.get("terminal",[-.19,1.35,1.32]))
	return Layout.point(f.at) + Basis(Vector3.UP,deg_to_rad(f.yaw)) * point


static func _finite(values, n: int) -> bool:
	if not values is Array or values.size() != n:
		return false
	for value in values:
		if not (value is int or value is float) or not is_finite(value):
			return false
	return true


static func operator_point(plan: Dictionary, f: Dictionary) -> Vector3:
	var name: String = plan.id + "/" + f.id
	var at = f.get("operator",PILOT.data.operators.get(name))
	if not _finite(at,2) or not _finite(f.get("terminal",[-.19,1.35,1.32]),3):
		return Vector3.INF
	for room: Dictionary in plan.rooms:
		if room.id != f.room or not room.reachable or not Layout.rect(room.rect).has_point(Vector2(at[0],at[1])):
			continue
		for floor: Dictionary in plan.floors:
			if room.floor == floor.id:
				var stance := Vector3(at[0],floor.y,at[1])
				if stance.distance_to(screen(f)) <= 2.35:
					return stance
	return Vector3.INF


static func issuer(plan: Dictionary, rule: Dictionary) -> Dictionary:
	for f: Dictionary in plan.fixtures:
		if f.id == rule.fixture and is_terminal(f):
			return f
	return {}


static func rule_for(plan: Dictionary) -> Dictionary:
	if plan.access != "conditional":
		return {}
	var gates: Array = plan.openings.filter(func(o): return o.state == "conditional")
	if gates.size() != 1 or plan.condition.is_empty() or not ("id_"+plan.condition.replace("-","_")).is_valid_identifier():
		return {}
	var gate: Dictionary = gates[0]
	if gate.kind != "door" or gate.a != "exterior" or gate.get("condition") != plan.condition:
		return {}
	var route = plan.get("credential",PILOT.data.passes.get(plan.condition))
	if not route is Dictionary or not route.has_all(["source","fixture","pass"]):
		return {}
	for field: String in ["source","fixture","pass"]:
		if not route[field] is String or route[field].strip_edges().is_empty():
			return {}
	if route.get("target",plan.id) != plan.id or route.get("portal",gate.id) != gate.id:
		return {}
	return {"target":plan.id,"portal":gate.id,"source":route.source,"fixture":route.fixture,"pass":route["pass"]}


static func public_entry(plan: Dictionary) -> Dictionary:
	var best := {}
	var distance := INF
	for o: Dictionary in plan.openings:
		if o.a != "exterior" or o.kind not in ["door","passage"] or o.state not in ["open","operable","conditional"]:
			continue
		var d := Layout.point(o.at).distance_squared_to(Layout.point(plan.spawn))
		if d < distance:
			best = o
			distance = d
	return best


static func outward(opening: Dictionary) -> Vector3:
	match opening.wall:
		"rear": return Vector3.FORWARD
		"east": return Vector3.RIGHT
		"west": return Vector3.LEFT
		_: return Vector3.BACK


static func validate(plan: Dictionary, buildings: Dictionary) -> bool:
	if plan.access != "conditional":
		return not plan.has("credential") and plan.condition.is_empty() \
			and not plan.openings.any(func(o): return o.state == "conditional")
	var route := rule_for(plan)
	if route.is_empty() or route.source not in buildings:
		return false
	for opening: Dictionary in plan.openings:
		if opening.state == "conditional":
			var socket = opening.get("reader")
			if not _finite(socket,3) or Layout.point(socket).distance_to(Layout.point(opening.at)) > 2.4:
				return false
		if opening.a == "exterior" and opening.kind in ["door","passage"] and opening.state in ["open","operable"]:
			return false
	var source: Dictionary = buildings[route.source].plan
	var f := issuer(source,route)
	return source.access in ["full","partial"] and not public_entry(source).is_empty() \
		and not f.is_empty() and operator_point(source,f).is_finite()


static func validate_catalog(buildings: Dictionary) -> bool:
	# FIELD OS addresses requests by station_id and files by stable keys.
	# Reject any alias before registering stations or allocating a profile.
	var stations := {}
	var files := {}
	for row: Dictionary in buildings.values():
		var plan: Dictionary = row.plan
		if not validate(plan,buildings):
			push_error("Invalid credential route at " + plan.id)
			return false
		if plan.access == "conditional":
			var entrance: String = plan.title + " / Entrance"
			if stations.has(entrance) or files.has("credential/" + plan.condition):
				return false
			stations[entrance] = true
			files["credential/" + plan.condition] = true
		var sheets := false
		for fixture: Dictionary in plan.fixtures:
			if not is_terminal(fixture):
				continue
			var id := terminal_label(plan,fixture)
			if id in stations or not operator_point(plan,fixture).is_finite():
				return false
			stations[id] = true
			sheets = true
		if sheets:
			for floor: Dictionary in plan.floors:
				if not plan.rooms.any(func(r): return r.reachable and r.floor == floor.id):
					continue
				var key: String = "plan/" + plan.id
				if floor.id != plan.floors[0].id:
					key += "_floor_" + floor.id
				if key in files:
					return false
				files[key] = true
	return true


static func doors(host: Node3D, plan: Dictionary) -> bool:
	if plan.access != "conditional":
		return Layout.install_doors(host,plan) and Finish.dress(host,plan)
	# The shared installer understands mechanical state. Keep the original
	# access schedule intact for validation, signatures and linked stations.
	var leaves := {"openings":plan.openings.duplicate(true)}
	for portal: Dictionary in leaves.openings:
		if portal.state == "conditional":
			portal.state = "operable"
	if not Layout.install_doors(host,leaves):
		return false
	var rule := rule_for(plan)
	if rule.is_empty():
		return false
	var gate := host.get_node_or_null("Door_" + rule.portal) as Door
	if not gate:
		return false
	gate.locked = true
	gate.set_meta("outward",host.global_basis * outward(public_entry(plan)))
	return Finish.dress(host,plan)


static func _reading(gate: Door) -> String:
	return "Locked" if gate.locked else "Released"


static func _release(_player: Player, gate: Door) -> String:
	if not is_instance_valid(gate):
		return "No response"
	gate.locked = false
	return ""


static func _available(gate: Door, station: Station) -> bool:
	return is_instance_valid(gate) and not gate.locked and station.powered


static func connect_readers(buildings: Dictionary) -> bool:
	for row: Dictionary in buildings.values():
		var plan: Dictionary = row.plan
		if plan.access != "conditional":
			continue
		var rule := rule_for(plan)
		var source: Dictionary = buildings[rule.source]
		var fixture := issuer(source.plan,rule)
		var desk := source.host.get_node_or_null(node_name(fixture)) as Station
		var host: Node3D = row.host
		var door := host.get_node_or_null("Door_" + rule.portal) as Door
		if not desk or not desk.live() or not door or not door.locked or door.is_open \
				or desk.catalog.has("credential/" + plan.condition):
			return false
		var opening: Dictionary = plan.openings.filter(func(o): return o.id == rule.portal).front()
		var reader := Station.new()
		reader.name = "Reader_" + rule.portal
		reader.station_id = plan.title + " / Entrance"
		reader.position = Layout.point(opening.reader)
		reader.sector = plan.title
		reader.powered = true
		reader.coverage_m = 2.25
		host.add_child(reader)
		# The station rechecks the pass, range and live power at dispatch and
		# again before release. No permission or key is placed in a loadout.
		var clue: String = "Pass at " + source.plan.title
		var label := "register" if fixture.id == "till" else str(fixture.id).replace("_"," ")
		door.set_meta("access_hint",clue + " " + label + ". Open FIELD OS > Network.")
		reader.register("Release / " + clue, _reading.bind(door), {"level":1}, _release.bind(door))
		desk.catalog["credential/" + plan.condition] = {
			"type":"credential","level":1,"station":reader.station_id,"sector":reader.sector,
			"title":plan.title + " / " + rule["pass"],"mb":1,"seconds":2.,
			"knowledge":{"Service / " + plan.title:"At the front reader, open Network and send Release. Open the door by hand."}}
		# A powered terminal in a sealed bay cannot leak its floor plan onto
		# the street before release. The public reader stays live throughout.
		for station in host.get_children():
			if station is Station and station != reader:
				station.power_check = _available.bind(door,station)
	return true


## Operations reads the actual stored files. A gate pass discloses the job,
## not the building location, the sheets themselves or the terminal's fix.
func visible_assignments() -> Array:
	var files: Dictionary = Profile.tablet.files
	var pass_file: Dictionary = files.get("credential/main_1787_service",{})
	if pass_file.get("type") != "credential" or pass_file.get("station") != "Franklin Coil / Entrance":
		return []
	var copies := 0
	var recovered := 0
	for id: String in ["plan/main_1787","plan/main_1787_floor_loft"]:
		var sheet: Dictionary = files.get(id,{})
		if sheet.get("type") != "floorplan" or sheet.get("zone") not in ["puas_downtown","woodlands"]:
			continue
		if sheet.get("state") in ["local","recovered","archive"]:
			copies += 1
			if sheet.state != "local":
				recovered += 1
	var state := "In progress"
	if copies == 2:
		state = "Recovered" if recovered == 2 else "Copied"
	return [{"id":"puas_downtown/coil_plans", "source":"Franklin Coil", "title":"Shop plans",
		"location":"Franklin Coil", "state":state,
		"description":"Copy both floor plans from the dispatch terminal.",
		"objectives":[{"progress":"Plans copied   %d/2" % copies}], "actions":["track"]}]
