class_name AircraftInteractPoint
extends Node3D
## A door, the cargo bay, the fuel filler, a weapon mount or the airframe itself, aimed at
## through the player's ordinary interaction ray. Everything here is a ground action: nothing
## is offered while the aircraft is in the air or moving.

const POUR_SECONDS := 6.0
const POUR_NOISE := 9.0

var aircraft: Aircraft
var id := ""
var kind := ""
var label := ""
var seat_id := ""
var pylon := ""
var _area: Area3D

func setup(a: Aircraft, spec: Dictionary) -> void:
	aircraft = a
	id = String(spec.id)
	kind = String(spec.kind)
	label = String(spec.name)
	seat_id = String(spec.get("seat", ""))
	pylon = String(spec.get("pylon", ""))
	name = "Point_" + id
	position = AircraftDB.vec(spec.at)
	_area = Interactables.box_area(self, AircraftDB.vec(spec.size))

func refresh() -> void:
	_area.collision_layer = 1 << 4 if _fitted() and not aircraft.has_meta("operation") else 0

func _fitted() -> bool:
	if kind == "seat":
		return not aircraft.seat(seat_id).is_empty()
	return kind != "pylon" or aircraft.state.stores.has(pylon)

func _ground_blocker() -> String:
	if aircraft.wrecked:
		return ""
	var why := aircraft.exit_blocker()
	return why

func get_prompt(p: Player) -> String:
	if not _fitted():
		return ""
	if not aircraft.get_meta("guest_access",true):
		return "Owner permission required"
	if p.aircraft != null or p.vehicle != null:
		return ""
	if aircraft.wrecked:
		return "Search the wreck's cargo" if kind in ["cargo", "service", "seat"] else ""
	if aircraft.is_tipped():
		return ""
	var why := _ground_blocker()
	if why != "":
		return ""
	match kind:
		"seat":
			if aircraft.occupants.has(seat_id):
				var other := aircraft.free_seat()
				return "Get in: %s" % aircraft.seat(other).name.to_lower() if other != "" else "%s taken" % aircraft.seat(seat_id).name
			if p.carrying_bulky():
				return "Requires empty hands to get in"
			return "Get in: %s" % aircraft.seat(seat_id).name.to_lower()
		"cargo":
			var b := aircraft.cargo_blocker()
			if b != "":
				return "Cargo bay unavailable: %s" % b.to_lower()
			return "Open the cargo bay (%d / %d kg)" % [ceili(aircraft.cargo.total_weight()), roundi(aircraft.cargo.max_weight)]
		"fuel":
			var can := _can(p)
			var tank := "%d of %d L" % [floori(aircraft.state.fuel_l), roundi(aircraft.state.fuel_capacity())]
			var b2 := _fuel_blocker(can)
			return "%s (%s)" % ["Pour in the %s" % ItemDB.display_name(can.id).to_lower() if b2 == "" else "Fuel: %s" % b2.to_lower(), tank]
		"pylon":
			var plan := aircraft.weapons.load_plan(pylon, p.loadout)
			var w := aircraft.state.store_def(pylon)
			var have := "%d / %d" % [aircraft.state.rounds(pylon), aircraft.state.capacity(pylon)]
			if String(plan.why) != "":
				return "%s %s: %s" % [String(w.get("name", label)), have, String(plan.why).to_lower()]
			return "Load %d %s into the %s (%s)" % [int(plan.n), ItemDB.display_name(String(plan.item)), String(w.get("name", label)), have]
		"service":
			var kit := _kit_blocker(p)
			var cond := aircraft.state.stage_name()
			if kit == "":
				return "Patch the airframe with a repair kit (%s)" % cond.to_lower()
			return "Airframe: %s" % cond.to_lower()
	return ""

func get_interact_time(p: Player) -> float:
	if aircraft.wrecked or _ground_blocker() != "":
		return 0.0
	var mult := p.character.mod("service_time_mult")
	match kind:
		"fuel":
			return POUR_SECONDS * mult if _fuel_blocker(_can(p)) == "" else 0.0
		"pylon":
			var plan := aircraft.weapons.load_plan(pylon, p.loadout)
			return float(plan.seconds) * mult if String(plan.why) == "" else 0.0
		"service":
			return float(AircraftDB.section("repair_kit").get("seconds", 12.0)) * mult if _kit_blocker(p) == "" else 0.0
	return 0.0

func on_hold_start(p: Player) -> void:
	match kind:
		"fuel":
			Stimuli.emit(global_position, POUR_NOISE, "interaction", p)
		"pylon", "service":
			Stimuli.emit(global_position, 12.0, "interaction", p)
			Sfx.play_at("mag_in" if kind == "pylon" else "impact_metal", global_position, -8.0, 20.0)

func interact(p: Player) -> void:
	if not _fitted() or p.aircraft != null or p.vehicle != null:
		return
	if aircraft.wrecked:
		if kind in ["cargo", "service", "seat"] and Game.raid != null and Game.raid.inventory_ui != null:
			Game.raid.inventory_ui.open_grid(aircraft.cargo, "%s wreck" % aircraft.def.name, self)
		return
	if _ground_blocker() != "" or aircraft.is_tipped():
		return
	match kind:
		"seat":
			if p.carrying_bulky():
				return
			var s := aircraft.free_seat(seat_id)
			if s != "":
				p.board_aircraft(aircraft, s)
		"cargo":
			aircraft.open_cargo(self)
		"fuel":
			var can := _can(p)
			if _fuel_blocker(can) == "":
				var took := aircraft.state.add_fuel(can.durability)
				can.durability -= took
				if can.durability <= 0.05:
					p.loadout.remove_stack(can)
				p.loadout.changed.emit()
				aircraft.refresh()
				Sfx.play_at("drip_loop" if Sfx.has_cue("drip_loop") else "splash", global_position, -10.0, 12.0)
		"pylon":
			var n := aircraft.weapons.load_from(pylon, p.loadout)
			if n > 0:
				p.condition.notice.emit("Loaded %d into the %s" % [n, String(aircraft.state.store_def(pylon).get("name", "store"))], "info")
		"service":
			_repair(p)

# ------------------------------------------------------------------ helpers

func _can(p: Player) -> ItemStack:
	var want := String(aircraft.def.fuel.type)
	var wrong: ItemStack = null
	for s: ItemStack in p.loadout.all_stacks_flat():
		var fuel: Dictionary = s.def().get("fuel", {})
		if fuel.is_empty() or s.durability <= 0.05:
			continue
		if String(fuel.type) == want:
			return s
		wrong = s
	return wrong

func _fuel_blocker(can: ItemStack) -> String:
	if can == null:
		return "You have no fuel"
	if String(can.def().fuel.type) != String(aircraft.def.fuel.type):
		return "It takes %s" % aircraft.def.fuel.type
	if aircraft.flight.engine_on or aircraft.flight.rpm > 0.05:
		return "Shut the engine down first"
	if aircraft.state.fuel_l >= aircraft.state.fuel_capacity() - 0.05:
		return "The tank is full"
	return ""

func _kit_blocker(p: Player) -> String:
	var cfg := AircraftDB.section("repair_kit")
	if aircraft.state.health_frac() >= float(cfg.get("max_health", 0.75)) - 0.001:
		return "No field repair will do more"
	if p.loadout.count_item(String(cfg.get("item", "kit_airframe"))) <= 0:
		return "Needs an airframe repair kit"
	if aircraft.flight.engine_on:
		return "Shut the engine down first"
	return ""

func _repair(p: Player) -> void:
	var cfg := AircraftDB.section("repair_kit")
	if _kit_blocker(p) != "":
		return
	if p.loadout.take_item(String(cfg.item), 1) < 1:
		return
	var mended := aircraft.state.repair(float(cfg.get("heal", 150.0)), float(cfg.get("max_health", 0.75)))
	aircraft.refresh()
	p.condition.notice.emit("Airframe patched (+%d)  /  %s" % [roundi(mended), aircraft.state.stage_name()], "info")
