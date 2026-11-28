class_name ItemDraw
extends RefCounted
## Item icon rendering for inventory grids and slots (temporary stand-in for
## rendered item icons): category-coded plate, rarity edge, glyph and short name.

static func draw_item(ci: CanvasItem, s: ItemStack, r: Rect2, rot := false, hovered := false) -> void:
	var d := s.def()
	var cat: String = d.get("category", "")
	var base: Color = ItemDB.CATEGORY_COLOR.get(cat, Color(0.3, 0.3, 0.3))
	var rar: Color = ItemDB.RARITY_COLOR.get(d.get("rarity", "common"), Color.GRAY)
	var inner := r.grow(-2)
	ci.draw_rect(inner, base.darkened(0.45))
	ci.draw_rect(Rect2(inner.position, Vector2(inner.size.x, inner.size.y * 0.5)), Color(1, 1, 1, 0.04))
	_glyph(ci, cat, s, inner, base.lightened(0.15))
	ci.draw_rect(Rect2(inner.position, Vector2(inner.size.x, 3)), rar)
	ci.draw_rect(inner, Color(1, 1, 1, 0.35 if hovered else 0.12), false, 1.0)
	var f := ThemeDB.fallback_font
	var label: String = d.get("short", s.id)
	ci.draw_string(f, inner.position + Vector2(4, 15), label, HORIZONTAL_ALIGNMENT_LEFT, inner.size.x - 6, 11, Color(0.92, 0.9, 0.84))
	var br := ""
	if s.max_stack() > 1:
		br = "x%d" % s.count
	elif d.has("weapon"):
		br = "%d/%d" % [s.rounds, int(d.weapon.mag)]
	elif d.has("medical") and int(d.medical.get("uses", 1)) > 1:
		br = "%d/%d" % [s.uses, int(d.medical.uses)]
	elif s.contents != null and not s.contents.is_empty():
		br = "%.1fkg" % s.total_weight()
	if br != "":
		ci.draw_string(f, inner.position + Vector2(0, inner.size.y - 4), br, HORIZONTAL_ALIGNMENT_RIGHT, inner.size.x - 4, 11, Color(0.95, 0.93, 0.85))
	if d.has("armor"):
		var frac := s.durability / float(d.armor.durability)
		ci.draw_rect(Rect2(inner.position + Vector2(3, inner.size.y - 5), Vector2((inner.size.x - 6) * frac, 2)), Color(0.5, 0.75, 0.45) if frac > 0.3 else Color(0.85, 0.3, 0.2))
	if s.found_in_raid:
		ci.draw_circle(inner.position + Vector2(inner.size.x - 6, 9), 2.5, Color(0.85, 0.7, 0.25))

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
		"industrial":
			ci.draw_arc(c, m * 0.8, 0, TAU, 8, col, 3.0)
		"backpack", "rig":
			ci.draw_rect(Rect2(c - Vector2(m * 0.8, m * 0.9), Vector2(m * 1.6, m * 1.8)), col, false, 2.0)
			ci.draw_rect(Rect2(c - Vector2(m * 0.5, m * 0.1), Vector2(m * 1.0, m * 0.6)), col)
		"armor":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-m, -m), c + Vector2(m, -m), c + Vector2(m * 0.8, m), c + Vector2(-m * 0.8, m)]), col)
		"clothing":
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-m, -m * 0.8), c + Vector2(-m * 0.3, -m), c + Vector2(m * 0.3, -m), c + Vector2(m, -m * 0.8), c + Vector2(m * 0.6, -m * 0.2), c + Vector2(m * 0.5, m), c + Vector2(-m * 0.5, m), c + Vector2(-m * 0.6, -m * 0.2)]), col)
			if s.moisture > 0.15:
				ci.draw_rect(Rect2(r.position + Vector2(3, r.size.y - 5), Vector2((r.size.x - 6) * s.moisture, 2)), Color(0.35, 0.6, 0.9))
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
static func describe(s: ItemStack) -> String:
	var d := s.def()
	var lines := []
	lines.append("%s · %s · %s" % [ItemDB.CATEGORY_LABEL.get(d.category, d.category), String(d.rarity).capitalize(), "%dx%d" % [int(d.w), int(d.h)]])
	lines.append("Weight %.2f kg · Value %s (sells for %s)" % [s.total_weight(), UITheme.money(s.total_value()), UITheme.money(int(s.total_value() * 0.6))])
	if d.has("weapon"):
		var w: Dictionary = d.weapon
		var mode: String = {"semi": "Semi-automatic", "auto": "Automatic", "pump": "Pump-action"}.get(w.mode, w.mode)
		lines.append("%s · %d rpm · %d-round %s · Noise %d m" % [mode, int(w.rpm), int(w.mag), "tube" if w.reload_style == "shell" else "magazine", int(w.noise)])
		lines.append("Loaded: %d × %s" % [s.rounds, ItemDB.display_name(s.ammo_type)])
		lines.append("Recoil %.1f · Aim time %.2fs · Reload %.1fs" % [float(w.recoil_v), float(w.ads_time), float(w.reload)])
		lines.append("%d°C · Fouling %d%% · %s %d%% · Wet %d%%" % [int(s.temp_c), int(s.fouling * 100), String((Reliability.cfg().get("lubes", {}) as Dictionary).get(s.lube, {}).get("name", "lube")).capitalize(), int(s.lube_level * 100), int(s.moisture * 100)])
		var rs := Reliability.status(s)
		if rs != "":
			lines.append(rs)
	if d.has("ammo"):
		var a: Dictionary = d.ammo
		lines.append("Damage %d%s · Penetration %d · Effective to ~%d m" % [int(a.damage), (" ×%d pellets" % int(a.pellets)) if int(a.pellets) > 1 else "", int(a.pen), int(a.falloff[0])])
	if d.has("armor"):
		lines.append("Class %d · Melee reduction %d%% · Durability %d/%d" % [int(d.armor["class"]), int(float(d.armor.reduction) * 100), int(s.durability), int(d.armor.durability)])
	if d.has("container"):
		lines.append("Storage %dx%d · Contents %.1f kg" % [int(d.container.w), int(d.container.h), s.contents.total_weight() if s.contents else 0.0])
	if d.has("medical"):
		var m: Dictionary = d.medical
		lines.append("%s%s · %.1fs to use%s" % ["Stops bleeding" if m.get("stop_bleed", false) else "", (" · heals %d" % int(m.heal)) if float(m.get("heal", 0)) > 0 else "", float(m.use_time), (" · %d/%d uses" % [s.uses, int(m.uses)]) if int(m.uses) > 1 else ""])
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
	lines.append(String(d.get("desc", "")))
	return "\n".join(lines)
