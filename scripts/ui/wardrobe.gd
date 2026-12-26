extends Control
const Art := preload("res://scripts/ui/armory_style.gd")
const Cloth := preload("res://scripts/art/field_cloth.gd")
signal closed
signal course_requested
var course: Button
var redo := UITheme.button("Redo",func():
	draft.redo()
	_refresh())
const Outfit := preload("res://scripts/inventory/outfit.gd")
const ORDER := ["helmet","head","armor","rig","backpack","belt","base","outer","legs","boots","gloves","primary","secondary"]
var draft := Outfit.new()
var preview := preload("res://scripts/ui/operator_preview.gd").new()
var slot := "outer"
var buttons := {}
var options: VBoxContainer
var stats: GridContainer
var headings := {}
var modes := {}
var eyebrow: Label
var section: Label
var state: Label
var selected_slot := "outer"
var detail: Button
var status := UITheme.label("",15,UITheme.WARN)
var apply := UITheme.button("Equip changes",_apply)
var undo := UITheme.button("Undo",_undo)
var partial := CheckBox.new()
var title := LineEdit.new()
var selected := -1
var station: BuildPiece
var bench: PanelContainer
var modify: WeaponModPanel
var prompt: ConfirmationDialog
var book: Array = []

func _button(box: Control, label: String, cb: Callable) -> Button:
	return Art.button(box,label,cb)

func _row(box: Control) -> HBoxContainer:
	return Art.row(box)

func _ready() -> void:
	if Profile.wardrobe.get("recipes") is Array:
		book = Profile.wardrobe.recipes.duplicate(true)
	var main := Art.room(self,.49,true)
	var bar := Art.header(main,"OPERATOR")
	modes.gear = Art.tab(bar,"Equipment",func(): _select(selected_slot))
	modes.dyes = Art.tab(bar,"Fabric",_select.bind("dyes"))
	modes.recipes = Art.tab(bar,"Saved kits",_select.bind("recipes"))
	Art.gap(bar)
	course = _button(bar,"Movement test",func(): course_requested.emit())
	bar.add_child(undo)
	bar.add_child(redo)
	_button(bar,"Reset",_reset)
	_button(bar,"Back",request_leave)
	var body := Art.row(main,20)
	body.size_flags_vertical = SIZE_EXPAND_FILL
	var left := Art.column(body,8)
	left.custom_minimum_size.x = 292
	var label_bar := Art.row(left)
	Art.label(label_bar,"LOADOUT",15,Art.SOFT,true)
	Art.gap(label_bar)
	state = Art.label(label_bar,"",14,Art.GOLD,true)
	var rail := Art.column(left,1)
	rail.size_flags_vertical = SIZE_EXPAND_FILL
	for k in ORDER:
		if k in ["armor","base","primary"]:
			Art.rule(rail)
		var b := _button(rail,"",_select.bind(k))
		b.toggle_mode = true
		b.size_flags_vertical = SIZE_EXPAND_FILL
		b.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
		var image := TextureRect.new()
		image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		image.mouse_filter = MOUSE_FILTER_IGNORE
		b.add_child(image)
		image.set_anchors_and_offsets_preset(PRESET_LEFT_WIDE)
		image.offset_left = 6
		image.offset_right = 87
		image.offset_top = 2
		image.offset_bottom = -2
		var copy := Art.column(b,-1)
		copy.mouse_filter = MOUSE_FILTER_IGNORE
		copy.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		copy.offset_left = 95
		copy.offset_right = -6
		copy.alignment = BoxContainer.ALIGNMENT_CENTER
		var nameplate := Art.label(copy,"",13,Art.SOFT,true)
		var caption := Art.label(copy,"",16)
		caption.clip_text = true
		caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		headings[k] = [nameplate,caption,image]
		buttons[k] = b
	preview.size_flags_horizontal = SIZE_EXPAND_FILL
	preview.mouse_default_cursor_shape = CURSOR_DRAG
	body.add_child(preview)
	preview.picked.connect(_select)
	var right := Art.column(body,8)
	right.custom_minimum_size.x = 330
	eyebrow = Art.label(right,"",13,Art.GOLD,true)
	section = Art.label(right,"",30)
	Art.rule(right)
	title.placeholder_text = "Name your kit"
	title.max_length = 36
	right.add_child(title)
	options = VBoxContainer.new()
	Art.scroll(right,options,330)
	Art.rule(right)
	Art.label(right,"FITTING REPORT",13,Art.SOFT,true)
	stats = GridContainer.new()
	stats.columns = 2
	stats.add_theme_constant_override("v_separation",7)
	right.add_child(stats)
	Art.rule(main)
	var footer := Art.row(main,5)
	status.custom_minimum_size.x = 294
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.max_lines_visible = 2
	footer.add_child(status)
	Art.gap(footer)
	var angles := {"Front":0.,"Side":PI/2,"Rear":PI}
	for angle in angles:
		_button(footer,angle,preview.turn.bind(angles[angle]))
	detail = _button(footer,"Close-up",func(): preview.inspect(selected_slot))
	_button(footer,"Full body",preview.turn.bind(-.30))
	Art.gap(footer)
	partial.text = "Skip missing"
	partial.toggled.connect(func(on):
		draft.partial = on
		_refresh())
	footer.add_child(partial)
	Art.primary(apply)
	footer.add_child(apply)
	_refresh()
	modes.gear.grab_focus()
	UITheme.Design.reveal(main)

func request_leave() -> void:
	if is_instance_valid(bench):
		bench.request_leave()
		return
	if is_instance_valid(modify):
		modify.close()
		return
	if not draft.dirty():
		closed.emit()
		return
	if not is_instance_valid(prompt):
		prompt = ConfirmationDialog.new()
		add_child(prompt)
		prompt.title = "Discard fitting?"
		prompt.dialog_text = "Leave without equipping these changes? Saved kits will remain."
		prompt.ok_button_text = "Discard"
		prompt.cancel_button_text = "Keep editing"
		prompt.confirmed.connect(closed.emit)
	prompt.popup_centered()

func _select(k: String) -> void:
	slot = k
	if k in ORDER:
		selected_slot = k
		if preview.zoom > 1.25:
			preview.inspect(k)
	options.get_parent().scroll_vertical = 0
	_refresh()

func _undo() -> void:
	draft.undo()
	_refresh()

func _reset() -> void:
	draft.reset()
	_refresh()

func _choose(k: String, item: ItemStack) -> void:
	var why := draft.choose(k,item)
	if why == "":
		_refresh()
	else:
		status.text = why

func _apply() -> void:
	var why := draft.apply()
	_refresh()
	status.text = "Equipment saved" if why == "" else why

func _refresh() -> void:
	var changes := []
	for k in buttons:
		var b: Button = buttons[k]
		var item: ItemStack = draft.shown()[k]
		var label: String = Loadout.SLOT_LABEL[k]
		if item != draft.original[k]:
			label += "   •"
			changes.append(Loadout.SLOT_LABEL[k])
		var chosen: bool = slot == k
		var changed: bool = item != draft.original[k]
		var nameplate: Label = headings[k][0]
		var caption: Label = headings[k][1]
		nameplate.text = label.to_upper()
		nameplate.add_theme_color_override("font_color",Art.GOLD if chosen or changed else Art.SOFT)
		caption.text = ItemDB.display_name(item.id) if item else {"gloves":"Bare hands","legs":"Work trousers","boots":"Work boots"}.get(k,"Empty")
		if item and item.def().has("mounts") and item.parts:
			nameplate.text += "   +%d" % item.parts.size()
		var full_name := caption.text
		if Art.FACE.get_string_size(caption.text,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x > 133:
			caption.text = caption.text.trim_prefix("Settlement ").trim_prefix("JCC ")
		caption.add_theme_color_override("font_color",Art.WHITE if item else Art.SOFT)
		b.tooltip_text = label+"   /   "+full_name
		if k == "gloves" and not item:
			b.tooltip_text += "\nEquip gloves to customize the color."
		if draft.missing.has(k):
			caption.text = draft.missing[k]
			nameplate.text += "   !"
			b.tooltip_text += "\n"+draft.missing[k]
		headings[k][2].texture = ItemIcons.for_stack(item) if item else null
		_fabric_icon(headings[k][2],item,k)
		var region: String = {"outer":"Jacket","gloves":"Gloves","legs":"Trousers","boots":"Boot leather","base":"Shirt"}.get(k,"")
		if item and region and draft.dyes.get(region,"Issue") != "Issue":
			nameplate.text += "   /   "+str(draft.dyes[region]).to_upper()
		b.set_pressed_no_signal(chosen)
	for key in modes:
		modes[key].set_pressed_no_signal(key == ("gear" if slot in ORDER else slot))
	eyebrow.text = {"dyes":"SURVIVOR   /   FINISHES","recipes":"LIBRARY   /   %02d KITS" % book.size()}.get(slot,"STORAGE   /   OWNED GEAR")
	section.text = {"dyes":"Fabric finish","recipes":"Saved kits"}.get(slot,Loadout.SLOT_LABEL.get(slot,""))
	state.text = "PREVIEW" if draft.dirty() else "EQUIPPED"
	var old := draft.stats(draft.original)
	var now := draft.stats(draft.slots)
	for c in stats.get_children():
		stats.remove_child(c)
		c.queue_free()
	for i in 4:
		var fmt: String = ["%.1f kg","%d cells","%.2f clo","Class %d"][i]
		Art.metric(stats,["Weight","Storage","Insulation","Protection"][i],fmt%old[i],fmt%now[i])
	preview.present(draft.shown(),draft.dyes)
	redo.disabled = draft.redo_stack.is_empty()
	course.visible = course_requested.get_connections().size() > 0
	course.disabled = draft.dirty() or not Outfit.allowed()
	course.tooltip_text = "Equip changes first. Walk, sprint, crouch and check storage in the bunker."
	undo.disabled = draft.history.is_empty()
	partial.visible = not draft.missing.is_empty()
	partial.set_pressed_no_signal(draft.partial)
	var plan := draft.plan()
	apply.disabled = not draft.dirty() or plan.error != ""
	apply.text = "Equip available" if draft.partial else ("Equip changes" if draft.dirty() else "Equipped")
	status.text = plan.error if plan.error != "" else ("Changing   /   " + ", ".join(changes) if changes else "Click gear or drag to rotate.")
	if plan.returns and not plan.error:
		status.text = "To stash · "+", ".join(plan.returns.map(func(s): return ItemDB.display_name(s.id)))
		if plan.returns.any(func(s): return s.def().has("mounts") and s.parts or s.storage_grids().any(func(g): return not g.is_empty())):
			status.text += " with contents"
	elif draft.dyes != Outfit.colors() and plan.error == "":
		status.text = "Previewing cloth finish"
	if draft.missing:
		status.text += "   /   " + ", ".join(draft.missing.values())
	status.tooltip_text = status.text
	title.visible = slot == "recipes"
	for child in options.get_children():
		options.remove_child(child)
		child.queue_free()
	if slot == "recipes":
		_library()
	elif slot == "dyes":
		_palette()
	else:
		_equipment()

func _fabric_icon(image: TextureRect, item: ItemStack, key: String) -> void:
	var region: String = {"outer":"Jacket","gloves":"Gloves","legs":"Trousers","boots":"Boot leather","base":"Shirt"}.get(key,"")
	var tone: String = draft.dyes.get(region,"Issue")
	if not item or region.is_empty() or (tone == "Issue" and not Cloth.ISSUE.has(item.id)):
		image.material = null
		return
	var mat := image.material as ShaderMaterial
	if not mat:
		mat = ShaderMaterial.new()
		mat.shader = preload("res://shaders/kit_swatch.gdshader")
		image.material = mat
	mat.set_shader_parameter("dye",Color(Cloth.TONES.get(tone,Cloth.ISSUE.get(item.id,"343538"))))
	mat.set_shader_parameter("pattern",Cloth._pattern(tone) if key in ["outer","base","legs"] else 0)

func _equipment() -> void:
	var current: ItemStack = draft.slots[slot]
	if draft.missing.has(slot):
		options.add_child(UITheme.wrapped(draft.missing[slot] + ". Choose a replacement or skip missing items.",UITheme.WARN,280))
	if WeaponParts.moddable(current):
		var edit := _button(options,"Modify equipped weapon",_modify.bind(current))
		edit.disabled = draft.dirty() or current != draft.original[slot]
		edit.tooltip_text = "Equip changes before modifying. Use a completed bench for purchases and saved designs."
		var plan := _button(options,"Open gunsmith" if station else "Gunsmith bench required",_open_bench.bind(current))
		plan.disabled = edit.disabled or not is_instance_valid(station)
		plan.tooltip_text = edit.tooltip_text
	if current:
		var desc := Art.label(options,current.def().get("desc",""),16,Art.SOFT)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.max_lines_visible = 3
		desc.tooltip_text = desc.text
		Art.rule(options)
	if current:
		var regions := Outfit.REGIONS.keys().filter(func(r): return Outfit.REGIONS[r] == slot and Outfit.supports(r,draft.slots))
		if regions:
			_button(options,"Fabric   /   "+" · ".join(regions).replace("Carrier patch","Patch").replace("Pack patch","Patch"),_select.bind("dyes"))
		if current.def().has("mounts"):
			_mounts(current)
		if WeaponParts.moddable(current) and is_instance_valid(station) and Outfit.Order.new(station.iid).rules().get("tier",0) >= 2:
			_button(options,"Test at range",_range.bind(current)).disabled = draft.dirty() or current != draft.original[slot]
	var choices := draft.options(slot)
	for pair in choices:
		var item: ItemStack = pair[0]
		var detail: String = ("Trying on" if current == item and current != draft.original[slot] else str(pair[1]).trim_prefix("Settlement ").capitalize())
		var projected: ItemStack = draft.shown()[slot] if current == item else item
		detail += "   ·   %.2f kg" % projected.total_weight()
		if item.def().has("armor"):
			detail += "\nClass %d · %d%% · %d durability" % [item.def().armor["class"],roundi(100*item.def().armor.reduction),int(item.durability)]
		if item.contents:
			detail += "\n%d cells   ·   %d carried" % [item.contents.width*item.contents.height,item.contents.stacks().size()]
		if item.def().has("weapon"):
			detail += " · %d rounds · %d%% fouled" % [item.rounds,roundi(item.fouling*100)]
		if item.moisture > 0:
			detail += " · %d%% wet" % roundi(item.moisture*100)
		var b := Art.item_button(options,item,ItemDB.display_name(item.id),detail,_choose.bind(slot,item),current==item,96)
		_fabric_icon(b.get_child(0).get_child(0),item,slot)
		b.custom_minimum_size.y = 82
		b.tooltip_text = "%s   #%d   %.2f kg\n%s" % [b.text,item.uid,item.total_weight(),item.def().get("desc","")]
		if item.contents:
			for inside in item.contents.stacks():
				b.tooltip_text += "\n%d × %s" % [inside.count,ItemDB.display_name(inside.id)]
		b.disabled = current == item and not draft.missing.has(slot)
	if current:
		_button(options,"Unequip",_choose.bind(slot,null))
	if choices.is_empty():
		options.add_child(UITheme.wrapped("No matching gear. Move items from carried bags to the stash or check the trading post.",UITheme.DIM,280))

func _range(item: ItemStack) -> void:
	if is_instance_valid(station) and Outfit.Order.new(station.iid).rules().get("tier",0) >= 2:
		_open_bench(item,true)

func _mounts(parent: ItemStack) -> void:
	for mount in parent.def().mounts:
		var key: String = slot+"."+mount
		var current: ItemStack = draft.shown()[slot].parts.get(mount)
		Art.label(options,Outfit.MOUNTS[mount].to_upper(),14,Art.GOLD,true)
		if parent.unresolved_parts.has(mount):
			options.add_child(UITheme.wrapped("Unavailable module preserved on this mount.",UITheme.WARN,280))
			continue
		if draft.missing.has(key):
			options.add_child(UITheme.wrapped(draft.missing[key],UITheme.WARN,280))
		var candidates := draft.modules(slot,mount)
		for pair in candidates:
			var part: ItemStack = pair[0]
			var info := ("Fitted" if part == current else str(pair[1]))+" · %.2f kg"%part.total_weight()
			if part.contents:
				info += " · %d cells"%(part.contents.width*part.contents.height)
			var unavailable := current==part and not draft.missing.has(key)
			for other in ["belt","backpack"]:
				var worn: ItemStack = draft.shown()[other]
				if other != slot and worn and part in worn.parts.values():
					unavailable = true
					info = "In use · "+Loadout.SLOT_LABEL[other]
			var b := Art.item_button(options,part,ItemDB.display_name(part.id),info,_fit.bind(mount,part),current==part,66)
			b.disabled = unavailable
			b.tooltip_text = part.def().desc+"   #%d"%part.uid
			b.custom_minimum_size.y = 61
		if current:
			_button(options,"Detach to stash",_fit.bind(mount,null))
		if not candidates:
			var names := PackedStringArray()
			for id in parent.def().mounts[mount]:
				names.append(ItemDB.display_name(id))
			options.add_child(UITheme.wrapped("Apparel / Armor · "+", ".join(names)+". Move to stash to fit.",Art.SOFT,280))
		Art.rule(options)

func _fit(mount: String,item: ItemStack) -> void:
	var why := draft.fit(slot,mount,item)
	if why.is_empty():
		_refresh()
	else:
		status.text = why

func _open_bench(item: ItemStack, firing := false) -> void:
	if bench or draft.dirty() or Profile.loadout.get_slot(slot) != item or not is_instance_valid(station):
		return
	if Outfit.Order.new(station.iid).rules().is_empty():
		status.text = "Bench unavailable"
		return
	bench = preload("res://scripts/gunsmith/panel.gd").new()
	bench.preferred = item
	bench.committed_range = firing
	bench.setup(station,_close_bench)
	preview.set_process(false)
	add_child(bench)
	bench.picker.grab_focus()

func _close_bench() -> void:
	remove_child(bench)
	bench.queue_free()
	bench = null
	draft.reset()
	preview.set_process(true)
	preview.shown.clear()
	_refresh()
	buttons[slot].grab_focus()

func _modify(item: ItemStack) -> void:
	if draft.dirty() or Profile.loadout.get_slot(slot) != item or not Outfit.allowed():
		return
	modify = WeaponModPanel.new()
	preview.set_process(false)
	add_child(modify)
	modify.setup(item,Profile.loadout,Profile.stash,null)
	modify.closed.connect(func():
		modify = null
		draft.reset()
		preview.set_process(true)
		preview.shown.clear()
		_refresh()
		if not Profile.save():
			status.text = "Could not save weapon changes.")

func _palette() -> void:
	var first := []
	var rest := []
	for region in Outfit.REGIONS:
		if Outfit.supports(region,draft.slots):
			(first if Outfit.REGIONS[region] == selected_slot else rest).append(region)
	for region in first+rest:
		var caption: String = region.to_upper()
		if region == "Shirt" and draft.slots.outer:
			caption += "   /   UNDER JACKET"
		Art.label(options,caption,14,Art.SOFT,true)
		var grid := GridContainer.new()
		grid.columns = 2
		options.add_child(grid)
		var palette := Outfit.palette(region)
		for id in palette:
			var pattern := 0 if region in ["Boot leather","Gloves"] else Cloth._pattern(id)
			var b := Art.swatch(grid,id,Color(Cloth.TONES.get(id,"414142")),draft.dyes.get(region,"Issue")==id,_tint.bind(region,id),pattern)
			if ItemModels.TABS.has(id):
				var tab := TextureRect.new()
				tab.texture = load(ItemModels.LOOT+"tab_"+ItemModels.TABS[id]+".png")
				tab.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tab.mouse_filter = MOUSE_FILTER_IGNORE
				tab.position = Vector2(6,9)
				tab.size = Vector2(33,20)
				b.add_child(tab)
			b.tooltip_text = "Restore issue finish" if id=="Issue" else id
			if not Outfit.unlocked(id,region):
				b.disabled = true
				b.text += "  /  %d" % palette[id]
				b.tooltip_text = "Earn after %d successful extractions"%palette[id]
	options.add_child(UITheme.wrapped("Numbers show extractions needed. Earned designs stay with you. Finishes are free.",Art.SOFT,280))

func _tint(region: String,id: String) -> void:
	draft.tint(region,id)
	_refresh()

func _library() -> void:
	if draft.missing:
		for key in draft.missing:
			options.add_child(UITheme.wrapped(draft.missing[key],UITheme.WARN,280))
	var row := _row(options)
	_button(row,"Save new",_edit.bind("new")).disabled = not draft.missing.is_empty()
	if selected >= 0:
		_button(row,"Update",_edit.bind("update")).disabled = not draft.missing.is_empty()
		_button(row,"Rename",_edit.bind("rename"))
		var edit := _row(options)
		_button(edit,"Duplicate",_edit.bind("copy"))
		_button(edit,"Delete",_delete_prompt)
	options.add_child(UITheme.wrapped("Select a recipe to preview. Weapons must already match the saved build. No purchases.",UITheme.DIM,290))
	for i in book.size():
		var entry = book[i]
		if not entry is Dictionary or not entry.get("title") is String:
			options.add_child(UITheme.label("Unreadable recipe",14,UITheme.WARN))
			continue
		var b := _button(options,entry.title,_recall.bind(i))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.y = 53
		if entry.get("ids") is Dictionary:
			for k in ["helmet","head","armor","rig","primary"]:
				var id = entry.ids.get(k)
				if id is String and ItemDB.has(id):
					b.icon = ItemIcons.large(id)
					b.add_theme_constant_override("icon_max_width",55)
					break
		b.clip_text = true
		b.tooltip_text = entry.title
		b.toggle_mode = true
		b.set_pressed_no_signal(selected == i)

func _recall(i: int) -> void:
	var why := draft.recall(book[i])
	if why != "":
		status.text = why
		return
	selected = i
	title.text = book[i].title
	_refresh()

func _delete_prompt() -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = "Delete saved kit?"
	dialog.dialog_text = book[selected].title + "\nEquipped items will stay where they are."
	dialog.ok_button_text = "Delete"
	add_child(dialog)
	dialog.confirmed.connect(_edit.bind("delete"))
	dialog.visibility_changed.connect(func():
		if not dialog.visible:
			dialog.queue_free())
	dialog.popup_centered()

func _edit(op: String) -> void:
	if not Outfit.allowed():
		return
	var label := title.text.strip_edges()
	if label == "" and op not in ["copy","delete"]:
		status.text = "Enter a kit name."
		return
	var next := book.duplicate(true)
	var i := selected
	match op:
		"new":
			next.append(draft.recipe(label))
			i = next.size()-1
		"update": next[i] = draft.recipe(label)
		"rename": next[i].title = label
		"copy":
			var copy: Dictionary = next[i].duplicate(true)
			copy.title = copy.title.left(29) + " (copy)"
			next.append(copy)
			i = next.size()-1
		"delete":
			next.remove_at(i)
			i = -1
	var old := Profile.wardrobe
	Profile.wardrobe = old.duplicate()
	Profile.wardrobe.recipes = next
	if not Profile.save():
		Profile.wardrobe = old
		status.text = "Could not save kits."
		return
	book = next
	selected = i
	title.text = book[i].title if i >= 0 else ""
	_refresh()
	status.text = "Kit library saved"
