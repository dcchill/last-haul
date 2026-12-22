extends RefCounted
## The existing build window owns input, keyboard close and focus.
const Station := preload("res://scripts/build/bunker_station.gd")
const Case := preload("res://scripts/build/field_case.gd")
const Record := preload("res://scripts/inventory/service_record.gd")

static func populate(ui, box: VBoxContainer, piece: BuildPiece) -> void:
	if not is_instance_valid(piece):
		return
	var station := Station.new(piece)
	if not station.ready(ui.kind):
		box.add_child(UITheme.label(Station.OUT_OF_REACH,16,UITheme.WARN))
		return
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation",26)
	box.add_child(row)
	var left := _column(row,367)
	var right := _column(row,428)
	if ui.kind == "display":
		_display(left,right,ui,station)
	else:
		_maintenance(left,right,ui,station)

static func _column(row: HBoxContainer, width: int) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(scroll)
	var column := VBoxContainer.new()
	column.custom_minimum_size.x = width
	column.add_theme_constant_override("separation",8)
	scroll.add_child(column)
	return column

static func _name(stack: ItemStack) -> String:
	if stack.custom_name != "":
		return stack.custom_name
	return ItemDB.display_name(stack.id)

static func _item(box: VBoxContainer, stack: ItemStack, title: String, callback: Callable) -> void:
	var button := UITheme.button(title,callback)
	if stack:
		button.icon = ItemIcons.for_stack(stack)
		button.tooltip_text = _name(stack) + "\n" + str(stack.def().get("desc",""))
		button.expand_icon = true
		button.add_theme_constant_override("icon_max_width",65)
	button.custom_minimum_size.y = 52
	button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	box.add_child(button)

static func _display(left: VBoxContainer, right: VBoxContainer, ui, station: Station) -> void:
	var selected: String = ui.station_slot
	left.add_child(UITheme.label("ON DISPLAY",16,UITheme.ACCENT))
	for slot in Case.SLOTS:
		var stack: ItemStack = station.slots().get(slot)
		var title := "%s%s   /   %s" % ["> " if slot == selected else "", Case.SLOTS[slot], _name(stack) if stack else "Empty"]
		_item(left,stack,title,func():
			ui.station_slot = slot
			ui.station_archive = false
			ui._msg_text = ""
			ui.refresh())
	var active: ItemStack = station.slots().get(selected)
	if active:
		if active.def().has("weapon"):
			left.add_child(UITheme.wrapped(Record.summary(active.service,true),UITheme.DIM,350))
		else:
			left.add_child(UITheme.wrapped(active.def().get("desc",""),UITheme.DIM,350))
		left.add_child(UITheme.button("Return to stash",func():
			var why := station.move(selected,active,false)
			ui.say(why if why != "" else "Returned to stash.")))
	left.add_child(UITheme.button("Show stash" if ui.station_archive else "Collection notes",func():
		ui.station_archive = not ui.station_archive
		ui.refresh()))
	if ui.station_archive:
		_archive(right,station)
		return
	right.add_child(UITheme.label("STASH   /   "+str(Case.SLOTS[selected]).to_upper(),16,UITheme.ACCENT))
	right.add_child(UITheme.wrapped("Displayed items leave the stash. Return them before trading or deploying.",UITheme.DIM,412))
	if active:
		right.add_child(UITheme.label("Return this item first.",16))
		return
	var any := false
	for stack: ItemStack in Profile.stash.stacks():
		if Case.eligible(stack):
			any = true
			_item(right,stack,"Display   /   "+_name(stack),func():
				var why := station.move(selected,stack,true)
				ui.say(why if why != "" else "On display."))
	if not any:
		right.add_child(UITheme.wrapped("Store a weapon or keepsake in the stash. Collection notes list useful finds.",UITheme.DIM,410))

static func _archive(box: VBoxContainer, station: Station) -> void:
	box.add_child(UITheme.label("COLLECTION NOTES",16,UITheme.ACCENT))
	box.add_child(UITheme.wrapped("File a set by displaying each piece once. Notes stay here after a sale.",UITheme.DIM,410))
	var known := station.state.catalogued
	for group in Case.SETS:
		var filed: bool = group.items.all(func(item): return known.has(item))
		box.add_child(UITheme.label(group.title + ("   /   Filed" if filed else ""),18))
		var lines := PackedStringArray()
		for item in group.items:
			lines.append("%s    %s" % ["Filed" if known.has(item) else "Open",ItemDB.display_name(item)])
		box.add_child(UITheme.wrapped("\n".join(lines),UITheme.DIM,410))
		if filed:
			box.add_child(UITheme.wrapped(group.note,UITheme.ACCENT,410))

static func _maintenance(left: VBoxContainer, right: VBoxContainer, ui, station: Station) -> void:
	var guns := station.weapons()
	left.add_child(UITheme.label("EQUIPPED   /   STASH" if station.tier() > 1 else "EQUIPPED",16,UITheme.ACCENT))
	if guns.is_empty():
		left.add_child(UITheme.wrapped("Equip a weapon first." if station.tier() == 1 else "Equip a weapon or put one in the stash.",UITheme.DIM,350))
		return
	if ui.station_gun not in guns:
		ui.station_gun = guns.front()
	var gun: ItemStack = ui.station_gun
	for stack: ItemStack in guns:
		var title := ("> " if stack == gun else "") + _name(stack)
		if Profile.stash.contains(stack):
			title += "   /   Stash"
		_item(left,stack,title,func():
			ui.station_gun = stack
			ui._msg_text = ""
			ui.refresh())
	left.add_child(UITheme.wrapped(Reliability.readout(gun),UITheme.TEXT,350))
	left.add_child(UITheme.wrapped(Record.summary(gun.service,true),UITheme.DIM,350))
	right.add_child(UITheme.label("SUPPLIES   /   STASH",16,UITheme.ACCENT))
	right.add_child(UITheme.wrapped("Cleaning strips lubricant. Check the weapon before applying oil.",UITheme.DIM,410))
	var any := false
	for item: ItemStack in Profile.stash.stacks():
		if item.def().has("maintenance"):
			any = true
			_item(right,item,"Use   /   %s   ×%d" % [_name(item),item.count],func():
				ui.say(station.service_weapon(gun,item)))
	if not any:
		right.add_child(UITheme.label("No maintenance supplies in the stash.",16,UITheme.WARN))
