extends Control
## Settlement hub: stash & loadout, trading post, medical station & biolab,
## operations (intel + deployment). Every change saves the profile.

var initial_tab := ""
var tabs: TabContainer
var top: Label
var inv_panel: InventoryPanel
var trader_box: VBoxContainer
var medical_box: VBoxContainer
var ops_box: VBoxContainer
var conditions: Dictionary = {}
var _sell_list: VBoxContainer
var _msg: Label

const VENDORS := {
	"Holt — Quartermaster": ["pistol_p9", "smg_hornet", "shotgun_farmhand", "rifle_warden", "ammo_9mm", "ammo_45", "ammo_12buck", "ammo_12slug", "ammo_762",
		"armor_soft", "armor_plate", "rig_chest", "bag_sling", "bag_hiker", "bag_frame", "ind_fuse"],
	"Doc Varga — Medic": ["med_bandage", "med_kit", "treat_suppressant", "treat_stabilizer", "treat_serum"],
}
const BUY_QTY := {"ammo_9mm": 30, "ammo_45": 30, "ammo_12buck": 10, "ammo_12slug": 10, "ammo_762": 20, "med_bandage": 2}
const SERVICES := [
	{"id": "clinic_course", "name": "Clinical suppression course", "cost": 900, "effect": {"suppression": 50, "activity": -15},
		"desc": "Supervised suppressant infusion. Strong suppression for your next deployment, and infection activity goes down."},
	{"id": "stabilization", "name": "Intensive stabilization", "cost": 2400, "effect": {"severity": -30, "activity": -10, "potential": -15},
		"desc": "Days of care in the settlement ward. Severity is reversed substantially, but it also burns off adaptation potential."},
]

func _ready() -> void:
	theme = UITheme.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.065, 0.06)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	Profile.free_rest()
	conditions = Raid.roll_conditions(Profile.raid_counter + 1, Profile.discoveries)
	var bar := HBoxContainer.new()
	bar.position = Vector2(20, 10)
	bar.custom_minimum_size.x = 1240
	add_child(bar)
	bar.add_child(UITheme.label("HALDEN SETTLEMENT", 20, UITheme.ACCENT))
	top = UITheme.label("", 14)
	top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bar.add_child(top)
	bar.add_child(UITheme.button("Save & Main Menu", func():
		Profile.save()
		Game.goto_menu()))
	tabs = TabContainer.new()
	tabs.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tabs.offset_top = 46
	tabs.offset_left = 10
	tabs.offset_right = -10
	tabs.offset_bottom = -30
	add_child(tabs)
	_msg = UITheme.label("", 14, UITheme.WARN)
	_msg.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_msg.position = Vector2(20, -26)
	add_child(_msg)
	# Stash
	var stash_tab := Control.new()
	stash_tab.name = "Stash & Loadout"
	tabs.add_child(stash_tab)
	inv_panel = InventoryPanel.new()
	stash_tab.add_child(inv_panel)
	inv_panel.setup(Profile.loadout, "hub")
	inv_panel.set_other(Profile.stash, "Stash")
	inv_panel.item_used.connect(_use_in_hub)
	Profile.stash.changed.connect(_on_change)
	Profile.loadout.changed.connect(_on_change)
	# Trader
	trader_box = _scroll_tab("Trading Post")
	medical_box = _scroll_tab("Medical & Biolab")
	ops_box = _scroll_tab("Operations")
	Profile.changed.connect(_refresh_top)
	tabs.tab_changed.connect(func(_i): _rebuild_tabs())
	_rebuild_tabs()
	_refresh_top()
	match initial_tab:
		"operations": tabs.current_tab = 3
		"medical": tabs.current_tab = 2

func _scroll_tab(title: String) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.name = title
	tabs.add_child(sc)
	var m := MarginContainer.new()
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for k in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + k, 16)
	sc.add_child(m)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	m.add_child(v)
	return v

var _save_queued := false
func _on_change() -> void:
	_refresh_top()
	if not _save_queued:
		_save_queued = true
		call_deferred("_deferred_save")

func _deferred_save() -> void:
	_save_queued = false
	Profile.save()

func _refresh_top() -> void:
	if top == null:
		return
	top.text = "%s    Health %d/%d    Infection: %s (%d%%)    Raids %d · Extracts %d    " % [UITheme.money(Profile.currency), int(Profile.health), int(Profile.max_health()), Infection.stage_name(Profile.infection), int(Profile.infection.severity), int(Profile.stats.get("raids", 0)), int(Profile.stats.get("extracts", 0))]

func _say(text: String, kind := "warn") -> void:
	_msg.text = text
	_msg.add_theme_color_override("font_color", UITheme.kind_color(kind))

func _clear(box: Control) -> void:
	for c in box.get_children():
		c.queue_free()

func _rebuild_tabs() -> void:
	_build_trader()
	_build_medical()
	_build_ops()
	_refresh_top()

# ------------------------------------------------------------------ trader

func _build_trader() -> void:
	_clear(trader_box)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 30)
	trader_box.add_child(cols)
	var buy := VBoxContainer.new()
	buy.custom_minimum_size.x = 620
	cols.add_child(buy)
	for vendor in VENDORS:
		buy.add_child(UITheme.label(vendor.to_upper(), 16, UITheme.ACCENT))
		for id in VENDORS[vendor]:
			if id == "treat_serum" and not Profile.has_discovery("ex7_notes"):
				var locked := UITheme.label("EX-7 Experimental Serum: Varga won't make it without the formula (find the pharmacy memo at the MedTac clinic)", 12, UITheme.DIM)
				locked.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				buy.add_child(locked)
				continue
			var qty: int = BUY_QTY.get(id, 1)
			var price := ItemDB.buy_price(id) * qty
			if id == "ind_fuse":
				price = int(price * 1.6)
			var h := HBoxContainer.new()
			var name_l := UITheme.label("%s%s" % [ItemDB.display_name(id), (" ×%d" % qty) if qty > 1 else ""], 14)
			name_l.custom_minimum_size.x = 300
			name_l.tooltip_text = ItemDB.get_def(id).get("desc", "")
			name_l.mouse_filter = Control.MOUSE_FILTER_PASS
			h.add_child(name_l)
			var p_l := UITheme.label(UITheme.money(price), 14, UITheme.DIM)
			p_l.custom_minimum_size.x = 120
			h.add_child(p_l)
			var b := UITheme.button("Buy", _buy.bind(id, qty, price), 70)
			b.disabled = Profile.currency < price
			h.add_child(b)
			buy.add_child(h)
		buy.add_child(HSeparator.new())
	var sell := VBoxContainer.new()
	sell.custom_minimum_size.x = 520
	cols.add_child(sell)
	sell.add_child(UITheme.label("SELL FROM STASH (60% of value)", 16, UITheme.ACCENT))
	sell.add_child(UITheme.button("Sell all salvage (electronics, industrial, valuables, non-specimen biological)", _sell_salvage))
	_sell_list = VBoxContainer.new()
	sell.add_child(_sell_list)
	for s in Profile.stash.stacks():
		var h2 := HBoxContainer.new()
		var l := UITheme.label("%s%s" % [ItemDB.display_name(s.id), (" ×%d" % s.count) if s.count > 1 else ""], 13)
		l.custom_minimum_size.x = 300
		h2.add_child(l)
		h2.add_child(UITheme.label(UITheme.money(int(s.total_value() * 0.6)), 13, UITheme.DIM))
		h2.add_child(UITheme.button("Sell", _sell.bind(s), 60))
		_sell_list.add_child(h2)

func _buy(id: String, qty: int, price: int) -> void:
	var s := ItemStack.create(id, qty)
	if s.def().has("weapon"):
		var ammo := ItemDB.ammo_ids_for_caliber(s.def().weapon.caliber)
		s.ammo_type = ammo[0]
	if not Profile.stash.can_fit(s):
		_say("No room in the stash for %s" % ItemDB.display_name(id))
		Sfx.ui("ui_error")
		return
	if not Profile.spend(price):
		_say("Not enough scrip")
		Sfx.ui("ui_error")
		return
	Profile.stash.add_auto(s)
	Sfx.ui("ui_buy")
	_say("Bought %s" % ItemDB.display_name(id), "good")
	Profile.save()
	_rebuild_tabs()
	inv_panel.rebuild()

func _sell(s: ItemStack) -> void:
	if not Profile.stash.contains(s):
		return
	Profile.stash.remove(s)
	var v := int(s.total_value() * 0.6)
	Profile.earn(v)
	Sfx.ui("ui_buy")
	_say("Sold %s for %s" % [ItemDB.display_name(s.id), UITheme.money(v)], "good")
	Profile.save()
	_rebuild_tabs()
	inv_panel.rebuild()

func _sell_salvage() -> void:
	var total := 0
	for s in Profile.stash.stacks():
		var cat: String = s.def().category
		if cat in ["electronics", "industrial", "valuable"] or (cat == "biological" and not ItemDB.has_tag(s.id, "specimen")):
			if s.id == "ind_fuse":
				continue
			Profile.stash.remove(s)
			total += int(s.total_value() * 0.6)
	if total > 0:
		Profile.earn(total)
		Sfx.ui("ui_buy")
		_say("Sold salvage for %s" % UITheme.money(total), "good")
	else:
		_say("No salvage to sell", "info")
	Profile.save()
	_rebuild_tabs()
	inv_panel.rebuild()

# ------------------------------------------------------------------ medical & biolab

func _build_medical() -> void:
	_clear(medical_box)
	var inf: Dictionary = Profile.infection
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 30)
	medical_box.add_child(cols)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 560
	left.add_theme_constant_override("separation", 8)
	cols.add_child(left)
	left.add_child(UITheme.label("MEDICAL STATION", 16, UITheme.ACCENT))
	left.add_child(UITheme.label("Health %d / %d. Resting in the settlement restores you to %d for free." % [int(Profile.health), int(Profile.max_health()), int(Profile.FREE_REST_HEALTH)], 14))
	var missing := Profile.max_health() - Profile.health
	var heal_cost := int(ceil(missing * 6.0))
	var hb := UITheme.button("Treat wounds to full (%s)" % UITheme.money(heal_cost), func():
		if Profile.spend(heal_cost):
			Profile.health = Profile.max_health()
			Sfx.ui("ui_buy")
			Profile.save()
			_rebuild_tabs()
		else:
			_say("Not enough scrip"))
	hb.disabled = missing <= 0.5 or Profile.currency < heal_cost
	left.add_child(hb)
	left.add_child(HSeparator.new())
	left.add_child(UITheme.label("INFECTION", 16, UITheme.ACCENT))
	var stage := Infection.stage_index(inf)
	left.add_child(UITheme.label("Stage: %s. %s" % [Infection.STAGES[stage].name, Infection.STAGES[stage].desc], 14, [UITheme.TEXT, UITheme.WARN, UITheme.WARN, UITheme.DANGER][stage]))
	for k in [["severity", "Severity: accumulated symptom load. Drives the stage.", UITheme.DANGER], ["activity", "Activity: how fast severity grows during raids. Rises with infected contact.", UITheme.WARN], ["suppression", "Suppression: treatment effect. Slows progression, decays in raids, dampens adaptations above 50%.", UITheme.MED], ["potential", "Adaptation potential: built by unsuppressed infection. Needed to establish adaptations.", UITheme.BIO]]:
		var h := HBoxContainer.new()
		var bar := ProgressBar.new()
		bar.max_value = 100
		bar.value = float(inf[k[0]])
		bar.custom_minimum_size = Vector2(160, 16)
		bar.show_percentage = false
		bar.add_theme_stylebox_override("fill", UITheme.box(k[2], k[2], 0))
		h.add_child(bar)
		var lab := UITheme.label("  %d%%  %s" % [int(inf[k[0]]), k[1]], 12, UITheme.DIM)
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lab.custom_minimum_size.x = 420
		h.add_child(lab)
		left.add_child(h)
	left.add_child(UITheme.label("Infection never kills you outright. Unchecked, it erodes stamina, aim and health.\nSuppression keeps you predictable. Letting it run builds the potential the biolab needs.", 13, UITheme.DIM))
	for svc in SERVICES:
		var h2 := HBoxContainer.new()
		var b := UITheme.button("%s (%s)" % [svc.name, UITheme.money(svc.cost)], _service.bind(svc), 330)
		b.disabled = Profile.currency < int(svc.cost)
		h2.add_child(b)
		var d := UITheme.label(svc.desc, 12, UITheme.DIM)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size.x = 260
		h2.add_child(d)
		left.add_child(h2)
	var treatments := Profile.stash.stacks().filter(func(s): return s.def().has("treatment"))
	if not treatments.is_empty():
		left.add_child(UITheme.label("Treatments in stash:", 13, UITheme.DIM))
		for s in treatments:
			left.add_child(UITheme.button("Administer %s now (%s)" % [ItemDB.display_name(s.id), s.def().treatment.get("side", "")], _use_in_hub.bind(s)))
	# Biolab
	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 560
	right.add_theme_constant_override("separation", 8)
	cols.add_child(right)
	right.add_child(UITheme.label("BIOLAB: ADAPTATION", 16, UITheme.BIO))
	right.add_child(UITheme.label("Adaptations are permanent changes to your biology. Each one gives a focused advantage with a real cost.", 13, UITheme.DIM))
	for aid in Infection.ADAPTATIONS:
		var a: Dictionary = Infection.ADAPTATIONS[aid]
		var p := PanelContainer.new()
		right.add_child(p)
		var v := VBoxContainer.new()
		p.add_child(v)
		var owned: bool = aid in Profile.adaptations
		v.add_child(UITheme.label("%s  [%s branch]%s" % [a.name, a.branch, "  ESTABLISHED" if owned else ""], 15, UITheme.BIO if owned else UITheme.TEXT))
		for line in ["+ " + a.benefit, "− " + a.drawback, a.note]:
			var l := UITheme.label(line, 13, UITheme.TEXT if line.begins_with("+") else UITheme.DIM)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = 500
			v.add_child(l)
		if not owned:
			var reqs := [
				["Research: Stalker observation records (MedTac clinic lab)", Profile.has_discovery(a.requires_discovery)],
				["Specimen: %s in stash" % ItemDB.display_name(a.requires_item), Profile.stash.count_of(a.requires_item) > 0],
				["Adaptation potential ≥ %d%% (now %d%%)" % [int(a.requires_potential), int(inf.potential)], float(inf.potential) >= float(a.requires_potential)],
				["Procedure fee %s" % UITheme.money(int(a.fee)), Profile.currency >= int(a.fee)],
			]
			for r in reqs:
				v.add_child(UITheme.label(("✓ " if r[1] else "✗ ") + r[0], 13, UITheme.GOOD if r[1] else UITheme.DANGER))
			v.add_child(UITheme.label("Cost: severity +%d, activity +%d" % [int(a.cost_severity), int(a.cost_activity)], 12, UITheme.WARN))
			var blocker := Infection.adaptation_blocker(aid, inf, Profile.discoveries, Profile.stash.count_of(a.requires_item) > 0, Profile.currency, Profile.adaptations)
			var eb := UITheme.button("Establish adaptation", func():
				var why := Profile.establish_adaptation(aid)
				if why == "":
					Sfx.ui("ui_buy")
					_say("Adaptation established: %s" % a.name, "good")
				else:
					_say(why)
				_rebuild_tabs()
				inv_panel.rebuild())
			eb.disabled = blocker != ""
			v.add_child(eb)

func _service(svc: Dictionary) -> void:
	if not Profile.spend(int(svc.cost)):
		_say("Not enough scrip")
		return
	Infection.apply_treatment(Profile.infection, svc.effect)
	Sfx.ui("ui_buy")
	_say("%s complete" % svc.name, "good")
	Profile.save()
	_rebuild_tabs()

func _use_in_hub(s: ItemStack) -> void:
	var d := s.def()
	if d.has("treatment"):
		Infection.apply_treatment(Profile.infection, d.treatment)
		if float(d.treatment.get("heal", 0)) > 0:
			Profile.health = minf(Profile.max_health(), Profile.health + float(d.treatment.heal))
		_say("%s administered" % ItemDB.display_name(s.id), "good")
	elif d.has("medical"):
		if float(d.medical.get("heal", 0)) <= 0.0:
			_say("Bandages only matter when you're bleeding", "info")
			return
		Profile.health = minf(Profile.max_health(), Profile.health + float(d.medical.heal))
		s.uses -= 1
		_say("%s used" % ItemDB.display_name(s.id), "good")
		if s.uses > 0:
			Profile.save()
			_rebuild_tabs()
			return
	if s.count > 1:
		s.count -= 1
	elif not Profile.stash.remove(s):
		Profile.loadout.remove_stack(s)
	Sfx.ui("ui_buy")
	Profile.save()
	_rebuild_tabs()
	inv_panel.rebuild()

# ------------------------------------------------------------------ operations

func _build_ops() -> void:
	_clear(ops_box)
	var c := conditions
	ops_box.add_child(UITheme.label("OPERATIONS: NEXT DEPLOYMENT", 16, UITheme.ACCENT))
	ops_box.add_child(UITheme.label("Zone: Halden Annex (Quarantine Zone 7). A MedTac field clinic, logistics depot and evacuation lots, abandoned mid-screening.", 14))
	var pop_txt: String = {"low": "Low. Scattered sightings.", "medium": "Moderate. Expect contact near the buildings.", "high": "High. Heavy activity reported. Move quietly."}[c.population]
	var lines := [
		"Raid %d · %s · %s" % [int(c.raid_no), "Dusk" if c.time == "dusk" else "Daylight", "Fog" if c.weather == "fog" else "Clear"],
		"Infected population: " + pop_txt,
		"Known exit: North Checkpoint. Signal at the beacon and hold the zone for 12 s. The beacon is loud.",
		"Conditional exit: Freight Lift 2 (NE). It needs power from the east substation, and the switchgear needs a Relay Fuse.",
	]
	if c.breach and c.breach_known:
		lines.append("Survivor intel: the west fence breach behind the camp is open. Quick and quiet, but it's a long walk.")
	elif Profile.has_discovery("survivor_diary"):
		lines.append("The west fence breach is patched this time.")
	else:
		lines.append("No intel on alternative routes.")
	for l in lines:
		var lab := UITheme.label("• " + l, 14)
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lab.custom_minimum_size.x = 1100
		ops_box.add_child(lab)
	ops_box.add_child(HSeparator.new())
	ops_box.add_child(UITheme.label("LOADOUT CHECK", 16, UITheme.ACCENT))
	var l2 := Profile.loadout
	var warnings := []
	var has_weapon := l2.slots.primary != null or l2.slots.secondary != null
	if not has_weapon:
		warnings.append(["No weapon equipped.", UITheme.DANGER])
	for slot in ["primary", "secondary"]:
		var w: ItemStack = l2.slots[slot]
		if w:
			var reserve := 0
			for aid in ItemDB.ammo_ids_for_caliber(w.def().weapon.caliber):
				reserve += l2.count_item(aid)
			if w.rounds + reserve == 0:
				warnings.append(["%s has no ammunition loaded or carried." % ItemDB.display_name(w.id), UITheme.DANGER])
			elif reserve == 0:
				warnings.append(["%s: no spare ammunition carried." % ItemDB.display_name(w.id), UITheme.WARN])
	if l2.find_stack(func(s): return s.def().get("medical", {}).get("stop_bleed", false)) == null:
		warnings.append(["No bandages or trauma kit carried. Bleeding will kill you.", UITheme.WARN])
	if l2.total_weight() > Player.CARRY_COMFORT:
		warnings.append(["Already over comfortable carry weight (%.1f kg). There's little room to haul." % l2.total_weight(), UITheme.WARN])
	if Profile.health < 60:
		warnings.append(["Deploying wounded (%d health)." % int(Profile.health), UITheme.WARN])
	if Infection.adaptation_dampened(Profile.infection) and "sensory" in Profile.adaptations:
		warnings.append(["Suppression is above 50%, so your sensory adaptation will be dampened until it wears off.", UITheme.MED])
	if warnings.is_empty():
		ops_box.add_child(UITheme.label("✓ Loadout ready.", 14, UITheme.GOOD))
	for w2 in warnings:
		ops_box.add_child(UITheme.label("! " + w2[0], 14, w2[1]))
	ops_box.add_child(UITheme.label("Carrying in: %.1f kg, %s. Death forfeits everything carried. The stash and scrip are safe." % [l2.total_weight(), UITheme.money(l2.total_value())], 13, UITheme.DIM))
	if not has_weapon and Profile.owned_count("pistol_p9") == 0 and Profile.stash.stacks().filter(func(s): return s.def().has("weapon")).is_empty():
		ops_box.add_child(UITheme.button("Request settlement issue kit (free P9, 24 rounds, bandage)", func():
			var p9 := ItemStack.create("pistol_p9")
			p9.ammo_type = "ammo_9mm"
			p9.rounds = 12
			l2.equip("secondary", p9)
			l2.add_auto(ItemStack.create("ammo_9mm", 24))
			l2.add_auto(ItemStack.create("med_bandage", 1))
			Profile.save()
			_rebuild_tabs()
			inv_panel.rebuild()))
	var spacer := Control.new()
	spacer.custom_minimum_size.y = 12
	ops_box.add_child(spacer)
	var dep := UITheme.button("DEPLOY TO HALDEN ANNEX", _deploy, 360)
	dep.add_theme_font_size_override("font_size", 20)
	dep.custom_minimum_size.y = 48
	ops_box.add_child(dep)

func _deploy() -> void:
	var c := conditions
	c.raid_no = Profile.begin_raid()
	Game.deploy(c)
