extends PanelContainer
const Art := preload("res://scripts/ui/armory_style.gd")
const Paint := preload("res://scripts/gunsmith/paint.gd")
var deck: HBoxContainer
var browser: VBoxContainer
var heading: Label
var identity: Label
var report: Button
var frame_button: Button
var view_controls: HBoxContainer
var side_view: Button
var bench_view: Button
var costs: HBoxContainer
var eyebrow: Label
const Order := preload("res://scripts/gunsmith/order.gd")
const Dressing := preload("res://scripts/gunsmith/dressing.gd")
var piece: BuildPiece
var leave: Callable
var order
var cap: Dictionary
var book: Dictionary
var guns := []
var references := []
var gun: ItemStack
var d := {}
var invalid_draft := false
var undo := []
var redo := []
var slot := ""
var tab := "Parts"
var search := LineEdit.new()
var queries := {}
var name_box := LineEdit.new()
var batch := SpinBox.new()
var budget := SpinBox.new()
var rows := VBoxContainer.new()
var tools := VBoxContainer.new()
var weapon_name: LineEdit
var submitted_name := ""
var summary := VBoxContainer.new()
var preview := preload("res://scripts/gunsmith/view.gd").new()
var real: Node3D
var display_key := ""
var warming := {}

var status := UITheme.label("",14,UITheme.WARN)
var price := UITheme.label("",17,UITheme.ACCENT)
var picker := OptionButton.new()
var category := OptionButton.new()
var remove_button: Button
var action := UITheme.button("Review order",_review)
var stars := false
var review := false
var relay_ticket := ""
var relay: Button
var quoting := false
var trial: ItemStack
var comparison: ItemStack
var selected := -1
var library := "presets"
var tabs := {}
var stock := {}
var shops := {}
var mounts := GridContainer.new()
var owned_only := false
var quick := false
var expanded := false
var choices := []
var undo_button: Button
var redo_button: Button
var prompt: ConfirmationDialog
var preferred: ItemStack
## Wardrobe range shortcut starts with the live build. Preserve any unfinished
## work order until the player returns to the normal editing tabs.
var committed_range := false

# Stream the first owned candidates while the player reads the browser.
# Keep references only for this open bench. The normal builder owns fitted scenes.
func _warm(item: ItemStack) -> void:
	if DisplayServer.get_name() == "headless" or warming.size() >= 4:
		return
	var part := WeaponParts.part_of(item)
	var path := WeaponModels.MODULE_DIR % [part.get("set",part.get("platform","")),part.model] + ".glb"
	if warming.has(path) or ResourceLoader.has_cached(path) or not ResourceLoader.exists(path):
		return
	if ResourceLoader.load_threaded_request(path,"PackedScene") == OK:
		warming[path] = null
		_collect(get_tree(),path,weakref(self))

static func _collect(tree: SceneTree,path: String,owner_ref: WeakRef) -> void:
	while ResourceLoader.load_threaded_get_status(path)==ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		await tree.process_frame
	var scene := ResourceLoader.load_threaded_get(path)
	var panel = owner_ref.get_ref()
	if panel:
		panel.warming[path] = scene

func setup(p: BuildPiece, close: Callable) -> void:
	piece = p
	leave = close
	order = Order.new(p.iid)
	cap = order.rules()
	book = Profile.gunsmith
	book.merge({"presets":[],"lists":[],"favorites":[],"drafts":{},"budget":0,"physical":false})
	Order.migrate_book(book)

func _row(parent) -> HBoxContainer:
	return Art.row(parent)

func _button(parent, title: String, cb: Callable) -> Button:
	return Art.button(parent,title,cb)

func _clear(parent) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func _ready() -> void:
	var main := Art.room(self,.365)
	var top := Art.header(main,"GUNSMITH")
	for title in ["Parts","Presets","Lists","Finish","Range"]:
		var b := Art.tab(top,title,_tab.bind(title))
		tabs[title] = b
		var level := int({"Range":2,"Finish":3}.get(title,1))
		if cap.tier < level:
			b.disabled = true
			b.text += "  L%d" % level
			b.tooltip_text = "Requires a level %d bench" % level
	Art.gap(top)
	undo_button = _button(top,"Undo",_history.bind(undo,redo))
	redo_button = _button(top,"Redo",_history.bind(redo,undo))
	_button(top,"Reset",_change.bind({}))
	_button(top,"Back",request_leave)
	guns = Order.weapons()
	var models := guns.map(func(g): return g.id)
	for id in ItemDB.items:
		if id not in models and ItemDB.weapon(id).has("slots"):
			var base := ItemStack.create(id)
			references.append(base)
			guns.append(base)
	if guns.is_empty():
		Art.label(main,"No modular weapons registered.")
		return
	var body := Art.row(main,26)
	body.size_flags_vertical = SIZE_EXPAND_FILL
	var stage := Art.column(body,7)
	stage.size_flags_horizontal = SIZE_EXPAND_FILL
	identity = Art.label(stage,"",14,Art.GOLD,true)
	var bar := Art.row(stage)
	picker.size_flags_horizontal = SIZE_EXPAND_FILL
	picker.fit_to_longest_item = false
	picker.clip_text = true
	picker.add_theme_font_size_override("font_size",27)
	picker.alignment = HORIZONTAL_ALIGNMENT_LEFT
	picker.add_theme_stylebox_override("normal",UITheme.surface(Color.TRANSPARENT,Art.GOLD,10,4))
	bar.add_child(picker)
	for s in guns:
		picker.add_item(_title(s))
	picker.item_selected.connect(_select)
	frame_button = _button(bar,"Close-up",preview.detail)
	view_controls = Art.row(bar)
	side_view = _button(view_controls,"Profile",preview.profile)
	_button(view_controls,"Frame",preview.reset_view)
	bench_view = _button(view_controls,"Bench view",_physical)
	bench_view.toggle_mode = true
	_button(view_controls,"Lamp",_lamp)
	var holder := Control.new()
	holder.size_flags_vertical = SIZE_EXPAND_FILL
	stage.add_child(holder)
	holder.add_child(preview)
	preview.clip_contents = true
	preview.rails.attach(preview)
	preview.rails.changed.connect(_position)
	preview.picked.connect(_pick_mount)
	stage.add_child(mounts)
	Art.rule(stage)
	deck = Art.row(stage,12)
	var side := Art.column(body,8)
	side.custom_minimum_size.x = 348
	eyebrow = Art.label(side,"",13,Art.GOLD,true)
	heading = Art.label(side,"",26)
	heading.clip_text = true
	Art.rule(side)
	browser = Art.column(side)
	browser.size_flags_vertical = SIZE_EXPAND_FILL
	browser.add_child(tools)
	search.placeholder_text = "Search"
	search.clear_button_enabled = true
	search.text_changed.connect(func(_t): _browse())
	browser.add_child(search)
	Art.scroll(browser,rows,348)
	browser.add_child(preview.rails)
	Art.scroll(side,summary,348).hide()
	Art.rule(main)
	status.clip_text = true
	status.add_theme_color_override("font_color",Art.SOFT)
	main.add_child(status)
	var bottom := Art.row(main,9)
	var limits := _button(bottom,"Order settings",func(): costs.visible = not costs.visible)
	limits.toggle_mode = true
	costs = Art.row(bottom)
	costs.hide()
	Art.label(costs,"Max spend",14,Art.SOFT)
	budget.max_value = 9999999
	budget.value = book.budget
	budget.tooltip_text = "Spending limit in scrip. Zero removes the limit."
	costs.add_child(budget)
	budget.value_changed.connect(_budget)
	if cap.tier >= 3:
		Art.label(costs,"Quantity",14,Art.SOFT)
		batch.min_value = 1
		costs.add_child(batch)
		batch.value_changed.connect(func(_n): _refresh())
	price.size_flags_horizontal = SIZE_EXPAND_FILL
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	price.clip_text = true
	bottom.add_child(price)
	relay = _button(bottom,"Quote deCay",_relay)
	Art.primary(action)
	bottom.add_child(action)
	Profile.changed.connect(_reload)
	Profile.loadout.changed.connect(_reload)
	for grid in Order.grids():
		grid.changed.connect(_reload)
	var initial := maxi(0, guns.find(preferred))
	picker.select(initial)
	_select(initial)
	picker.grab_focus()
	UITheme.Design.reveal(main)

func _pick_mount(key: String) -> void:
	if tab != "Parts" or review or quoting:
		return
	for i in category.item_count:
		if category.get_item_metadata(i) == key:
			_slot(i)
			return

func _show_report(on: bool, caption := "Build report") -> void:
	browser.visible = not on
	summary.get_parent().visible = on
	summary.get_parent().scroll_vertical = 0
	heading.text = caption if on else str(WeaponParts.LABEL.get(slot,slot)) if tab=="Parts" else tab
	eyebrow.text = "WORK ORDER" if on and caption != "Build report" else ("PERFORMANCE" if on else {"Parts":"COMPATIBLE PARTS","Presets":"WEAPON LIBRARY","Lists":"ACQUISITION","Finish":"APPEARANCE","Range":"SIMULATION"}.get(tab,""))
	if is_instance_valid(report):
		report.text = "Back to editor" if on else "Build report"

func _report() -> void:
	if review or quoting:
		_refresh()
	else:
		_show_report(browser.visible)

func request_leave() -> void:
	if is_instance_valid(prompt):
		prompt.popup_centered()
		return
	if not gun or d == Order.design(gun):
		leave.call()
		return
	prompt = ConfirmationDialog.new()
	add_child(prompt)
	prompt.title = "Unassembled changes"
	prompt.dialog_text = "Keep this draft for the next visit? Equipment stays unchanged."
	prompt.ok_button_text = "Keep draft"
	prompt.cancel_button_text = "Continue editing"
	prompt.add_button("Discard", false, "discard")
	prompt.confirmed.connect(leave)
	prompt.custom_action.connect(func(_key):
		book.drafts.erase(gun.id)
		leave.call())
	prompt.canceled.connect(func():
		prompt.queue_free()
		prompt = null)

var refresh_pending := false

func _reload() -> void:
	if is_inside_tree() and gun and not Order.busy and not refresh_pending:
		refresh_pending = true
		_refresh_inventory.call_deferred()

func _refresh_inventory() -> void:
	refresh_pending = false
	if is_inside_tree() and not is_queued_for_deletion():
		_refresh()

func _title(s: ItemStack) -> String:
	if s in references:
		return ItemDB.display_name(s.id)
	return ItemDB.display_name(s.id) + ("   /   "+s.custom_name if s.custom_name else "") + ("    #%d" % s.uid if guns.filter(func(g): return g.id == s.id).size()>1 else "")

func _select(i: int) -> void:
	gun = guns[i]
	undo.clear()
	redo.clear()
	comparison = null
	var draft = Order.design(gun) if committed_range else book.drafts.get(gun.id,Order.design(gun))
	invalid_draft = not draft is Dictionary or draft.get("id") != gun.id or not Order.preview_design(draft)
	d = Order.design(gun) if invalid_draft else draft.duplicate(true)
	slot = ""
	batch.max_value = guns.filter(func(g): return g.id == gun.id).size()
	batch.value = 1
	_tab("Parts")
	if committed_range:
		_tab("Range")

func _group() -> Array:
	var out := [gun]
	if cap.tier == 3:
		for g in guns:
			if g != gun and g.id == gun.id and out.size() < int(batch.value):
				out.append(g)
	return out

func _budget(n: float) -> void:
	book.budget = int(n)
	_refresh()

func _lamp() -> void:
	var tilts := [-.28,-.75,0.0]
	var angle: float = tilts[(tilts.find(book.get("tilt",-.28))+1)%tilts.size()]
	book.tilt = angle
	Sfx.play("relay_click",-16)
	var node := piece.find_child("TaskLamp",true,false)
	if node:
		node.create_tween().tween_property(node,"rotation:z",angle,.18)
	if preview.table:
		preview.table.find_child("TaskLamp",true,false).rotation.z = angle
		preview._refresh()
	else:
		_physical()

func _physical() -> void:
	book.physical = not book.physical
	_refresh()

func _change(next: Dictionary) -> void:
	undo.append(d)
	redo.clear()
	d = Order.design(gun) if next.is_empty() else next.duplicate(true)
	_refresh()

func _history(a: Array,b: Array) -> void:
	if not a.is_empty():
		b.append(d)
		d = a.pop_back()
		_refresh()

func _tab(t: String) -> void:
	if committed_range and tab == "Range" and t != "Range":
		committed_range = false
		_select(picker.selected)
		if t == "Parts":
			return
	queries[tab] = search.text
	tab = t
	for k in tabs:
		tabs[k].set_pressed_no_signal(k == tab)
	search.text = queries.get(tab,"")
	search.visible = tab in ["Parts","Presets","Lists"]
	if category.get_parent():
		category.get_parent().remove_child(category)
	if name_box.get_parent():
		name_box.get_parent().remove_child(name_box)
	_clear(tools)
	weapon_name = null
	if tab == "Parts":
		tools.add_child(category)
		category.hide()
		category.fit_to_longest_item = false
		category.add_theme_font_size_override("font_size",14)
		category.clip_text = true
		if not category.item_selected.is_connected(_slot):
			category.item_selected.connect(_slot)
		var row := _row(tools)
		remove_button = _button(row,"Remove",_remove)
		var owned := _button(row,"Owned",func():
			owned_only = not owned_only
			_browse())
		owned.toggle_mode = true
		owned.set_pressed_no_signal(owned_only)
		var fav := _button(row,"Favorites",_stars)
		fav.toggle_mode = true
		fav.set_pressed_no_signal(stars)
		for filter_button in row.get_children():
			filter_button.size_flags_horizontal = SIZE_EXPAND_FILL
	elif tab in ["Presets","Lists"]:
		library = "lists" if tab == "Lists" else "presets"
		selected = -1
		name_box.text = ""
		name_box.placeholder_text = "Name this design"
		name_box.max_length = 40
		tools.add_child(name_box)
		var row := _row(tools)
		_button(row,"Save",_save)
		_button(row,"Import",_import)
		_button(row,"Export",_export)
	elif tab == "Finish":
		weapon_name = LineEdit.new()
		submitted_name = ""
		weapon_name.placeholder_text = "Weapon name · Enter to apply"
		weapon_name.max_length = 32
		tools.add_child(weapon_name)
		weapon_name.text_submitted.connect(_rename_gun)
	if trial and preview.test != (tab == "Range"):
		preview.range_mode(tab == "Range")
	_refresh()

func _slot(i: int) -> void:
	slot = category.get_item_metadata(i)
	search.clear()
	rows.get_parent().scroll_vertical = 0
	_refresh()
	if i < mounts.get_child_count():
		mounts.get_child(i).grab_focus()

func _stars() -> void:
	stars = not stars
	_browse()

func _position(key: String, target: Array, signature: String) -> void:
	var copy := ItemStack.from_dict(trial.to_dict())
	var error := WeaponParts.Rails.move(copy,key,target,signature)
	if error!="":
		status.text = error
		return
	var next := d.duplicate(true)
	_set_positions(next,copy.rail_positions)
	_change(next)

func _set_positions(next: Dictionary, positions: Dictionary) -> void:
	if positions.is_empty():
		next.erase("rail_positions")
	else:
		next.rail_positions = positions

func _remove() -> void:
	var result := WeaponParts.evaluate(trial,slot,null,"remove")
	if result.code != "ok":
		status.text = result.message
		return
	var next := d.duplicate(true)
	Sfx.play("mag_out",-18)
	next.parts.erase(slot)
	next.finishes.erase(slot)
	var plan: Dictionary = result.plan
	_set_positions(next,plan.positions)
	for part in plan.out:
		var k: String = WeaponParts.part_of(part).slot
		next.parts.erase(k)
		next.finishes.erase(k)
	_change(next)

func _refresh() -> void:
	if not gun:
		return
	# Preserve typing across unrelated refreshes. Follow submitted names through history.
	if weapon_name and submitted_name != d.name:
		weapon_name.text = d.name
		submitted_name = d.name
	review = false
	quick = false
	choices.clear()
	if tab != "Parts" or (rows.get_child_count() and not rows.get_child(0).has_meta("part_id")):
		_clear(rows)
	_clear(mounts)
	_clear(deck)
	_show_report(false)
	undo_button.disabled = undo.is_empty()
	redo_button.disabled = redo.is_empty()
	relay_ticket = ""
	quoting = false
	relay.text = "Quote deCay"
	relay.tooltip_text = "Check delivered prices for missing parts without spending."
	action.show()
	action.text = "Review order"
	order.pending = ""
	if d != Order.design(gun):
		invalid_draft = false
		book.drafts[gun.id] = d.duplicate(true)
	elif not invalid_draft and not committed_range:
		book.drafts.erase(gun.id)
	var r: Dictionary = order.plan(_group(),d,book.budget,gun in references)
	if r.jobs.is_empty():
		status.text = r.error
		action.disabled = true
		trial = null
		_clear(rows)
		_clear(summary)
		category.clear()
		if tab == "Parts":
			remove_button.disabled = true
		preview.hide()
		preview.rails.hide()
		if is_instance_valid(real):
			real.free()
		price.text = ""
		return
	preview.show()
	trial = r.jobs[0].trial
	stock = Order.inventory()
	shops = Order.offers()
	var keys := WeaponParts.editor_slots(trial)
	# Built-in modules stay visible for inspection, with no removable options.
	var integrated := []
	if "optic" not in keys and not WeaponParts.integrated_optic(trial).is_empty():
		integrated.append("optic")
	if "muzzle" not in keys and trial.def().weapon.get("suppressed", false):
		integrated.append("muzzle")
	keys.append_array(integrated)
	if slot not in keys:
		slot = "optic" if "optic" in keys else (keys.front() if not keys.is_empty() else "")
	category.clear()
	for k in keys:
		var id: String = d.parts.get(k,"")
		var label := ItemDB.display_name(id) if id != "" else "Empty"
		category.add_item("%s   /   %s" % [WeaponParts.LABEL.get(k,k), "Integrated" if k in integrated else label])
		category.set_item_metadata(category.item_count-1,k)
	mounts.columns = clampi(ceili(keys.size()/2.0),4,6)
	mounts.visible = tab == "Parts"
	if mounts.visible:
		for i in keys.size():
			var k: String = keys[i]
			var chip := _button(mounts,WeaponParts.LABEL.get(k,k),_slot.bind(i))
			chip.size_flags_horizontal = SIZE_EXPAND_FILL
			chip.add_theme_stylebox_override("normal",UITheme.surface(Color.TRANSPARENT,Art.GOLD,3,4))
			chip.clip_text = true
			chip.add_theme_font_size_override("font_size",15)
			chip.toggle_mode = true
			chip.set_pressed_no_signal(k == slot)
			chip.tooltip_text = category.get_item_text(i)
			if k in integrated:
				chip.text += "  •"
			elif d.parts.has(k):
				chip.text += "  ✓"
			else:
				chip.add_theme_color_override("font_color",UITheme.DIM)
	category.select(keys.find(slot))
	category.tooltip_text = category.get_item_text(category.selected) if category.selected >= 0 else ""
	if tab == "Parts":
		remove_button.disabled = not trial.parts.has(slot)
		remove_button.tooltip_text = ""
		if trial.parts.has(slot):
			var removal := WeaponParts.evaluate(trial,slot,null,"remove")
			remove_button.disabled = removal.code != "ok"
			remove_button.tooltip_text = WeaponParts.returns_hint(trial,slot,null)
	identity.text = "REFERENCE" if gun in references else ("PREVIEW" if d != Order.design(gun) else "EQUIPPED" if Profile.loadout.get_slot("primary")==gun or Profile.loadout.get_slot("secondary")==gun else "OWNED")
	identity.text += "    /    WORKBENCH "+str(int(cap.tier))
	picker.tooltip_text = _title(gun) if gun in references else "%s   /   Item %d" % [ItemDB.display_name(gun.id),gun.uid]
	side_view.visible = not book.physical
	bench_view.set_pressed_no_signal(book.physical)
	view_controls.visible = tab != "Range"
	preview.mouse_default_cursor_shape = CURSOR_CROSS if tab == "Range" else CURSOR_DRAG
	frame_button.visible = tab == "Parts" and not book.physical
	_show_report(false)
	preview.present(trial,slot if tab == "Parts" and slot not in integrated else "",book.physical,cap.tier)
	if preview.table:
		preview.table.find_child("TaskLamp",true,false).rotation.z = book.get("tilt",-.28)
	frame_button.disabled = not preview.can_detail()
	# A quote or tab change does not change the gun on the bunker stand.
	var key := trial.id + "/" + ItemIcons.preview_key(trial)
	if not is_instance_valid(real) or key != display_key:
		if is_instance_valid(real):
			real.hide()
			real.queue_free()
		real = Dressing.stand(trial)
		piece.add_child(real)
		display_key = key
	status.text = r.error if r.error != "" else "Design only    /    " + _title(gun)
	var balance := "%d left" % r.balance if r.balance >= 0 else "%d short" % -r.balance
	price.text = ("%d scrip   ·   %s" % [r.total,balance]) if r.total else ("No charge" if d != Order.design(gun) and r.error == "" else "")
	if book.budget:
		price.text = "Limit %d   /   " % book.budget + price.text
	price.tooltip_text = "Parts cost %d. Service fee %d%%. Balance after assembly %d." % [r.subtotal,cap.fee,r.balance]
	var dirty := d != Order.design(gun)
	action.disabled = gun in references or r.error != "" or (not dirty and r.jobs.size() == 1)
	if r.error == "" and gun not in references:
		status.text = "Preview only" if dirty else "Select a part on the weapon or choose a mount."
		# Only take the short path for a single free swap. Preserve reviewed
		# condition, batch, dependency and purchase confirmations.
		var live := Order.design(gun)
		quick = (dirty and r.jobs.size() == 1 and r.total == 0 and r.take.size() == 1
			and r.back.size() <= 1 and not Order.Optic.is_ar(r.take[0][1].id)
			and d.name == live.name and d.paint == live.paint and d.finishes == live.finishes)
		if quick:
			order.pending = r.ticket
			action.text = "Apply owned part"
		elif r.total > 0:
			action.text = "Review   %d" % r.total
		else:
			action.text = "Review assembly"
	if dirty and not r.back.is_empty():
		status.text += "   /   Return " + ", ".join(r.back.map(func(p): return ItemDB.display_name(p.id)))
	if gun in references:
		status.text = "Reference only    /    Acquire this weapon before assembly. Estimate assumes factory parts."
	if invalid_draft:
		status.text = "Saved draft no longer fits. Editing this weapon replaces that draft."
	action.tooltip_text = status.text
	_clear(summary)
	_stats(comparison if comparison else gun,trial)
	report = _button(deck,"Build report",_report)
	report.size_flags_vertical = SIZE_SHRINK_CENTER
	if dirty:
		summary.add_child(UITheme.label("CHANGES",14,UITheme.ACCENT))
		for line in r.lines:
			if not line.contains("/   Installed"):
				summary.add_child(UITheme.wrapped(line,UITheme.TEXT,205))
	elif tab == "Parts":
		summary.add_child(UITheme.wrapped(category.tooltip_text,UITheme.TEXT,205))
		summary.add_child(UITheme.wrapped("✓ Fitted    • Integrated\nDrag to rotate. Right drag to pan. Scroll to zoom or double-click to frame.",UITheme.DIM,205))
	_browse()

const STAT_NAMES := {"ads_time":"Aim time (s)","recoil_v":"Vertical recoil","recoil_h":"Side kick","spread_hip":"Hip spread",
	"rpm":"Rounds/min","weight":"Weight (kg)","aim_drain":"Aim effort","handling":"Handling","range":"Range factor"}
const STAT_HELP := {"ads_time":"Time to raise sights in seconds","recoil_v":"Vertical recoil","recoil_h":"Horizontal recoil",
	"aim_drain":"Stamina drain while aiming","spread_hip":"Spread when firing from the hip","rpm":"Cyclic rate in rounds per minute"}

func _stats(a: ItemStack,b: ItemStack) -> void:
	summary.add_child(UITheme.label("REFERENCE  →  DESIGN" if comparison else "CURRENT  →  DESIGN",14,UITheme.ACCENT))
	var old := WeaponParts.effective(a)
	var now := WeaponParts.effective(b)
	var changed := comparison != null or d != Order.design(gun)
	var metrics := []
	var fallback := []
	for key in ["ads_time","recoil_v","recoil_h","handling","spread_hip","sway","range","rpm","damage","noise","stability","aim_drain","heat","flash","weight"]:
		if not now.has(key) and key != "weight":
			continue
		var x := a.total_weight() if key == "weight" else float(old.get(key,0))
		var y := b.total_weight() if key == "weight" else float(now[key])
		var metric := [STAT_NAMES.get(key,key.capitalize()),"%.2f" % x,"%.2f" % y]
		var benefit := (y-x)*(1. if key in ["handling","range","rpm","damage","stability"] else -1.)
		if not is_equal_approx(x,y):
			metric.append(benefit)
			metrics.append(metric)
		elif key in ["ads_time","handling","weight","range","recoil_v"]:
			fallback.append(metric)
		if a and b and not expanded and is_equal_approx(x,y) and changed:
			continue
		var row := _row(summary)
		var label := UITheme.label(STAT_NAMES.get(key,key.capitalize()),15,UITheme.DIM)
		label.tooltip_text = STAT_HELP.get(key,label.text)
		label.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(label)
		row.add_child(UITheme.label("%.2f  →  %.2f" % [x,y],15,UITheme.TEXT if is_equal_approx(x,y) else UITheme.ACCENT))
	for metric in (metrics+fallback).slice(0,4):
		Art.metric(deck,metric[0],metric[1],metric[2],metric[3] if metric.size()>3 else 0.)
	if changed:
		_button(summary,"Changed only" if expanded else "Show all stats",func():
			expanded = not expanded
			_refresh()
			_show_report(true))
	if comparison:
		_button(summary,"Clear comparison",_compare.bind(null))

func _lines(r: Dictionary) -> void:
	Art.label(summary,"ASSEMBLY   ×   %d" % r.jobs.size(),14,Art.GOLD,true)
	for j in r.jobs:
		summary.add_child(UITheme.wrapped(_title(j.gun),UITheme.DIM,195))
	for line in r.lines:
		if not line.ends_with("/   Installed"):
			summary.add_child(UITheme.wrapped(line,UITheme.TEXT,280))
	if not quoting:
		for job in r.jobs:
			if job.trial.finish != job.gun.finish:
				Art.label(summary,"Coat   /   "+(job.trial.finish.capitalize() if job.trial.finish else "Factory"))
			if job.trial.custom_name != job.gun.custom_name:
				Art.label(summary,"Name   /   "+job.trial.custom_name).clip_text = true
			for k in job.trial.parts:
				var part: ItemStack = job.trial.parts[k]
				var original: ItemStack = job.parts[k]
				if original.finish != part.finish:
					Art.label(summary,WeaponParts.LABEL[k]+"   /   "+(part.finish.capitalize() if part.finish else "Factory"))
		Art.rule(summary)
		for entry in [["Parts",r.subtotal],["Service",r.fee],["Total",r.total],["Balance after",r.balance]]:
			var line := Art.row(summary)
			Art.label(line,entry[0],17,Art.SOFT)
			Art.gap(line)
			Art.label(line,"%d scrip" % entry[1],17,Art.GOLD if entry[0]=="Total" else Art.WHITE)

func _review() -> void:
	if gun in references:
		return
	if review or quick:
		var why: String = order.confirm(_group(),d,book.budget)
		if why == "":
			Sfx.ui("ui_buy")
			undo.clear()
			redo.clear()
			book.drafts.erase(gun.id)
			d = Order.design(gun)
			for i in guns.size():
				picker.set_item_text(i,_title(guns[i]))
		_refresh()
		status.text = "Assembly complete" if why == "" else why
		return
	var r: Dictionary = order.review(_group(),d,book.budget)
	summary.get_parent().scroll_vertical = 0
	_clear(summary)
	_lines(r)
	review = r.error == ""
	_show_report(true,"Review assembly")
	status.text = r.error if not review else "Review the changes before confirming."
	action.text = ("Pay %d scrip" % r.total if r.total else "Assemble") if review else "Review order"

func _browse() -> void:
	if tab != "Parts" or not trial:
		_clear(rows)
	if not trial:
		return
	if tab == "Parts":
		_parts()
	elif tab in ["Presets","Lists"]:
		_presets()
	elif tab == "Finish":
		Art.label(rows,"WEAPON COAT",14,Art.SOFT,true)
		var paint_grid := GridContainer.new()
		paint_grid.columns = 2
		rows.add_child(paint_grid)
		for paint in Order.PAINT:
			Art.swatch(paint_grid,paint.capitalize() if paint else "Factory",Color(Paint.COLORS.get(paint,"44484b")),paint==d.paint,_paint.bind(paint),1 if paint in ["woodland","worn"] else 0)
		Art.rule(rows)
		Art.label(rows,"COMPONENT FINISH",14,Art.SOFT,true)
		var available := false
		for k in trial.parts:
			var choices: Array = WeaponParts.part_of(trial.parts[k]).get("finishes",[])
			if not choices.is_empty():
				available = true
				var part: ItemStack = trial.parts[k]
				var b := _button(rows,"%s   /   %s" % [WeaponParts.LABEL.get(k,k),"Factory" if not part.finish else part.finish.capitalize()],_finish.bind(k,[""]+choices))
				b.icon = ItemIcons.for_stack(part)
				b.add_theme_constant_override("icon_max_width",62)
				b.tooltip_text = "Cycle available finishes for "+ItemDB.display_name(part.id)
		if not available:
			rows.add_child(UITheme.wrapped("No fitted components accept a separate finish.",Art.SOFT,295))
	else:
		var counter := Art.label(rows,preview.readout(),18,Art.WHITE,true)
		preview.target_changed.connect(counter.set_text)
		Art.rule(rows)
		rows.add_child(UITheme.wrapped("Hold left to fire and right to aim. This isolated handling test uses no ammunition and awards no loot or experience.",UITheme.TEXT,245))
		_button(rows,"Clear target",preview.range_mode.bind(true))

func _parts() -> void:
	# Cache only for this immutable trial. Search and favorites need no new
	# validation or rail solves. Commit always checks the live order again.
	if choices.is_empty():
		var available := []
		var hints := {}
		for id in WeaponParts.compatible_ids(trial,slot,hints):
			var part := ItemStack.create(id)
			if stock.has(id):
				_warm(part)
			var entry := [part,hints[id],Order.source(id,stock,shops)]
			if stock.has(id) or gun not in references and gun.parts.get(slot) and gun.parts[slot].id == id:
				choices.append(entry)
			else:
				available.append(entry)
		choices.append_array(available)
	# Keep matching controls (including their thumbnail textures and focus)
	# across searches and draft edits. Rebuild rows whose visible state changed.
	var previous := {}
	for child in rows.get_children():
		previous[child.get_meta("part_id","")] = child
	var index := 0
	for entry in choices:
		var item: ItemStack = entry[0]
		var id := item.id
		if stars and id not in book.favorites:
			continue
		if search.text != "" and not ItemDB.display_name(id).to_lower().contains(search.text.to_lower()):
			continue
		var installed: bool = gun not in references and gun.parts.has(slot) and gun.parts[slot].id == id
		if owned_only and not installed and not stock.has(id):
			continue
		var label: String = "Installed" if installed else entry[2]
		if Order.Optic.is_ar(id) and (installed or label == "Owned"):
			label += " · " + Order.condition(gun.parts[slot] if installed else stock[id][0][1])
		if d.parts.get(slot) == id and not installed:
			label = "Preview   /   " + label
		var hint: String = entry[1]
		if hint != "":
			label += "\n" + hint
		var row: HBoxContainer = previous.get(id)
		var selected: bool = d.parts.get(slot) == id
		if row and row.get_meta("state") == [label,selected]:
			previous.erase(id)
		else:
			row = _row(rows)
			row.set_meta("part_id",id)
			row.set_meta("state",[label,selected])
			var choice := Art.item_button(row,item,ItemDB.display_name(id),label,_choose_row.bind(row,item,slot),selected,76)
			if d.parts.get(slot) == id:
				choice.toggled.connect(func(_on): choice.set_pressed_no_signal(true))
			var favorite := _button(row,"",_favorite.bind(id))
			favorite.add_theme_font_override("font",UITheme.font())
		row.set_meta("trial",trial)
		if row.get_index() != index:
			rows.move_child(row,index)
		index += 1
		var star := row.get_child(1) as Button
		star.text = "★" if id in book.favorites else "☆"
		star.tooltip_text = "Remove favorite" if id in book.favorites else "Favorite"
		star.add_theme_color_override("font_color",Art.GOLD if id in book.favorites else Art.SOFT)
	for child in previous.values():
		rows.remove_child(child)
		child.queue_free()
	if rows.get_child_count() == 0:
		var text := WeaponParts.empty_hint(trial,slot) if choices.is_empty() else "No matches for these filters."
		rows.add_child(UITheme.wrapped(text,UITheme.DIM,245))

func _choose_row(row: HBoxContainer, part: ItemStack, key: String) -> void:
	if row.get_parent() == rows:
		_fit(part,key,row.get_meta("trial"))

func _fit(part: ItemStack, expected_slot := "", expected_trial: ItemStack = null) -> void:
	if expected_trial and (trial != expected_trial or slot != expected_slot):
		status.text = "Design changed. Select the part again."
		return
	var result := WeaponParts.evaluate(trial,slot,part)
	if result.code != "ok":
		status.text = result.message
		return
	if d.parts.get(slot) == part.id:
		return
	var next := d.duplicate(true)
	Sfx.play("relay_click",-13)
	var plan: Dictionary = result.plan
	_set_positions(next,plan.positions)
	for removed in plan.out:
		var lost: String = WeaponParts.part_of(removed).slot
		next.parts.erase(lost)
		next.finishes.erase(lost)
	next.parts[slot] = part.id
	next.finishes.erase(slot)
	_change(next)
	if expected_trial and tab == "Parts":
		for row in rows.get_children():
			if row is HBoxContainer and row.get_meta("part_id","") == part.id:
				row.get_child(0).grab_focus()
				break

func _favorite(id: String) -> void:
	if id in book.favorites:
		book.favorites.erase(id)
	else:
		book.favorites.append(id)
	_browse()

func _paint(key: String) -> void:
	var next := d.duplicate(true)
	next.paint = key
	_change(next)

func _rename_gun(value: String) -> void:
	var next := d.duplicate(true)
	next.name = value.strip_edges().left(32)
	_change(next)

func _finish(k: String,choices: Array) -> void:
	var next := d.duplicate(true)
	next.finishes[k] = choices[(choices.find(trial.parts[k].finish)+1)%choices.size()]
	_change(next)

func _exit_tree() -> void:
	if is_instance_valid(real):
		real.queue_free()
	if not gun:
		mounts.free()
		preview.vp.free()
		preview.pivot.free()
		preview.camera.free()
		for unused in [search,budget,rows,tools,summary,preview,status,price,action]:
			unused.free()
	if not batch.get_parent():
		batch.free()
	if not category.get_parent():
		category.free()
	if not name_box.get_parent():
		name_box.free()
	if Coop.authority() and not Profile.save():
		push_warning("Gunsmith preferences could not be saved")


func _presets() -> void:
	# Kit recipes are read-only here. Loading still uses the regular draft,
	# dependency checks and purchase review for this specific weapon.
	if library == "presets" and Profile.wardrobe.get("recipes") is Array:
		for kit in Profile.wardrobe.recipes:
			if not kit is Dictionary or not kit.get("title") is String or not kit.get("weapons") is Dictionary:
				continue
			if search.text != "" and not kit.title.to_lower().contains(search.text.to_lower()):
				continue
			for data in kit.weapons.values():
				if Order.valid(data) and data.id == gun.id:
					var load_kit := _button(rows,"Preview kit   /   "+kit.title,_load.bind(data))
					load_kit.clip_text = true
					load_kit.tooltip_text = load_kit.text
	for i in book[library].size():
		var e = book[library][i]
		if not e is Dictionary or not e.get("title") is String or not Order.valid(e.get("design")):
			rows.add_child(UITheme.wrapped("Invalid saved design.",UITheme.WARN,240))
			continue
		if search.text != "" and not e.title.to_lower().contains(search.text.to_lower()):
			continue
		var data: Dictionary = e.design
		var host := Order.preview_design(data)
		var need := []
		if host:
			for k in data.parts:
				var id: String = data.parts[k]
				if stock.get(id,[]).is_empty() and not guns.any(func(g): return g not in references and g.id == data.id and g.parts.has(k) and g.parts[k].id == id):
					need.append(ItemDB.display_name(id)+" · "+Order.source(id,stock,shops))
		if host and WeaponParts.moddable(host):
			var detail := "%s   /   %d parts" % [ItemDB.display_name(data.id),data.parts.size()]
			Art.item_button(rows,host,e.title,detail,_pick.bind(i),selected==i,114)
		else:
			_button(rows,e.title+"\n"+data.id,_pick.bind(i)).clip_text = true
		if not host:
			rows.add_child(UITheme.wrapped("Missing or incompatible parts.",UITheme.WARN,240))
		elif library == "lists":
			rows.add_child(UITheme.wrapped("\n".join(need) if not need.is_empty() else "All available parts owned",UITheme.DIM,240))
		if selected == i:
			var row := _row(rows)
			var cannot_load := host == null
			if host and data.id != gun.id:
				rows.add_child(UITheme.wrapped("Compare requires the same weapon model.",UITheme.DIM,240))
			_button(row,"Load",_load.bind(data)).disabled = cannot_load
			_button(row,"Compare",_compare.bind(host)).disabled = cannot_load or data.id != gun.id
			_button(row,"Copy",_copy.bind(e))
			row = _row(rows)
			_button(row,"Rename",_rename)
			_button(row,"Delete",_delete)

func _pick(i: int) -> void:
	selected = i
	name_box.text = book[library][i].title
	_browse()

func _load(data: Dictionary) -> void:
	if not Order.preview_design(data):
		status.text = "Missing or incompatible parts."
		return
	data = Order.migrate_design(data)
	if data.id != gun.id:
		for i in guns.size():
			if guns[i].id == data.id:
				picker.select(i)
				_select(i)
				break
	_change(data)
	if tab != "Parts":
		_tab("Parts")

func _compare(host: ItemStack) -> void:
	comparison = host
	_refresh()

func _rename() -> void:
	if name_box.text.strip_edges() != "":
		book[library][selected].title = name_box.text.strip_edges()
	_browse()

func _delete() -> void:
	book[library].remove_at(selected)
	selected = -1
	_browse()

func _save() -> void:
	_copy({"title":name_box.text.strip_edges(),"design":d},false)

func _copy(entry: Dictionary, duplicate := true) -> void:
	if library == "presets" and cap.limit > 0 and book.presets.size() >= cap.limit:
		status.text = "Preset limit reached"
		return
	var e := entry.duplicate(true)
	if e.title == "":
		e.title = ItemDB.display_name(e.design.id)
	if duplicate:
		e.title += " copy"
	book[library].append(e)
	search.clear()
	_pick(book[library].size()-1)

func _export() -> void:
	var e: Dictionary = book[library][selected] if selected >= 0 else {"title":name_box.text,"design":d}
	DisplayServer.clipboard_set(JSON.stringify({"version":1,"title":e.title,"design":e.design}))
	status.text = "Design copied to clipboard"

func _import() -> void:
	var raw := DisplayServer.clipboard_get()
	var e = JSON.parse_string(raw) if raw.length() < 8192 else null
	if not e is Dictionary or e.get("version") != 1 or not Order.preview_design(e.get("design")) or not e.get("title") is String:
		status.text = "Invalid clipboard design"
		return
	_copy({"title":e.title.left(40),"design":Order.migrate_design(e.design)},false)

func _relay() -> void:
	if quoting:
		_refresh()
		return
	quoting = true
	_show_report(true,"Delivery quote")
	review = false
	order.pending = ""
	action.hide()
	relay.text = "Back to bench"
	relay.tooltip_text = "Close the quote without paying."
	price.text = "deCay"
	summary.get_parent().scroll_vertical = 0
	_clear(summary)
	summary.add_child(UITheme.label("deCay   /   Parts",17,UITheme.ACCENT))
	var why := DeCay.build_blocker(gun)
	if gun in references or _group().size() != 1:
		why = "Select one owned weapon to order parts."
	if why != "":
		_relay_error(why)
		return
	var quote: Dictionary = order.plan([gun],d,book.budget,false,true)
	why = quote.error
	if why == "":
		why = DeCay.build_blocker(gun,quote.lots.size())
	if why == "" and quote.lots.is_empty():
		why = "No parts to buy. Use Review order for local assembly."
	if why != "":
		_relay_error(why)
		_lines(quote)
		return
	relay_ticket = quote.ticket
	price.text = "deCay   /   $%d delivered   ·   $%d left" % [quote.total,quote.balance]
	status.text = "Auto-assembly after delivery. Keep the weapon unchanged and leave parcels in Deliveries."
	summary.add_child(UITheme.wrapped("Parts (%d) · $%d\nFreight · $%d\nBalance after · $%d\nLast delivery · ~%d min" % [
		quote.lots.size(),quote.total-quote.freight,quote.freight,quote.balance,quote.last_eta],UITheme.TEXT,195))
	_button(summary,"Buy · $%d delivered" % quote.total,_buy_parts.bind(quote))
	_lines(quote)

func _relay_error(why: String) -> void:
	status.text = why
	summary.add_child(UITheme.wrapped(why,UITheme.WARN,195))

func _buy_parts(quote: Dictionary) -> void:
	if relay_ticket == "" or relay_ticket != quote.ticket:
		return
	relay_ticket = ""
	var result := DeCay.order_build(order,gun,d,quote,book.budget)
	_refresh()
	status.text = result
