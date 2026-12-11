class_name VehicleAccess
extends RefCounted
## Who may get into a vehicle and who may start it. The doors and the ignition are
## separate: a forced door gets you a seat, not a running engine.

const KEY_ITEM := "veh_key"
## Opens a door lock quietly. Kept after use.
const LOCK_TOOL := "tool_lockpick"
## Starts an engine without its key. Used up.
const BYPASS_TOOL := "tool_bypass"
## Knowing any of these, or this much engineering, is enough to use a bypass kit.
const BYPASS_KNOWS: Array[String] = ["locks", "mechanical", "electrical"]
const BYPASS_ENGINEERING := 2

const KEY_SECONDS := 0.8
const PICK_SECONDS := 6.0
const FORCE_SECONDS := 1.5
const BYPASS_SECONDS := 12.0
## Audible radius of a window going in.
const FORCE_NOISE := 28.0

var locked := false
## The ignition answers to this driver without a key to hand: bypassed, or the key was used.
var authorized := true
## A vehicle the player has brought home never needs its key again.
var owned := false
## Matches the `tag` of this vehicle's key item.
var key_tag := ""

func lock_up(tag: String) -> void:
	locked = true
	authorized = false
	key_tag = tag

static func make_key(tag: String) -> ItemStack:
	var s := ItemStack.create(KEY_ITEM)
	s.tag = tag
	return s

func has_key(loadout: Loadout) -> bool:
	if key_tag == "" or loadout == null:
		return false
	return loadout.all_stacks_flat().any(func(s): return s.id == KEY_ITEM and s.tag == key_tag)

## How this person would get through a locked door: "key", "reach", "pick" or "force".
func door_method(loadout: Loadout, forcing: bool, window_gone := false) -> String:
	if owned or has_key(loadout):
		return "key"
	if window_gone:
		return "reach"
	if not forcing and loadout.count_item(LOCK_TOOL) > 0:
		return "pick"
	return "force"

func ignition_ready(loadout: Loadout) -> bool:
	return owned or authorized or has_key(loadout)

static func knows_enough(c: CharacterProgression) -> bool:
	return c.skill_level("engineering") >= BYPASS_ENGINEERING or BYPASS_KNOWS.any(func(k): return c.knows(k))

## Why this person cannot bypass the ignition. Empty means they can.
func bypass_blocker(loadout: Loadout, c: CharacterProgression) -> String:
	if loadout.count_item(BYPASS_TOOL) <= 0:
		return "No key. An ignition bypass kit would do it."
	if not knows_enough(c):
		return "No key, and you do not know enough to bypass it."
	return ""

func to_dict() -> Dictionary:
	return {"locked": locked, "authorized": authorized, "owned": owned, "key_tag": key_tag}

func from_dict(d: Dictionary) -> void:
	locked = bool(d.get("locked", false))
	authorized = bool(d.get("authorized", true))
	owned = bool(d.get("owned", false))
	key_tag = String(d.get("key_tag", ""))
