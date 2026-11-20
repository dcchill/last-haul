class_name LootContainer
extends Node3D
## Searchable furniture. Searching takes time and makes noise; afterwards the
## contents can be transferred like any other grid.

var label := "Cabinet"
var table_id := "crate"
var grid: InvGrid
var searched := false
var search_time := 2.0
var _noise_t := 0.0

func setup(label_: String, table: String, rng: RandomNumberGenerator) -> void:
	label = label_
	table_id = table
	var t: Dictionary = ItemDB.loot_tables.get(table, {})
	var g: Array = t.get("grid", [5, 4])
	grid = InvGrid.new(int(g[0]), int(g[1]))
	grid.allow_bulky = true
	search_time = float(t.get("search", 2.0))
	for s in ItemDB.roll_table(table, rng):
		grid.add_auto(s)

func get_prompt(_p) -> String:
	if not searched:
		return "Search %s" % label
	return "Open %s%s" % [label, " (empty)" if grid.is_empty() else ""]

func get_interact_time(_p) -> float:
	return 0.0 if searched else search_time

func on_hold_start(_p) -> void:
	Sfx.play_at("rummage", global_position + Vector3.UP * 0.6, -2.0, 18.0)
	_noise_t = 0.0

func on_hold_tick(p, dt: float) -> void:
	_noise_t += dt
	if _noise_t >= 0.9:
		_noise_t = 0.0
		Stimuli.emit(global_position, 7.0, "interaction", p)
		Sfx.play_at("rummage", global_position + Vector3.UP * 0.6, -4.0, 18.0)

func interact(p) -> void:
	searched = true
	if Game.raid:
		Game.raid.open_container(self)
