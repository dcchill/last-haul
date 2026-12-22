extends Node
## Development only: the weapon configuration tests behind BALANCE.md.
##   godot --headless --path . res://tools/weapons/attachments/balance.tscn -- <out.md>
## Builds six configurations per platform through the normal fitting rules, compares them, looks for
## parts and builds that dominate, and times the stat calculation and model building.

const KINDS := ["default", "budget", "lightweight", "general", "stability", "specialised"]

## Part ids without "part_", fitted in order; "-slot" takes a factory part off.
const BUILDS := {
	"rifle_ak47": {
		"budget": "ak_zenit_b13,red_dot_micro",
		"lightweight": "ak_zenit_liderhg,ak_stock_skeleton,ak_zenit_b13,red_dot_micro",
		"general": "ak_zenit_liderhg,ak_zenit_b13,red_dot_micro,grip_angled",
		"stability": "ak_zenit_liderhg,ak_zenit_b13,red_dot_micro,grip_vertical,muzzle_brake,bipod",
		"specialised": "ak_zenit_liderhg,ak_zenit_b13,scope_nv",
	},
	"rifle_slr": {
		"budget": "red_dot_micro",
		"lightweight": "red_dot_micro,hand_stop",
		"general": "holo_compact,grip_angled",
		"stability": "red_dot_micro,grip_vertical,muzzle_brake,bipod",
		"specialised": "scope_thermal_exp,grip_skeleton",
	},
	"rifle_m16_service": {
		"budget": "red_dot_micro",
		"lightweight": "-handguard,barrel_145_no_sight,handguard_m4,stock_m4,red_dot_micro",
		"general": "prism_3x",
		"stability": "combat_4x,muzzle_brake",
		"specialised": "scope_6x",
	},
	"smg_vektor_m45": {
		"budget": "vektor_stock_compact,red_dot_micro",
		"lightweight": "vektor_handguard_compact,vektor_stock_skeleton,red_dot_micro,hand_stop",
		"general": "vektor_handguard_compact,vektor_stock_compact,red_dot_micro,grip_angled",
		"stability": "vektor_handguard_long,vektor_stock_reinforced,holo_compact,grip_vertical,bipod",
		"specialised": "vektor_stock_compact,red_dot_micro,grip_skeleton",
	},
	"smg_hornet": {
		"budget": "smg_stock_skeleton,red_dot_micro",
		"lightweight": "smg_handguard_short,smg_stock_skeleton,red_dot_micro,hand_stop",
		"general": "smg_handguard_short,smg_stock_tactical,red_dot_micro,grip_angled",
		"stability": "smg_handguard_long,smg_stock_tactical,holo_compact,grip_vertical,bipod",
		"specialised": "smg_handguard_long,red_dot_micro,grip_skeleton",
	},
	"rifle_galil": {
		"budget": "red_dot_micro",
		"lightweight": "galil_grip_ergo,red_dot_micro",
		"general": "galil_handguard_modern,galil_stock_modern,red_dot_micro,galil_grip_ergo,grip_angled",
		"stability": "galil_handguard_modern,combat_4x,galil_grip_vertical,muzzle_brake,bipod",
		"specialised": "galil_handguard_modern,scope_6x,bipod",
	},
	"rifle_rem700": {
		"budget": "red_dot_micro",
		"lightweight": "bolt_chassis_skeleton,red_dot_micro",
		"general": "bolt_stock_polymer,combat_4x",
		"stability": "bolt_chassis_precision,combat_4x,cheek_rest,bipod,muzzle_brake",
		"specialised": "bolt_chassis_precision,scope_6x,cheek_rest,bipod",
	},
	"rifle_parallax": {
		"budget": "bipod",
		"lightweight": "px_stock",
		"general": "px_stock,px_stabilizer",
		"stability": "px_stabilizer,bipod",
		"specialised": "px_thermal,px_stabilizer",
	},
}

## Stats compared between builds: [stat, entry of the weapon block]. Positive gain is better.
const COMPARE := [["vr", "recoil_v"], ["hr", "recoil_h"], ["erg", "handling"], ["sw", "sway"], ["stb", "stability"],
	["sd", "aim_drain"], ["ns", "noise"], ["hfs", "spread_hip"], ["heat", "heat"]]

var _lines := PackedStringArray()

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	_builds()
	_pure_upside()
	_dominated_parts()
	_performance()
	var text := "\n".join(_lines) + "\n"
	if args.is_empty():
		print(text)
	else:
		var f := FileAccess.open(args[0], FileAccess.WRITE)
		f.store_string(text)
		f.close()
		print("wrote ", args[0])
	get_tree().quit()

## The gun with the build fitted by the normal rules, or null (and an error) if any step is refused.
static func make(gun: String, spec: String) -> ItemStack:
	var s := ItemStack.create(gun)
	var g := InvGrid.new(30, 30)
	for id: String in spec.split(",", false):
		if id.begins_with("-"):
			WeaponParts.remove(s, id.substr(1), [g])
			continue
		var part := ItemStack.create("part_" + id)
		g.add_auto(part)
		var why := WeaponParts.fit(s, part, [g])
		if why != "":
			push_error("%s: %s refused: %s" % [gun, id, why])
			return null
	return s

## Gain of `s` over the factory gun in each compared stat, as fractions; plus kilograms saved.
## Conditional effects are included with every device on and the bipod folded.
static func gains(s: ItemStack, state := {}) -> Dictionary:
	var base := WeaponParts.effective(ItemStack.create(s.id))
	var w := WeaponParts.effective(s, state)
	var out := {}
	for row in COMPARE:
		var key: String = row[1]
		var unit := 1.0 if key in ["sway", "stability", "heat"] else 0.0
		var from := float(base.get(key, unit))
		var ratio := float(w.get(key, from)) / from if from > 0.0 else 1.0
		out[row[0]] = (ratio - 1.0) * WeaponStats.better(row[0])
	out["aim"] = 1.0 - float(w.ads_time) / float(base.ads_time)
	out["kg"] = ItemStack.create(s.id).total_weight() - s.total_weight()
	return out

## True if `a` is at least as good as `b` everywhere and better somewhere.
static func dominates(a: Dictionary, b: Dictionary) -> bool:
	var better := false
	for k in a:
		if float(a[k]) < float(b[k]) - 0.0001:
			return false
		better = better or float(a[k]) > float(b[k]) + 0.0001
	return better

func _value(s: ItemStack) -> int:
	var v := 0
	for p: ItemStack in s.parts.values():
		v += int(p.def().value)
	return v

func _builds() -> void:
	_lines.append("## Configurations")
	_lines.append("")
	_lines.append("Change against the factory gun, devices on and bipod folded; a deployed bipod is listed separately. For recoil, aim sway, aim fatigue, noise, hip spread, heat and aim time a minus is an improvement; for ergonomics and stability a plus is.")
	for gun in BUILDS:
		_lines.append("")
		_lines.append("### %s" % ItemDB.display_name(gun))
		_lines.append("")
		_lines.append("| Build | V.rec | H.rec | Ergo | Sway | Stab | Fatigue | Noise | Hip | Heat | Aim time | kg | Parts value |")
		_lines.append("|---|---|---|---|---|---|---|---|---|---|---|---|---|")
		var all := {}
		for kind in KINDS:
			var s := make(gun, String(BUILDS[gun].get(kind, "")))
			if s == null:
				continue
			var w := WeaponParts.effective(s, {"laser": true, "stabilizer": true, "ir": false})
			var g := gains(s, {"laser": true, "stabilizer": true})
			all[kind] = g
			var cells := []
			for row in COMPARE:
				var change: float = float(g[row[0]]) * WeaponStats.better(row[0])
				cells.append("%+d%%" % roundi(change * 100.0) if absf(change) >= 0.005 else "·")
			_lines.append("| %s | %s | %.2f s | %.2f | %d |" % [kind, " | ".join(cells), float(w.ads_time), s.total_weight(), _value(s)])
		var winners := []
		for a in all:
			var beaten := all.keys().filter(func(b): return b != a and dominates(all[a], all[b]))
			if not beaten.is_empty():
				winners.append("%s ≥ %s" % [a, ", ".join(beaten)])
		_lines.append("")
		_lines.append("Strict dominance among these: %s." % ("none" if winners.is_empty() else "; ".join(winners)))
		var pod := make(gun, String(BUILDS[gun].stability))
		if pod != null and pod.parts.has("under") and pod.parts.under.id == "part_bipod":
			var down := gains(pod, {"bipod": true})
			_lines.append("Stability build with the bipod deployed: V.recoil %+d%%, aim sway %+d%%." % [roundi(-float(down.vr) * 100.0), roundi(-float(down.sw) * 100.0)])
		var specialised := make(gun, String(BUILDS[gun].specialised))
		if specialised != null and specialised.parts.has("muzzle"):
			var n := gains(specialised)
			if float(n.ns) > 0.0:
				_lines.append("Specialised build noise: %d%% quieter." % roundi(float(n.ns) * 100.0))

func _all_parts() -> Array:
	return ItemDB.items.keys().filter(func(id): return ItemDB.get_def(id).has("part"))

## Higher is better, per modifier.
func _part_gains(id: String) -> Dictionary:
	var out := {}
	var d: Dictionary = ItemDB.get_def(id)
	for stat in WeaponStats.ids():
		out[stat] = (float(d.part.mods.get(stat, 0.0))) * WeaponStats.better(stat)
	out["kg"] = -float(d.weight)
	return out

func _pure_upside() -> void:
	_lines.append("")
	_lines.append("## Parts with a bonus and no stat penalty")
	_lines.append("")
	_lines.append("Their only costs are weight, price, a slot and what they need to be mounted. The numbers are the brief's and were not changed.")
	_lines.append("")
	for id in _all_parts():
		var p: Dictionary = ItemDB.get_def(id).part
		var mods: Dictionary = p.mods
		if mods.is_empty() or p.has("base"):
			continue
		var bad := mods.keys().filter(func(s): return float(mods[s]) * WeaponStats.better(s) < 0.0)
		if bad.is_empty():
			_lines.append("- %s (%s, %.2f kg, %d): %s" % [ItemDB.display_name(id), ItemDB.get_def(id).rarity, ItemDB.get_def(id).weight, ItemDB.get_def(id).value, WeaponStats.describe(mods)])

func _dominated_parts() -> void:
	_lines.append("")
	_lines.append("## Parts another part beats outright")
	_lines.append("")
	_lines.append("Same slot and platforms, no worse in any modifier or weight, and better in one. Parts with conditional effects, devices, optics or platform baselines are left out, because modifiers alone do not describe them.")
	_lines.append("")
	var found := false
	var plain := _all_parts().filter(func(id):
		var p: Dictionary = ItemDB.get_def(id).part
		return not (p.has("when") or p.has("device") or p.has("base") or p.has("sight") or p.has("opens") or p.has("durability")))
	for b in plain:
		for a in plain:
			var pa: Dictionary = ItemDB.get_def(a).part
			var pb: Dictionary = ItemDB.get_def(b).part
			if a == b or pa.slot != pb.slot or pa.platform != pb.platform:
				continue
			if dominates(_part_gains(a), _part_gains(b)):
				var rarer := "%s %s vs %s %s" % [ItemDB.get_def(a).rarity, ItemDB.get_def(a).value, ItemDB.get_def(b).rarity, ItemDB.get_def(b).value]
				_lines.append("- %s beats %s (%s)" % [ItemDB.display_name(a), ItemDB.display_name(b), rarer])
				found = true
	if not found:
		_lines.append("- none")

func _performance() -> void:
	_lines.append("")
	_lines.append("## Performance")
	_lines.append("")
	var gun := "rifle_ak47"
	var bare := ItemStack.create(gun)
	var full := make(gun, "ak_zenit_liderhg,ak_zenit_b13,combat_4x,grip_vertical,rail_covers")
	for pair in [["Factory AK", bare], ["Fitted AK", full], ["Factory SLR", ItemStack.create("rifle_slr")], ["Pistol", ItemStack.create("pistol_p9")]]:
		var s: ItemStack = pair[1]
		var t0 := Time.get_ticks_usec()
		for i in 2000:
			WeaponParts.effective(s)
		var stats_us := float(Time.get_ticks_usec() - t0) / 2000.0
		t0 = Time.get_ticks_usec()
		for i in 2000:
			WeaponParts.signature(s)
		var sig_us := float(Time.get_ticks_usec() - t0) / 2000.0
		WeaponModels.build_stack(s).free()
		t0 = Time.get_ticks_usec()
		for i in 20:
			WeaponModels.build_stack(s).free()
		var build_ms := float(Time.get_ticks_usec() - t0) / 20000.0
		var memory := OS.get_static_memory_usage()
		for i in 20:
			WeaponModels.build_stack(s).free()
		var grown := (OS.get_static_memory_usage() - memory) / 20.0 / 1024.0
		var model := WeaponModels.build_stack(s)
		var meshes := model.find_children("*", "MeshInstance3D", true, false)
		var surfaces := 0
		var triangles := 0
		for mi: MeshInstance3D in meshes:
			surfaces += mi.mesh.get_surface_count()
			triangles += mi.mesh.get_faces().size() / 3
		model.free()
		_lines.append("- %s: stats %.1f µs, change check %.1f µs, model build %.2f ms, %.0f KB held per rebuild; %d meshes, %d surfaces (draw calls before the grime pass), %d triangles." % [pair[0], stats_us, sig_us, build_ms, grown, meshes.size(), surfaces, triangles])
