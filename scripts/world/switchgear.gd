class_name Switchgear
extends Node3D
## Utility-yard switchgear. Installing a Relay Fuse and restarting power is a loud,
## lengthy job that unlocks the extractions in `unlocks` (the helipad beacon).

signal powered

var powered_on := false
var install_time := 4.0
var unlocks: Array = []   # ExtractionPoint nodes
var _hum: AudioStreamPlayer3D
var _lamps: Array = []
var _noise_t := 0.0

func add_lamp(l: Node3D) -> void:
	_lamps.append(l)

func get_prompt(p) -> String:
	if powered_on:
		return "Switchgear — power restored"
	if p.loadout.count_item("ind_fuse") <= 0:
		return "Switchgear — blown relay. Requires: Relay Fuse"
	return "Install Relay Fuse and restore power (loud)"

func get_interact_time(p) -> float:
	if powered_on or p.loadout.count_item("ind_fuse") <= 0:
		return 0.0
	return install_time

func on_hold_start(_p) -> void:
	Sfx.play_at("relay_click", global_position + Vector3.UP, -2.0, 20.0)

func interact(p) -> void:
	if powered_on or p.loadout.count_item("ind_fuse") <= 0:
		return
	p.loadout.take_item("ind_fuse", 1)
	powered_on = true
	Sfx.play_at("power_on", global_position + Vector3.UP, 6.0, 90.0)
	Stimuli.emit(global_position, 70.0, "machinery", p)
	_hum = Sfx.make_loop_3d("hum_loop", 2.0, 35.0)
	add_child(_hum)
	_hum.position = Vector3.UP
	for l in _lamps:
		if is_instance_valid(l):
			l.visible = true
	for e in unlocks:
		e.unlock()
	if Game.raid:
		Game.raid.notify("Power restored. The helipad beacon is live, and everything nearby heard it.", "good")
		Game.raid.stats.power_restored = true
	powered.emit()

func _process(dt: float) -> void:
	if not powered_on:
		return
	# The running machinery keeps drawing attention for a while.
	_noise_t -= dt
	if _noise_t <= 0.0:
		_noise_t = 8.0
		Stimuli.emit(global_position, 35.0, "machinery", null)
