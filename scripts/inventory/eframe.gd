class_name EFrame
extends RefCounted
## Equipped E-Frame modules recovered at Borealis. An equipped item
## whose definition has an "eframe": {"stabilization": {...}} block is a stabilization module; a weapon
## with "eframe": true (the M-77 Parallax) is built to link with one.
##
## Each value is a multiplier (0.85 = 15 % less). Per stat only the single strongest module applies, and
## it applies once, so two modules never multiply together. Values are clamped to LIMITS so data can't
## remove recoil or sway entirely. There is deliberately no damage stat.

const STATS := ["sway", "recoil", "ads_time", "recovery"]
## Strongest multiplier any module may give.
const LIMITS := {"sway": 0.7, "recoil": 0.8, "ads_time": 0.8, "recovery": 0.7}
const NONE := {"sway": 1.0, "recoil": 1.0, "ads_time": 1.0, "recovery": 1.0}

static func mobility(loadout: Loadout) -> float:
	var outer: ItemStack = loadout.get_slot("outer") if loadout else null
	return outer.def().get("eframe",{}).get("mobility",1.0) if outer else 1.0

## The stabilization multipliers that apply to weapon definition `wdef` for what `stacks` (the equipped
## items) provide. All 1.0 when the weapon isn't E-Frame linked or no module is worn.
static func stabilization(stacks: Array, wdef: Dictionary) -> Dictionary:
	var out := NONE.duplicate()
	if not bool(wdef.get("eframe", false)):
		return out
	for s in stacks:
		if s == null:
			continue
		var mods: Dictionary = (s as ItemStack).def().get("eframe", {}).get("stabilization", {})
		for k in STATS:
			if mods.has(k):
				out[k] = minf(out[k], maxf(float(LIMITS[k]), float(mods[k])))
	return out

## For a loadout: every equipped slot.
static func for_loadout(loadout: Loadout, wdef: Dictionary) -> Dictionary:
	return stabilization(loadout.slots.values() if loadout != null else [], wdef)
