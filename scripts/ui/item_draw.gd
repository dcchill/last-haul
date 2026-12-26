class_name ItemDraw
extends RefCounted
## Item rendering for inventory grids and slots: one item box over the whole footprint,
## the studio preview, and the count or rounds in the corner. Names are shown by the
## examine panel and tooltips.

const EDGE := 2.0 * UITheme.PX

static func draw_item(ci: CanvasItem, s: ItemStack, r: Rect2, rot := false, hovered := false, equipped := false) -> void:
	var d := s.def()
	ci.draw_style_box(UITheme.slot_box("selected" if hovered else ("equipped" if equipped else "")), r)
	var tex := ItemIcons.for_stack(s,rot)
	if tex:
		draw_icon(ci, tex, r)
	else:
		var cat: String = d.get("category", "")
		_glyph(ci, cat, s, r.grow(-EDGE), (ItemDB.CATEGORY_COLOR.get(cat, Color(0.3, 0.3, 0.3)) as Color).lightened(0.15))
	# A second, notched edge preserves hover and equipped outlines.
	var rar: String = d.get("rarity", "common")
	var border:Color = ItemDB.RARITY_COLOR.get(rar,UITheme.LINE)
	ci.draw_rect(r.grow(-1.5),Color(border,0.38 if rar=="common" else 0.86),false,1 if rar=="common" else 2)
	if rar != "common":
		ci.draw_rect(Rect2(r.position.x + EDGE, r.end.y - EDGE - 6, 6, 6), UITheme.SHADOW)
		ci.draw_rect(Rect2(r.position.x + EDGE, r.end.y - EDGE - 6, 4, 4), ItemDB.RARITY_COLOR.get(rar, Color.GRAY))
	var bars := []
	if d.has("armor"):
		var frac := s.durability / float(d.armor.durability)
		bars.append([frac, UITheme.GOOD if frac > 0.3 else UITheme.DANGER])
	if s.moisture > 0.15:
		bars.append([s.moisture, Color(0.35, 0.6, 0.9)])
	var by := r.end.y - EDGE - 4.0
	for b in bars:
		ci.draw_rect(Rect2(r.position.x + 12, by - 2, r.size.x - 24, 6), UITheme.SHADOW)
		ci.draw_rect(Rect2(r.position.x + 14, by, roundf((r.size.x - 28) * clampf(b[0], 0, 1) / 2.0) * 2.0, 2), b[1])
		by -= 6.0
	var br := corner_text(s)
	if br != "":
		UITheme.draw_text(ci, Vector2(r.position.x, by + 2.0 if not bars.is_empty() else r.end.y - 6.0), br, Color.WHITE, UITheme.BODY, HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 6.0)
	if s.found_in_raid:
		ci.draw_rect(Rect2(r.end.x - EDGE - 6, r.position.y + EDGE, 6, 6), UITheme.SHADOW)
		ci.draw_rect(Rect2(r.end.x - EDGE - 6, r.position.y + EDGE, 4, 4), UITheme.WARN)

## The short number in an item's corner: count, rounds loaded, uses left, or contents weight.
static func corner_text(s: ItemStack) -> String:
	var d := s.def()
	if s.max_stack() > 1:
		return str(s.count) if s.count > 1 else ""
	if d.has("weapon"):
		return str(s.rounds)
	if d.has("medical") and int(d.medical.get("uses", 1)) > 1:
		return str(s.uses)
	if s.contents != null and not s.contents.is_empty():
		return "%.0fkg" % s.total_weight()
	return ""

## Draws a preview at PX scale, centered. In a box smaller than the art the clear margins go
## first, and it shrinks only if what is left still does not fit.
static func draw_icon(ci: CanvasItem, tex: Texture2D, r: Rect2, tint := Color.WHITE) -> void:
	var src := Rect2(Vector2.ZERO, tex.get_size())
	var sz := src.size * UITheme.PX
	var room := r.size - Vector2(EDGE, EDGE)
	if sz.x > room.x or sz.y > room.y:
		src = ItemIcons.used(tex)
		sz = src.size * UITheme.PX
		if not src.has_area():
			return
		if sz.x > room.x or sz.y > room.y:
			sz = UITheme.snap(sz * minf(room.x / sz.x, room.y / sz.y))
	ci.draw_texture_rect_region(tex, Rect2(UITheme.snap(r.position + (r.size - sz) * 0.5), sz), src, tint)

static func _glyph(ci: CanvasItem, cat: String, s: ItemStack, r: Rect2, col: Color) -> void:
	var c := r.get_center() + Vector2(0, 4)
	var m := minf(r.size.x, r.size.y) * 0.28
	col.a = 0.55
	match cat:
		"weapon":
			ci.draw_rect(Rect2(c - Vector2(r.size.x * 0.38, m * 0.25), Vector2(r.size.x * 0.76, m * 0.5)), col)
			ci.draw_rect(Rect2(c + Vector2(-r.size.x * 0.12, m * 0.2), Vector2(m * 0.4, m * 0.8)), col)
		"ammo":
			for i in 3:
				ci.draw_rect(Rect2(c + Vector2(-m * 0.7 + i * m * 0.55, -m * 0.6), Vector2(m * 0.35, m * 1.2)), col)
		"medical":
			ci.draw_rect(Rect2(c - Vector2(m * 0.25, m * 0.8), Vector2(m * 0.5, m * 1.6)), Color(0.75, 0.2, 0.18, 0.7))
			ci.draw_rect(Rect2(c - Vector2(m * 0.8, m * 0.25), Vector2(m * 1.6, m * 0.5)), Color(0.75, 0.2, 0.18, 0.7))
		"treatment":
			ci.draw_rect(Rect2(c - Vector2(m, m * 0.2), Vector2(m * 2.0, m * 0.4)), col)
			ci.draw_rect(Rect2(c + Vector2(m, -m * 0.08), Vector2(m * 0.4, m * 0.16)), col)
		"biological":
			ci.draw_circle(c, m * 0.7, Color(0.55, 0.15, 0.15, 0.6))
		"valuable":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -m), c + Vector2(m * 0.8, 0), c + Vector2(0, m), c + Vector2(-m * 0.8, 0)]), col)
		"electronics":
			ci.draw_rect(Rect2(c - Vector2(m, m * 0.6), Vector2(m * 2, m * 1.2)), col, false, 2.0)
			ci.draw_rect(Rect2(c - Vector2(m * 0.3, m * 0.3), Vector2(m * 0.6, m * 0.6)), col)
		"vehicle":
			ci.draw_arc(c, m * 0.8, 0, TAU, 12, col, 3.0)
			ci.draw_circle(c, m * 0.25, col)
		"industrial":
			ci.draw_arc(c, m * 0.8, 0, TAU, 8, col, 3.0)
		"backpack", "rig":
			ci.draw_rect(Rect2(c - Vector2(m * 0.8, m * 0.9), Vector2(m * 1.6, m * 1.8)), col, false, 2.0)
			ci.draw_rect(Rect2(c - Vector2(m * 0.5, m * 0.1), Vector2(m * 1.0, m * 0.6)), col)
		"armor":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-m, -m), c + Vector2(m, -m), c + Vector2(m * 0.8, m), c + Vector2(-m * 0.8, m)]), col)
		"helmet":
			ci.draw_arc(c + Vector2(0, m * 0.2), m * 0.8, PI, TAU, 8, col, 3.0)
			ci.draw_rect(Rect2(c + Vector2(-m, m * 0.2), Vector2(m * 2.0, m * 0.3)), col)
		"clothing":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-m, -m * 0.8), c + Vector2(-m * 0.3, -m), c + Vector2(m * 0.3, -m), c + Vector2(m, -m * 0.8), c + Vector2(m * 0.6, -m * 0.2), c + Vector2(m * 0.5, m), c + Vector2(-m * 0.5, m), c + Vector2(-m * 0.6, -m * 0.2)]), col)
		"case":
			ci.draw_rect(Rect2(c - Vector2(m, m * 0.7), Vector2(m * 2, m * 1.4)), col, false, 2.0)
			ci.draw_line(c - Vector2(m, 0), c + Vector2(m, 0), col, 1.5)
		"maintenance":
			ci.draw_line(c + Vector2(-m, m), c + Vector2(m, -m), col, 3.0)
			ci.draw_circle(c + Vector2(m, -m), m * 0.3, col)
		"food":
			ci.draw_rect(Rect2(c - Vector2(m * 0.5, m * 0.8), Vector2(m, m * 1.6)), col)
			ci.draw_rect(Rect2(c - Vector2(m * 0.25, m), Vector2(m * 0.5, m * 0.25)), col)

## Multi-line description for the detail panel.
static func treatment(s: ItemStack) -> String:
	var m: Dictionary = s.def().get("medical",{})
	var effects := []
	if m.get("stop_bleed",false):
		effects.append("Stops bleeding")
	if m.get("limb_treat",0) > 0:
		effects.append("Treats injuries")
	if m.get("heal",0) > 0:
		effects.append("Health +%d" % m.heal)
	return " · ".join(effects)

const Log := preload("res://scripts/inventory/service_record.gd")

static func _optic_lines(lines: Array, s: ItemStack, detailed := false) -> void:
	var part := s if AROptic.is_ar(s.id) else AROptic.fitted(s)
	if not part:
		return
	if part != s:
		lines.append(ItemDB.display_name(part.id))
	elif detailed:
		lines.append(part.def().manufacturer)
	lines.append(AROptic.status(part))
	if not detailed:
		return
	var modes := "Basic · Recognition"
	if part.id == AROptic.SPECTRE:
		modes += " · Penetration scan"
	lines.append(modes)
	if part.optic < AROptic.SENSOR_LIMIT:
		lines.append("Display failed" if part.optic <= 0.0 else "Recognition offline")
	elif AROptic.needs_processor(part):
		lines.append("Scan offline · Repair needs a photonic processor")
	lines.append("Recharge and repair at the workbench in your quarters.")
	if part == s:
		lines.append("Power [%s] · Mode [%s] · Labels [%s]" % [Game.key_hint("optic_power"), Game.key_hint("optic_mode"), Game.key_hint("ar_labels")])
		lines.append("Reticle [%s] · Color [%s]" % [Game.key_hint("ar_reticle"), Game.key_hint("ar_color")])
		lines.append("Brightness [%s] [%s] · Auto [%s]" % [Game.key_hint("magnify_out"), Game.key_hint("magnify_in"), Game.key_hint("ar_auto")])

static func _module_lines(lines: Array, s: ItemStack) -> void:
	for mount in s.def().get("mounts",{}):
		var part: ItemStack = s.parts.get(mount)
		if not part:
			continue
		var line := "Fitted · "+ItemDB.display_name(part.id)
		if part.contents:
			line += " · %d × %d · %.1f kg inside" % [part.contents.width,part.contents.height,part.contents.total_weight()]
		lines.append(line)

static func summary(s: ItemStack, loadout: Loadout) -> String:
	var d := s.def()
	var lines := ["%s · %d × %d · %.2f kg" % [ItemDB.CATEGORY_LABEL.get(d.category,d.category),d.w,d.h,s.total_weight()]]
	_optic_lines(lines, s)
	_module_lines(lines, s)
	if not s.service.is_empty():
		lines.append(Log.summary(s.service))
	if d.has("weapon"):
		var w := WeaponParts.effective(s)
		lines.append("%s · %d / %d loaded" % [ItemDB.display_name(s.ammo_type),s.rounds,w.mag])
		if not WeaponParts.has_barrel(s):
			lines.append("Barrel missing")
		if WeaponParts.needs_magazine(s):
			lines.append("Magazine missing")
		if Reliability.status(s) != "":
			lines.append(Reliability.status(s))
	if d.has("part"):
		lines.append(WeaponParts.LABEL.get(d.part.slot,d.part.slot))
		for slot in ["primary","secondary"]:
			var gun := loadout.get_slot(slot)
			if gun:
				var reason := WeaponParts.refusal(gun,s)
				lines.append("%s · %s" % [gun.def().short,reason if reason != "" else "Fits"])
	if d.has("medical"):
		lines.append(treatment(s))
	if d.has("armor"):
		lines.append("Class %d · Condition %d / %d" % [d.armor["class"],s.durability,d.armor.durability])
	if s.contents:
		lines.append("Storage %d × %d · %.1f kg inside" % [s.contents.width,s.contents.height,s.contents.total_weight()])
	var slot: String = d.get("weapon",{}).get("slot",d.get("clothing",{}).get("slot",d.category))
	if slot in Loadout.SLOTS:
		var worn := loadout.get_slot(slot)
		if worn and worn != s:
			lines.append("Worn · %s\nWeight change %+.2f kg" % [worn.def().short,s.total_weight()-worn.total_weight()])
			if d.has("armor") and worn.def().has("armor"):
				lines.append("Protection class %+d" % (int(d.armor["class"])-int(worn.def().armor["class"])))
			if d.has("weapon") and worn.def().has("weapon"):
				var before := WeaponParts.effective(worn)
				var after := WeaponParts.effective(s)
				lines.append("Aim time %+.2f s · Recoil %+.1f" % [after.ads_time-before.ads_time,after.recoil_v-before.recoil_v])
	var project := preload("res://scripts/campaign/projects.gd").use_for(Profile,s.id)
	if project!="":
		lines.append(project)
	lines.append(d.get("desc",""))
	return "\n".join(lines)

static func describe(s: ItemStack) -> String:
	var d := s.def()
	var lines := []
	_module_lines(lines, s)
	if Log.tracks(d):
		lines.append(Log.summary(s.service, true))
	lines.append("%s · %s · %s" % [ItemDB.CATEGORY_LABEL.get(d.category, d.category), String(d.rarity).capitalize(), "%dx%d" % [int(d.w), int(d.h)]])
	lines.append("Weight %.2f kg · Value %s (sells for %s)" % [s.total_weight(), UITheme.money(s.total_value()), UITheme.money(int(s.total_value() * 0.6))])
	_optic_lines(lines, s, true)
	if d.has("weapon"):
		var w := WeaponParts.effective(s)
		var mode: String = {"semi": "Semi-automatic", "auto": "Automatic", "pump": "Bolt-action" if w.get("cycle_sfx") == "bolt" else "Pump-action", "burst": "%d-round burst" % int(w.get("burst", 3))}.get(w.mode, w.mode)
		lines.append("%s · %d rpm · %d-round %s · Noise %d m" % [mode, int(w.rpm), int(w.mag), "tube" if w.reload_style == "shell" else "magazine", int(w.noise)])
		lines.append("Loaded: %d × %s" % [s.rounds, ItemDB.display_name(s.ammo_type)])
		lines.append("Recoil %.1f · Aim time %.2fs · Reload %.1fs" % [float(w.recoil_v), float(w.ads_time), float(w.reload)])
		lines.append("%d°C · Fouling %d%% · %s %d%% · Wet %d%%" % [int(s.temp_c), int(s.fouling * 100), String((Reliability.cfg().get("lubes", {}) as Dictionary).get(s.lube, {}).get("name", "lube")).capitalize(), int(s.lube_level * 100), int(s.moisture * 100)])
		for slot in WeaponParts.slots(s):
			lines.append("%s: %s" % [WeaponParts.LABEL[slot], ItemDB.display_name(s.parts[slot].id) if s.parts.has(slot) else "empty"])
		if not WeaponParts.has_barrel(s):
			lines.append("No barrel: it cannot fire")
		if WeaponParts.needs_magazine(s):
			lines.append("Fit a magazine before reloading")
		var rs := Reliability.status(s)
		if rs != "":
			lines.append(rs)
	if d.has("part"):
		var guns: Array = []
		for candidate in ItemDB.items.values():
			var host: Dictionary = candidate.get("weapon",{})
			if WeaponParts.matches_host(host,d.part) and WeaponParts.refusal(ItemStack.create(candidate.id),s) == "":
				guns.append(candidate.short)
		lines.append(WeaponParts.LABEL[d.part.slot])
		lines.append("Fits factory builds / " + (", ".join(guns) if not guns.is_empty() else "Requires changes"))
		lines.append("Check Modify for the current build.")
		if not d.part.get("opens", []).is_empty():
			lines.append("Opens: " + ", ".join(d.part.opens.map(func(o): return WeaponParts.LABEL[o])))
		var fx := WeaponStats.describe(d.part.get("mods", {}))
		if fx != "":
			lines.append(fx)
		lines.append_array(WeaponStats.describe_conditions(d.part))
		if d.part.has("durability"):
			lines.append("Wear %d/%d shots%s" % [ceili(s.durability), int(d.part.durability), " · spent" if WeaponStats.depleted(s) else ""])
	if d.has("ammo"):
		var a: Dictionary = d.ammo
		lines.append("Damage %d%s · Penetration %d · Effective to ~%d m" % [int(a.damage), (" ×%d pellets" % int(a.pellets)) if int(a.pellets) > 1 else "", int(a.pen), int(a.falloff[0])])
	if d.has("armor"):
		if d.get("category") == "helmet":
			lines.append("Class %d · Head protection %d%% up to penetration %d, %d%% above · Durability %d/%d" % [int(d.armor["class"]), int(float(d.armor.reduction) * 100), int(d.armor.pen_rating), int(float(d.armor.pierced_reduction) * 100), int(s.durability), int(d.armor.durability)])
			lines.append("Cannot be worn with headwear")
		else:
			lines.append("Class %d · Melee reduction %d%% · Durability %d/%d" % [int(d.armor["class"]), int(float(d.armor.reduction) * 100), int(s.durability), int(d.armor.durability)])
	if d.has("container"):
		lines.append("Storage %dx%d · Contents %.1f kg" % [int(d.container.w), int(d.container.h), s.contents.total_weight() if s.contents else 0.0])
	if d.has("medical"):
		var m: Dictionary = d.medical
		lines.append("%s · %.1fs to use%s" % [treatment(s), float(m.use_time), (" · %d/%d uses" % [s.uses, int(m.uses)]) if int(m.uses) > 1 else ""])
	if d.has("treatment"):
		var t: Dictionary = d.treatment
		var parts := []
		for k in ["suppression", "activity", "severity", "potential"]:
			if float(t.get(k, 0)) != 0.0:
				parts.append("%s %+d" % ["HELIX infection" if k == "severity" else k.capitalize(), int(t[k])])
		lines.append(", ".join(parts))
		lines.append("Side effect: " + String(t.get("side", "none")))
	var storage := ItemThermal.describe(s)
	if storage != "":
		lines.append(storage)
	if d.has("clothing"):
		var c: Dictionary = d.clothing
		lines.append("%s · Warmth %.2f · Breathes %d%% · Water resist %d%%" % [Loadout.SLOT_LABEL.get(c.get("slot", ""), "Worn"), float(c.get("insulation", 0)), int(float(c.get("ventilation", 1)) * 100), int(float(c.get("water_resistance", 0)) * 100)])
		if s.moisture > 0.02:
			lines.append("Wet: %d%%. Wet clothing loses most of its warmth" % int(s.moisture * 100))
	if d.has("consumable"):
		var f: Dictionary = d.consumable
		var bits := []
		for pair in [["energy", "Energy"], ["hydration", "Hydration"]]:
			if float(f.get(pair[0], 0)) != 0.0:
				bits.append("%s %+d" % [pair[1], int(f[pair[0]])])
		if float(f.get("heat_kj", 0)) > 0.0:
			bits.append("warms you")
		elif float(f.get("heat_kj", 0)) < 0.0:
			bits.append("cools you")
		lines.append("%s · %.1fs to use" % [", ".join(bits), float(f.get("use_time", 2.0))])
	if bool(d.get("bulky", false)):
		lines.append("BULKY: carried in both hands. Weapon holstered, slower movement, no jumping.")
	if s.found_in_raid:
		lines.append("Found in this raid")
	lines.append("")
	var project := preload("res://scripts/campaign/projects.gd").use_for(Profile,s.id)
	if project!="":
		lines.append(project)
	lines.append(String(d.get("desc", "")))
	return "\n".join(lines)
