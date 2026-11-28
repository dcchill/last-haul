extends Control
## Post-raid summary: outcome, recovered or lost items, discoveries, condition,
## infection change and statistics.

var result: Dictionary = {}

func _ready() -> void:
	theme = UITheme.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.055, 0.05)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var sc := ScrollContainer.new()
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.offset_left = 60
	sc.offset_top = 30
	sc.offset_right = -60
	sc.offset_bottom = -30
	add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	sc.add_child(v)
	var outcome: String = result.get("outcome", "died")
	var title: String = {"extracted": "EXTRACTED", "died": "KILLED IN ACTION", "mia": "MISSING IN ACTION"}.get(outcome, outcome)
	var col := UITheme.GOOD if outcome == "extracted" else UITheme.DANGER
	v.add_child(UITheme.label(title, 40, col))
	var sub := ""
	match outcome:
		"extracted": sub = "Out through %s after %s." % [result.get("extract_name", "?"), _time(result.get("duration", 0.0))]
		"died": sub = "Killed after %s.%s Everything you carried is lost." % [_time(result.get("duration", 0.0)), _cause()]
		"mia": sub = "Contact lost. You made it back to the settlement eventually, without your gear."
	v.add_child(UITheme.label(sub, 16, UITheme.TEXT))
	v.add_child(HSeparator.new())
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 40)
	v.add_child(cols)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 560
	cols.add_child(left)
	if outcome == "extracted":
		left.add_child(UITheme.label("RECOVERED (found in raid)", 16, UITheme.ACCENT))
		var found: Array = result.get("found", [])
		if found.is_empty():
			left.add_child(UITheme.label("Nothing new. You came back with what you brought.", 14, UITheme.DIM))
		var total := 0
		for f in found:
			left.add_child(_row(f))
			total += int(f.value)
		if total > 0:
			left.add_child(UITheme.label("Haul value: %s" % UITheme.money(total), 16, UITheme.GOOD))
	else:
		left.add_child(UITheme.label("LOST", 16, UITheme.DANGER))
		var lost: Array = result.get("lost", [])
		if lost.is_empty():
			left.add_child(UITheme.label("You carried nothing of value.", 14, UITheme.DIM))
		var total2 := 0
		for f in lost:
			left.add_child(_row(f))
			total2 += int(f.value)
		if total2 > 0:
			left.add_child(UITheme.label("Value lost: %s" % UITheme.money(total2), 16, UITheme.DANGER))
	var disc: Array = result.get("discoveries", [])
	var disc_lost: Array = result.get("discoveries_lost", [])
	if not disc.is_empty() or not disc_lost.is_empty():
		left.add_child(HSeparator.new())
		left.add_child(UITheme.label("DISCOVERIES", 16, UITheme.ACCENT))
		for d in disc:
			var r: Dictionary = RecordNote.RECORDS.get(d, {})
			left.add_child(UITheme.label("✓ %s: %s" % [r.get("title", d), r.get("unlock", "")], 14, UITheme.GOOD))
		for d in disc_lost:
			var r2: Dictionary = RecordNote.RECORDS.get(d, {})
			left.add_child(UITheme.label("✗ %s (read, but not brought back)" % r2.get("title", d), 14, UITheme.DIM))
	var right := VBoxContainer.new()
	cols.add_child(right)
	right.add_child(UITheme.label("CONDITION", 16, UITheme.ACCENT))
	right.add_child(UITheme.label("Health %d → %d%s" % [int(result.get("health_before", 0)), int(result.get("health_after", 0)), " (recovered by settlement scouts)" if outcome != "extracted" else ""], 14))
	var ib: Dictionary = result.get("infection_before", {})
	var ia: Dictionary = Profile.infection
	if not ib.is_empty():
		right.add_child(UITheme.label("HELIX infection: %s → %s" % [Infection.stage_name(ib), Infection.stage_name(ia)], 14))
		for k in ["severity", "activity", "suppression", "potential"]:
			var delta := float(ia.get(k, 0)) - float(ib.get(k, 0))
			var label: String = "Infection level" if k == "severity" else k.capitalize()
			right.add_child(UITheme.label("  %s %d%% (%+d)" % [label, int(ia.get(k, 0)), int(round(delta))], 13, UITheme.DIM))
		var acts := int(result.get("helix_activations", 0))
		if acts > 0:
			right.add_child(UITheme.label("  Adaptations driven: %d" % acts, 13, UITheme.BIO))
	right.add_child(HSeparator.new())
	right.add_child(UITheme.label("STATISTICS", 16, UITheme.ACCENT))
	var kills: Dictionary = result.get("kills", {})
	var kt := []
	for k in kills:
		kt.append("%s ×%d" % [String(k).capitalize(), int(kills[k])])
	right.add_child(UITheme.label("Infected killed: %s" % (", ".join(kt) if not kt.is_empty() else "none"), 14))
	var shots := int(result.get("shots", 0))
	var hits := int(result.get("hits", 0))
	right.add_child(UITheme.label("Shots %d · hits %d%s" % [shots, hits, (" (%d%%)" % int(100.0 * hits / shots)) if shots > 0 else ""], 14))
	right.add_child(UITheme.label("Damage dealt %d · taken %d" % [int(result.get("damage_dealt", 0)), int(result.get("damage_taken", 0))], 14))
	right.add_child(UITheme.label("Distance %.0f m" % float(result.get("distance", 0.0)), 14))
	if String(result.get("climate", "")) != "":
		var lo := float(result.get("core_min", 37.0))
		var hi := float(result.get("core_max", 37.0))
		var risky := lo < 35.0 or hi >= 39.0
		right.add_child(UITheme.label("%s · body temperature %.1f to %.1f°C" % [result.climate, lo, hi], 14, UITheme.WARN if risky else UITheme.TEXT))
	if result.get("power_restored", false):
		right.add_child(UITheme.label("Restored campus power to the helipad", 14, UITheme.GOOD))
	right.add_child(UITheme.label("Career: %d raids · %d extracts · %d deaths" % [int(Profile.stats.get("raids", 0)), int(Profile.stats.get("extracts", 0)), int(Profile.stats.get("deaths", 0))], 13, UITheme.DIM))
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 16
	v.add_child(spacer)
	var b := UITheme.button("Return to the settlement", func(): Game.goto_hub("operations" if outcome == "extracted" else "medical"), 320)
	b.custom_minimum_size.y = 42
	v.add_child(b)
	Sfx.ui("extract_done" if outcome == "extracted" else "ui_error", -6.0)

func _row(f: Dictionary) -> Label:
	return UITheme.label("  %s%s  —  %s" % [ItemDB.display_name(f.id), (" ×%d" % int(f.count)) if int(f.count) > 1 else "", UITheme.money(int(f.value))], 14)

func _time(sec: float) -> String:
	return "%d:%02d" % [int(sec) / 60, int(sec) % 60]

func _cause() -> String:
	var c: String = result.get("death_cause", "")
	if c == "bleeding":
		return " You bled out."
	if c == "fall":
		return " The fall did it."
	if c == "hypothermia":
		return " The cold killed you."
	if c == "heatstroke":
		return " Heatstroke killed you."
	if c in ["stalker", "runner", "brute"]:
		return " Killed by a %s." % c
	return ""
