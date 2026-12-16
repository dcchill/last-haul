class_name Redline
extends RefCounted
## Outfit and deployment data only. Both scav brains use the same faction and kit.
const FACTION := "redline"
const PATROL_CHANCE := 0.35
const LOOKS := ["redline_field", "redline_recon", "redline_heavy"]
const OUTFITS := {
	"redline_field": ["cloth_redline_cap", "armor_redline_field", "rig_redline_field", "bag_redline", "cloth_redline_gloves"],
	"redline_recon": ["cloth_redline_wrap", "rig_redline_recon", "cloth_redline_gloves"],
	"redline_heavy": ["helmet_redline", "armor_redline_heavy", "rig_redline_heavy", "cloth_redline_gloves"],
}

## Independent of the patrol stream and the outfit roll.
static func primary(seed_value: int, fallback: String) -> String:
	return "launcher_rook" if posmod(hash(["rook", seed_value]), 5) == 0 else fallback

static func look_for(seed_value: int) -> String:
	return LOOKS[posmod(hash([seed_value, FACTION]), LOOKS.size())]

static func outfit_for(id: String) -> String:
	for look: String in LOOKS:
		if id in OUTFITS[look]:
			return look
	return ""

## Roll the whole patrol once. The private stream also supplies both loadouts so
## adding a patrol never shifts the regular raid rolls.
static func patrol(raid: Raid) -> Array[Dictionary]:
	var c := raid.conditions
	var zone_id := String(c.get("zone", ""))
	var result: Array[Dictionary] = []
	var winter := zone_id == "whiteout"
	if zone_id not in ["everglades", "whiteout"] or c.get("population", "") == "none":
		return result
	if winter and c.get("whiteout_clear", false):
		return result
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(c.get("seed", 1)), zone_id, FACTION])
	if rng.randf() >= PATROL_CHANCE:
		return result
	var site := raid.zone.get_node_or_null("C02" if winter else "Buildings/South/Wildlife Ranger Station") as Node3D
	if site == null:
		return result
	var frontage: float = site.get("footprint").size.y * 0.5 if winter else 10.2
	var points: Array[Vector3] = []
	for x in [-5.0, 5.0]:
		var p := site.to_global(Vector3(x, 0.05, frontage + 4.0))
		var nav := raid.routes.closest(raid.get_world_3d().navigation_map, p)
		if nav.distance_to(p) > 4.0 or nav.distance_to(raid.zone.player_spawn.origin) < 65.0:
			return result
		for exit in raid.zone.extractions:
			if exit.zone_pos().distance_to(nav) < 22.0:
				return result
		points.append(nav)
	for i in 2:
		result.append({"pos": points[i], "patrol": [points[1-i], points[i]], "area": "C02" if winter else "ranger",
			"squad_id": "redline_" + zone_id, "faction": FACTION, "loadout_rng": rng})
	return result
