extends PanelContainer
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
var summary := VBoxContainer.new()
var preview := preload("res://scripts/gunsmith/view.gd").new()
var real: Node3D
var status := UITheme.label("",14,UITheme.WARN)
var price := UITheme.label("",17,UITheme.ACCENT)
var picker := OptionButton.new()
var category := OptionButton.new()
var action := UITheme.button("Review order",_review)
var stars := false
var only_fit := false
var review := false
var relay_ticket := ""
var trial: ItemStack
var comparison: ItemStack
var selected := -1
var library := "presets"
var tabs := {}
var stock := {}
var shops := {}

func setup(p: BuildPiece, close: Callable) -> void:
	piece = p
	leave = close
	order = Order.new(p.iid)
	cap = order.rules()
	book = Profile.gunsmith
	book.merge({"presets":[],"lists":[],"favorites":[],"drafts":{},"budget":0,"physical":false})

func _row(parent) -> HBoxContainer:
	var h := HBoxContainer.new()
	parent.add_child(h)
	return h

func _button(parent, title: String, cb: Callable) -> Button:
	var b := UITheme.button(title,cb)
	b.add_theme_font_size_override("font_size",14)
	parent.add_child(b)
	return b

func _scroll(parent, content: Control, width: int) -> void:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.x = width
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	parent.add_child(scroll)
	content.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(content)

func _clear(parent) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_theme_stylebox_override("panel",UITheme.surface(Color("111918fa"),Color("846548"),16,14))
	var main := VBoxContainer.new()
	add_child(main)
	var top := _row(main)
	top.add_child(UITheme.label("BUNKER    /    GUNSMITH     %02d" % int(cap.tier),19,UITheme.Design.RUST))
	picker.size_flags_horizontal = SIZE_EXPAND_FILL
	picker.fit_to_longest_item = false
	picker.clip_text = true
	top.add_child(picker)
	_button(top,"Leave",leave)
	guns = Order.weapons()
	var models := guns.map(func(g): return g.id)
	for id in ItemDB.items:
		if id not in models and ItemDB.weapon(id).has("slots"):
			var base := ItemStack.create(id)
			references.append(base)
			guns.append(base)
	if guns.is_empty():
		main.add_child(UITheme.label("No modular weapons registered."))
		return
	for s in guns:
		picker.add_item(_title(s))
	picker.item_selected.connect(_select)
	var bar := _row(main)
	for title in ["Parts","Presets","Lists","Finish","Range"]:
		var b := _button(bar,title,_tab.bind(title))
		b.toggle_mode = true
		tabs[title] = b
		if title == "Range" and cap.tier < 2 or title == "Finish" and cap.tier < 3:
			b.disabled = true
			b.text += "  L2" if title == "Range" else "  L3"
	_button(bar,"Undo",_history.bind(undo,redo))
	_button(bar,"Redo",_history.bind(redo,undo))
	_button(bar,"Reset",_change.bind({}))
	_button(bar,"Bench / studio",_physical)
	_button(bar,"Lamp",_lamp)
	var body := _row(main)
	body.size_flags_vertical = SIZE_EXPAND_FILL
	var left := VBoxContainer.new()
	body.add_child(left)
	left.add_child(tools)
	search.placeholder_text = "Search"
	search.clear_button_enabled = true
	search.text_changed.connect(func(_t): _browse())
	left.add_child(search)
	_scroll(left,rows,281)
	var center := PanelContainer.new()
	center.add_theme_stylebox_override("panel",UITheme.surface(Color("202c2b"),Color("42504a"),2,2))
	center.size_flags_horizontal = SIZE_EXPAND_FILL
	body.add_child(center)
	center.add_child(preview)
	preview.rails.attach(preview)
	preview.rails.changed.connect(_position)
	left.add_child(preview.rails)
	left.move_child(preview.rails,1)
	preview.clip_contents = true
	preview.tooltip_text = "Drag to turn   /   Right drag to pan   /   Wheel to zoom   /   Double-click to frame"
	_scroll(body,summary,235)
	status.clip_text = true
	main.add_child(status)
	var bottom := _row(main)
	bottom.add_child(UITheme.label("Budget",14))
	budget.max_value = 9999999
	budget.value = book.budget
	budget.tooltip_text = "Zero removes the spending limit"
	bottom.add_child(budget)
	budget.value_changed.connect(_budget)
	if cap.tier >= 3:
		bottom.add_child(UITheme.label("Batch",14))
		batch.min_value = 1
		bottom.add_child(batch)
		batch.value_changed.connect(func(_n): _refresh())
	price.size_flags_horizontal = SIZE_EXPAND_FILL
	price.clip_text = true
	bottom.add_child(price)
	if not Profile.decay.is_empty() and DeCay.allowed():
		_button(bottom,"deCay",_relay)
	bottom.add_child(action)
	Profile.changed.connect(_reload)
	Profile.loadout.changed.connect(_reload)
	for grid in Order.grids():
		grid.changed.connect(_reload)
	_select(0)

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
		return ItemDB.display_name(s.id)+"   /   Reference only"
	return "%s   /   %s   #%d" % [ItemDB.display_name(s.id),s.custom_name,s.uid]

func _select(i: int) -> void:
	gun = guns[i]
	undo.clear()
	redo.clear()
	comparison = null
	d = book.drafts.get(gun.id,Order.design(gun)).duplicate(true)
	if not Order.valid(d):
		d = Order.design(gun)
	slot = ""
	batch.max_value = guns.filter(func(g): return g.id == gun.id).size()
	batch.value = 1
	_tab("Parts")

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
	if tab == "Parts":
		tools.add_child(category)
		category.fit_to_longest_item = false
		category.add_theme_font_size_override("font_size",14)
		category.clip_text = true
		if not category.item_selected.is_connected(_slot):
			category.item_selected.connect(_slot)
		var row := _row(tools)
		_button(row,"Remove",_remove)
		var fav := _button(row,"Favorites",_stars)
		fav.toggle_mode = true
		fav.set_pressed_no_signal(stars)
		var fits := _button(row,"Fits",_filter_fit)
		fits.toggle_mode = true
		fits.set_pressed_no_signal(only_fit)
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
		var field := LineEdit.new()
		field.placeholder_text = "Weapon name · Enter to apply"
		field.max_length = 32
		field.text = d.name
		tools.add_child(field)
		field.text_submitted.connect(_rename_gun)
	if trial:
		preview.range_mode(tab == "Range")
	_refresh()

func _slot(i: int) -> void:
	slot = category.get_item_metadata(i)
	_refresh()

func _filter_fit() -> void:
	only_fit = not only_fit
	_browse()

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
	var next := d.duplicate(true)
	Sfx.play("mag_out",-18)
	next.parts.erase(slot)
	next.finishes.erase(slot)
	var plan := WeaponParts._plan(trial,slot,null)
	_set_positions(next,plan.positions)
	for part in plan.out:
		var k: String = WeaponParts.part_of(part).slot
		next.parts.erase(k)
		next.finishes.erase(k)
	_change(next)

func _refresh() -> void:
	if not gun:
		return
	review = false
	relay_ticket = ""
	action.text = "Review order"
	order.pending = ""
	if d == Order.design(gun):
		book.drafts.erase(gun.id)
	else:
		book.drafts[gun.id] = d.duplicate(true)
	var r: Dictionary = order.plan(_group(),d,book.budget,gun in references)
	if r.jobs.is_empty():
		status.text = r.error
		action.disabled = true
		return
	trial = r.jobs[0].trial
	stock = Order.inventory()
	shops = Order.offers()
	var keys := WeaponParts.slots(trial)
	for k in d.parts:
		if k not in keys:
			keys.append(k)
	for id in ItemDB.items:
		var part: Dictionary = ItemDB.items[id].get("part",{})
		if part.has("slot") and part.slot not in keys:
			keys.append(part.slot)
	if slot not in keys:
		slot = "optic" if "optic" in keys else keys.front()
	category.clear()
	for k in keys:
		var id: String = d.parts.get(k,"")
		category.add_item("%s   /   %s" % [WeaponParts.LABEL.get(k,k),ItemDB.display_name(id) if id != "" else "Empty"])
		category.set_item_metadata(category.item_count-1,k)
	category.select(keys.find(slot))
	category.tooltip_text = category.get_item_text(category.selected)
	preview.present(trial,slot if tab == "Parts" else "",book.physical,cap.tier)
	if is_instance_valid(real):
		real.free()
	real = Dressing.stand(trial)
	piece.add_child(real)
	status.text = r.error if r.error != "" else "Design only    /    " + _title(gun)
	price.text = "Parts %d    +    Fee %d (%d%%)    /    %d scrip    ·    %d left" % [r.subtotal,r.fee,cap.fee,r.total,r.balance]
	action.disabled = gun in references
	if action.disabled:
		status.text = "Reference only    /    Acquire this weapon before assembly. Estimate assumes factory parts."
	_clear(summary)
	_stats(comparison if comparison else gun,trial)
	_lines(r)
	_browse()

const STAT_NAMES := {"ads_time":"Aim, s","recoil_v":"Rise","recoil_h":"Side kick","spread_hip":"Hip spread",
	"rpm":"Rounds/min","weight":"Mass, kg","aim_drain":"Aim effort"}
const STAT_HELP := {"ads_time":"Time to raise sights in seconds","recoil_v":"Vertical recoil","recoil_h":"Horizontal recoil",
	"aim_drain":"Stamina drain while aiming","spread_hip":"Spread when firing from the hip","rpm":"Cyclic rate in rounds per minute"}

func _stats(a: ItemStack,b: ItemStack) -> void:
	summary.add_child(UITheme.label("REFERENCE  →  DESIGN" if comparison else "CURRENT  →  DESIGN",14,UITheme.ACCENT))
	var old := WeaponParts.effective(a)
	var now := WeaponParts.effective(b)
	for key in ["ads_time","recoil_v","recoil_h","handling","spread_hip","sway","range","rpm","damage","noise","stability","aim_drain","heat","flash","weight"]:
		if not now.has(key) and key != "weight":
			continue
		var x := a.total_weight() if key == "weight" else float(old.get(key,0))
		var y := b.total_weight() if key == "weight" else float(now[key])
		var row := _row(summary)
		var label := UITheme.label(STAT_NAMES.get(key,key.capitalize()),13,UITheme.DIM)
		label.tooltip_text = STAT_HELP.get(key,label.text)
		label.size_flags_horizontal = SIZE_EXPAND_FILL
		row.add_child(label)
		row.add_child(UITheme.label("%.2f  →  %.2f" % [x,y],13,UITheme.TEXT if is_equal_approx(x,y) else UITheme.ACCENT))
	if comparison:
		_button(summary,"Clear comparison",_compare.bind(null))

func _lines(r: Dictionary) -> void:
	summary.add_child(UITheme.label("ORDER    /    %d" % r.jobs.size(),14,UITheme.ACCENT))
	for j in r.jobs:
		summary.add_child(UITheme.wrapped(_title(j.gun),UITheme.DIM,195))
	for line in r.lines:
		summary.add_child(UITheme.wrapped(line,UITheme.TEXT,195))

func _review() -> void:
	if gun in references:
		return
	if review:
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
	status.text = r.error if not review else "Confirm assembly for %d weapon(s)    /    Balance after order   %d" % [r.jobs.size(),r.balance]
	action.text = "Confirm   %d" % r.total if review else "Review order"

func _browse() -> void:
	_clear(rows)
	if not trial:
		return
	if tab == "Parts":
		_parts()
	elif tab in ["Presets","Lists"]:
		_presets()
	elif tab == "Finish":
		for paint in Order.PAINT:
			_button(rows,paint.capitalize() if paint != "" else "Factory",_paint.bind(paint))
		for k in trial.parts:
			var choices: Array = WeaponParts.part_of(trial.parts[k]).get("finishes",[])
			if not choices.is_empty():
				_button(rows,"%s   /   %s" % [k,trial.parts[k].finish],_finish.bind(k,[""]+choices))
	else:
		rows.add_child(UITheme.label("SIMULATION    /    TEMPORARY",15,UITheme.ACCENT))
		rows.add_child(UITheme.wrapped("Hold left to fire and right to aim. This isolated handling test uses no ammunition and awards no loot or experience.",UITheme.TEXT,245))
		_button(rows,"Clear target",preview.range_mode.bind(true))

func _parts() -> void:
	var candidates := []
	for id in ItemDB.items:
		var p: Dictionary = ItemDB.items[id].get("part",{})
		if p.get("slot") != slot or stars and id not in book.favorites:
			continue
		if search.text != "" and not ItemDB.display_name(id).to_lower().contains(search.text.to_lower()):
			continue
		if WeaponParts.matches_host(gun.def().weapon,p):
			candidates.push_front(id)
		else:
			candidates.append(id)
	for id in candidates:
		var item := ItemStack.create(id)
		var why := WeaponParts.refusal(trial,item)
		if only_fit and why != "":
			continue
		var installed: bool = gun not in references and gun.parts.has(slot) and gun.parts[slot].id == id
		var label := "Installed" if installed else Order.source(id,stock,shops)
		var row := _row(rows)
		var hint := label if why == "" or d.parts.get(slot)==id else "Blocked  /  "+label
		var b := _button(row,ItemDB.display_name(id)+"\n"+hint,_fit.bind(item))
		b.add_theme_font_size_override("font_size",12)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.tooltip_text = ItemDB.display_name(id)+"\n"+label+"\n"+why
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.icon = ItemIcons.for_stack(item)
		b.add_theme_constant_override("icon_max_width",42)
		if d.parts.get(slot) == id:
			b.add_theme_color_override("font_color",UITheme.ACCENT)
		_button(row,"★" if id in book.favorites else "☆",_favorite.bind(id))

func _fit(part: ItemStack) -> void:
	var why := WeaponParts.refusal(trial,part)
	if why != "" and why != "Unload rounds first":
		preview.present(part,"",false,cap.tier)
		status.text = why + "    /    Inspecting loose part"
		return
	var next := d.duplicate(true)
	Sfx.play("relay_click",-13)
	var plan := WeaponParts._plan(trial,slot,part)
	_set_positions(next,plan.positions)
	for removed in plan.out:
		var lost: String = WeaponParts.part_of(removed).slot
		next.parts.erase(lost)
		next.finishes.erase(lost)
	next.parts[slot] = part.id
	next.finishes.erase(slot)
	_change(next)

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
	for i in book[library].size():
		var e: Dictionary = book[library][i]
		if search.text != "" and not e.title.to_lower().contains(search.text.to_lower()):
			continue
		var data: Dictionary = e.design
		var host: ItemStack
		if ItemDB.has(data.id):
			host = ItemStack.create(data.id)
		var missing := []
		var need := []
		if host:
			host.parts = {}
			host.finish = data.paint
			host.rail_positions = data.get("rail_positions",{}).duplicate(true)
			for k in data.parts:
				var id: String = data.parts[k]
				if not ItemDB.has(id) or ItemDB.get_def(id).get("part",{}).get("slot") != k or not WeaponParts.matches_host(host.def().get("weapon",{}),ItemDB.get_def(id).part):
					missing.append(id)
					continue
				host.parts[k] = ItemStack.create(id)
				host.parts[k].finish = data.finishes.get(k,"")
				if stock.get(id,[]).is_empty() and not guns.any(func(g): return g not in references and g.id == data.id and g.parts.has(k) and g.parts[k].id == id):
					need.append(ItemDB.display_name(id)+" · "+Order.source(id,stock,shops))
		else:
			missing.append(data.id)
		var btn := _button(rows,e.title+"\n"+(ItemDB.display_name(data.id) if host else data.id),_pick.bind(i))
		btn.clip_text = true
		if host and WeaponParts.moddable(host):
			btn.icon = ItemIcons.for_stack(host)
			btn.add_theme_constant_override("icon_max_width",72)
		if not missing.is_empty():
			rows.add_child(UITheme.wrapped("Missing   /   "+", ".join(missing),UITheme.WARN,240))
		if library == "lists":
			rows.add_child(UITheme.wrapped("\n".join(need) if not need.is_empty() else "All available parts owned",UITheme.DIM,240))
		if selected == i:
			var row := _row(rows)
			var cannot_load := not host or not WeaponParts.moddable(host)
			if cannot_load:
				rows.add_child(UITheme.wrapped("Load requires a supported weapon.",UITheme.WARN,240))
			elif data.id != gun.id:
				rows.add_child(UITheme.wrapped("Compare requires the same weapon model.",UITheme.DIM,240))
			_button(row,"Load",_load.bind(data)).disabled = cannot_load
			_button(row,"Compare",_compare.bind(host)).disabled = data.id != gun.id or not missing.is_empty()
			_button(row,"Copy",_copy.bind(e))
			row = _row(rows)
			_button(row,"Rename",_rename)
			_button(row,"Delete",_delete)

func _pick(i: int) -> void:
	selected = i
	name_box.text = book[library][i].title
	_browse()

func _load(data: Dictionary) -> void:
	if data.id != gun.id:
		for i in guns.size():
			if guns[i].id == data.id:
				picker.select(i)
				_select(i)
				break
	_change(data)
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
	if not e is Dictionary or e.get("version") != 1 or not Order.valid(e.get("design")) or not e.get("title") is String:
		status.text = "Invalid clipboard design"
		return
	_copy({"title":e.title.left(40),"design":e.design},false)

func _relay() -> void:
	review = false
	action.text = "Review order"
	if gun in references or _group().size()!=1:
		status.text = "Select one owned weapon"
		return
	var quote: Dictionary = order.plan([gun],d,book.budget,false,true)
	_clear(summary)
	_lines(quote)
	if quote.error!="" or quote.lots.is_empty():
		status.text = quote.error if quote.error!="" else "No missing parts"
		relay_ticket = ""
		return
	if relay_ticket!=quote.ticket:
		relay_ticket = quote.ticket
		status.text = "Press deCay again to order and auto-assemble for $%d delivered" % quote.total
		return
	relay_ticket = ""
	status.text = DeCay.order_build(order,gun,d,quote,book.budget)
