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
var survivor_box: VBoxContainer
var conditions: Dictionary = {}
var _sell_list: VBoxContainer
var _msg: Label

const VENDORS := {
	"Holt — Quartermaster": ["pistol_p9", "smg_hornet", "shotgun_farmhand", "rifle_rem700", "rifle_ak47", "rifle_m4_carbine", "rifle_m16_service", "ammo_9mm", "ammo_45", "ammo_12buck", "ammo_12slug", "ammo_762", "ammo_762x39", "ammo_762x39_ap", "ammo_762x39_sp", "ammo_556_nato", "ammo_556_nato_ap", "ammo_556_nato_sp",
		"part_barrel_145", "part_barrel_145_no_sight", "part_barrel_20", "part_handguard_m4", "part_handguard_m16", "part_handguard_ris", "part_handguard_slim", "part_stock_m4", "part_stock_m16",
		"part_carry_handle", "part_flip_sights", "part_red_dot", "part_scope_6x", "part_scope_1_4x", "part_holo_sight", "part_laser_sight", "part_bipod", "part_grip_angled", "part_grip_vertical", "part_hand_stop", "part_weapon_light", "part_suppressor",
		"armor_soft", "armor_plate", "helmet_steel", "helmet_ballistic", "rig_chest", "bag_sling", "bag_hiker", "bag_frame", "ind_fuse",
		"maint_lube_general", "maint_lube_cold", "maint_clean", "maint_desiccant", "maint_warmer", "maint_battery"],
	"Doc Varga — Medic": ["med_bandage", "med_kit", "treat_suppressant", "treat_stabilizer", "treat_catalyst", "treat_serum"],
	"Marta — Outfitter": ["cloth_vent_shirt", "cloth_thermal", "cloth_fleece", "cloth_rainshell", "cloth_parka", "cloth_hazmat", "cloth_beanie", "cloth_sunhat", "cloth_gloves",
		"food_ration", "food_canned", "drink_water", "drink_electrolyte", "drink_thermos",
		"case_improvised", "case_med", "case_weapon", "case_cooler",
		"book_survival_1", "book_fieldcraft_1", "book_scavenging_1", "book_maintenance_1", "book_medicine_1"],
}
const BUY_QTY := {"ammo_9mm": 30, "ammo_45": 30, "ammo_12buck": 10, "ammo_12slug": 10, "ammo_762": 20, "ammo_762x39": 30, "ammo_762x39_ap": 30, "ammo_762x39_sp": 30, "ammo_556_nato": 30, "ammo_556_nato_ap": 30, "ammo_556_nato_sp": 30, "med_bandage": 2}
const SERVICES := [
	{"id": "clinic_course", "name": "Clinical suppression course", "cost": 900, "effect": {"suppression": 50, "activity": -15},
		"desc": "Supervised suppressant infusion. Strong suppression for your next deployment, and infection activity goes down."},
	{"id": "stabilization", "name": "Intensive stabilization", "cost": 2400, "effect": {"severity": -30, "activity": -10, "potential": -15},
		"desc": "Days of care in the settlement ward. The HELIX level is reversed substantially, but it also burns off adaptation potential."},
]

## The map chosen on the Operations tab; kept while the game runs.
static var picked_zone := Raid.PRIMARY_ZONE

func _ready() -> void:
	theme = UITheme.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := UITheme.backdrop()
	add_child(bg)
	Profile.free_rest()
	if not Raid.is_zone_active(picked_zone):
		picked_zone = Raid.PRIMARY_ZONE
	conditions = Raid.roll_conditions(Profile.raid_counter + 1, Profile.discoveries, picked_zone)
	var bar := HBoxContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 14
	bar.offset_right = -14
	bar.offset_top = 8
	add_child(bar)
	bar.add_child(UITheme.label("Halden Settlement", 20, UITheme.ACCENT))
	top = UITheme.label("", 14)
	top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.clip_text = true
	top.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bar.add_child(top)
	bar.add_child(UITheme.button("Save & Quit", func():
		Profile.save()
		Game.goto_menu()))
	tabs = TabContainer.new()
	tabs.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tabs.offset_top = 48
	tabs.offset_left = 8
	tabs.offset_right = -8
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
	survivor_box = _scroll_tab("Survivor")
	Profile.changed.connect(_refresh_top)
	tabs.tab_changed.connect(func(_i): _rebuild_tabs())
	_rebuild_tabs()
	_refresh_top()
	match initial_tab:
		"operations": tabs.current_tab = 3
		"medical": tabs.current_tab = 2
		"survivor": tabs.current_tab = 4
	_show_refund()
	_show_identity()

## Once after an upgrade: what was retired from this save, and what was paid for it.
func _show_refund() -> void:
	var r: Dictionary = Profile.flags.get("retired_refund", {})
	if r.is_empty():
		return
	Profile.flags.erase("retired_refund")
	Profile.save()
	var lines := []
	var gone: Dictionary = r.get("items", {})
	for n in gone:
		lines.append("%s x%d" % [n, int(gone[n])])
	var dlg := AcceptDialog.new()
	dlg.title = "Holt bought back retired gear"
	dlg.dialog_text = "%s\n\nPaid at full value: %s" % ["\n".join(lines), UITheme.money(int(r.get("refund", 0)))]
	add_child(dlg)
	dlg.popup_centered()

## Once after an upgrade: who an older save's survivor turned out to be.
func _show_identity() -> void:
	if not bool(Profile.flags.get("assigned_identity", false)):
		return
	Profile.flags.erase("assigned_identity")
	Profile.save()
	var c := Profile.character
	var names := c.traits.map(func(id): return TraitDB.trait_name(id))
	var dlg := AcceptDialog.new()
	dlg.title = "Your record was found"
	dlg.dialog_autowrap = true
	dlg.min_size = Vector2i(620, 0)
	dlg.dialog_text = "%s\n\nOccupation: %s\nTraits: %s\n\nNothing you own or have achieved has changed. See the Survivor tab." % [c.biography, BackgroundDB.background_name(c.background_id), ", ".join(names) if not names.is_empty() else "none"]
	add_child(dlg)
	dlg.popup_centered()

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
	top.text = "%s   Health %d/%d   HELIX %d%% %s   Raids %d/%d " % [UITheme.money(Profile.currency), int(Profile.health), int(Profile.max_health()), int(Infection.level(Profile.infection)), Infection.stage_name(Profile.infection), int(Profile.stats.get("extracts", 0)), int(Profile.stats.get("raids", 0))]

func _say(text: String, kind := "warn") -> void:
	_msg.text = text
	_msg.add_theme_color_override("font_color", UITheme.kind_color(kind))

func _clear(box: Control) -> void:
	for c in box.get_children():
		c.queue_free()

## Redraws everything after the profile was changed from outside this screen.
func refresh() -> void:
	_rebuild_tabs()
	inv_panel.rebuild()

func _rebuild_tabs() -> void:
	_build_trader()
	_build_medical()
	_build_ops()
	_build_survivor()
	_refresh_top()

func _build_survivor() -> void:
	_clear(survivor_box)
	var open := Profile.character.open_perk_choices()
	tabs.set_tab_title(4, "Survivor" if open == 0 else "Survivor (%d)" % open)
	ProgressionUI.build(survivor_box, Profile.character, _say, func():
		Profile.save()
		_rebuild_tabs())

# ------------------------------------------------------------------ trader

func _build_trader() -> void:
	_clear(trader_box)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 12)
	trader_box.add_child(cols)
	var buy_col := VBoxContainer.new()
	buy_col.add_theme_constant_override("separation", 10)
	cols.add_child(buy_col)
	for vendor in VENDORS:
		var buy := UITheme.window(buy_col, vendor, Vector2(610, 0))
		for id in VENDORS[vendor]:
			if id == "treat_serum" and not Profile.has_discovery("ex7_notes"):
				var locked := UITheme.label("EX-7 Experimental Serum: Varga won't make it without the formula (find the pharmacy memo at MedTac Central)", 12, UITheme.DIM)
				locked.custom_minimum_size.x = 600
				locked.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				buy.add_child(locked)
				continue
			if id == "treat_catalyst" and Profile.adaptations.is_empty():
				var locked2 := UITheme.label("HX-2 Catalyst: Varga only doses people who already carry an established adaptation", 12, UITheme.DIM)
				locked2.custom_minimum_size.x = 600
				locked2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				buy.add_child(locked2)
				continue
			var qty: int = BUY_QTY.get(id, 1)
			var price := ItemDB.buy_price(id) * qty
			if id == "ind_fuse":
				price = int(price * 1.6)
			var h := HBoxContainer.new()
			var name_l := UITheme.label("%s%s" % [ItemDB.display_name(id), (" ×%d" % qty) if qty > 1 else ""], 14)
			h.add_child(ItemIcons.rect(id))
			name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			name_l.clip_text = true
			name_l.tooltip_text = ItemDB.get_def(id).get("desc", "")
			name_l.mouse_filter = Control.MOUSE_FILTER_PASS
			h.add_child(name_l)
			var p_l := UITheme.label(UITheme.money(price), 14, UITheme.DIM)
			p_l.custom_minimum_size.x = 136
			p_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			h.add_child(p_l)
			var b := UITheme.button("Buy", _buy.bind(id, qty, price), 70)
			b.disabled = Profile.currency < price
			h.add_child(b)
			buy.add_child(h)
	var sell := UITheme.window(cols, "Sell from stash (60% of value)", Vector2(500, 0))
	(sell.get_parent() as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	(sell.get_parent() as Control).size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var all := UITheme.button("Sell all salvage", _sell_salvage)
	all.tooltip_text = "Electronics, industrial, valuables and non-specimen biological"
	sell.add_child(all)
	_sell_list = VBoxContainer.new()
	sell.add_child(_sell_list)
	for s in Profile.stash.stacks():
		var h2 := HBoxContainer.new()
		var l := UITheme.label("%s%s" % [ItemDB.display_name(s.id), (" ×%d" % s.count) if s.count > 1 else ""], 13)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.clip_text = true
		h2.add_child(ItemIcons.rect(s.id))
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
	cols.add_theme_constant_override("separation", 12)
	medical_box.add_child(cols)
	var left_col := VBoxContainer.new()
	left_col.add_theme_constant_override("separation", 10)
	cols.add_child(left_col)
	var left := UITheme.window(left_col, "Medical station", Vector2(590, 0))
	left.add_child(UITheme.wrapped("Health %d / %d. Resting in the settlement restores you to %d for free." % [int(Profile.health), int(Profile.max_health()), int(Profile.FREE_REST_HEALTH)], UITheme.TEXT, 550))
	var limbs := LimbInjuries.summary(Profile.injuries)
	if not limbs.is_empty():
		left.add_child(UITheme.wrapped("Injured: %s. Time between raids helps, treatment clears them." % ", ".join(limbs), UITheme.WARN, 550))
	var missing := Profile.max_health() - Profile.health
	var injury_load := LimbInjuries.treatable(Profile.injuries, Profile.character.injury_floors())
	var heal_cost := int(ceil(missing * 6.0 + injury_load * 120.0))
	var hb := UITheme.button("Treat wounds to full (%s)" % UITheme.money(heal_cost), func():
		if Profile.spend(heal_cost):
			Profile.health = Profile.max_health()
			LimbInjuries.clear(Profile.injuries, Profile.character.injury_floors())
			Sfx.ui("ui_buy")
			Profile.save()
			_rebuild_tabs()
		else:
			_say("Not enough scrip"))
	hb.disabled = (missing <= 0.5 and injury_load <= 0.01) or Profile.currency < heal_cost
	left.add_child(hb)
	left = UITheme.window(left_col, "HELIX infection", Vector2(590, 0))
	var stage := Infection.stage_index(inf)
	var st := Infection.stage(inf)
	var stage_l := UITheme.label("%d%% · %s. %s" % [int(Infection.level(inf)), st.name, st.desc], 14, [UITheme.TEXT, UITheme.WARN, UITheme.WARN, UITheme.DANGER, UITheme.DANGER][mini(stage, 4)])
	stage_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stage_l.custom_minimum_size.x = 540
	left.add_child(stage_l)
	var ladder := []
	for s0 in HelixDB.stages():
		ladder.append("%d%% %s" % [int(s0.min), s0.name])
	left.add_child(UITheme.wrapped("Stages: " + " · ".join(ladder), UITheme.DIM, 550))
	for k in [["severity", "Infection level: how far HELIX has rewritten you. Adaptation tiers open at %d/%d/%d%%. Critical at %d%%." % [int(HelixDB.tier_min(1)), int(HelixDB.tier_min(2)), int(HelixDB.tier_min(3)), int(HelixDB.critical_min())], UITheme.DANGER], ["activity", "Activity: how fast the level climbs during raids. Rises with infected contact and with every adaptation you drive.", UITheme.WARN], ["suppression", "Suppression: treatment effect. Slows progression and decays in raids. At %d%% or more, adaptations stay dormant." % int(Infection.suppression_block()), UITheme.MED], ["potential", "Adaptation potential: built by unsuppressed infection. The biolab spends it to establish adaptations.", UITheme.BIO]]:
		var h := HBoxContainer.new()
		var bar := ProgressBar.new()
		bar.max_value = 100
		bar.value = float(inf[k[0]])
		bar.custom_minimum_size = Vector2(120, 20)
		bar.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		bar.show_percentage = false
		bar.add_theme_stylebox_override("fill", UITheme.fill_box(k[2]))
		h.add_child(bar)
		var lab := UITheme.label("  %d%%  %s" % [int(inf[k[0]]), k[1]], 12, UITheme.DIM)
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lab.custom_minimum_size.x = 420
		lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(lab)
		left.add_child(h)
	left.add_child(UITheme.wrapped("HELIX never kills you outright. Unchecked, it erodes stamina, aim and health. Suppression keeps you predictable. Letting it run feeds your adaptations.", UITheme.DIM, 550))
	for svc in SERVICES:
		var h2 := VBoxContainer.new()
		var b := UITheme.button("%s (%s)" % [svc.name, UITheme.money(svc.cost)], _service.bind(svc), 330)
		b.disabled = Profile.currency < int(svc.cost)
		h2.add_child(b)
		var d := UITheme.label(svc.desc, 12, UITheme.DIM)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.custom_minimum_size.x = 550
		h2.add_child(d)
		left.add_child(h2)
	var treatments := Profile.stash.stacks().filter(func(s): return s.def().has("treatment"))
	if not treatments.is_empty():
		left.add_child(UITheme.label("Treatments in stash:", 13, UITheme.DIM))
		for s in treatments:
			var tb := UITheme.button("Administer %s" % ItemDB.display_name(s.id), _use_in_hub.bind(s))
			tb.tooltip_text = String(s.def().treatment.get("side", ""))
			left.add_child(tb)
	# Biolab
	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 590
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	cols.add_child(right)
	_build_biolab(right)

# ------------------------------------------------------------------ biolab

## HELIX adaptation research, the pre-raid adaptation loadout, and a full readout of
## every tier: what it does, what it costs, and what it leaves you with afterwards.
func _build_biolab(right: VBoxContainer) -> void:
	var inf: Dictionary = Profile.infection
	var lab := UITheme.window(right, "Biolab: HELIX adaptation", Vector2(590, 0))
	var intro := UITheme.label("Establishing an adaptation is permanent. Driving it in the field is your choice: each activation raises your HELIX level, and stronger tiers need a higher level. Equip up to %d adaptations before you deploy. Each one fires at the highest tier your infection allows, up to the cap you set." % HelixDB.slots(), 13, UITheme.DIM)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.custom_minimum_size.x = 550
	lab.add_child(intro)
	# Loadout summary
	var lv := UITheme.window(right, "Loadout", Vector2(590, 0))
	var tier_now := Infection.tier(inf)
	var lvl_txt := "HELIX %d%%: " % int(Infection.level(inf))
	if tier_now <= 0:
		lvl_txt += "dormant. Tier I opens at %d%%." % int(HelixDB.tier_min(1))
	elif tier_now < HelixDB.max_tier():
		lvl_txt += "Tier %s available. Tier %s at %d%%." % [HelixController._roman(tier_now), HelixController._roman(tier_now + 1), int(HelixDB.tier_min(tier_now + 1))]
	else:
		lvl_txt += "Tier %s available. Critical at %d%%." % [HelixController._roman(tier_now), int(HelixDB.critical_min())]
	if Infection.adaptation_dampened(inf):
		lvl_txt += " Suppressed (%d%%): adaptations dormant." % int(inf.suppression)
	lv.add_child(UITheme.wrapped(lvl_txt, UITheme.BIO if tier_now > 0 and not Infection.adaptation_dampened(inf) else UITheme.DIM, 550))
	for i in Profile.helix_loadout.size():
		var e: Dictionary = Profile.helix_loadout[i]
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		lv.add_child(h)
		var key := HelixController.key_label(i)
		var name_txt := "[%s]  %s" % [key, HelixDB.family_name(e.family) if e.family != "" else "— empty —"]
		var nl := UITheme.label(name_txt, 14, HelixDB.family_color(e.family) if e.family != "" else UITheme.DIM)
		nl.custom_minimum_size.x = 220
		h.add_child(nl)
		if e.family != "":
			var cap := OptionButton.new()
			for tt in HelixDB.max_tier():
				cap.add_item("Max %s" % HelixController._roman(tt + 1), tt + 1)
			cap.select(clampi(int(e.cap), 1, HelixDB.max_tier()) - 1)
			cap.tooltip_text = "Limits how hard this slot drives HELIX. A lower cap keeps the infection cost down at high levels."
			var slot_i := i
			cap.item_selected.connect(func(idx):
				Profile.set_adaptation_cap(slot_i, idx + 1)
				Profile.save()
				_rebuild_tabs())
			h.add_child(cap)
			h.add_child(UITheme.button("Unequip", func():
				Profile.equip_adaptation(slot_i, "")
				Profile.save()
				_rebuild_tabs(), 90))
	if Profile.character.flag("helix_insight"):
		_build_helix_readout(right)
	_build_specimens(right)
	# Families
	for fid in HelixDB.family_ids():
		_build_family_panel(right, fid)

## For someone who can read the numbers. Information only.
func _build_helix_readout(right: VBoxContainer) -> void:
	var inf: Dictionary = Profile.infection
	var v := UITheme.window(right, "HELIX research readout", Vector2(590, 0))
	var rate := Infection.effective_activity(inf) * Infection.SEVERITY_RATE * 60.0
	v.add_child(UITheme.wrapped("Climbing %.2f%% per minute in the field at present activity and suppression." % rate, UITheme.BIO, 550))
	for st in HelixDB.stages():
		if float(st.min) > Infection.level(inf) and rate > 0.0:
			v.add_child(UITheme.wrapped("%s in about %d minutes of raid time." % [st.name, int((float(st.min) - Infection.level(inf)) / rate)], UITheme.DIM, 550))
			break

## Specimens can be studied for Biology experience. It uses them up, and gives nothing toward
## HELIX: an adaptation still needs its own specimen, potential and research.
func _build_specimens(right: VBoxContainer) -> void:
	var have := Profile.stash.stacks().filter(func(s): return s.def().get("category", "") == "biological")
	if have.is_empty():
		return
	var v := UITheme.window(right, "Specimen analysis", Vector2(590, 0))
	v.add_child(UITheme.wrapped("Studying a specimen uses it up and teaches Biology. It adds nothing to adaptation research.", UITheme.DIM, 550))
	for s in have:
		v.add_child(UITheme.button("Analyze %s" % ItemDB.display_name(s.id), analyze.bind(s), 330))

func analyze(s: ItemStack) -> void:
	if not Profile.stash.contains(s):
		return
	var c := Profile.character
	var got := c.award("analyze", {"scale": clampf(s.total_value() / float(s.count) / 800.0, 0.5, 2.0) * c.mod("analysis_mult")})
	if got <= 0.0:
		var done := c.skill_level("biology") >= SkillDB.max_level()
		_say("There is nothing left for you to learn from specimens" if done else "Nothing more to learn from specimens before you next deploy", "info")
		return
	if c.thrift("analysis", c.mod("analysis_save")):
		_say("Analyzed, and the specimen is intact. Biology +%d" % int(got), "good")
	else:
		Profile.stash.take(s.id, 1)
		_say("Analyzed %s. Biology +%d" % [ItemDB.display_name(s.id), int(got)], "good")
	Sfx.ui("ui_buy")
	Profile.save()
	_rebuild_tabs()
	inv_panel.rebuild()

func _build_family_panel(right: VBoxContainer, fid: String) -> void:
	var inf: Dictionary = Profile.infection
	var f: Dictionary = HelixDB.family(fid)
	var col := HelixDB.family_color(fid)
	var owned := Profile.has_adaptation(fid)
	var v := UITheme.window(right, "%s · %s" % [f.name, f.branch], Vector2(590, 0))
	var slot := HelixProgression.slot_of(fid, Profile.helix_loadout)
	var tag := ""
	if owned:
		tag = "Established" + (" · equipped [%s]" % HelixController.key_label(slot) if slot >= 0 else "")
	if owned:
		v.add_child(UITheme.label(tag, 15, col))
	var blurb := UITheme.label(String(f.get("blurb", "")), 12, UITheme.DIM)
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	blurb.custom_minimum_size.x = 545
	v.add_child(blurb)
	var tier_now := Infection.tier(inf)
	for t in HelixDB.tier_count(fid):
		var d := HelixDB.tier_def(fid, t + 1)
		var reachable := tier_now >= t + 1
		var head_text := "%s  %s   %d%%+ HELIX · cost +%d%% · %d s · cooldown %d s" % [HelixController._roman(t + 1), d.name, int(HelixDB.tier_min(t + 1)), int(d.cost), int(d.duration), int(d.cooldown)]
		if HelixDB.is_passive(fid):
			head_text = "%s  %s   %d%%+ HELIX · passive while equipped" % [HelixController._roman(t + 1), d.name, int(HelixDB.tier_min(t + 1))]
		var head := UITheme.wrapped(head_text, UITheme.TEXT if reachable else UITheme.DIM, 545)
		v.add_child(head)
		var lines := []
		lines.append(["   " + String(d.get("desc", "")), UITheme.DIM])
		var fx := HelixEffects.describe(d.effects, float(d.duration))
		for l in fx:
			if l.get("neutral", false):
				lines.append(["   · %s" % l.text, UITheme.DIM])
			else:
				lines.append(["   %s %s" % ["+" if l.good else "−", l.text], UITheme.GOOD if l.good else UITheme.WARN])
		var af: Dictionary = d.get("after", {})
		if not af.is_empty():
			lines.append(["   Afterwards, %s for %d s: %s" % [String(af.label).to_lower(), int(af.duration), HelixEffects.summary(af.get("effects", {}))], UITheme.WARN])
		if float(d.get("activity", 0)) >= 3.0:
			lines.append(["   − Infection activity +%d" % int(round(float(d.activity))), UITheme.WARN])
		for l2 in lines:
			var lab := UITheme.label(l2[0], 12, l2[1])
			lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lab.custom_minimum_size.x = 545
			v.add_child(lab)
	if owned:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		v.add_child(h)
		for i in Profile.helix_loadout.size():
			var slot_i := i
			var b := UITheme.button("In slot [%s]" % HelixController.key_label(i) if slot == i else "Equip to [%s]" % HelixController.key_label(i), func():
				var why := Profile.equip_adaptation(slot_i, fid)
				if why != "":
					_say(why)
				Profile.save()
				_rebuild_tabs(), 150)
			b.disabled = slot == i
			h.add_child(b)
		return
	for r in HelixProgression.requirements(fid, Profile):
		v.add_child(UITheme.wrapped(("✓ " if r.met else "✗ ") + r.text, UITheme.GOOD if r.met else UITheme.DANGER, 545))
	var u: Dictionary = f.get("unlock", {})
	if float(u.get("severity", 0)) > 0.0:
		v.add_child(UITheme.label("The procedure raises HELIX by %d%%." % int(u.severity), 12, UITheme.WARN))
	var blocker := HelixProgression.unlock_blocker(fid, Profile)
	var eb := UITheme.button("Establish %s" % f.name, func():
		var why := Profile.establish_adaptation(fid)
		if why == "":
			Sfx.ui("ui_buy")
			_say("Adaptation established: %s" % f.name, "good")
			Profile.character.award("establish", {"source": fid})
		else:
			_say(why)
		_rebuild_tabs()
		inv_panel.rebuild())
	eb.disabled = blocker != ""
	eb.tooltip_text = blocker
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
	if d.has("maintenance"):
		var target: ItemStack = Profile.loadout.slots.primary if Profile.loadout.slots.primary != null else Profile.loadout.slots.secondary
		if target == null:
			_say("Equip a weapon to service it", "info")
			return
		_say(PlayerCondition.service(target, s, Profile.character), "good")
		if Profile.character.thrift("service", Profile.character.mod("service_save")):
			_say("Serviced, with enough left to use again", "good")
			Profile.save()
			_rebuild_tabs()
			return
	elif d.has("consumable"):
		var why := Consumables.blocked(d)
		if why != "":
			_say(why, "info")
			return
		Consumables.consume(d, Profile.character, null, s.potency)
		_say("%s consumed" % ItemDB.display_name(s.id), "good")
	elif d.has("treatment"):
		var dose := ItemThermal.scaled_treatment(d.treatment, s.potency)
		Infection.apply_treatment(Profile.infection, dose)
		if float(dose.get("heal", 0)) > 0:
			Profile.health = minf(Profile.max_health(), Profile.health + float(dose.heal))
		_say("%s administered" % ItemDB.display_name(s.id), "good")
	elif d.has("medical"):
		if float(d.medical.get("heal", 0)) <= 0.0:
			_say("Bandages only matter when you're bleeding", "info")
			return
		var mended := minf(float(d.medical.heal) * s.potency, Profile.max_health() - Profile.health)
		Profile.health = minf(Profile.max_health(), Profile.health + float(d.medical.heal) * s.potency)
		if mended > 1.0:
			Profile.character.award("treat", {"scale": mended / 50.0})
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
	var ops := UITheme.window(ops_box, "Operations: next deployment")
	var picker := HBoxContainer.new()
	ops.add_child(picker)
	for id in Raid.active_zone_ids():
		var title: String = Raid.zone_title(id)
		var pick := UITheme.button(("[x] " if id == picked_zone else "[  ] ") + title, _pick_zone.bind(id), 320)
		pick.disabled = id == picked_zone
		picker.add_child(pick)
	var zone_id := String(c.get("zone", Raid.PRIMARY_ZONE))
	ops.add_child(UITheme.wrapped(Raid.zone_brief(zone_id), UITheme.TEXT, 1100))
	var pop_txt: String = {"low": "Low. Scattered sightings.", "medium": "Moderate. Expect contact near the buildings.", "high": "High. Heavy activity reported. Move quietly."}[c.population]
	var lines := [
		"Raid %d · %s · %s" % [int(c.raid_no), "Dusk" if c.time == "dusk" else "Daylight", String(c.get("climate", {}).get("name", "Clear")) + (" with fog" if c.weather == "fog" else "")],
		"Infected population: " + pop_txt,
		"Insertion: " + MapInsertion.title_of(String(c.get("insertion", ""))) + ".",
	]
	lines.append_array(Raid.zone_exit_lines(zone_id, c))
	for l in lines:
		var lab := UITheme.label("• " + l, 14)
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lab.custom_minimum_size.x = 1100
		ops.add_child(lab)
	var fc := Forecast.build(c.get("climate", ThermalDB.neutral_climate()))
	ops = UITheme.window(ops_box, "Weather forecast: " + String(fc.headline))
	for fl in fc.lines:
		var fl_lab := UITheme.label("• " + String(fl), 14)
		fl_lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fl_lab.custom_minimum_size.x = 1100
		ops.add_child(fl_lab)
	ops = UITheme.window(ops_box, "Loadout check")
	var l2 := Profile.loadout
	var warnings := []
	for kw in Forecast.kit_warnings(fc, l2):
		warnings.append([String(kw.text), UITheme.DANGER if kw.severe else UITheme.WARN])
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
	var inf: Dictionary = Profile.infection
	var equipped := Profile.equipped_adaptations()
	if not equipped.is_empty():
		if Infection.adaptation_dampened(inf):
			warnings.append(["Suppression is %d%%. Equipped adaptations stay dormant until it falls below %d%% (it decays during the raid)." % [int(inf.suppression), int(Infection.suppression_block())], UITheme.MED])
		elif Infection.tier(inf) <= 0:
			warnings.append(["HELIX is at %d%%, below Tier I (%d%%). Equipped adaptations will be dormant until the infection rises." % [int(Infection.level(inf)), int(HelixDB.tier_min(1))], UITheme.MED])
	elif not Profile.adaptations.is_empty():
		warnings.append(["You have established adaptations but none equipped (Medical & Biolab tab).", UITheme.WARN])
	if Infection.is_critical(inf):
		warnings.append(["HELIX is CRITICAL (%d%%): spasms, poor stamina recovery, half-strength healing, and each new spike hits harder. Consider stabilization." % int(Infection.level(inf)), UITheme.DANGER])
	elif Infection.level(inf) >= HelixDB.critical_min() - 12.0:
		warnings.append(["HELIX is %d%%, close to critical (%d%%). A couple of Tier III activations will tip you over." % [int(Infection.level(inf)), int(HelixDB.critical_min())], UITheme.WARN])
	if warnings.is_empty():
		ops.add_child(UITheme.label("✓ Loadout ready.", 14, UITheme.GOOD))
	for w2 in warnings:
		ops.add_child(UITheme.wrapped("! " + w2[0], w2[1], 1100))
	ops.add_child(UITheme.wrapped("Carrying in: %.1f kg, %s. Death forfeits everything carried. The stash and scrip are safe." % [l2.total_weight(), UITheme.money(l2.total_value())], UITheme.DIM, 1100))
	if not has_weapon and Profile.owned_count("pistol_p9") == 0 and Profile.stash.stacks().filter(func(s): return s.def().has("weapon")).is_empty():
		ops.add_child(UITheme.button("Request settlement issue kit (free P9, 24 rounds, bandage)", func():
			var p9 := ItemStack.create("pistol_p9")
			p9.ammo_type = "ammo_9mm"
			p9.rounds = 12
			l2.equip("secondary", p9)
			l2.add_auto(ItemStack.create("ammo_9mm", 24))
			l2.add_auto(ItemStack.create("med_bandage", 1))
			Profile.save()
			_rebuild_tabs()
			inv_panel.rebuild()))
	var dep := UITheme.button("Deploy to the " + Raid.zone_short_name(zone_id), _deploy, 360)
	dep.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	dep.custom_minimum_size.y = 48
	ops_box.add_child(dep)

func _pick_zone(id: String) -> void:
	if not Raid.is_zone_active(id):
		return
	picked_zone = id
	conditions = Raid.roll_conditions(Profile.raid_counter + 1, Profile.discoveries, id)
	_build_ops()

func _deploy() -> void:
	var c := conditions
	if not Raid.is_zone_active(String(c.get("zone", ""))):
		return
	c.raid_no = Profile.begin_raid()
	Game.deploy(c)
