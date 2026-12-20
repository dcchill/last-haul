class_name BuildCaps
extends RefCounted
## Functional capabilities of furniture. A buildable lists capabilities in its definition and
## each is a small, independent behaviour; no furniture class holds them all. To add one,
## add its type to TYPES and handle it in interaction(). See Documentation/development/Bunker Construction.

const TYPES := {
	"gunsmith": "Design and assemble weapons.",
	"storage": "A physical container with its own inventory.",
	"light": "A lamp that can be switched on and off.",
	"crafting": "A work surface. Crafting itself is not implemented yet.",
	"computer": "Bunker LAN and FIELD OS archive synchronization.",
	"radio": "A transceiver. Radio traffic is not implemented yet.",
	"medical": "A medical station. Treatment is not implemented yet.",
	"garage": "A dispatch desk for the vehicles you keep: bays, overhauls, fuel, modifications and paint.",
}
const PLACEHOLDER := ["crafting", "computer", "radio", "medical"]

## What using this piece does, for the interaction prompt and the player's action:
## [{"type", "label", "action"}] in the order they should be offered.
static func interactions(def: Dictionary, inst: Dictionary) -> Array:
	var out: Array = []
	for c in def.get("capabilities", []):
		match String(c.type):
			"gunsmith":
				out.append({"type":"gunsmith", "label":"Use gunsmithing workbench", "action":"panel"})
			"storage":
				out.append({"type": "storage", "label": "Open %s" % String(c.get("title", def.name)).to_lower(), "action": "storage"})
			"light":
				var on := bool(inst.get("data", {}).get("light", false))
				out.append({"type": "light", "label": "Switch %s" % ("off" if on else "on"), "action": "toggle_light"})
			"garage":
				out.append({"type": "garage", "label": "Use the garage desk", "action": "panel"})
			_:
				if String(c.type) in PLACEHOLDER:
					out.append({"type": c.type, "label": "Use %s" % String(c.get("title", def.name)).to_lower(), "action": "panel"})
	return out

static func panel_text(def: Dictionary, cap_type: String) -> String:
	if cap_type == "garage":
		return VehicleGarage.panel_text()
	var title := String(BuildDefs.capability(def, cap_type).get("title", def.name))
	var tier := int(BuildDefs.capability(def, cap_type).get("tier", 0))
	return "%s%s\n\n%s\n\nThis machine is installed and recognised, but its function is not part of the game yet." % [
		title, (" (tier %d)" % tier) if tier > 0 else "", TYPES.get(cap_type, "")]

static func is_light(def: Dictionary) -> bool:
	return not BuildDefs.capability(def, "light").is_empty()
