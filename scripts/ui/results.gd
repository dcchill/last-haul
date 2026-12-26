extends Control
## Post-raid summary: outcome, recovered or lost items, discoveries, condition,
## infection change and statistics.

var result: Dictionary = {}
var _inspection:VBoxContainer

func _ready() -> void:
	theme = UITheme.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := UITheme.backdrop()
	add_child(bg)
	var sc := ScrollContainer.new()
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sc.offset_left = 24
	sc.offset_top = 30
	sc.offset_right = -24
	sc.offset_bottom = -74
	add_child(sc)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	sc.add_child(v)
	var outcome: String = result.get("outcome", "died")
	var title: String = {"extracted": "EXTRACTED", "died": "KILLED IN ACTION", "mia": "MISSING IN ACTION"}.get(outcome, outcome)
	var col := UITheme.GOOD if outcome == "extracted" else UITheme.DANGER
	UITheme.Design.brand(v,"FIELD","EXPEDITION   /   AFTER ACTION",col,32)
	var events := HBoxContainer.new()
	events.add_theme_constant_override("separation",18)
	v.add_child(events)
	var mast:=VBoxContainer.new()
	mast.size_flags_horizontal=SIZE_EXPAND_FILL
	mast.alignment=BoxContainer.ALIGNMENT_CENTER
	events.add_child(mast)
	var headline := UITheme.label(title,46,col)
	headline.add_theme_font_size_override("font_size",62 if outcome=="extracted" else 54)
	headline.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	mast.add_child(headline)
	var zone:=String(result.get("conditions",{}).get("zone",""))
	var art:=preload("res://scripts/ui/press.gd").horizon(zone,164)
	art.custom_minimum_size.x=482
	events.add_child(art)
	if art.visible:
		_stamp(art, outcome, col)
	UITheme.Design.reveal(v,"Menu")
	var sub := ""
	match outcome:
		"extracted": sub = "Out through %s after %s." % [result.get("extract_name", "?"), _time(result.get("duration", 0.0))]
		"died": sub = "Killed after %s.%s Everything you carried is lost." % [_time(result.get("duration", 0.0)), _cause()]
		"mia": sub = "Contact lost. You made it back to the settlement eventually, without your gear."
	mast.add_child(UITheme.wrapped(sub,UITheme.TEXT))
	if result.get("save_pending",false):
		v.add_child(UITheme.wrapped("Return not saved. Check available storage and save in the bunker before closing the game.",UITheme.WARN,900))
	if result.has("dispatch"):
		v.add_child(UITheme.wrapped(result.dispatch,UITheme.ACCENT,900))
	if result.has("pending"):
		v.add_child(UITheme.wrapped("Squad transfers    %d delivered    %d pending    %d cancelled" % [result.delivered,result.pending,result.cancelled], UITheme.TEXT, 900))
	if result.has("vehicle_kept"):
		v.add_child(UITheme.wrapped("Your vehicle came home with you and is in the garage.", UITheme.GOOD, 900))
	if result.has("vehicle_lost"):
		v.add_child(UITheme.wrapped("Vehicle lost: %s." % result.vehicle_lost, UITheme.DANGER, 900))
	if result.has("aircraft_kept"):
		v.add_child(UITheme.wrapped("%s returned to the hangar." % result.aircraft_kept, UITheme.GOOD, 900))
	if result.has("aircraft_left"):
		var fee := "  /  %d scrip charged" % result.aircraft_fee if result.has("aircraft_fee") else ""
		v.add_child(UITheme.wrapped("Left in the field  /  %s%s. Check Downed Bird in FIELD OS." % [result.aircraft_left, fee], UITheme.WARN, 900))
	if result.has("aircraft_lost"):
		v.add_child(UITheme.wrapped("Aircraft lost  /  %s." % result.aircraft_lost, UITheme.DANGER, 900))
	v.add_child(HSeparator.new())
	var facts := HBoxContainer.new()
	facts.add_theme_constant_override("separation",24)
	v.add_child(facts)
	var items:Array=result.get("found" if outcome=="extracted" else "lost",[])
	var units:=0
	var worth:=0
	for entry in items:
		units+=int(entry.get("count",1))
		worth+=int(entry.get("value",0))
	for fact in [["TIME OUT",_time(result.get("duration",0))],["DISTANCE","%.0f m"%float(result.get("distance",0))],["RECOVERED" if outcome=="extracted" else "LOST",str(units)],["HAUL VALUE" if outcome=="extracted" else "VALUE LOST",UITheme.money(worth)]]:
		var unit:=VBoxContainer.new()
		unit.size_flags_horizontal=SIZE_EXPAND_FILL
		facts.add_child(unit)
		unit.add_child(UITheme.label(fact[0],14,UITheme.DIM))
		unit.add_child(UITheme.label(fact[1],34,UITheme.TEXT))
	v.add_child(HSeparator.new())
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 12)
	v.add_child(cols)
	var left_col := VBoxContainer.new()
	left_col.add_theme_constant_override("separation", 10)
	cols.add_child(left_col)
	_inspection=UITheme.section(left_col,"Item record",Vector2(590,0))
	_inspection.get_parent().hide()
	var left := UITheme.section(left_col, "Recovered (found in raid)" if outcome == "extracted" else "Lost", Vector2(620, 0))
	if outcome == "extracted":
		var found: Array = result.get("found", [])
		if found.is_empty():
			left.add_child(UITheme.label("Nothing new. You came back with what you brought.", 14, UITheme.DIM))
		for f in found:
			left.add_child(_row(f))

	else:
		var lost: Array = result.get("lost", [])
		if lost.is_empty():
			left.add_child(UITheme.label("You carried nothing of value.", 14, UITheme.DIM))
		for f in lost:
			left.add_child(_row(f))

	var pending := 0
	for file in Profile.tablet.files.values():
		if file.get("state","") == "recovered":
			pending += 1
	if outcome == "extracted" and pending > 0:
		left.add_child(UITheme.wrapped("%d recovered files still at risk. Synchronize in Intelligence at a completed bunker PC." % pending,UITheme.WARN,570))
	elif outcome != "extracted":
		left.add_child(UITheme.wrapped("Stash and scrip retained. Unsynchronized files lost. Field Guide copies and archived records retained.",UITheme.DIM,570))
	var disc: Array = result.get("discoveries", [])
	var disc_lost: Array = result.get("discoveries_lost", [])
	if not disc.is_empty() or not disc_lost.is_empty():
		left = UITheme.section(left_col, "Discoveries", Vector2(620, 0))
		for d in disc:
			var r: Dictionary = RecordNote.RECORDS.get(d, {})
			left.add_child(UITheme.wrapped("✓ %s: %s" % [r.get("title", d), r.get("unlock", "")], UITheme.GOOD, 580))
		for d in disc_lost:
			var r2: Dictionary = RecordNote.RECORDS.get(d, {})
			left.add_child(UITheme.wrapped("× %s (read, but not brought back)" % r2.get("title", d), UITheme.DIM, 580))
	var right_col := VBoxContainer.new()
	right_col.add_theme_constant_override("separation", 10)
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(right_col)
	var right := UITheme.section(right_col, "Condition", Vector2(560, 0))
	right.add_child(EcgMonitor.new())
	right.add_child(UITheme.label("Health %d → %d%s" % [int(result.get("health_before", 0)), int(result.get("health_after", 0)), " (found by scouts)" if outcome != "extracted" else ""], 14))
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
	right = UITheme.section(right_col, "Statistics", Vector2(560, 0))
	var kills: Dictionary = result.get("kills", {})
	var kt := []
	for k in kills:
		var label := "Redline Operative" if k == Redline.FACTION else String(k).capitalize()
		kt.append("%s ×%d" % [label, int(kills[k])])
	right.add_child(UITheme.label("Kills: %s" % (", ".join(kt) if not kt.is_empty() else "none"), 14))
	var shots := int(result.get("shots", 0))
	var hits := int(result.get("hits", 0))
	right.add_child(UITheme.label("Shots %d · hits %d%s" % [shots, hits, (" (%d%%)" % int(100.0 * hits / shots)) if shots > 0 else ""], 14))
	right.add_child(UITheme.label("Damage dealt %d · taken %d" % [int(result.get("damage_dealt", 0)), int(result.get("damage_taken", 0))], 14))
	if String(result.get("climate", "")) != "":
		var lo := float(result.get("core_min", 37.0))
		var hi := float(result.get("core_max", 37.0))
		var risky := lo < 35.0 or hi >= 39.0
		right.add_child(UITheme.wrapped("%s · body temperature %.1f to %.1f°C" % [result.climate, lo, hi], UITheme.WARN if risky else UITheme.TEXT, 520))
	var learned: Dictionary = result.get("learned", {})
	if not learned.is_empty():
		var lv := UITheme.section(right_col, "Learned", Vector2(560, 0))
		for id in SkillDB.ids():
			if float(learned.get(id, 0.0)) >= 1.0:
				CharacterProfileUI.skill_row(lv, Profile.character.skills, id, 420)
				lv.add_child(UITheme.label("  +%d" % int(learned[id]), 13, UITheme.GOOD))
		var open := Profile.character.open_perk_choices()
		if open > 0:
			lv.add_child(UITheme.wrapped("%d specialization%s waiting in the Survivor tab." % [open, "" if open == 1 else "s"], UITheme.WARN, 520))
	if result.get("power_restored", false):
		right.add_child(UITheme.label("Restored campus power to the helipad", 14, UITheme.GOOD))
	right.add_child(UITheme.label("Career: %d raids · %d extracts · %d deaths" % [int(Profile.stats.get("raids", 0)), int(Profile.stats.get("extracts", 0)), int(Profile.stats.get("deaths", 0))], 13, UITheme.DIM))
	# Outside the scroll, so it is always in reach.
	var b := UITheme.button("Return to the bunker", func(): Game.goto_hub("operations" if outcome == "extracted" else "medical"), 320)
	b.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	b.offset_left = 24
	b.offset_right = 344
	b.offset_top = -62
	b.offset_bottom = -20
	add_child(b)
	if Coop.authority():
		var kits := UITheme.button("Return to wardrobe",func(): Game.goto_hub("wardrobe"),280)
		kits.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		kits.offset_left = 358
		kits.offset_right = 638
		kits.offset_top = -62
		kits.offset_bottom = -20
		add_child(kits)
		if outcome == "extracted":
			const Outfit := preload("res://scripts/inventory/outfit.gd")
			var earned := PackedStringArray()
			for designs in [Outfit.DYES,Outfit.PATCHES]:
				for design in designs:
					if designs[design] > 0 and designs[design] == int(Profile.stats.extracts):
						earned.append(design)
			if earned:
				mast.add_child(UITheme.label("Wardrobe unlocked  /  " + " · ".join(earned),16,UITheme.ACCENT))
	Sfx.ui("extract_done" if outcome == "extracted" else "ui_error", -6.0)

# Arrival, interrupted contact and loss have different silhouettes, even on a
# monochrome screen. Playback never blocks inspection, scrolling or return.
func _stamp(art: TextureRect, outcome: String, ink: Color) -> void:
	var seal := Control.new()
	seal.mouse_filter = MOUSE_FILTER_IGNORE
	art.add_child(seal)
	seal.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	seal.draw.connect(func():
		var center := Vector2(54, 82)
		seal.draw_set_transform(center, -0.095)
		var pitch := TAU / 8
		var octagon := PackedVector2Array()
		for i in 8:
			octagon.append(Vector2.from_angle((i + 0.5) * pitch) * 84)
		seal.draw_colored_polygon(octagon, Color("101816f4"))
		for i in 8:
			if outcome == "mia" and i % 2 == 0:
				continue
			var a := octagon[i] * 0.91
			var b := octagon[(i + 1) % 8] * 0.91
			seal.draw_line(a.lerp(b, 0.05), a.lerp(b, 0.95), ink, 3, true)
		if outcome == "extracted":
			# Roof and downward arrival arrow.
			seal.draw_polyline(PackedVector2Array([Vector2(-40, 33), Vector2(-40, -9), Vector2(0, -39), Vector2(40, -9), Vector2(40, 33)]), ink, 8, true)
			seal.draw_line(Vector2(0, -15), Vector2(0, 27), ink, 9)
			seal.draw_polyline(PackedVector2Array([Vector2(-21, 8), Vector2(0, 30), Vector2(21, 8)]), ink, 9, true)
		elif outcome == "mia":
			for i in 3:
				for angle in [0.0, PI]:
					seal.draw_arc(Vector2.ZERO, 16 + 14 * i, angle - 0.87, angle + 0.87, 36, ink, 6, true)
			seal.draw_line(Vector2(-20, 48), Vector2(20, -48), ink, 6, true)
		else:
			for i in [-1, 1]:
				seal.draw_line(Vector2(-32, -32 * i), Vector2(32, 32 * i), ink, 17, true)
		seal.draw_set_transform(Vector2.ZERO))
	if Game.settings.ui_reduce_motion:
		return
	var tween := seal.create_tween()
	if outcome == "extracted":
		tween.tween_property(seal, "position:y", 0, 0.36).from(-72.0).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	elif outcome == "mia":
		tween.tween_property(seal, "modulate:a", 0.3, 0.13)
		tween.tween_property(seal, "modulate:a", 1, 0.27)
	else:
		seal.pivot_offset = Vector2(54, 82)
		tween.tween_property(seal, "scale", Vector2.ONE, 0.16).from(Vector2.ONE * 1.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

func _row(f: Dictionary) -> Control:
	var h := HBoxContainer.new()
	h.add_child(ItemIcons.rect(f.id))
	var l := UITheme.button("%s%s" % [ItemDB.display_name(f.id), (" ×%d" % int(f.count)) if int(f.count)>1 else ""],_inspect.bind(f))
	l.size_flags_horizontal=SIZE_EXPAND_FILL
	l.alignment=HORIZONTAL_ALIGNMENT_LEFT
	l.clip_text=true
	h.add_child(l)
	h.add_child(UITheme.label(UITheme.money(int(f.value)), 14, UITheme.DIM))
	return h

func _inspect(f:Dictionary) -> void:
	for child in _inspection.get_children():
		if child.name!="Title":
			child.queue_free()
	_inspection.get_parent().show()
	_inspection.get_node("Title").text = ItemDB.display_name(f.id).to_upper()
	var h := HBoxContainer.new()
	_inspection.add_child(h)
	h.add_child(ItemIcons.rect(f.id,Vector2(96,96)))
	var text := UITheme.wrapped(ItemDB.get_def(f.id).get("desc",""),UITheme.TEXT,436)
	text.size_flags_horizontal=SIZE_EXPAND_FILL
	h.add_child(text)
	_inspection.add_child(UITheme.button("Close record",_inspection.get_parent().hide))
	UITheme.Design.reveal(_inspection,"Inventory")

func _time(sec: float) -> String:
	return "%d:%02d" % [int(sec) / 60, int(sec) % 60]

func _cause() -> String:
	var c: String = result.get("death_cause", "")
	if c == "bleeding":
		return " You bled out."
	if c == "drowning":
		return " You drowned."
	if c == "fall":
		return " The fall did it."
	if c == "hypothermia":
		return " The cold killed you."
	if c == "heatstroke":
		return " Heatstroke killed you."
	if c in ["stalker", "drifter", "runner", "brute"]:
		return " Killed by a %s." % c
	return ""
