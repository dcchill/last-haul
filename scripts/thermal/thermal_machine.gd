class_name ThermalMachine
extends ThermalSource
## A machine or fire the player can switch. While running it heats or cools the air
## around it, can hold its room at a setpoint, makes noise that draws infected, and
## may burn a limited fuel supply. All numbers come from thermal.json "machines".

var type_id := ""
var def: Dictionary = {}
var building := ""
var room: ThermalVolume = null
## Every air volume in this machine's building, for ventilation.
var building_volumes: Array = []
var circuit: PowerCircuit = null
var switched_on := false
var fuel_s := 0.0
## Set by whoever last started it: how quietly and frugally it runs.
var run_noise := 1.0
var fuel_rate := 1.0

var _bias := 0.0
var _leak := 0.0
var _providing := false
var _noise_t := 0.0
var _lamp: StandardMaterial3D = null
var _light: OmniLight3D = null
var _sound: AudioStreamPlayer3D = null

func configure(id: String, power: PowerCircuit, at_room: ThermalVolume, bld: String, volumes: Array) -> void:
	type_id = id
	def = (ThermalDB.data().get("machines", {}).get("types", {}) as Dictionary).get(id, {})
	circuit = power
	room = at_room
	building = bld
	building_volumes = volumes
	delta_c = float(def.get("delta_c", 0.0))
	radius = float(def.get("radius_m", 0.0))
	switched_on = bool(def.get("starts_on", false))
	fuel_s = float(def.get("fuel_s", 0.0))
	running = false
	circuit.changed.connect(refresh)
	refresh()

func display_name() -> String:
	return String(def.get("name", type_id))

func needs_power() -> bool:
	return bool(def.get("needs_power", false))

func uses_fuel() -> bool:
	return float(def.get("fuel_s", 0.0)) > 0.0

func has_power() -> bool:
	return not needs_power() or circuit.is_powered(building)

## Recomputes whether this machine runs and pushes the result into the air around it.
func refresh() -> void:
	var fueled := not uses_fuel() or fuel_s > 0.0
	running = switched_on and has_power() and fueled
	if room != null:
		if def.has("setpoint_c"):
			room.setpoint_c = float(def.setpoint_c)
			room.control = float(def.get("control", 0.0)) if running else 0.0
		var bias := float(def.get("heat_bias_c", 0.0)) if running else (float(def.get("idle_bias_c", 0.0)) if needs_power() and has_power() else 0.0)
		room.heat_bias += bias - _bias
		_bias = bias
	var leak := float(def.get("leak_add", 0.0)) if running else 0.0
	if not is_equal_approx(leak, _leak):
		for v in building_volumes:
			v.leak = maxf(0.0, v.leak + leak - _leak)
		_leak = leak
	if _lamp != null:
		_lamp.emission = Color(0.3, 1.0, 0.4) if running else (Color(1.0, 0.65, 0.15) if switched_on else Color(0.9, 0.12, 0.1))
	if _light != null:
		_light.visible = running
	_update_sound()
	if def.has("provides_power") and running != _providing:
		_providing = running
		var scope: String = PowerCircuit.EVERYWHERE if String(def.provides_power) == "all" else building
		circuit.add_backup(scope, 1 if running else -1)

## One fixed thermal step: burns fuel and makes periodic noise.
func tick(dt: float) -> void:
	if not running:
		return
	if uses_fuel():
		fuel_s = maxf(0.0, fuel_s - dt * fuel_rate)
		if fuel_s <= 0.0:
			refresh()
			if Game.raid != null and is_inside_tree():
				Game.raid.notify("%s has run out." % display_name(), "warn")
			return
	var noise := float(def.get("noise_m", 0.0))
	if noise > 0.0:
		_noise_t -= dt
		if _noise_t <= 0.0:
			_noise_t = float(def.get("noise_s", 8.0))
			if is_inside_tree():
				Stimuli.emit(global_position, noise * run_noise, "machinery", null)

# ------------------------------------------------------------------ interaction

func get_prompt(p) -> String:
	var c := CharacterProgression.of(p)
	var n := display_name()
	var more := ""
	if c.flag("machine_insight") or c.knows("mechanical") or c.knows("electrical"):
		if uses_fuel() and fuel_s > 0.0:
			more = ", %d:%02d of fuel" % [int(fuel_s / fuel_rate) / 60, int(fuel_s / fuel_rate) % 60]
		elif needs_power():
			more = ", powered" if has_power() else ", needs this building's power"
	if uses_fuel() and fuel_s <= 0.0:
		return "%s: out of fuel" % n
	if switched_on and not running:
		return "%s: no power. Switch off" % n
	var verb: String = String(def.get("verb_off", "Switch off")) if switched_on else String(def.get("verb_on", "Switch on"))
	var loud := "  (loud)" if not switched_on and float(def.get("noise_m", 0.0)) >= 25.0 else ""
	return "%s %s%s%s" % [verb, n, more, loud]

func get_interact_time(p) -> float:
	if uses_fuel() and fuel_s <= 0.0:
		return 0.0
	return float(def.get("use_s", 0.8)) * CharacterProgression.of(p).mod("machine_time_mult")

func on_hold_start(_p) -> void:
	Sfx.play_at("relay_click", global_position, -6.0, 12.0)

func interact(p) -> void:
	if uses_fuel() and fuel_s <= 0.0:
		return
	switched_on = not switched_on
	var c := CharacterProgression.of(p)
	if switched_on:
		run_noise = c.mod("running_noise_mult")
		fuel_rate = c.mod("fuel_mult")
	refresh()
	if running:
		c.award("machine", {"source": str(get_instance_id()), "scale": 1.0 if def.has("provides_power") else 0.5})
		_noise_t = 0.0
		var noise := float(def.get("noise_m", 0.0))
		if noise > 0.0 and is_inside_tree():
			Stimuli.emit(global_position, noise * c.mod("machine_noise_mult"), "machinery", p)
	if Game.raid != null and is_inside_tree():
		var state := "running" if running else ("on, but it has no power" if switched_on else "off")
		Game.raid.notify("%s: %s" % [display_name(), state], "info")

# ------------------------------------------------------------------ presentation

func _update_sound() -> void:
	if not def.has("loop") or not is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	if running and _sound == null:
		_sound = Sfx.make_loop_3d(String(def.loop), -4.0, maxf(float(def.get("noise_m", 8.0)), 8.0))
		add_child(_sound)
	elif not running and _sound != null:
		_sound.queue_free()
		_sound = null

## A wall unit with a status lamp, or nothing for machines that use an existing prop.
func build_visual(wall_unit: bool) -> void:
	var sig := ThermalSignature.attach(self, "machine", self)
	sig.machine_type = type_id
	sig.running = func(): return running
	if wall_unit:
		var mk := MeshKit.new()
		mk.box("steel", Vector3.ZERO, Vector3(0.9, 0.5, 0.2))
		add_child(mk.build_instance(false))
	var lamp := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = Vector3(0.05, 0.05, 0.02)
	lamp.mesh = bx
	lamp.position = Vector3(0.36, 0.17, -0.11) if wall_unit else Vector3(0, 1.1, 0)
	_lamp = StandardMaterial3D.new()
	_lamp.emission_enabled = true
	_lamp.emission_energy_multiplier = 2.0
	_lamp.albedo_color = Color(0.05, 0.05, 0.05)
	lamp.material_override = _lamp
	add_child(lamp)
	if def.has("light"):
		_light = OmniLight3D.new()
		var c: Array = def.light
		_light.light_color = Color(float(c[0]), float(c[1]), float(c[2]))
		_light.light_energy = 1.4
		_light.omni_range = maxf(radius, 4.0)
		_light.position = Vector3.UP * 0.6
		add_child(_light)
	refresh()
