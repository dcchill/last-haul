class_name CollectorBoss
extends Scavenger
## The Collector: the Terminal's scav warlord. A scav in every way that matters to the rest of the game
## (same states, same shooting, same corpse), with the tunables Scavenger exposes turned up:
## much more health, a far better shot, quicker senses, cover from the first shot, and a radio that
## sends the compound's crews after whoever he is fighting.

const GALIL := "rifle_galil"
## His own fit-out. These two parts, the modern handguard and stock, drop from nothing else.
const FIT_OUT := {
	"barrel": "part_galil_barrel_long",
	"handguard": "part_galil_handguard_modern",
	"stock": "part_galil_stock_modern",
	"under": "part_galil_grip_vertical",
	"optic": "part_combat_4x",
}
const MODEL := "collector"
const HEIGHT_M := 1.95
const MAGS := 6
const ID_CHANCE := 0.33
## Keys and gear he carries off with him. The key is always on him: the armory cannot be opened any other way.
const KEY := "key_collector_armory"
const RADIO := "elec_radio_encrypted"
const RADIO_CHANCE := 0.5
## Squads that answer his radio, and how far it reaches.
const CREW_SQUADS := ["terminal_collector", "terminal_barracks", "terminal_shop"]
const CALL_COOLDOWN_S := 25.0
## He never strays far from where he started: every goal is clamped to this radius of his
## spawn, so he holds his compound rather than chasing a target across the map.
const LEASH_R := 22.0

var _called_at := -999.0

func _init() -> void:
	super._init()
	kind = "collector"
	max_hp = 500.0
	hp = max_hp
	vision = 60.0
	view_deg = 100.0
	move_speed = SPEED * 1.15
	body_scale = HEIGHT_M / HEIGHT
	sense_interval = 0.1
	base_hit_chance = 0.50
	hit_chance_floor = 0.15
	hit_chance_ceil = 0.65
	head_share = 0.15
	aim_delay = Vector2(0.2, 0.45)
	burst_rounds = 5
	burst_pause = Vector2(0.3, 0.65)
	lose_target_s = 14.0
	seeks_cover = true
	hearing = 1.6
	corpse_label = "The Collector's Body"
	corpse_grid_size = Vector2i(6, 5)
	corpse_search_s = 5.0
	leash_radius = LEASH_R

## Keeps him inside his compound: pulls a goal back to the leash radius around his spawn.
func limit_goal(goal: Vector3) -> Vector3:
	if leash_radius <= 0.0 or _anchor == Vector3.INF:
		return goal
	var flat := Vector3(goal.x - _anchor.x, 0.0, goal.z - _anchor.z)
	if flat.length() <= leash_radius:
		return goal
	return Vector3(_anchor.x, goal.y, _anchor.z) + flat.normalized() * leash_radius

## The weapon is always his Galil, whatever the raid handed out.
func setup(raid: Raid, spawn: Dictionary, _weapon_id: String, seed: int) -> void:
	super.setup(raid, spawn, GALIL, seed)
	_look = MODEL
	if weapon_stack == null:
		return
	var trial := ItemStack.create(GALIL)
	for slot in FIT_OUT:
		trial.parts[slot] = ItemStack.create(FIT_OUT[slot])
	var error := WeaponParts.validate_build(trial)
	if error != "":
		push_error("Invalid Collector build: " + error)
		return
	for slot in FIT_OUT:
		weapon_stack.parts[slot] = trial.parts[slot]
	weapon_def = WeaponParts.effective(weapon_stack)
	reserve_rounds = int(weapon_def.get("mag", 30)) * MAGS

func _set_target(actor: Node3D) -> void:
	var fresh := target == null
	super._set_target(actor)
	if fresh and target == actor and state != S.DEAD:
		_call_crew(actor)

## He keys the radio the first time he sees someone, and again if the fight drags on. Every crew in the
## compound takes his target as its own; each then runs to a different cover point, which is the flank.
func _call_crew(actor: Node3D) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	if now - _called_at < CALL_COOLDOWN_S:
		return
	_called_at = now
	for squad: String in CREW_SQUADS:
		raid_ref.share_squad_target(squad, actor)

func _extra_loot() -> void:
	var pack := ItemStack.create("bag_collector")
	pack.found_in_raid = true
	_stow(pack)
	var key := ItemStack.create(KEY)
	key.found_in_raid = true
	_stow(key)
	if _rng.randf() < RADIO_CHANCE:
		var radio := ItemStack.create(RADIO)
		radio.found_in_raid = true
		_stow(radio)
	if _rng.randf() < ID_CHANCE:
		var tags := ItemStack.create("val_collector_id")
		tags.found_in_raid = true
		_stow(tags)
