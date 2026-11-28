class_name LootContainer
extends Node3D
## Searchable furniture. Searching takes time and makes noise; afterwards the
## contents can be transferred like any other grid.

## Forcing a lock adds this much to the search and makes it much louder.
const FORCE_TIME := 3.5
const FORCE_NOISE_RADIUS := 16.0
const SEARCH_NOISE_RADIUS := 7.0
## A hidden container shows no prompt until a crouching player is this close.
const DISCOVER_RANGE := 2.2

var label := "Cabinet"
var table_id := "crate"
var grid: InvGrid
var searched := false
var search_time := 2.0
var locked := false
var hidden := false
var discovered := false
## When set, the prop swaps to this model once it has been searched.
var looted_kind := ""
var prop_mesh: MeshInstance3D = null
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

func can_discover(p) -> bool:
	if not hidden or discovered:
		return true
	if p == null or not p is Node3D:
		return false
	return bool(p.get("crouching")) and (p as Node3D).global_position.distance_to(global_position) <= DISCOVER_RANGE

func get_prompt(p) -> String:
	if not can_discover(p):
		return ""
	discovered = true
	if not searched:
		return "%s %s" % ["Force" if locked else "Search", label]
	return "Open %s%s" % [label, " (empty)" if grid.is_empty() else ""]

func get_interact_time(_p) -> float:
	if searched:
		return 0.0
	return search_time + (FORCE_TIME if locked else 0.0)

func on_hold_start(_p) -> void:
	Sfx.play_at("rummage", global_position + Vector3.UP * 0.6, -2.0, 18.0)
	_noise_t = 0.0

func on_hold_tick(p, dt: float) -> void:
	_noise_t += dt
	if _noise_t >= 0.9:
		_noise_t = 0.0
		Stimuli.emit(global_position, FORCE_NOISE_RADIUS if locked else SEARCH_NOISE_RADIUS, "interaction", p)
		Sfx.play_at("rummage", global_position + Vector3.UP * 0.6, 1.0 if locked else -4.0, 18.0)

func interact(p) -> void:
	mark_searched()
	if Game.raid:
		Game.raid.open_container(self)
	elif p == null:
		return

## Unlocks the container and shows its looted model.
func mark_searched() -> void:
	if searched:
		return
	searched = true
	locked = false
	if prop_mesh != null and looted_kind != "":
		prop_mesh.mesh = Props.entry(looted_kind).mesh
