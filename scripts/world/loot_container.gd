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
# Transient identity only. An AI search or a replicated open can precede
# player interaction during the same frame.
var first_searcher := 0
var search_time := 2.0
var locked := false
var hidden := false
var discovered := false
## When set, the prop swaps to this model once it has been searched.
var looted_kind := ""
## Wear level its model was rematerialed at (PbrRemat), kept for the looted model.
var remat := ""
var prop_mesh: MeshInstance3D = null
var _noise_t := 0.0

func setup(label_: String, table: String, rng: RandomNumberGenerator, rare_mult := 1.0) -> void:
	prepare(label_, table)
	for s in ItemDB.roll_table(table, rng, rare_mult):
		grid.add_auto(s)

## Empty storage uses the same lock, profession, UI and transfer paths as a
## normal search. Only the parent allocation rolls items.
func prepare(label_: String, table: String, capacity := Vector2i.ZERO) -> void:
	label = label_
	table_id = table
	var t: Dictionary = ItemDB.loot_tables.get(table, {})
	var g: Array = t.get("grid", [5, 4])
	if capacity == Vector2i.ZERO:
		capacity = Vector2i(int(g[0]),int(g[1]))
	grid = InvGrid.new(capacity.x,capacity.y)
	grid.allow_bulky = true
	search_time = float(t.get("search", 2.0))

func can_discover(p) -> bool:
	if not hidden or discovered:
		return true
	if p == null or not p is Node3D:
		return false
	var c := CharacterProgression.of(p)
	var reach := DISCOVER_RANGE * c.mod("discover_range_mult")
	return (bool(p.get("crouching")) or c.flag("discover_standing")) and (p as Node3D).global_position.distance_to(global_position) <= reach

func get_prompt(p) -> String:
	if not can_discover(p):
		return ""
	discovered = true
	if not searched:
		var verb := "Search"
		if locked:
			verb = "Pick the lock on" if CharacterProgression.of(p).flag("lockpick") else "Force"
		return "%s %s%s" % [verb, label, insight(p)]
	return "Open %s%s" % [label, " (empty)" if grid.is_empty() else ""]

## Where this container's kind of contents is second nature to someone.
const SECURE_TABLES := ["safe_valuables", "weapon_crate", "military_crate", "high_security", "gun_safe", "locker", "cash_tray"]
const MEDTAC_TABLES := ["research_case", "lab_bench", "high_security", "medical_case", "pharmacy_shelf"]
const MEDICAL_TABLES := ["medical_cabinet", "medical_case", "pharmacy_shelf", "bathroom_cabinet", "ambulance"]
const MECHANICAL_TABLES := ["tool_cabinet", "tool_kit", "scrap_bin"]
const ELECTRICAL_TABLES := ["electronics_case", "server_rack"]
const EXPERTISE := {"security": SECURE_TABLES, "medtac": MEDTAC_TABLES, "medical": MEDICAL_TABLES, "mechanical": MECHANICAL_TABLES, "electrical": ELECTRICAL_TABLES}
## A lock opened by someone who knows how.
const PICK_TIME := 2.0
const PICK_NOISE_RADIUS := 4.0

## Seconds of search and lock work for this survivor.
func get_interact_time(p) -> float:
	if searched:
		return 0.0
	var c := CharacterProgression.of(p)
	var t := search_time * c.mod("search_time_mult")
	if locked:
		t += PICK_TIME if c.flag("lockpick") else FORCE_TIME * c.mod("force_time_mult")
	if table_id in SECURE_TABLES:
		t *= c.mod("secure_time_mult")
	if table_id in MEDTAC_TABLES:
		t *= c.mod("medtac_time_mult")
	return t

func noise_radius(p) -> float:
	var c := CharacterProgression.of(p)
	if locked:
		return PICK_NOISE_RADIUS if c.flag("lockpick") else FORCE_NOISE_RADIUS * c.mod("force_noise_mult")
	return SEARCH_NOISE_RADIUS * c.mod("search_noise_mult")

## What this survivor can tell before opening it. Experience gives a general idea; an old
## trade recognizes its own kind of storage exactly. It reads the contents, never changes them.
func insight(p) -> String:
	var c := CharacterProgression.of(p)
	var hint := c.mod("search_hint")
	for tag in EXPERTISE:
		if table_id in EXPERTISE[tag] and c.knows(tag):
			hint = maxf(hint, 2.0)
	if locked and c.knows("locks"):
		hint = maxf(hint, 1.0)
	if hint <= 0.0:
		return ""
	var best: ItemStack = null
	for s in grid.stacks():
		if best == null or s.total_value() > best.total_value():
			best = s
	if hint >= 2.0:
		return " (looks picked clean)" if best == null else " (likely %s)" % ItemDB.category(best.id)
	if best == null:
		return " (looks light)"
	return " (looks promising)" if grid_value() >= 400 else ""

func grid_value() -> int:
	var n := 0
	for s in grid.stacks():
		n += s.total_value()
	return n

## Made out from too far away to reach. Never gives away a hidden cache.
func spotted(_p) -> String:
	return "" if hidden and not discovered else label

func on_hold_start(_p) -> void:
	Sfx.play_at("rummage", global_position + Vector3.UP * 0.6, -2.0, 18.0)
	_noise_t = 0.0

func on_hold_tick(p, dt: float) -> void:
	_noise_t += dt
	if _noise_t >= 0.9:
		_noise_t = 0.0
		Stimuli.emit(global_position, noise_radius(p), "interaction", p)
		Sfx.play_at("rummage", global_position + Vector3.UP * 0.6, 1.0 if locked else -4.0, 18.0)

func interact(p) -> void:
	if not searched:
		if p is Player:
			first_searcher = p.get_instance_id()
		var c := CharacterProgression.of(p)
		var id := str(get_instance_id())
		c.award("search", {"source": id, "scale": clampf(0.4 + grid_value() / 800.0, 0.4, 2.0)})
		if insight(p) != "":
			c.award("identify", {"source": id})
	mark_searched()
	if p is Player and p.remote:
		return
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
		if remat != "":
			PbrRemat.apply(prop_mesh, remat)
