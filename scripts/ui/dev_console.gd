class_name DevConsole
extends CanvasLayer
## Developer console, toggled with the ` key. Main only creates it in debug builds.
## The game pauses while it is open. Cheats last until the raid ends. Given items are
## ordinary items: they follow the usual extraction rules and can end up in the save.

const TOGGLE_KEY := KEY_QUOTELEFT
const MAX_GIVE := 999
const Spawner = preload("res://scripts/aircraft/aircraft_spawner.gd")
const USAGE := {
	"help": "help - list commands",
	"gi": "gi - show the local raid lighting profile and adaptive timing",
	"playevent": "playevent [id] [region] - play a nearby event (default flyover). Also events play. Close console to resume.",
	"helicopter": "helicopter [kestrel|transport|exit] - pilot a fueled armed or six-seat transport Kestrel, or get out after landing. Aliases: heli, helo, aircraft",
	"helo": "helo redline [count] - pilot a Kestrel with Redline operators nearby",
	"events": "events list | regions | start <id> [region] | status | reports | inspect <id> | disable/enable <category> | tune <id> <weight> <cooldown> | seed <n> | stop <serial>",
	"redline": "redline [count] | redline helo | redline both [count] - operators, a hovering Redline Kestrel, or both. 1-8 operators, default 2, first carries a Rook.",
	"horde": "horde <count> - queue Drifters ahead of the player (close console to resume)",
	"godmode": "godmode [on|off] - take no damage (raid only)",
	"noclip": "noclip [on|off] - fly through walls; jump rises, crouch sinks (raid only)",
	"walkspeed": "walkspeed [m/s|reset] - set walk speed; other speeds scale with it (raid only)",
	"give": "give <item_id> [count] - to inventory first, then stash in the bunker",
	"give_attachments": "give_attachments - one of every attachment; overflow goes to stash or the ground",
	"items": "items [filter] - list item ids",
	"heal": "heal - full health, no bleeding or injuries",
	"helix_unlock": "helix_unlock - establish every HELIX adaptation",
	"garage": "garage [list|select <n>|overhaul <n>|refuel <n> <litres>|mod <n> <id>|paint <n> <id>|store|scrap <n>] - the vehicles kept at home (hub or raid); store puts the one you are in away",
	"vehicle": "vehicle [id|locked|exit|kit|status|fuel <litres>|damage <slot|all> <percent>] - spawn a vehicle ahead and get in (raid only); the rest act on the nearest one",
	"hangar": "hangar [list|buy [type]|select <n>|repair <n>|refuel <n>|rearm <n>|scrap <n>] - the aircraft kept at home. Select picks the one deployed with",
	"airspace": "airspace - developer view of Redline posts, hidden disturbance levels, restrictions and intercepts (raid only)",
	"bunker": "bunker [materials|recipes|furniture|room|complete|inspect|storage|validate|reset] - construction tools",
	"clear": "clear - empty the console",
}

var is_open := false
var _root: Control
var _log: RichTextLabel
var _entry: LineEdit
var _history: PackedStringArray = []
var _history_at := 0
var _was_paused := false
var _was_mouse := Input.MOUSE_MODE_VISIBLE

func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_root.visible = false
	_print("Type help for commands.")

func _build() -> void:
	_root = PanelContainer.new()
	_root.theme = UITheme.theme()
	_root.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_root.offset_bottom = 360.0
	var back := StyleBoxFlat.new()
	back.bg_color = Color(UITheme.BG, 0.94)
	back.border_color = UITheme.LINE
	back.border_width_bottom = 2
	back.set_content_margin_all(10)
	_root.add_theme_stylebox_override("panel", back)
	add_child(_root)
	var v := VBoxContainer.new()
	_root.add_child(v)
	_log = RichTextLabel.new()
	_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log.scroll_following = true
	_log.selection_enabled = true
	_log.focus_mode = Control.FOCUS_NONE
	v.add_child(_log)
	_entry = LineEdit.new()
	_entry.placeholder_text = "command"
	_entry.keep_editing_on_text_submit = true
	_entry.text_submitted.connect(_on_submitted)
	v.add_child(_entry)

# ------------------------------------------------------------------ input

## Runs before the GUI and the game, so the console's own keys never reach either.
func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	if key.physical_keycode == TOGGLE_KEY:
		if not key.echo:
			set_open(not is_open)
	elif not is_open:
		return
	else:
		match key.keycode:
			KEY_ESCAPE: set_open(false)
			KEY_UP: _recall(-1)
			KEY_DOWN: _recall(1)
			KEY_TAB: _complete()
			_: return
	get_viewport().set_input_as_handled()

func set_open(on: bool) -> void:
	if on == is_open:
		return
	is_open = on
	_root.visible = on
	if on:
		_was_paused = get_tree().paused
		_was_mouse = Input.mouse_mode
		get_tree().paused = not Coop.active()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_entry.clear()
		_entry.grab_focus()
		_entry.edit()
	else:
		_entry.release_focus()
		get_tree().paused = _was_paused
		Input.mouse_mode = _was_mouse

func _on_submitted(text: String) -> void:
	_entry.clear()
	var line := text.strip_edges()
	if line == "":
		return
	_history.append(line)
	_history_at = _history.size()
	_print("> " + line)
	var out := run(line)
	if out != "":
		_print(out)

func _recall(step: int) -> void:
	if _history.is_empty():
		return
	_history_at = clampi(_history_at + step, 0, _history.size())
	_set_line(_history[_history_at] if _history_at < _history.size() else "")

## Tab completes a command name, or the item id after give.
func _complete() -> void:
	var words := _entry.text.split(" ")
	var pool: Array = []
	if words.size() == 1:
		pool = USAGE.keys()
	elif words.size() == 2 and words[0] == "give":
		pool = ItemDB.items.keys()
	var stem: String = words[-1]
	var found := pool.filter(func(c: String): return c.begins_with(stem))
	if found.is_empty():
		return
	found.sort()
	var common: String = found[0]
	for c: String in found:
		while not c.begins_with(common):
			common = common.left(-1)
	if found.size() == 1:
		words[-1] = common + " "
	else:
		words[-1] = common
		_print("  ".join(PackedStringArray(found)))
	_set_line(" ".join(words))

func _set_line(text: String) -> void:
	_entry.text = text
	_entry.caret_column = text.length()

func _print(text: String) -> void:
	_log.add_text(text + "\n")

# ------------------------------------------------------------------ commands

## Runs one command line and returns what to show.
func run(line: String) -> String:
	var args := line.strip_edges().to_lower().split(" ", false)
	if args.is_empty():
		return ""
	var cmd: String = args[0]
	args.remove_at(0)
	match cmd:
		"help": return "\n".join(PackedStringArray(USAGE.values()))
		"gi":
			if is_instance_valid(Game.raid) and Game.raid.is_inside_tree():
				var we := Game.raid.get_tree().get_first_node_in_group(Graphics.ENV_GROUP)
				if we and we.has_node("RaidGI"):
					return JSON.stringify(we.get_node("RaidGI").report(),"  ")
			return "No active raid lighting profile."
		"horde": return _horde(args)
		"godmode", "god": return _godmode(args)
		"noclip": return _noclip(args)
		"walkspeed": return _walkspeed(args)
		"give": return _give(args)
		"give_attachments": return _give_attachments(args)
		"items": return _items(args)
		"heal": return _heal()
		"helix_unlock": return _helix_unlock()
		"vehicle": return _vehicle(args)
		"helicopter", "heli", "helo", "aircraft": return _helicopter(args)
		"events", "playevent":
			if cmd=="playevent":
				args.insert(0,"play")
			if is_instance_valid(Game.raid) and is_instance_valid(Game.raid.world_events):
				return Game.raid.world_events.command(args)
			return "No active regional director."
		"redline": return _redline(args)
		"garage": return _garage(args)
		"hangar": return _hangar(args)
		"airspace":
			var ops := AircraftOps.of(Game.raid) if is_instance_valid(Game.raid) else null
			return ops.airspace.debug_text() if ops != null and ops.airspace != null else "No aircraft operations on this map."
		"bunker": return BuildDev.run(args)
		"clear":
			_log.clear()
			return ""
	return "Unknown command '%s'. Type help." % cmd

func _horde(args: PackedStringArray) -> String:
	if args.size()!=1 or not args[0].is_valid_int() or int(args[0])<1:
		return USAGE.horde
	if not is_instance_valid(Game.raid) or not is_instance_valid(Game.raid.drifters):
		return "Needs an active raid with Drifters."
	var requested := int(args[0])
	var director = Game.raid.drifters
	if not director.queue_debug_horde(requested):
		return "Needs an active raid with Drifters."
	if not director.debug_horde_finished.is_connected(_horde_finished):
		director.debug_horde_finished.connect(_horde_finished)
	return "Queued %d Drifters. Close the console to resume spawning." % requested

func _horde_finished(placed: int, requested: int) -> void:
	_print("Spawned %d of %d Drifters." % [placed, requested])

## The aircraft kept at home. Numbers are positions in `hangar list`.
func _hangar(args: PackedStringArray) -> String:
	var sub := args[0] if not args.is_empty() else "list"
	if sub == "list":
		return AircraftHangar.panel_text()
	var r := {}
	if sub == "buy":
		r = AircraftHangar.buy(Profile, args[1] if args.size() > 1 else "kestrel")
	else:
		var n := args[1].to_int() - 1 if args.size() > 1 and args[1].is_valid_int() else -1
		if n < 0 or n >= Profile.aircraft.size():
			return "Which aircraft? See hangar list."
		var uid: String = Profile.aircraft[n].uid
		match sub:
			"select": r = AircraftHangar.select(Profile, uid)
			"repair": r = AircraftHangar.repair(Profile, uid)
			"refuel": r = AircraftHangar.refuel(Profile, uid)
			"rearm": r = AircraftHangar.rearm(Profile, uid)
			"scrap": r = {"ok": AircraftHangar.scrap(Profile, uid), "reason": "Cannot."}
			_: return USAGE.hangar
	if bool(r.get("ok", false)):
		Profile.save()
		return "Done. " + String(r.get("note", ""))
	return String(r.get("reason", "Cannot."))

## The vehicles kept at home. Numbers are positions in `garage list`.
func _garage(args: PackedStringArray) -> String:
	var sub := args[0] if not args.is_empty() else "list"
	var recs: Array = Profile.vehicles
	if sub == "list":
		return VehicleGarage.panel_text()
	if sub == "store":
		var p := _player()
		if p == null or p.vehicle == null:
			return "Sit in a vehicle in a raid to store it."
		var uid := VehicleGarage.store(Profile, p.vehicle.type_id, p.vehicle.to_dict())
		return "Stored." if uid != "" else "No free bay."
	var n := args[1].to_int() - 1 if args.size() > 1 and args[1].is_valid_int() else -1
	if n < 0 or n >= recs.size():
		return "Which vehicle? See garage list."
	var uid2: String = recs[n].uid
	var r := {}
	match sub:
		"select":
			return "Selected." if VehicleGarage.select(Profile, uid2) else "Cannot."
		"scrap":
			return "Scrapped." if VehicleGarage.scrap(Profile, uid2) else "Cannot."
		"overhaul":
			r = VehicleGarage.overhaul(Profile, uid2)
		"refuel":
			r = VehicleGarage.refuel(Profile, uid2, args[2].to_float() if args.size() > 2 else 60.0)
		"mod":
			if args.size() < 3:
				return "Mods: %s" % ", ".join((VehicleDB.data().mods as Dictionary).keys())
			r = VehicleGarage.fit_mod(Profile, uid2, args[2])
		"paint":
			if args.size() < 3:
				return "Paints: %s" % ", ".join((VehicleDB.data().paints as Dictionary).keys())
			r = VehicleGarage.set_paint(Profile, uid2, args[2])
		_:
			return USAGE.garage
	if r.ok:
		Profile.save()
		return "Done."
	return String(r.reason)

func _redline(args: PackedStringArray, pilot := false) -> String:
	var p := _player()
	if p == null or not Game.raid.started or Game.raid.finished:
		return "Needs a live raid."
	var mode := "ops"
	if not pilot and not args.is_empty() and args[0] in ["ops", "both", "helo", "heli", "helicopter"]:
		mode = args[0]
		args.remove_at(0)
	var ops := mode in ["ops", "both"]
	var count := 2 if args.is_empty() else args[0].to_int()
	if args.size() > 1 or (not args.is_empty() and (not ops or not args[0].is_valid_int())) or count < 1 or count > 8:
		return USAGE.helo if pilot else USAGE.redline
	var raid := Game.raid as Raid
	var forward := -p.camera.global_basis.z
	forward.y = 0.0
	forward = Vector3.FORWARD if forward.is_zero_approx() else forward.normalized()
	var messages := PackedStringArray()
	if pilot:
		if p.seated():
			return "Already seated. Get out first."
		var result := _spawn_player_helo(raid, p, "kestrel")
		if not p.piloting():
			return result
		messages.append(result)
	elif mode != "ops":
		var a := Spawner.redline(raid, forward)
		messages.append("Spawned Redline Kestrel in hover." if a else "No clear airspace nearby.")
	if ops:
		var placed := _spawn_operators(raid, forward, count)
		messages.append("Spawned %d of %d Redline operators." % [placed, count])
	return " ".join(messages)

func _spawn_operators(raid: Raid, forward: Vector3, count: int) -> int:
	var world := raid.get_world_3d()
	var origin := raid.player.global_position
	var squad := "debug_redline_%d" % Time.get_ticks_usec()
	var points: Array[Vector3] = []
	var clearance := PhysicsShapeQueryParameters3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.4
	capsule.height = 1.8
	clearance.shape = capsule
	clearance.collision_mask = Aircraft.WORLD_MASK | (1 << 1) | (1 << 2)
	for i in 64:
		var angle := floorf(i / 8.0) * TAU / 8.0
		var dir := forward.rotated(Vector3.UP, angle)
		var offset := float([0, 3, -3, 6, -6, 9, -9, 12][i % 8])
		var at := origin + dir * 38.0 + dir.cross(Vector3.UP) * offset
		if not raid.zone.bounds.has_point(Vector2(at.x, at.z)):
			continue
		var pos := at
		if raid.zone is ZoneWoodlands:
			# Woodlands streams the ground and has no baked navigation map.
			var terrain := (raid.zone as ZoneWoodlands).terrain
			if terrain.slope_at(at.x, at.z) > 0.72 or terrain.feature_at(at.x, at.z).y >= 0.5:
				continue
			pos.y = terrain.height_at(at.x, at.z)
		else:
			var ray := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 12, at + Vector3.DOWN * 500, Aircraft.WORLD_MASK)
			var hit := world.direct_space_state.intersect_ray(ray)
			if hit.is_empty() or not hit.collider is StaticBody3D or hit.normal.y < 0.75:
				continue
			pos = raid.routes.closest(world.navigation_map, hit.position)
			if pos.distance_to(hit.position) > 3.0:
				continue
		if not pos.is_finite() or WaterBody.submersion(raid.get_tree(), pos) > 0.0:
			continue
		clearance.transform = Transform3D(Basis.IDENTITY, pos + Vector3.UP * 1.0)
		if not world.direct_space_state.intersect_shape(clearance, 1).is_empty():
			continue
		if points.any(func(other: Vector3): return pos.distance_to(other) < 2.0):
			continue
		var op := raid.spawn_scavenger({"pos": pos, "faction": Redline.FACTION, "squad_id": squad, "rook": points.is_empty()})
		if op != null:
			points.append(pos)
		if points.size() == count:
			break
	return points.size()

func _helicopter(args: PackedStringArray) -> String:
	var p := _player()
	if p == null or not Game.raid.started or Game.raid.finished:
		return "Needs a live raid."
	if not args.is_empty() and args[0] == "redline":
		return _redline(args.slice(1), true)
	if args.size() > 1:
		return USAGE.helicopter
	var id := "kestrel" if args.is_empty() else args[0]
	if id == "exit":
		if p.aircraft == null:
			return "Not in a helicopter."
		return "Got out." if p.leave_aircraft() else "Land, stop and make sure the door is clear."
	var transport := id == "transport"
	if transport:
		id = "kestrel"
	if not id in AircraftDB.ids():
		return "No aircraft '%s'. Aircraft: %s" % [id, ", ".join(AircraftDB.ids())]
	if p.seated():
		return "Already seated. Get out first."
	return _spawn_player_helo(Game.raid, p, id, transport)

func _spawn_player_helo(raid: Raid, p: Player, id: String, transport := false) -> String:
	var a := Spawner.nearby(raid, id)
	var hover := a == null and raid.zone is ZoneWoodlands
	if hover:
		a = Spawner.above_woods(raid, id)
	if a == null:
		return "No clear landing spot nearby. Try open, level ground."
	if transport:
		a.state.apply_loadout("transport")
	a.state.add_fuel(a.state.fuel_capacity())
	a.refresh()
	if not p.board_aircraft(a, a.seat_ids()[0]):
		a.queue_free()
		return "Could not take the pilot seat."
	if hover:
		Spawner.start_hover(a)
		return "No level ground nearby. Spawned %s in hover above the trees. Space climbs, Ctrl descends." % a.def.name
	return "Spawned %s. Close the console and hold Space: the engine starts, and once the rotor is up to speed Space climbs." % a.def.name

## Spawns a vehicle a few metres ahead of the player and seats them in it.
func _vehicle(args: PackedStringArray) -> String:
	var p := _player()
	if p == null:
		return "Needs a live raid."
	if not args.is_empty() and args[0] in ["kit", "status", "fuel", "damage"]:
		return _vehicle_work(p, args)
	if args.size() == 1 and args[0] == "exit":
		return "Got out." if p.leave_vehicle(true) else "Not in a vehicle."
	var locked := args.size() == 1 and args[0] == "locked"
	var id: String = args[0] if not args.is_empty() and not locked else "suv_utility"
	if not id in VehicleDB.ids():
		return "No vehicle '%s'. Vehicles: %s" % [id, ", ".join(VehicleDB.ids())]
	if p.aircraft != null:
		return "Already in an aircraft. Land and get out first (F, or helicopter exit)."
	if p.vehicle != null:
		return "Already in a vehicle. Get out first (F, or vehicle exit)."
	var v := Vehicle.create(id)
	if v == null:
		return "Could not build '%s'." % id
	var fwd := -p.global_basis.z
	var at := p.global_position + fwd * 4.0
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 3.0, at + Vector3.DOWN * 4.0, Vehicle.WORLD_MASK)
	var hit := p.get_world_3d().direct_space_state.intersect_ray(q)
	at.y = (hit.position.y if not hit.is_empty() else p.global_position.y) + 0.1
	Game.raid.add_child(v)
	v.global_transform = Transform3D(Basis(Vector3.UP, atan2(-fwd.x, -fwd.z)), at)
	if locked:
		v.access.lock_up("dev-%d" % v.get_instance_id())
		return "Spawned a locked %s. Its key was not issued." % VehicleDB.get_def(id).name
	p.board(v)
	return "Spawned %s and got in." % VehicleDB.get_def(id).name

## Tools and parts to work on a car with, and ways to put it in a state worth working on.
func _vehicle_work(p: Player, args: PackedStringArray) -> String:
	if args[0] == "kit":
		var missed: Array[String] = []
		for id: String in ["tool_vehicle", "tool_recovery", "veh_tire", "veh_battery", "fuel_gasoline", "mat_scrap_metal", "mat_hardware", "mat_fabric", "elec_board"]:
			var s := ItemStack.create(id, 10)
			if not p.loadout.add_auto(s):
				Game.raid.spawn_loose_item(s, p.global_position - p.global_basis.z)
				missed.append(id)
		return "Vehicle supplies issued." + ("" if missed.is_empty() else " On the ground: %s" % ", ".join(missed))
	var v: Vehicle = p.vehicle
	if v == null:
		for other: Vehicle in get_tree().get_nodes_in_group("vehicles"):
			if v == null or other.global_position.distance_to(p.global_position) < v.global_position.distance_to(p.global_position):
				v = other
	if v == null:
		return "No vehicle here."
	var st := v.state
	if args[0] == "status":
		var lines := ["fuel %.1f L, temp %d C, %.2f km, battery %d%%" % [st.fuel_l, roundi(st.temp_c), st.odometer_km, roundi(st.battery_units())]]
		for id: String in st.parts:
			lines.append("%s %d%%" % [id, roundi(st.condition(id) * 100.0)] if st.installed(id) else "%s missing" % id)
		return "\n".join(lines)
	if args[0] == "fuel" and args.size() == 2 and args[1].is_valid_float():
		st.fuel_l = clampf(args[1].to_float(), 0.0, st.fuel_capacity())
		return "Fuel set to %.1f L." % st.fuel_l
	if args[0] == "damage" and args.size() == 3 and args[2].is_valid_float():
		var ids: Array = st.parts.keys() if args[1] == "all" else [args[1]]
		if not st.parts.has(ids[0]):
			return "No slot '%s'. Slots: %s" % [args[1], ", ".join(st.parts.keys())]
		for id: String in ids:
			if st.installed(id):
				st.parts[id].condition = clampf(st.condition(id) - args[2].to_float() / 100.0, 0.0, 1.0)
		v.refresh()
		return "Damaged %s." % args[1]
	return USAGE.vehicle

## The living player of the current raid, or null.
func _player() -> Player:
	if Game.raid == null or not is_instance_valid(Game.raid.player) or Game.raid.player.dead:
		return null
	return Game.raid.player

## Reads an optional on|off argument. Without one the value flips. Null if unreadable.
func _toggle(args: PackedStringArray, now: bool) -> Variant:
	if args.is_empty():
		return not now
	if args[0] in ["on", "1", "true"]:
		return true
	if args[0] in ["off", "0", "false"]:
		return false
	return null

func _godmode(args: PackedStringArray) -> String:
	var p := _player()
	if p == null:
		return "Needs a live raid."
	var on: Variant = _toggle(args, p.condition.god_mode)
	if on == null:
		return USAGE.godmode
	p.condition.god_mode = on
	if on:
		p.condition.bleeding = false
	return "God mode " + ("on" if on else "off")

func _noclip(args: PackedStringArray) -> String:
	var p := _player()
	if p == null:
		return "Needs a live raid."
	var on: Variant = _toggle(args, p.noclip)
	if on == null:
		return USAGE.noclip
	p.set_noclip(on)
	return "Noclip " + ("on" if on else "off")

func _walkspeed(args: PackedStringArray) -> String:
	var p := _player()
	if p == null:
		return "Needs a live raid."
	var normal: float = p.dpm.cfg.walk_speed
	if args.is_empty():
		return "Walk speed %.2f m/s (normal %.2f)" % [normal * p.dev_speed_scale, normal]
	if args[0] == "reset":
		p.dev_speed_scale = 1.0
		return "Walk speed reset to %.2f m/s" % normal
	if not args[0].is_valid_float() or args[0].to_float() <= 0.0:
		return USAGE.walkspeed
	var speed := clampf(args[0].to_float(), 0.1, 50.0)
	p.dev_speed_scale = speed / normal
	return "Walk speed %.2f m/s" % speed

func _give_attachments(args: PackedStringArray) -> String:
	if not args.is_empty():
		return USAGE.give_attachments
	var p := _player()
	if Game.raid != null and p == null:
		return "No living player to give to."
	if p == null and Game.main != null and not (Game.main.current != null and Game.main.current.has_method("refresh")):
		return "Give works in a raid or at the settlement."
	var ids: Array = ItemDB.stat_config.get("items", {}).keys()
	ids.sort()
	var given := 0
	var dropped := 0
	var missed := PackedStringArray()
	for id: String in ids:
		var s := ItemStack.create(id, 1)
		if p != null:
			if not p.loadout.add_auto(s):
				Game.raid.spawn_loose_item(s, p.global_position)
				dropped += 1
		elif not Profile.store_item(s):
			missed.append(id)
			continue
		given += 1
	if p == null and given > 0:
		Profile.save()
		_refresh_screen()
	var result := "Gave %d of %d attachments." % [given, ids.size()]
	if dropped > 0:
		result += " %d dropped at your feet: no room." % dropped
	if not missed.is_empty():
		result += " Inventory and stash full; could not fit: " + ", ".join(missed)
	return result

func _give(args: PackedStringArray) -> String:
	if args.is_empty() or (args.size() > 1 and not args[1].is_valid_int()):
		return USAGE.give
	var id: String = args[0]
	if not ItemDB.has(id):
		var close := _matching_ids(id)
		return "No item '%s'.%s" % [id, " Did you mean: " + ", ".join(close.slice(0, 8)) if not close.is_empty() else " Try items."]
	var count := clampi(args[1].to_int() if args.size() > 1 else 1, 1, MAX_GIVE)
	var p := _player()
	if Game.raid != null and p == null:
		return "No living player to give to."
	# At the menus the profile may not be loaded yet, so saving would overwrite the save.
	if p == null and Game.main != null and not (Game.main.current != null and Game.main.current.has_method("refresh")):
		return "Give works in a raid or at the settlement."
	var left := count
	var given := 0
	var dropped := 0
	while left > 0:
		var s := ItemStack.create(id, left)
		var n := s.count
		left -= n
		if p != null:
			if not p.loadout.add_auto(s):
				# add_auto may have merged part of the stack before running out of room.
				dropped += s.count
				Game.raid.spawn_loose_item(s, p.global_position)
		elif not Profile.store_item(s):
			break
		given += n
	var name_x := "%s x%d" % [ItemDB.display_name(id), given]
	if p != null:
		return "Gave " + name_x + (" (%d dropped at your feet: no room)" % dropped if dropped > 0 else "")
	if given > 0:
		Profile.save()
		_refresh_screen()
	return "Added %s to inventory (overflow to stash)%s" % [name_x, "" if given == count else " (inventory and stash full)"]

## Rebuilds the settlement so it shows what the stash now holds.
func _refresh_screen() -> void:
	if Game.main != null and Game.main.current != null and Game.main.current.has_method("refresh"):
		Game.main.current.refresh()

func _matching_ids(filter: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for id: String in ItemDB.items:
		if filter in id or filter in ItemDB.display_name(id).to_lower():
			out.append(id)
	out.sort()
	return out

func _items(args: PackedStringArray) -> String:
	var found := _matching_ids(" ".join(args))
	if found.is_empty():
		return "No matching items."
	var lines: PackedStringArray = []
	for id in found:
		lines.append("%s - %s" % [id, ItemDB.display_name(id)])
	return "\n".join(lines)

func _heal() -> String:
	Profile.health = Profile.max_health()
	Profile.injuries = LimbInjuries.new_state()
	var p := _player()
	if p != null:
		p.condition.bleeding = false
		p.stamina = p.max_stamina
		p.exhausted = false
	return "Healed."

func _helix_unlock() -> String:
	var unlocked := 0
	for fid in HelixDB.family_ids():
		if fid not in Profile.adaptations:
			Profile.adaptations.append(fid)
		if int(Profile.genome.levels.get(fid, 0)) < 1:
			Profile.genome.levels[fid] = 1
			unlocked += 1
	for i in Profile.helix_loadout.size():
		if Profile.helix_loadout[i].family == "":
			for fid in HelixDB.family_ids():
				if HelixDB.is_passive(fid) or HelixProgression.slot_of(fid, Profile.helix_loadout) >= 0:
					continue
				if HelixProgression.conflict(fid, HelixProgression.equipped(Profile)) == "":
					Profile.helix_loadout[i].family = fid
					break
	Profile.save()
	Profile.changed.emit()
	return "Unlocked %d HELIX adaptations." % unlocked
