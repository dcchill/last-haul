extends Control
## Settlement hub: stash & loadout, trading post, medical station & biolab,
## operations (intel + deployment). Every change saves the profile.

signal closed

var embedded := false
var active_shop := ""
const Flow := preload("res://scripts/ui/workflow.gd")
var _queries := {}
var _stock_rows := {}
var _stock_count: Label
var _bulk: Button
var _bulk_label := ""
var _confirm_sale := false
var _shop_offsets := {}
var _built_shop := ""
var _trader_ready := false
var initial_tab := ""
var tabs: TabContainer
var top: Label
signal stash_requested
signal wardrobe_requested
var tablet_busy: Callable
var inv_panel: InventoryPanel
var trader_box: VBoxContainer
var medical_box: VBoxContainer
var ops_box: VBoxContainer
var survivor_box: VBoxContainer
var conditions: Dictionary = {}
var _sell_list: VBoxContainer
var _msg: Label
var helix_screen: Control

const VENDORS = Trading.VENDORS
const HelixScreen = preload("res://scripts/ui/helix/helix_screen.gd")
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
	bar.offset_left = 24
	bar.offset_right = -14
	bar.offset_top = 8
	add_child(bar)
	UITheme.Design.brand(bar,"BUILD","BUNKER",UITheme.Design.RUST,32)
	top = UITheme.label("", 14)
	top.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.clip_text = true
	top.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	bar.add_child(top)
	bar.add_child(UITheme.button("Close" if embedded else "Save & Quit", func():
		if embedded:
			closed.emit()
		elif prepare_to_close():
			Game.goto_menu()))
	tabs = TabContainer.new()
	tabs.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tabs.offset_top = 48
	tabs.offset_left = 14
	tabs.offset_right = -14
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
	inv_panel.allow_selling = not embedded
	if embedded:
		inv_panel.hide()
		var holder := CenterContainer.new()
		holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		stash_tab.add_child(holder)
		var links := VBoxContainer.new()
		holder.add_child(links)
		links.add_child(UITheme.button("Open stash in FIELD OS", stash_requested.emit))
		if Coop.authority():
			links.add_child(UITheme.button("Wardrobe & loadouts",wardrobe_requested.emit))
	stash_tab.add_child(inv_panel)
	inv_panel.setup(Profile.loadout, "hub")
	inv_panel.set_other(Profile.stash, "Stash")
	inv_panel.item_used.connect(_use_in_hub)
	inv_panel.notice.connect(_say)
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
	var count := int(Profile.flags.get("attachment_returns_notice",0))
	var missing := Profile.flags.erase("attachment_missing_notice")
	if count > 0 or missing:
		Profile.flags.erase("attachment_returns_notice")
		var messages := []
		if count > 0:
			messages.append("One attachment no longer fits. Check the stash." if count == 1 else "%d attachments no longer fit. Check the stash." % count)
		if missing:
			messages.append("Unknown parts held for return. Restore missing content first.")
		if Profile.flags.has("rail_returns") and count > 0:
			messages.append("Make room for pending returns.")
		_say(" ".join(messages))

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
	sc.follow_focus = true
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
	if not inv_panel.dragging() and not (tablet_busy.is_valid() and tablet_busy.call()):
		Profile.save()

func _refresh_top() -> void:
	if top == null:
		return
	top.text = "%s   Health %d/%d   HELIX %d%% %s   Raids %d/%d " % [UITheme.money(Profile.currency), int(Profile.health), int(Profile.max_health()), int(Infection.level(Profile.infection)), Infection.stage_name(Profile.infection), int(Profile.stats.get("extracts", 0)), int(Profile.stats.get("raids", 0))]

func _say(text: String, kind := "warn") -> void:
	_msg.text = text
	_msg.add_theme_color_override("font_color", UITheme.kind_color(kind))

func _clear(box: Control) -> void:
	# A region can be selected twice during one input frame. Remove the old
	# actions now so focus and lookup can only reach the new briefing.
	for c in box.get_children():
		box.remove_child(c)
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

func _filter_shop(text: String) -> void:
	_queries[active_shop] = text
	_confirm_sale = false
	_bulk.visible = text.strip_edges().is_empty()
	_bulk.text = _bulk_label
	var count := 0
	for row in _stock_rows:
		row.visible = Flow.matches(text,_stock_rows[row])
		count += int(row.visible)
	_stock_count.text = "%d matches" % count if count else "Nothing found"
	_stock_count.visible = not text.is_empty()

func _cost(button: Button, price: int, compact := false) -> void:
	if Profile.can_afford(price):
		return
	var gap := UITheme.money(price - Profile.currency)
	button.disabled = true
	button.tooltip_text = button.text + " · Short " + gap
	button.text = "Short " + gap if compact else button.tooltip_text

func _build_trader() -> void:
	var scroll := trader_box.get_parent().get_parent() as ScrollContainer
	if _trader_ready:
		_shop_offsets[_built_shop] = scroll.scroll_vertical
	_built_shop = active_shop
	_trader_ready = true
	_stock_rows.clear()
	_clear(trader_box)
	if active_shop!="":
		var sign := preload("res://scripts/ui/storefront.gd").new()
		sign.setup(active_shop)
		trader_box.add_child(sign)
	var search_bar := HBoxContainer.new()
	trader_box.add_child(search_bar)
	Flow.search(search_bar,"Find stock, furniture or stash items",_queries.get(active_shop,""),_filter_shop)
	_stock_count = UITheme.label("",15,UITheme.ACCENT)
	search_bar.add_child(_stock_count)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 12)
	trader_box.add_child(cols)
	var buy_col := VBoxContainer.new()
	buy_col.add_theme_constant_override("separation", 10)
	cols.add_child(buy_col)
	if active_shop == "" or active_shop == AircraftDB.section("economy").trader.shop:
		_build_aircraft_services(buy_col)
	var vendors := {Trading.SHOPS[active_shop]: Trading.stock(active_shop)} if active_shop != "" else VENDORS
	for vendor in vendors:
		var buy := UITheme.section(buy_col, "In stock" if active_shop!="" else vendor, Vector2(610, 0))
		buy.add_theme_constant_override("separation",10)
		for id in vendors[vendor]:
			var why := Trading.locked(id)
			if why != "":
				var locked := UITheme.wrapped(why, UITheme.DIM, 560)
				buy.add_child(locked)
				_stock_rows[locked] = ItemDB.display_name(id)+" "+why
				continue
			var qty := Trading.quantity(id)
			var price := Trading.price(id)
			var h := HBoxContainer.new()
			var name_l := UITheme.label("%s%s" % [ItemDB.display_name(id), (" ×%d" % qty) if qty > 1 else ""], 14)
			h.add_child(ItemIcons.rect(id))
			name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			name_l.clip_text = true
			name_l.tooltip_text = ItemDB.get_def(id).get("desc", "")
			name_l.mouse_filter = Control.MOUSE_FILTER_PASS
			h.add_child(name_l)
			var p_l := UITheme.label(UITheme.money(price), 14, UITheme.DIM)
			var desk := Trading.priority_desk(id)
			if desk!="" and Profile.Career.priority(Profile.career,desk):
				p_l.add_theme_color_override("font_color",UITheme.GOOD)
				p_l.tooltip_text = desk+" priority supply rate"
				p_l.mouse_filter = Control.MOUSE_FILTER_PASS
			p_l.custom_minimum_size.x = 104
			p_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			h.add_child(p_l)
			var b := UITheme.button("Buy", _buy.bind(id, price), 70)
			_cost(b,price,true)
			_stock_rows[h] = name_l.text+" "+ItemDB.category(id)
			h.add_child(b)
			buy.add_child(h)
	for shop: String in ([active_shop] if active_shop != "" else Trading.SHOPS.keys()):
		var pieces := Trading.furniture(shop)
		if pieces.is_empty():
			continue
		var fbox := UITheme.section(buy_col, "Furniture   /   Packed delivery", Vector2(610, 0))
		for fid: String in pieces:
			var fdef := BuildDefs.buildable(fid)
			var fh := HBoxContainer.new()
			var fl := UITheme.label(String(fdef.name), 14)
			fl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			fl.tooltip_text = String(fdef.get("desc", ""))
			fl.mouse_filter = Control.MOUSE_FILTER_PASS
			fh.add_child(fl)
			var fcost := Trading.furniture_price(fid)
			var fp := UITheme.label(UITheme.money(fcost), 14, UITheme.DIM)
			fp.custom_minimum_size.x = 136
			fp.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			fh.add_child(fp)
			var fb := UITheme.button("Buy", _buy_furniture.bind(shop, fid), 70)
			_cost(fb,fcost,true)
			_stock_rows[fh] = fl.text+" furniture"
			fh.add_child(fb)
			fbox.add_child(fh)
	var sell := UITheme.section(cols, "Sell from stash (60% of value)", Vector2(500, 0))
	(sell.get_parent() as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	(sell.get_parent() as Control).size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var eligible := Trading.salvage()
	var payout := 0
	for stack in eligible:
		payout += Trading.sale_value(stack)
	_bulk_label = "Sell all salvage   /   %d stacks · %s" % [eligible.size(),UITheme.money(payout)] if eligible else "No salvage in stash"
	_bulk = UITheme.button(_bulk_label, _confirm_salvage)
	_bulk.disabled = eligible.is_empty()
	_bulk.tooltip_text = "Electronics, industrial (except fuses), valuables and non-specimen biological"
	sell.add_child(_bulk)
	_sell_list = VBoxContainer.new()
	sell.add_child(_sell_list)
	for s in Profile.stash.stacks():
		var h2 := HBoxContainer.new()
		var l := UITheme.label("%s%s" % [ItemDB.display_name(s.id), (" ×%d" % s.count) if s.count > 1 else ""], 13)
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.clip_text = true
		h2.add_child(ItemIcons.rect(s.id,Vector2(72,36),s))
		h2.add_child(l)
		h2.add_child(UITheme.label(UITheme.money(Trading.sale_value(s)), 13, UITheme.DIM))
		h2.add_child(UITheme.button("Sell", _sell.bind(s), 60))
		_sell_list.add_child(h2)
		_stock_rows[h2] = l.text+" "+ItemDB.category(s.id)
	_filter_shop(_queries.get(active_shop,""))
	scroll.scroll_vertical = 0
	Flow.restore_scroll(scroll,_shop_offsets.get(active_shop,0))

func _build_aircraft_services(buy_col: VBoxContainer) -> void:
	for rec: Dictionary in Profile.aircraft:
		var plan := AircraftHangar.rearm_plan(Profile, rec.uid)
		var kit := AircraftHangar.refit_plan(Profile, rec.uid)
		if not plan.ok and not kit.ok:
			continue
		var current := AircraftDB.loadout(rec.data.state.loadout)
		var box := UITheme.section(buy_col, "Hangar   /   %s   ·   %s" % [AircraftHangar.name_of(rec), current.name], Vector2(610, 0))
		if kit.ok:
			var refit := UITheme.button("%s   ·   %s" % [kit.label, UITheme.money(kit.cost)], _aircraft_service.bind(rec.uid, kit.target))
			refit.tooltip_text = "The crew keeps removed pods and remaining ammo at the hangar."
			_cost(refit,kit.cost)
			box.add_child(refit)
		if not plan.ok:
			continue
		box.add_child(UITheme.label("Gun pods   %d / %d   ·   Loaded directly onto the aircraft" % [plan.loaded, plan.capacity], 14))
		var buy := UITheme.button("Load %d rounds   ·   %s" % [plan.n, UITheme.money(plan.cost)], _aircraft_service.bind(rec.uid))
		_cost(buy,plan.cost)
		box.add_child(buy)

func _aircraft_service(uid: String, target := "") -> void:
	var r := AircraftHangar.rearm(Profile, uid) if target == "" else AircraftHangar.refit(Profile, uid, target)
	_say(r.note if r.ok else r.reason, "good" if r.ok else "warn")
	Sfx.ui("ui_buy" if r.ok else "ui_error")
	if r.ok and not Profile.save():
		_say("Could not save. Please try again.")
	refresh()

func _buy(id: String, quoted_price := -1) -> void:
	var shop := active_shop
	if shop == "":
		for candidate in Trading.SHOPS:
			if id in Trading.stock(candidate):
				shop = candidate
				break
	var why := Trading.buy(shop, id, quoted_price)
	_say(why if why != "" else "Bought %s" % ItemDB.display_name(id), "warn" if why != "" else "good")
	Sfx.ui("ui_error" if why != "" else "ui_buy")
	refresh()

func _buy_furniture(shop: String, id: String) -> void:
	var why := Trading.buy_furniture(shop, id)
	_say(why if why != "" else "Packed %s · Build [%s] · Catalog [%s]" % [BuildDefs.buildable(id).name,Game.key_hint("build_toggle"),Game.key_hint("build_catalog")], "warn" if why != "" else "good")
	Sfx.ui("ui_error" if why != "" else "ui_buy")
	refresh()

func _sell(s: ItemStack) -> void:
	if not Profile.stash.contains(s):
		return
	var value := Trading.sell(s)
	_say("Sold %s for %s" % [ItemDB.display_name(s.id), UITheme.money(value)], "good")
	Sfx.ui("ui_buy")
	refresh()

func _confirm_salvage() -> void:
	if _confirm_sale:
		_sell_salvage()
	else:
		_confirm_sale = true
		_bulk.text = "Confirm   /   " + _bulk_label

func _sell_salvage() -> void:
	var total := Trading.sell_salvage()
	_say("Sold salvage for %s" % UITheme.money(total) if total > 0 else "No salvage to sell", "good" if total > 0 else "info")
	refresh()

func prepare_to_close() -> bool:
	if not inv_panel.finish_editing():
		return false
	if not Profile.save():
		_say("Could not save. Please try again.")
		return false
	return true

## Only expose services belonging to the room that opened the panel.
func open_service(service: String) -> void:
	if is_instance_valid(helix_screen):
		helix_screen.queue_free()
		helix_screen = null
	inv_panel.set_other(Profile.stash, "Stash")
	tabs.set_tab_title(0, "Inventory" if service == "inventory" else "Stash & Loadout")
	UITheme.Design.reveal(self,"Build")
	active_shop = service if Trading.SHOPS.has(service) else ""
	var allowed := [0, 4]
	if active_shop != "":
		allowed = [1, 2] if service == "Medical" else [1]
	elif service == "operations":
		allowed = [3]
	elif service == "inventory":
		allowed = [0]
	for i in tabs.get_tab_count():
		tabs.set_tab_hidden(i, not i in allowed)
	tabs.current_tab = 4 if service == "survivor" else allowed[0]
	refresh()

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
	var left := UITheme.section(left_col, "Medical station", Vector2(590, 0))
	left.add_child(UITheme.wrapped("Health %d / %d. Resting in the settlement restores you to %d for free." % [int(Profile.health), int(Profile.max_health()), int(Profile.FREE_REST_HEALTH)], UITheme.TEXT, 550))
	var limbs := LimbInjuries.summary(Profile.injuries)
	if not limbs.is_empty():
		left.add_child(UITheme.wrapped("Injured: %s. Time between raids helps, treatment clears them." % ", ".join(limbs), UITheme.WARN, 550))
	var missing := Profile.max_health() - Profile.health
	var injury_load := LimbInjuries.treatable(Profile.injuries, Profile.character.injury_floors())
	var heal_cost := int(ceil(missing * 6.0 + injury_load * 120.0))
	if Profile.Career.priority(Profile.career,"Central"):
		heal_cost = ceili(heal_cost*.9)
		left.add_child(UITheme.wrapped("Central relief   /   Ten percent of wound care covered.",UITheme.GOOD,550))
	var hb := UITheme.button("Treat wounds to full (%s)" % UITheme.money(heal_cost), func():
		if Profile.spend(heal_cost):
			Profile.health = Profile.max_health()
			LimbInjuries.clear(Profile.injuries, Profile.character.injury_floors())
			Sfx.ui("ui_buy")
			Profile.save()
			_rebuild_tabs()
		else:
			_say("Not enough scrip"))
	if missing <= 0.5 and injury_load <= 0.01:
		Flow.require(hb,"No treatable wounds")
	else:
		_cost(hb,heal_cost)
	left.add_child(hb)
	left = UITheme.section(left_col, "HELIX infection", Vector2(590, 0))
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
	for k in [["severity", "Infection limits expression of learned levels. Each mutation has a minimum. Medical symptoms become critical at %d%%." % int(HelixDB.critical_min()), UITheme.DANGER], ["activity", "Activity: how fast the level climbs during raids. Rises with infected contact and with every adaptation you drive.", UITheme.WARN], ["suppression", "Suppression: treatment effect. Slows progression and decays in raids. At %d%% or more, adaptations stay dormant." % int(Infection.suppression_block()), UITheme.MED], ["potential", "Adaptation potential: built by unsuppressed infection. The biolab spends it to establish adaptations.", UITheme.BIO]]:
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
	left.add_child(UITheme.wrapped("HELIX kills at 100% infection. Unchecked, it erodes stamina, aim and health. Suppression slows its progress. Letting it run feeds your adaptations.", UITheme.DIM, 550))
	for svc in SERVICES:
		var h2 := VBoxContainer.new()
		var b := UITheme.button("%s (%s)" % [svc.name, UITheme.money(svc.cost)], _service.bind(svc), 330)
		_cost(b,int(svc.cost))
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

## HELIX adaptation research and the pre-raid loadout live on their own screen
## (HelixScreen); this window summarises the loadout and opens it.
func _build_biolab(right: VBoxContainer) -> void:
	var inf: Dictionary = Profile.infection
	var lab := UITheme.section(right, "Biolab: HELIX adaptation", Vector2(590, 0))
	lab.add_child(UITheme.wrapped("Equip up to %d active mutations before deployment. Passives use biological capacity." % HelixDB.slots(), UITheme.DIM, 550))
	var tier_now := Infection.tier(inf)
	var lvl_txt := "HELIX %d%%: " % int(Infection.level(inf))
	if tier_now <= 0:
		lvl_txt += "check individual expression thresholds."
	elif tier_now < HelixDB.max_tier():
		lvl_txt += "Expression ceiling %s. Tier %s at %d%%." % [HelixController._roman(tier_now), HelixController._roman(tier_now + 1), int(HelixDB.tier_min(tier_now + 1))]
	else:
		lvl_txt += "Expression ceiling %s. Critical at %d%%." % [HelixController._roman(tier_now), int(HelixDB.critical_min())]
	if Infection.adaptation_dampened(inf):
		lvl_txt += " Suppressed (%d%%): adaptations dormant." % int(inf.suppression)
	lab.add_child(UITheme.wrapped(lvl_txt, UITheme.BIO if tier_now > 0 and not Infection.adaptation_dampened(inf) else UITheme.DIM, 550))
	for i in Profile.helix_loadout.size():
		var e: Dictionary = Profile.helix_loadout[i]
		var line := "[%s]  %s" % [HelixController.key_label(i), "%s · max %s" % [HelixDB.family_name(e.family), HelixController._roman(int(e.cap))] if e.family != "" else "— empty —"]
		lab.add_child(UITheme.label(line, 14, HelixDB.family_color(e.family) if e.family != "" else UITheme.DIM))
	lab.add_child(UITheme.button("Open Adaptive Evolution", open_helix, 330))
	if Profile.character.flag("helix_insight"):
		_build_helix_readout(right)
	_build_specimens(right)

## Shows the full-screen mutation tree over the hub.
func open_helix() -> Control:
	if is_instance_valid(helix_screen):
		return helix_screen
	helix_screen = HelixScreen.new()
	helix_screen.closed.connect(refresh)
	add_child(helix_screen)
	return helix_screen

## For someone who can read the numbers. Information only.
func _build_helix_readout(right: VBoxContainer) -> void:
	var inf: Dictionary = Profile.infection
	var v := UITheme.section(right, "HELIX research readout", Vector2(590, 0))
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
	var v := UITheme.section(right, "Specimen analysis", Vector2(590, 0))
	v.add_child(UITheme.wrapped("Studying a specimen uses it up and teaches Biology. It adds nothing to adaptation research.", UITheme.DIM, 550))
	for s in have:
		var label: String = s.custom_name if s.custom_name != "" else ItemDB.display_name(s.id)
		v.add_child(UITheme.button("Analyze %s" % label, analyze.bind(s), 330))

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
		# Two different field labels can share a single specimen ID.
		if ItemDB.has_tag(s.id, "wildlife"):
			Profile.stash.remove(s)
		else:
			Profile.stash.take(s.id, 1)
		var label := s.custom_name if s.custom_name != "" else ItemDB.display_name(s.id)
		_say("Analyzed %s. Biology +%d" % [label, int(got)], "good")
	Sfx.ui("ui_buy")
	Profile.save()
	_rebuild_tabs()
	inv_panel.rebuild()

func _service(svc: Dictionary) -> void:
	if not Profile.spend(int(svc.cost)):
		_say("Not enough scrip")
		return
	Infection.apply_treatment(Profile.infection, svc.effect)
	if svc.effect.get("suppression",0)>0:
		Profile.genome.instability=maxf(0,Profile.genome.instability-30)
		Profile.genome.crisis=0.0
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
		if AROptic.supply_blocked(target, d.maintenance.kind):
			_say(AROptic.WORKBENCH_HINT, "info")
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
		if dose.get("suppression",0)>0:
			Profile.genome.instability=maxf(0,Profile.genome.instability-30)
			Profile.genome.crisis=0.0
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
	var ops := UITheme.section(ops_box, "Select region")
	ops.get_node("Title").hide()
	var picker := HBoxContainer.new()
	ops.add_child(picker)
	for id in Raid.active_zone_ids():
		var title: String = Raid.zone_title(id)
		var pick := UITheme.button(title,_pick_zone.bind(id),216)
		pick.size_flags_horizontal=SIZE_EXPAND_FILL
		pick.add_theme_color_override("font_disabled_color",UITheme.ACCENT)
		pick.disabled = id == picked_zone
		pick.add_theme_stylebox_override("normal",UITheme.surface(Color.TRANSPARENT,UITheme.LINE,14,6))
		var active:=UITheme.surface(Color.TRANSPARENT,UITheme.ACCENT,14,6)
		active.border_width_bottom=2
		pick.add_theme_stylebox_override("disabled",active)
		picker.add_child(pick)
	var zone_id := String(c.get("zone", Raid.PRIMARY_ZONE))
	var spread := HBoxContainer.new()
	spread.add_theme_constant_override("separation",18)
	ops_box.add_child(spread)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x=402
	spread.add_child(left)
	var map := preload("res://scripts/ui/dossier.gd").new()
	map.setup(zone_id,263)
	left.add_child(map)
	var file := VBoxContainer.new()
	file.size_flags_horizontal=SIZE_EXPAND_FILL
	spread.add_child(file)
	preload("res://scripts/ui/press.gd").summary(file,zone_id,Raid.zone_title(zone_id),map.accent)
	ops = UITheme.section(file,Raid.zone_title(zone_id))
	ops.get_node("Title").hide()
	ops.add_child(UITheme.wrapped(Raid.zone_brief(zone_id),UITheme.TEXT))
	var pop_txt: String = {"none": "None.", "low": "Low. Scattered sightings.", "medium": "Moderate. Expect contact near the buildings.", "high": "High. Heavy activity reported."}[c.population]
	var lines := [
		"Raid %d · %s · %s" % [int(c.raid_no), "Dusk" if c.time == "dusk" else "Daylight", String(c.get("climate", {}).get("name", "Clear")) + (" with fog" if c.weather == "fog" else "")],
		"Infected population: " + pop_txt,
		"Insertion: " + MapInsertion.title_of(String(c.get("insertion", ""))) + ".",
	]
	lines.append_array(Raid.zone_exit_lines(zone_id, c))
	for l in lines:
		var lab := UITheme.label("• " + l, 14)
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lab.custom_minimum_size.x = 0
		ops.add_child(lab)
	var fc := Forecast.build(c.get("climate", ThermalDB.neutral_climate()))
	ops = UITheme.section(file, "Forecast   /   "+String(fc.headline))
	for fl in fc.lines:
		var fl_lab := UITheme.label("• " + String(fl), 14)
		fl_lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fl_lab.custom_minimum_size.x = 0
		ops.add_child(fl_lab)
	var bulletin := Profile.Career.bulletin(Profile,zone_id)
	var assignment := Profile.Career.Story.current(Profile.career)
	if Profile.career.order!="":
		assignment = Profile.Career.Orders.active(Profile.career)
	if bulletin!="":
		ops = UITheme.section(file,"Field reports")
		ops.add_child(UITheme.wrapped(bulletin,UITheme.TEXT))
	if not assignment.is_empty() and Profile.Career.Orders.spec(assignment)[0]==zone_id:
		ops = UITheme.section(file,assignment.title)
		ops.add_child(UITheme.wrapped(Profile.Career.Orders.terms(assignment,Profile),UITheme.ACCENT))
	for active in Profile.career.active_orders.values():
		if Profile.Career.Orders.spec(active)[0]==zone_id:
			ops = UITheme.section(file,active.title)
			ops.add_child(UITheme.wrapped(Profile.Career.Orders.terms(active,Profile),UITheme.ACCENT))
	ops = UITheme.section(file,"Loadout check")
	var l2 := Profile.loadout
	var warnings := []
	var transport := VehicleGarage.departure_note(Profile,zone_id)
	if transport!="":
		warnings.append([transport,UITheme.WARN])
	var manifest := []
	for slot in ["primary","secondary","armor","helmet","rig","backpack"]:
		var stack: ItemStack = l2.get_slot(slot)
		if stack:
			var name_text := stack.custom_name if stack.custom_name != "" else ItemDB.display_name(stack.id)
			if stack.def().has("weapon"):
				name_text += " · %d loaded" % stack.rounds
				if not WeaponParts.has_barrel(stack):
					warnings.append([stack.def().short+" · No barrel",UITheme.WARN])
				if WeaponParts.needs_magazine(stack):
					warnings.append([stack.def().short+" · No magazine",UITheme.WARN])
			manifest.append(name_text)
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
		warnings.append(["No bleeding control carried.", UITheme.WARN])
	if l2.total_weight() > Player.CARRY_COMFORT:
		warnings.append(["Already over comfortable carry weight (%.1f kg). There's little room to haul." % l2.total_weight(), UITheme.WARN])
	if Profile.health < 60:
		warnings.append(["Deploying wounded (%d health)." % int(Profile.health), UITheme.WARN])
	var inf: Dictionary = Profile.infection
	var equipped := HelixProgression.equipped(Profile)
	if not equipped.is_empty():
		if Infection.adaptation_dampened(inf):
			warnings.append(["Suppression is %d%%. Equipped adaptations stay dormant until it falls below %d%% (it decays during the raid)." % [int(inf.suppression), int(Infection.suppression_block())], UITheme.MED])
		else:
			for id in equipped:
				var minimum := float(HelixDB.family(id).minimum)
				if Infection.level(inf)<minimum:
					warnings.append(["%s dormant below %d%% infection." % [HelixDB.family_name(id),int(minimum)], UITheme.MED])
	elif not Profile.adaptations.is_empty():
		warnings.append(["You have established adaptations but none equipped (Medical & Biolab tab).", UITheme.WARN])
	if Infection.is_critical(inf):
		warnings.append(["HELIX is CRITICAL (%d%%): spasms, poor stamina recovery, half-strength healing, and each new spike hits harder." % int(Infection.level(inf)), UITheme.DANGER])
	elif Infection.level(inf) >= HelixDB.critical_min() - 12.0:
		warnings.append(["HELIX is %d%%, close to critical (%d%%). Activation raises infection." % [int(Infection.level(inf)), int(HelixDB.critical_min())], UITheme.WARN])
	if warnings.is_empty():
		ops.add_child(UITheme.label("✓ Loadout ready.", 14, UITheme.GOOD))
	for w2 in warnings:
		ops.add_child(UITheme.wrapped("! " + w2[0], w2[1]))
	if not has_weapon and Profile.owned_count("pistol_p9") == 0 and Profile.stash.stacks().filter(func(s): return s.def().has("weapon")).is_empty():
		ops.add_child(UITheme.button("Request settlement issue kit (free P9, 24 rounds, bandage)", func():
			var p9 := ItemStack.create("pistol_p9")
			Profile.ServiceRecord.received(p9,"issue")
			p9.ammo_type = "ammo_9mm"
			p9.rounds = 12
			l2.equip("secondary", p9)
			l2.add_auto(ItemStack.create("ammo_9mm", 24))
			l2.add_auto(ItemStack.create("med_bandage", 1))
			Profile.save()
			_rebuild_tabs()
			inv_panel.rebuild()))
	var dep := UITheme.button(("Deploy to " if zone_id=="whiteout" else "Deploy to the ") + Raid.zone_short_name(zone_id), _deploy, 360)
	dep.name = "Deploy"
	dep.custom_minimum_size.y = 48
	dep.size_flags_horizontal = SIZE_FILL
	dep.add_theme_stylebox_override("normal",UITheme.surface(map.accent,UITheme.TEXT,15,10))
	dep.add_theme_color_override("font_color",UITheme.BG)
	dep.add_theme_font_override("font",UITheme.Design.FACE)
	dep.add_theme_font_size_override("font_size",20)
	left.add_child(dep)
	left.add_child(UITheme.label("CARRIED    /    %.1f kg    /    %s" % [l2.total_weight(),UITheme.money(l2.total_value())],15,UITheme.ACCENT))
	left.add_child(UITheme.wrapped("\n".join(manifest) if not manifest.is_empty() else "No weapon, protection or pack equipped",UITheme.TEXT,380))
	left.add_child(UITheme.wrapped("Death or MIA forfeits carried gear. Stash and scrip stay here.",UITheme.DIM,380))

func _pick_zone(id: String) -> void:
	if not Raid.is_zone_active(id):
		return
	picked_zone = id
	(ops_box.get_parent().get_parent() as ScrollContainer).scroll_vertical = 0
	conditions = Raid.roll_conditions(Profile.raid_counter + 1, Profile.discoveries, id)
	_build_ops()

func _deploy() -> void:
	if Coop.active():
		if Coop.phase == "bunker" and Coop.leader == Coop.mine:
			Coop.request("launch")
		return
	var c := conditions
	if not Raid.is_zone_active(String(c.get("zone", ""))):
		return
	c.raid_no = Profile.begin_raid(c.zone)
	if c.raid_no<0:
		_say("Couldn’t save the departure. Check available storage and try again.")
		return
	Game.deploy(c)
