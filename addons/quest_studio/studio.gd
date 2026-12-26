@tool
extends VBoxContainer
## Native editor workbench. Definitions stay in a recoverable working copy until
## an explicit validated publish to the campaign's canonical JSON catalogue.
const Catalog := preload("res://scripts/campaign/quest_catalog.gd")
const DRAFT := "user://quest_studio_draft.json"
const GOLD := Color("#d7bb83")
const MUTED := Color("#a3adab")
const GOOD := Color("#9ac591")
const BAD := Color("#e5a08b")
const PREVIEW_LIMIT := 80

var paths: Dictionary = Catalog.family_paths()
var inspect_source: Callable
var after_publish: Callable
var draft_path := DRAFT
var data: Dictionary = {}
var saved: Dictionary = {}
var source_hashes: Dictionary = {}
var item_defs: Dictionary
var skill_defs: Dictionary
var records: Dictionary
var family := "Dispatch"
var selected := ""
var history: Array = []
var future: Array = []
var cache: Dictionary = {}
var positions: Dictionary = {}
var initialized := false
var current_tab := 0
var show_brief := false
var show_advanced := false
var list_refs: Array = []
var graph_refs: Dictionary = {}

var status: Label
var search: LineEdit
var category: OptionButton
var listing: ItemList
var tabs: TabContainer
var title_label: Label
var form: VBoxContainer
var scroll: ScrollContainer
var graph: GraphEdit
var graph_info: Label
var link_mode: OptionButton
var graph_filter: OptionButton
var diagnostics: VBoxContainer
var simulator: VBoxContainer
var test_result: Label
var draft_timer: Timer

func _unhandled_key_input(event: InputEvent) -> void:
	if not visible or not initialized or not event is InputEventKey or not event.pressed or not event.ctrl_pressed:
		return
	if event.keycode == KEY_Z:
		if event.shift_pressed: redo()
		else: undo()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_Y:
		redo()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_S:
		publish()
		get_viewport().set_input_as_handled()

func _ready() -> void:
	size_flags_vertical = SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 8)

func open_studio() -> void:
	if initialized:
		return
	initialized = true
	item_defs = Catalog.items()
	skill_defs = Catalog.skills()
	records = Catalog.evidence()
	for name in paths:
		data[name] = Catalog.read_json(paths[name])
		source_hashes[name] = FileAccess.get_sha256(paths[name])
	data["Ellis recovery"] = ellis_entries()
	saved = data.duplicate(true)
	var recovery := ""
	var conflicting := false
	if FileAccess.file_exists(draft_path):
		var draft := Catalog.read_json(draft_path)
		if draft.get("hashes") == source_hashes and draft.get("data") is Dictionary:
			data = draft.data
			data["Ellis recovery"] = ellis_entries()
			family = draft.get("family","Dispatch")
			selected = draft.get("selected","")
			positions = draft.get("positions",{})
			recovery = "Recovered local working copy."
		else:
			recovery = "An older draft exists. Its source has changed. Use Reload / recover copy."
			conflicting = true
	if conflicting:
		DirAccess.copy_absolute(ProjectSettings.globalize_path(draft_path),ProjectSettings.globalize_path(draft_path+".conflict"))
	build_shell()
	refresh()
	if recovery != "":
		status.text = recovery

func build_shell() -> void:
	var bar := HBoxContainer.new()
	add_child(bar)
	var heading := label(bar, "QUEST STUDIO", 23, GOLD)
	heading.size_flags_horizontal = SIZE_EXPAND_FILL
	button(bar, "New quest", new_dispatch.bind("Extraction"))
	button(bar, "Duplicate", duplicate_selected)
	button(bar, "Undo", undo)
	button(bar, "Redo", redo)
	button(bar, "Reload", reload_dialog)
	button(bar, "Validate & publish", publish)
	status = label(self, "", 13, MUTED)
	var split := HSplitContainer.new()
	split.size_flags_vertical = SIZE_EXPAND_FILL
	add_child(split)
	var browser := VBoxContainer.new()
	browser.custom_minimum_size.x = 260
	split.add_child(browser)
	label(browser,"CAMPAIGN LIBRARY",14,GOLD)
	search = LineEdit.new()
	search.placeholder_text = "Search quests…"
	search.clear_button_enabled = true
	browser.add_child(search)
	search.text_changed.connect(func(_value): refresh_list())
	category = OptionButton.new()
	for name in ["All content","Dispatch","Inquiry","Ending","Letter","Ellis recovery"]:
		category.add_item(name)
	browser.add_child(category)
	category.item_selected.connect(func(_index): refresh_list())
	listing = ItemList.new()
	listing.size_flags_vertical = SIZE_EXPAND_FILL
	listing.allow_reselect = true
	browser.add_child(listing)
	listing.item_selected.connect(select_list)
	
	tabs = TabContainer.new()
	tabs.size_flags_horizontal = SIZE_EXPAND_FILL
	tabs.size_flags_vertical = SIZE_EXPAND_FILL
	split.add_child(tabs)
	var editor := VBoxContainer.new()
	editor.name = "Quests"
	tabs.add_child(editor)
	title_label = label(editor,"",21,GOLD)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	editor.add_child(scroll)
	form = VBoxContainer.new()
	form.size_flags_horizontal = SIZE_EXPAND_FILL
	form.add_theme_constant_override("separation",12)
	scroll.add_child(form)
	build_graph()
	build_templates()
	var tester := ScrollContainer.new()
	tester.name = "Test & Validate"
	tester.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tabs.add_child(tester)
	var testing := VBoxContainer.new()
	testing.size_flags_horizontal = SIZE_EXPAND_FILL
	tester.add_child(testing)
	diagnostics = VBoxContainer.new()
	testing.add_child(diagnostics)
	simulator = VBoxContainer.new()
	testing.add_child(simulator)
	draft_timer = Timer.new()
	draft_timer.one_shot = true
	draft_timer.wait_time = 0.7
	add_child(draft_timer)
	draft_timer.timeout.connect(save_draft)
	tabs.tab_changed.connect(func(index):
		current_tab = index
		refresh_tab()
	)

func label(parent: Node, value: String, font_size := 14, tint := Color.WHITE) -> Label:
	var control := Label.new()
	control.text = value
	control.add_theme_font_size_override("font_size",font_size)
	control.add_theme_color_override("font_color",tint)
	control.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(control)
	return control

func button(parent: Node, value: String, action: Callable) -> Button:
	var control := Button.new()
	control.text = value
	control.pressed.connect(action)
	parent.add_child(control)
	return control

func clear(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()

func card(parent: Node, heading: String, detail := "") -> VBoxContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color("#303735")
	style.border_color = Color("#505a50")
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 10
	style.content_margin_bottom = 10
	panel.add_theme_stylebox_override("panel",style)
	parent.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation",7)
	panel.add_child(box)
	label(box,heading,16,GOLD)
	if detail != "":
		label(box,detail,13,MUTED)
	return box

func row(parent: Node, caption: String) -> HBoxContainer:
	var line := HBoxContainer.new()
	parent.add_child(line)
	var l := label(line,caption,13,MUTED)
	l.custom_minimum_size.x = 125
	return line

func ellis_entries() -> Dictionary:
	var entries := {}
	for task in Catalog.Ellis.CASES:
		entries[task.id] = task.duplicate(true)
	return entries

func job() -> Dictionary:
	return data.get(family,{}).get(selected,{})

func remember() -> void:
	history.append({"data":data.duplicate(true),"family":family,"selected":selected,"positions":positions.duplicate(true)})
	if history.size() > 60:
		history.pop_front()
	future.clear()

func changed() -> void:
	update_status()
	draft_timer.start()

func patch(field: String, value: Variant, rebuild := false) -> void:
	if job().get(field) == value:
		return
	remember()
	job()[field] = value
	changed()
	if field == "title":
		refresh_list()
		title_label.text = String(value)
	if rebuild:
		refresh_tab()

func forget(field: String, extra := "") -> void:
	remember()
	job().erase(field)
	if extra != "":
		job().erase(extra)
	if field == "item":
		job().erase("item_fir")
	if field == "site":
		job()["site"] = ""
		job().erase("second")
	changed()
	refresh_tab()

func undo() -> void:
	if history.is_empty():
		return
	future.append({"data":data.duplicate(true),"family":family,"selected":selected,"positions":positions.duplicate(true)})
	restore_edit(history.pop_back())

func redo() -> void:
	if future.is_empty():
		return
	history.append({"data":data.duplicate(true),"family":family,"selected":selected,"positions":positions.duplicate(true)})
	restore_edit(future.pop_back())

func restore_edit(state: Dictionary) -> void:
	data = state.data
	family = state.family
	selected = state.selected
	positions = state.positions
	changed()
	refresh()

func refresh() -> void:
	if selected == "" or job().is_empty():
		family = "Dispatch"
		if not data.Dispatch.is_empty():
			selected = data.Dispatch.keys()[0]
	refresh_list()
	refresh_tab()
	update_status()

func refresh_list() -> void:
	listing.clear()
	list_refs.clear()
	var query := search.text.to_lower().strip_edges()
	for type in data:
		if category.selected > 0 and category.get_item_text(category.selected) != type:
			continue
		for id in data[type]:
			var entry: Dictionary = data[type][id]
			var text := "%s  ·  %s" % [entry.get("title",id),type]
			if type == "Dispatch":
				text = "%s  ·  %s" % [entry.get("title",id),Catalog.spec(entry)[0].capitalize()]
			if query != "" and not (text + " " + id).to_lower().contains(query):
				continue
			if data[type][id].get("archived",false):
				text += "  [Archived]"
			if not saved[type].has(id):
				text += "  [Draft]"
			elif saved[type][id] != entry:
				text += "  *"
			listing.add_item(text)
			listing.set_item_tooltip(listing.item_count-1,text)
			list_refs.append([type,id])
			if family == type and selected == id:
				listing.select(listing.item_count-1)
				listing.ensure_current_is_visible()

func select_list(index: int) -> void:
	family = list_refs[index][0]
	selected = list_refs[index][1]
	if current_tab == 2:
		tabs.current_tab = 0
	refresh_tab()
	draft_timer.start()

func refresh_tab() -> void:
	match current_tab:
		0: show_form()
		1: show_graph()
		3: show_tests()

func update_status() -> void:
	var changes := 0
	for type in data:
		for id in data[type]:
			if saved[type].get(id,{}) != data[type][id]:
				changes += 1
	status.text = "%d dispatches  ·  %d inquiries  ·  %d endings  ·  %d letters  ·  %d Ellis recoveries       %s" % [data.Dispatch.size(),data.Inquiry.size(),data.Ending.size(),data.Letter.size(),data["Ellis recovery"].size(),"All changes published" if changes == 0 else "%d unpublished changes — local draft" % changes]
	status.add_theme_color_override("font_color",GOOD if changes == 0 else GOLD)

func text_field(parent: Node, caption: String, field: String, multiline := false) -> void:
	if multiline:
		label(parent,caption,13,MUTED)
		var input := TextEdit.new()
		input.custom_minimum_size.y = 54
		input.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
		input.text = job().get(field,"")
		parent.add_child(input)
		input.text_changed.connect(func(): patch(field,input.text))
	else:
		var line := row(parent,caption)
		var input := LineEdit.new()
		input.size_flags_horizontal = SIZE_EXPAND_FILL
		input.text = job().get(field,"")
		line.add_child(input)
		input.text_changed.connect(func(value): patch(field,value))

func number(parent: Node, caption: String, field: String, default: int, limit := 1000) -> void:
	var line := row(parent,caption)
	var input := SpinBox.new()
	input.min_value = 1
	input.max_value = limit
	input.value = job().get(field,default)
	line.add_child(input)
	input.value_changed.connect(func(value): patch(field,int(value)))

func toggle(parent: Node, caption: String, field: String) -> void:
	var control := CheckButton.new()
	control.text = caption
	control.button_pressed = job().get(field,false)
	parent.add_child(control)
	control.toggled.connect(func(value): patch(field,value))

func choose(parent: Node, caption: String, field: String, options: Dictionary, kind := "") -> void:
	var line := row(parent,caption)
	var key = job().get(field,"")
	var display := String(options.get(key,"Choose…"))
	if key != "" and not options.has(key):
		display = "Missing: " + str(key)
	var control := button(line,display,open_picker.bind(caption,field,options,kind))
	control.size_flags_horizontal = SIZE_EXPAND_FILL
	control.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var preview := preview_for(kind,str(key))
	if preview:
		control.icon = preview
		control.add_theme_constant_override("icon_max_width",32)

func show_form() -> void:
	var previous_scroll := scroll.scroll_vertical
	clear(form)
	var entry := job()
	title_label.text = entry.get("title","Select a quest")
	if entry.is_empty():
		label(form,"Create a quest or choose an existing campaign entry.",15,MUTED)
		return
	var basics := card(form,"%s   /   %s" % [family,"Published" if saved[family].has(selected) else "Draft"])
	if family == "Ellis recovery":
		label(basics,entry.description,15)
		for id in entry.items:
			label(basics,item_defs.get(id,{}).get("name",id)+"  ·  "+" / ".join(entry.items[id]),14,GOLD)
		label(basics,entry.report,14)
		label(basics,"Specialist physical custody handler. Source-inspection only.",13,MUTED)
		button(basics,"Open handler",open_source.bind("res://scripts/world/badlands/dispatch.gd"))
		return
	text_field(basics,"Title","title")
	if family != "Dispatch":
		show_specialist(basics)
		return
	var region := Catalog.spec(entry)
	var authored: bool = entry.get("studio",false)
	if authored:
		choose(basics,"Dispatch office","command",{"East":"Eastern dispatch","Central":"Central dispatch","West":"Western dispatch"},"office")
		choose(basics,"Region","zone",Catalog.MAPS,"map")
	else:
		label(basics,"%s dispatch  ·  %s  ·  Existing rotating order" % [region[2],Catalog.MAPS.get(region[0],region[0])],14,MUTED)
	var narrative := button(basics,"Brief & return message  ▾" if not show_brief else "Brief & return message  ▴",func():
		show_brief = not show_brief
		show_form()
	)
	narrative.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if show_brief:
		text_field(basics,"Brief","brief",true)
		text_field(basics,"Return message","reply",true)
	else:
		label(basics,entry.brief if entry.brief.length()<130 else entry.brief.left(127)+"…",13,MUTED)
	var header := HBoxContainer.new()
	form.add_child(header)
	var objective_title := label(header,"OBJECTIVES",16,GOLD)
	objective_title.size_flags_horizontal = SIZE_EXPAND_FILL
	button(header,"+ Add objective",objective_picker)
	var sites := sites_for(region[0])
	if entry.get("site","") != "":
		var panel := objective("site","",authored)
		choose(panel,"Field station","site",sites,"site")
	if entry.has("second"):
		var panel := objective("second")
		choose(panel,"Field station","second",sites,"site")
	if entry.has("kill"):
		var panel := objective("kill","kill_count")
		choose(panel,"Enemy type","kill",Catalog.ENEMIES,"enemy")
		number(panel,"Eliminations","kill_count",1)
	if entry.has("proof"):
		var panel := objective("proof","proof_count")
		choose(panel,"Recovered item","proof",item_names("proof"),"item")
		number(panel,"Quantity","proof_count",1)
	if entry.has("item"):
		var panel := objective("item","count")
		choose(panel,"Supply","item",item_names("supply"),"item")
		number(panel,"Quantity","count",1)
		toggle(panel,"Must be found on this trip","item_fir")
	for kind in ["quiet","vehicle"]:
		if entry.get(kind,false):
			objective(kind)
	card(form,Catalog.CARDS.extract[0],Catalog.CARDS.extract[1])
	label(form,"REWARDS",16,GOLD)
	var rewards := card(form,"Scrip & dispatch settlement","Regional standing and freight use the existing dispatch rules.")
	number(rewards,"Scrip","fee",100,400)
	if entry.has("xp_skill"):
		var panel := objective("xp_skill","xp_amount")
		var options := {}
		for id in skill_defs:
			options[id] = skill_defs[id].name
		choose(panel,"Skill","xp_skill",options)
		number(panel,"XP","xp_amount",1)
	else:
		button(rewards,"+ Skill experience",add_objective.bind("xp_skill"))
	if entry.has("reward_item"):
		var panel := objective("reward_item","reward_count")
		choose(panel,"Stash item","reward_item",item_names(),"item")
		number(panel,"Quantity","reward_count",1)
	else:
		button(rewards,"+ Stash delivery",add_objective.bind("reward_item"))
	var advanced := card(form,"Availability & progression")
	var advanced_button := button(advanced,"Edit availability  ▾" if not show_advanced else "Close advanced fields  ▴",func():
		show_advanced = not show_advanced
		show_form()
	)
	advanced_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if not show_advanced:
		var description := "One-time" if not entry.get("repeatable",false) else "Repeatable"
		if not authored: description = "Existing rotating order"
		label(advanced,description+" · %d prerequisite links" % (entry.get("requires_all",[]).size()+entry.get("requires_any",[]).size()),13,MUTED)
		return
	if authored:
		toggle(advanced,"Repeatable after the existing three-trip cooldown","repeatable")
		if entry.get("archived",false):
			button(advanced,"Restore future offers",func(): forget("archived"))
		else:
			button(advanced,"Archive this published dispatch" if saved.Dispatch.has(selected) else "Discard this draft",archive_dialog)
		for field in ["requires_all","requires_any"]:
			label(advanced,"All of these dispatches" if field == "requires_all" else "At least one of these dispatches",14,MUTED)
			for id in entry.get(field,[]):
				button(advanced,"Remove  ·  "+data.Dispatch.get(id,{}).get("title",id),remove_dependency.bind(field,id))
			button(advanced,"+ Select prerequisite",choose_dependency.bind(field))
		var case_options := {}
		for id in data.Inquiry:
			case_options[id] = data.Inquiry[id].title
		if entry.has("case_gate"):
			choose(advanced,"Inquiry","case_gate",case_options)
			var choices := {}
			for choice in data.Inquiry.get(entry.case_gate,{}).get("choices",[]):
				choices[choice[0]] = choice[1]
			choose(advanced,"Required outcome","case_choice",choices)
			button(advanced,"Remove inquiry gate",forget.bind("case_gate","case_choice"))
		else:
			button(advanced,"+ Require an inquiry outcome",func():
				picker("inquiry",case_options,"",func(id): patch("case_gate",id,true))
			)
		var ending_options := {}
		for id in data.Ending:
			ending_options[id] = data.Ending[id].title
		if entry.has("ending_gate"):
			choose(advanced,"Ending","ending_gate",ending_options)
			button(advanced,"Remove ending gate",forget.bind("ending_gate"))
		else:
			button(advanced,"+ Require an ending",func(): picker("ending",ending_options,"",func(id): patch("ending_gate",id,true)))
		for id in entry.get("record_gates",[]):
			button(advanced,"Remove  ·  "+records.get(id,{}).get("title",id),remove_dependency.bind("record_gates",id))
		button(advanced,"+ Require a discovered record",func():
			var options := {}
			for id in records:
				if id not in job().get("record_gates",[]):
					options[id] = records[id].get("title",id)
			picker("field record",options,"",func(id): set_dependency("record_gates",id))
		)
	else:
		for field in ["extra","trusted","civilian"]:
			if entry.has(field):
				label(advanced,"%s: %s" % [field.capitalize(),entry[field]],13,MUTED)
		label(advanced,"Existing rotating offers retain their campaign eligibility rules.",13,MUTED)
	var details := card(form,"Source")
	label(details,"Stable ID   " + selected,12,MUTED)
	button(details,"Copy ID",func(): DisplayServer.clipboard_set(selected))
	button(details,"Open canonical file",open_source.bind(paths[family]))
	scroll.set_deferred("scroll_vertical",previous_scroll)

func objective(kind: String, extra := "", removable := true) -> VBoxContainer:
	var panel := card(form,"")
	var heading: Label = panel.get_child(0)
	panel.remove_child(heading)
	heading.queue_free()
	var bar := HBoxContainer.new()
	panel.add_child(bar)
	var caption := label(bar,Catalog.CARDS[kind][0],16,GOLD)
	caption.size_flags_horizontal = SIZE_EXPAND_FILL
	if removable:
		button(bar,"Remove",forget.bind(kind,extra))
	label(panel,Catalog.CARDS[kind][1],13,MUTED)
	return panel

func show_specialist(panel: VBoxContainer) -> void:
	label(panel,"Existing specialist campaign entry. Text edits preserve its registered handler and conditions.",14,MUTED)
	for field in ["lead","finding","brief","after","body","reply"]:
		if job().has(field):
			text_field(panel,field.capitalize(),field,true)
	var conditions := card(form,"Registered campaign conditions")
	var entry := job()
	for key in ["records","sites","need","jobs","support","choices","to"]:
		if not entry.has(key):
			continue
		label(conditions,key.capitalize(),14,GOLD)
		var values: Array = entry[key] if entry[key] is Array else [entry[key]]
		for value in values:
			if key == "records":
				label(conditions,records.get(value,{}).get("title",str(value)),14)
			elif key == "jobs":
				label(conditions,data.Dispatch.get(value,{}).get("title",str(value)),14)
			elif key == "sites":
				label(conditions,Catalog.SITES.get(value,["",str(value)])[1],14)
			elif value is Array:
				label(conditions,"  ·  ".join(value),14)
			else:
				label(conditions,str(value),14)
	label(conditions,"Specialist outcome, evidence custody and ending rules are owned by the campaign handler.",13,MUTED)

func sites_for(zone: String) -> Dictionary:
	var out := {}
	for id in Catalog.SITES:
		if Catalog.SITES[id][0] == zone:
			out[id] = Catalog.SITES[id][1]
	return out

func item_names(purpose := "ordinary") -> Dictionary:
	var out := {}
	for id in item_defs:
		if purpose == "supply" and (item_defs[id].has("container") or item_defs[id].has("weapon")):
			continue
		if purpose == "proof" or not Catalog.is_protected(id,item_defs[id]):
			out[id] = item_defs[id].get("name",id)
	return out

func objective_picker() -> void:
	var dialog := AcceptDialog.new()
	dialog.title = "Add objective"
	dialog.ok_button_text = "Close"
	dialog.min_size = Vector2i(900,350)
	add_child(dialog)
	var grid := GridContainer.new()
	grid.columns = 3
	dialog.add_child(grid)
	var illustrations := {
		"site":["site","visitor"],"second":["site","marina"],"kill":["enemy","drifter"],
		"proof":["item","elec_board"],"item":["item","med_bandage"],"quiet":["item","gear_earplugs"],
		"vehicle":["vehicle",""],
	}
	var entry := job()
	for kind in ["site","second","kill","proof","item","quiet","vehicle"]:
		var section := card(grid,Catalog.CARDS[kind][0],Catalog.CARDS[kind][1])
		var holder: Control = section.get_parent()
		holder.custom_minimum_size.x = 280
		holder.size_flags_horizontal = SIZE_EXPAND_FILL
		var exists: bool = entry.has(kind) and (entry[kind] != "" if kind == "site" else true)
		var control := button(section,"Added" if exists else "Add",func():
			dialog.queue_free()
			add_objective(kind)
		)
		control.icon = preview_for(illustrations[kind][0],illustrations[kind][1])
		control.add_theme_constant_override("icon_max_width",44)
		control.disabled = exists or (kind=="second" and entry.get("site","")=="")
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered(Vector2i(900,580))
	await get_tree().process_frame
	if is_instance_valid(dialog):
		dialog.size = Vector2i(900,580)
		dialog.position = (Vector2i(get_viewport_rect().size)-dialog.size)/2

func add_objective(kind: String) -> void:
	remember()
	var entry := job()
	match kind:
		"quiet","vehicle": entry[kind] = true
		"site","second":
			var candidates := sites_for(Catalog.spec(entry)[0])
			var first = entry.get("site","")
			var choices := candidates.keys().filter(func(id): return kind == "site" or id != first)
			entry[kind] = choices[0] if not choices.is_empty() else ""
		"kill": entry[kind] = ""
		"item","proof","reward_item","xp_skill": entry[kind] = ""
	changed()
	show_form()

func open_source(path: String) -> void:
	if inspect_source.is_valid():
		inspect_source.call(path)
	else:
		var error := OS.shell_open(ProjectSettings.globalize_path(Catalog.source_path(path)))
		if error != OK:
			status.text = "Unable to open source file."

func preview_for(kind: String, key: String) -> Texture2D:
	var path := ""
	match kind:
		"vehicle":
			path = "res://Documentation/Woodlands/fidelity/near/pickup_truck.jpg"
		"item":
			path = "res://assets/ui/items/%s.png" % key
		"map":
			path = "res://data/field_maps/%s_aerial.res" % key
			if not ResourceLoader.exists(Catalog.source_path(path)):
				path = "res://data/field_maps/%s_relief.res" % key
		"site":
			path = "res://Documentation/Lore/captures/after_%s_approach.jpg" % key
			var aliases := {"bl_ellis":"res://Documentation/Badlands/ellis/apron.jpg","bl_sunfield":"res://Documentation/Badlands/sentinel/sunfield.jpg","bl_mercy":"res://Documentation/Badlands/sentinel/mercy.jpg"}
			path = aliases.get(key,path)
		"office":
			path = "res://Documentation/Lore/JCC_Federal_Shield_Flat.png"
		"enemy":
			var portraits := {"drifter":"res://Documentation/Drifters/final/contact.jpg","brute":"res://Documentation/Whiteout/validation/brute.jpg","redline":"res://Documentation/Redline/operatives_near.jpg","scavenger":"res://Documentation/Loot/field/npc_scavs.jpg"}
			path = portraits.get(key,"")
	if path.is_empty():
		return null
	path = Catalog.source_path(path)
	if cache.has(path):
		return cache[path]
	var texture: Texture2D
	if path.ends_with(".res") or (kind == "item" and Catalog.project_root == "" and ResourceLoader.exists(path)):
		if ResourceLoader.exists(path):
			var original := ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE) as Texture2D
			if original:
				var original_image := original.get_image()
				if original_image and not original_image.is_empty():
					var scale := minf(1.0,(384.0 if kind == "map" else 128.0)/maxf(original_image.get_width(),original_image.get_height()))
					if original_image.is_compressed(): original_image.decompress()
					original_image.resize(maxi(1,int(original_image.get_width()*scale)),maxi(1,int(original_image.get_height()*scale)),Image.INTERPOLATE_BILINEAR)
					texture = ImageTexture.create_from_image(original_image)
	elif FileAccess.file_exists(path):
		var image := Image.load_from_file(ProjectSettings.globalize_path(path))
		if image and not image.is_empty():
			var scale := minf(1.0,128.0/maxf(image.get_width(),image.get_height()))
			image.resize(maxi(1,int(image.get_width()*scale)),maxi(1,int(image.get_height()*scale)),Image.INTERPOLATE_BILINEAR)
			texture = ImageTexture.create_from_image(image)
	if texture:
		if cache.size() >= PREVIEW_LIMIT:
			cache.erase(cache.keys()[0])
		cache[path] = texture
	return texture

func open_picker(caption: String, field: String, options: Dictionary, kind: String) -> void:
	picker(caption,options,kind,func(id): patch(field,id,true))

func picker(caption: String, options: Dictionary, kind: String, action: Callable) -> void:
	var dialog := ConfirmationDialog.new()
	dialog.title = "Choose " + caption.to_lower()
	dialog.ok_button_text = "Select"
	dialog.min_size = Vector2i(550,460)
	dialog.exclusive = false
	add_child(dialog)
	var box := VBoxContainer.new()
	dialog.add_child(box)
	var search_row := HBoxContainer.new()
	box.add_child(search_row)
	var query := LineEdit.new()
	query.placeholder_text = "Search name, category or ID"
	query.clear_button_enabled = true
	query.size_flags_horizontal = SIZE_EXPAND_FILL
	search_row.add_child(query)
	var body := HBoxContainer.new()
	body.size_flags_vertical = SIZE_EXPAND_FILL
	box.add_child(body)
	if kind == "site":
		dialog.min_size = Vector2i(760,460)
		var map_box := VBoxContainer.new()
		map_box.custom_minimum_size.x = 220
		body.add_child(map_box)
		label(map_box,Catalog.MAPS.get(Catalog.spec(job())[0],"Region"),15,GOLD)
		var chart := TextureRect.new()
		chart.custom_minimum_size = Vector2(220,220)
		chart.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		chart.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		chart.texture = preview_for("map",Catalog.spec(job())[0])
		map_box.add_child(chart)
		label(map_box,"Regional chart. Select a verified field station from the list.",13,MUTED)
	var results := ItemList.new()
	results.size_flags_vertical = SIZE_EXPAND_FILL
	results.fixed_icon_size = Vector2i(44,44)
	results.custom_minimum_size.y = 260
	results.size_flags_horizontal = SIZE_EXPAND_FILL
	body.add_child(results)
	var info := label(box,"",13,MUTED)
	info.autowrap_mode = TextServer.AUTOWRAP_OFF
	var ids: Array = []
	var populate := func():
		results.clear()
		ids.clear()
		var q := query.text.to_lower().strip_edges()
		var matches := 0
		for id in options:
			var details := ""
			if kind == "item":
				var definition: Dictionary = item_defs.get(id,{})
				details = "  ·  " + String(definition.get("category","")).capitalize()
			if q != "" and not (String(options[id])+" "+id+details).to_lower().contains(q):
				continue
			matches += 1
			if ids.size() >= 70:
				continue
			results.add_item(String(options[id])+details,preview_for(kind,id))
			ids.append(id)
		info.text = "%d matching  ·  %d shown%s" % [matches,ids.size()," · Refine search for more" if matches>ids.size() else ""]
		if not ids.is_empty():
			results.select(0)
	populate.call()
	query.text_changed.connect(func(_value): populate.call())
	var finish := func():
		var indices := results.get_selected_items()
		if not indices.is_empty():
			action.call(ids[indices[0]])
		dialog.queue_free()
	button(search_row,"Select highlighted",finish)
	dialog.confirmed.connect(finish)
	results.item_activated.connect(func(_index): finish.call())
	query.text_submitted.connect(func(_value): finish.call())
	dialog.canceled.connect(dialog.queue_free)
	var desired := Vector2i(760,460) if kind=="site" else Vector2i(550,440)
	dialog.popup_centered(desired)
	await get_tree().process_frame
	if is_instance_valid(dialog):
		dialog.size = desired
		dialog.position = (Vector2i(get_viewport_rect().size)-dialog.size)/2
		query.grab_focus()

func choose_dependency(field: String) -> void:
	var options := {}
	for id in data.Dispatch:
		if id != selected and id not in job().get(field,[]) and not data.Dispatch[id].get("archived",false):
			options[id] = data.Dispatch[id].title
	picker("prerequisite",options,"",func(id): set_dependency(field,id))

func set_dependency(field: String,id: String) -> void:
	var refs: Array = job().get(field,[]).duplicate()
	if id not in refs:
		refs.append(id)
		patch(field,refs,true)

func remove_dependency(field: String,id: String) -> void:
	var refs: Array = job().get(field,[]).duplicate()
	refs.erase(id)
	patch(field,refs,true)

func new_dispatch(template: String) -> void:
	remember()
	var id := "dispatch_" + Crypto.new().generate_random_bytes(8).hex_encode()
	var entry := Catalog.fresh(template+" contract")
	entry.brief = "Complete the listed field requirements and return safely."
	entry.reply = "Return filed. Payment authorized."
	match template:
		"Field survey": entry.site = "visitor"
		"Two-station survey":
			entry.site = "visitor"
			entry.second = "marina"
		"Supply hand-in": entry.item = ""
		"Recover and extract": entry.proof = ""
		"Elimination":
			entry.kill = ""
			entry.kill_count = 1
		"Vehicle recovery": entry.vehicle = true
		"Quiet return": entry.quiet = true
		"Repeatable": entry.repeatable = true
	data.Dispatch[id] = entry
	family = "Dispatch"
	selected = id
	tabs.current_tab = 0
	search.clear()
	category.select(0)
	changed()
	refresh()

func archive_dialog() -> void:
	var id := selected
	for other in data.Dispatch:
		if id in data.Dispatch[other].get("requires_all",[]) or id in data.Dispatch[other].get("requires_any",[]):
			status.text = "Referenced by "+data.Dispatch[other].title+". Resolve its prerequisite first."
			return
	var confirmation := ConfirmationDialog.new()
	var published: bool = saved.Dispatch.has(id)
	confirmation.title = "Archive dispatch" if published else "Discard draft"
	confirmation.dialog_text = "Future offers will stop. Accepted terms and historical completion remain valid." if published else "Discard this unpublished definition?"
	add_child(confirmation)
	confirmation.confirmed.connect(func():
		remember()
		if published:
			data.Dispatch[id].archived = true
		else:
			data.Dispatch.erase(id)
			selected = ""
		changed()
		refresh()
		confirmation.queue_free()
	)
	confirmation.canceled.connect(confirmation.queue_free)
	confirmation.popup_centered()

func duplicate_selected() -> void:
	if family != "Dispatch" or job().is_empty():
		status.text = "Duplicate is available for dispatches."
		return
	remember()
	var entry := job().duplicate(true)
	var region := Catalog.spec(entry)
	entry.studio = true
	entry.zone = region[0]
	entry.command = region[2]
	entry.title += " (copy)"
	entry.requires_all = []
	entry.requires_any = []
	entry.repeatable = false
	entry.erase("archived")
	for key in ["extra","trusted","civilian"]:
		entry.erase(key)
	var id := "dispatch_" + Crypto.new().generate_random_bytes(8).hex_encode()
	data.Dispatch[id] = entry
	selected = id
	tabs.current_tab = 0
	changed()
	refresh()

func build_templates() -> void:
	var page := VBoxContainer.new()
	page.name = "Templates"
	tabs.add_child(page)
	label(page,"START WITH A CONTRACT",20,GOLD)
	label(page,"Each template creates a local draft. Choose the real targets, review the return conditions, then publish.",14,MUTED)
	var grid := GridContainer.new()
	grid.columns = 2
	page.add_child(grid)
	for template in ["Extraction","Field survey","Two-station survey","Supply hand-in","Recover and extract","Elimination","Vehicle recovery","Quiet return","Repeatable"]:
		var control := button(grid,template,new_dispatch.bind(template))
		control.custom_minimum_size = Vector2(190,54)
		control.size_flags_horizontal = SIZE_EXPAND_FILL
	label(page,"Additional objective types",17,GOLD)
	label(page,"Unavailable until their authoritative providers can be connected: duration, ordered stages, optional objectives, encounter clearing, photography, device actions, arbitrary zone entry, delivery markers, dialogue triggers, repair, defense, detection, digital uploads and custom narrative outcomes.",14,MUTED)

func build_graph() -> void:
	var page := VBoxContainer.new()
	page.name = "Quest Tree"
	tabs.add_child(page)
	var controls := HBoxContainer.new()
	page.add_child(controls)
	var connection_label := label(controls,"New connection",14,MUTED)
	connection_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	link_mode = OptionButton.new()
	link_mode.add_item("Require all")
	link_mode.add_item("Require any")
	controls.add_child(link_mode)
	graph_filter = OptionButton.new()
	graph_filter.add_item("Dispatch progression")
	graph_filter.add_item("Whole campaign")
	graph_filter.add_item("Narrative routes")
	controls.add_child(graph_filter)
	graph_filter.item_selected.connect(func(_index): show_graph(); fit_graph.call_deferred())
	button(controls,"Fit",fit_graph)
	button(controls,"Auto-layout",func():
		remember()
		positions.clear()
		changed()
		show_graph()
	)
	button(controls,"Open selected",func(): tabs.current_tab=0)
	graph_info = label(page,"Connect dispatches to an authored dispatch. Existing inquiry and ending links show the specialist campaign gates.",13,MUTED)
	graph = GraphEdit.new()
	graph.size_flags_vertical = SIZE_EXPAND_FILL
	graph.minimap_enabled = true
	graph.show_arrange_button = false
	graph.add_valid_left_disconnect_type(0)
	graph.add_valid_right_disconnect_type(0)
	page.add_child(graph)
	graph.connection_request.connect(connect_graph)
	graph.disconnection_request.connect(disconnect_graph)
	graph.node_selected.connect(func(node):
		if graph_refs.has(String(node.name)):
			family = graph_refs[String(node.name)][0]
			selected = graph_refs[String(node.name)][1]
			graph_info.text = "%s  ·  %s" % [family,job().get("title",selected)]
			refresh_list()
	)
	graph.end_node_move.connect(func():
		remember()
		for key in graph_refs:
			var node := graph.get_node_or_null(NodePath(key)) as GraphNode
			if node:
				positions[key] = [node.position_offset.x,node.position_offset.y]
		changed()
	)

func graph_key(type: String,id: String) -> String:
	return type + "_" + id

func dependency_depth(id: String, depths: Dictionary, stack: Array) -> int:
	if depths.has(id):
		return depths[id]
	if id in stack or not data.Dispatch.has(id):
		return 0
	var depth := 0
	var chain := stack + [id]
	var entry: Dictionary = data.Dispatch[id]
	for dependency in entry.get("requires_all",[]) + entry.get("requires_any",[]):
		depth = maxi(depth,1+dependency_depth(dependency,depths,chain))
	depths[id] = depth
	return depth

func show_graph() -> void:
	graph.clear_connections()
	for child in graph.get_children():
		if child is GraphNode:
			graph.remove_child(child)
			child.queue_free()
	graph_refs.clear()
	var counts := {}
	var depths := {}
	for type in ["Dispatch","Inquiry","Ending","Letter"]:
		if (graph_filter.selected==0 and type!="Dispatch") or (graph_filter.selected==2 and type=="Dispatch"):
			continue
		for id in data[type]:
			var entry: Dictionary = data[type][id]
			var key := graph_key(type,id)
			var node := GraphNode.new()
			node.name = key
			node.title = entry.get("title",id)
			node.custom_minimum_size.x = 238
			node.resizable = false
			var subtitle: String = type
			var depth := 0
			if type == "Dispatch":
				depth = dependency_depth(id,depths,[])
				subtitle += "  ·  " + String(Catalog.spec(entry)[0]).capitalize()
				if not entry.get("requires_any",[]).is_empty(): subtitle += " / ANY"
				if not entry.get("requires_all",[]).is_empty(): subtitle += " / ALL"
				if entry.has("case_gate"): subtitle += " / "+entry.get("case_choice","Choose outcome")
			elif type == "Inquiry":
				depth = 1
				subtitle += "  ·  Evidence gate"
			elif type == "Ending":
				depth = 2
				subtitle += "  ·  Terminal route"
			else:
				subtitle += "  ·  Records"
			if not saved[type].has(id):
				subtitle += "  ·  Draft"
			var sub := label(node,subtitle,13,MUTED)
			sub.autowrap_mode = TextServer.AUTOWRAP_OFF
			sub.clip_text = true
			sub.custom_minimum_size.x = 212
			var detail := ""
			match type:
				"Dispatch": detail = "%d scrip  /  Extract" % int(entry.fee)
				"Inquiry": detail = "%d records  /  %d stops" % [entry.records.size(),entry.sites.size()]
				"Ending": detail = "%d return legs" % entry.jobs.size()
				"Letter": detail = "%d records" % entry.records.size()
			var description := label(node,detail,13,GOLD)
			description.autowrap_mode = TextServer.AUTOWRAP_OFF
			description.clip_text = true
			description.custom_minimum_size.x = 212
			node.set_slot(0,type=="Dispatch" or type=="Ending",0,GOLD,type=="Dispatch" or type=="Inquiry" or type=="Ending",0,GOOD)
			graph.add_child(node)
			node.size = Vector2(238,88)
			graph_refs[key] = [type,id]
			var map_index := Catalog.MAPS.keys().find(Catalog.spec(entry)[0]) if type == "Dispatch" else 0
			var lane := "%s/%d/%d" % [type,depth,map_index]
			var index := int(counts.get(lane,0))
			counts[lane] = index+1
			var origin := Vector2(depth*930+map_index*310,index*112+(900 if graph_filter.selected==1 else 0))
			if type == "Inquiry": origin = Vector2(310,index*112)
			elif type == "Ending": origin = Vector2(930,index*112)
			elif type == "Letter": origin = Vector2(0,index*112)
			if positions.has(key):
				origin = Vector2(positions[key][0],positions[key][1])
			node.position_offset = origin
	for id in data.Dispatch:
		var entry: Dictionary = data.Dispatch[id]
		for other in entry.get("requires_all",[]) + entry.get("requires_any",[]):
			draw_link("Dispatch",other,"Dispatch",id)
		if entry.has("case_gate"): draw_link("Inquiry",entry.case_gate,"Dispatch",id)
		if entry.has("ending_gate"): draw_link("Ending",entry.ending_gate,"Dispatch",id)
	if graph_filter.selected != 0:
		var gate := GraphNode.new()
		gate.name = "Campaign_inquiry_gate"
		gate.title = "All four inquiries filed"
		gate.custom_minimum_size.x = 238
		var gate_text := label(gate,"Plus three returned dispatches",13,MUTED)
		gate_text.autowrap_mode = TextServer.AUTOWRAP_OFF
		var gate_note := label(gate,"Route-specific standing applies",13,GOLD)
		gate_note.autowrap_mode = TextServer.AUTOWRAP_OFF
		gate.set_slot(0,true,0,GOLD,true,0,GOOD)
		graph.add_child(gate)
		gate.position_offset = Vector2(620,224)
		for case_id in data.Inquiry:
			graph.connect_node(graph_key("Inquiry",case_id),0,gate.name,0)
		for ending_id in data.Ending:
			graph.connect_node(gate.name,0,graph_key("Ending",ending_id),0)
			if graph_filter.selected==1:
				for dispatch in data.Ending[ending_id].jobs:
					draw_link("Dispatch",dispatch,"Ending",ending_id)

func fit_graph() -> void:
	var bounds := Rect2()
	var first := true
	for child in graph.get_children():
		if child is GraphNode:
			var rect := Rect2(child.position_offset,Vector2(260,95))
			bounds = rect if first else bounds.merge(rect)
			first = false
	if first:
		return
	var available := graph.size - Vector2(100,80)
	graph.zoom = clampf(minf(available.x/maxf(1.0,bounds.size.x),available.y/maxf(1.0,bounds.size.y)),0.25,1.0)
	graph.set_deferred("scroll_offset",bounds.position*graph.zoom - (graph.size-bounds.size*graph.zoom)*0.5)

func draw_link(from_type: String,from_id: String,to_type: String,to_id: String) -> void:
	var source := graph_key(from_type,from_id)
	var target := graph_key(to_type,to_id)
	if graph_refs.has(source) and graph_refs.has(target) and not graph.is_node_connected(source,0,target,0):
		graph.connect_node(source,0,target,0)

func connect_graph(from: StringName,_from_port: int,to: StringName,_to_port: int) -> void:
	if not graph_refs.has(String(from)) or not graph_refs.has(String(to)):
		return
	var source: Array = graph_refs[String(from)]
	var target: Array = graph_refs[String(to)]
	if source[0] != "Dispatch" or target[0] != "Dispatch" or not data.Dispatch[target[1]].get("studio",false) or source == target:
		graph_info.text = "Only authored dispatches accept editable prerequisite connections."
		return
	family = "Dispatch"
	selected = target[1]
	set_dependency("requires_all" if link_mode.selected == 0 else "requires_any",source[1])
	refresh_list()
	var errors := Catalog.cycle_errors(data.Dispatch)
	graph_info.text = "Prerequisite added to working copy." if errors.is_empty() else errors[0] + " — undo or remove the connection before publishing."

func disconnect_graph(from: StringName,_from_port: int,to: StringName,_to_port: int) -> void:
	var source: Array = graph_refs.get(String(from),[])
	var target: Array = graph_refs.get(String(to),[])
	if source.is_empty() or target.is_empty() or source[0] != "Dispatch" or target[0] != "Dispatch":
		graph_info.text = "This connection belongs to the specialist campaign handler."
		return
	family = "Dispatch"
	selected = target[1]
	remember()
	for field in ["requires_all","requires_any"]:
		if job().has(field):
			job()[field].erase(source[1])
	changed()
	show_graph()

func validation() -> Array:
	return Catalog.validate(data,item_defs,skill_defs,records)

func show_tests() -> void:
	clear(diagnostics)
	clear(simulator)
	var results := validation()
	label(diagnostics,"CATALOGUE VALIDATION",20,GOLD)
	if results.is_empty():
		label(diagnostics,"Passed structural and reference checks for all %d entries." % (data.Dispatch.size()+data.Inquiry.size()+data.Ending.size()+data.Letter.size()),15,GOOD)
	else:
		label(diagnostics,"%d blocking errors" % results.size(),15,BAD)
		for issue in results:
			button(diagnostics,"%s  /  %s" % [data.get(issue[0],{}).get(issue[1],{}).get("title",issue[1]),issue[2]],open_issue.bind(issue))
	label(diagnostics,"Seven existing ending routes. Eligibility for dynamic campaign choices is evaluated by the live handler. Physical availability and combat attribution require playtesting.",13,MUTED)
	if family != "Dispatch" or job().is_empty():
		label(simulator,"Select a dispatch to inspect its return evaluator.",14,MUTED)
		return
	button(simulator,"Launch selected dispatch in isolated game",launch_playtest)
	var box := card(simulator,"ISOLATED RETURN SIMULATION  ·  "+job().title,"Controlled facts are evaluated by the same settlement predicate as the game. No reward or profile is written.")
	for line in Catalog.summary(job(),item_defs):
		label(box,line,13,MUTED)
	var facts := {"outcome":"extracted","zone":Catalog.spec(job())[0],"desks":[],"shots":0,"kills":{},"proof":0,"supplies":0,"vehicle":false,"reward_space":false}
	var extraction := CheckButton.new()
	extraction.text = "Successful extraction"
	extraction.button_pressed = true
	box.add_child(extraction)
	extraction.toggled.connect(func(value): facts.outcome = "extracted" if value else "died"; evaluate(facts))
	var maps := OptionButton.new()
	for map in Catalog.MAPS:
		maps.add_item(Catalog.MAPS[map])
		if map == facts.zone:
			maps.select(maps.item_count-1)
	box.add_child(maps)
	maps.item_selected.connect(func(index): facts.zone = Catalog.MAPS.keys()[index]; evaluate(facts))
	for site in [job().get("site",""),job().get("second","")]:
		if site == "":
			continue
		var check := CheckButton.new()
		check.text = "Inspected "+Catalog.SITES.get(site,["",site])[1]
		box.add_child(check)
		check.toggled.connect(func(value):
			if value: facts.desks.append(site)
			else: facts.desks.erase(site)
			evaluate(facts)
		)
	if job().has("kill"):
		sim_count(box,"Personally attributed kills",func(value): facts.kills[job().kill]=value; evaluate(facts))
	if job().has("proof"):
		sim_count(box,"Eligible recovered quantity",func(value): facts.proof=value; evaluate(facts))
	if job().has("item"):
		sim_count(box,"Eligible carried supplies",func(value): facts.supplies=value; evaluate(facts))
	if job().get("quiet",false):
		sim_count(box,"Shots fired",func(value): facts.shots=value; evaluate(facts))
	for pair in [["vehicle","Vehicle registered"],["reward_item","Stash has room"]]:
		if job().has(pair[0]):
			var key := "vehicle" if pair[0] == "vehicle" else "reward_space"
			var check := CheckButton.new()
			check.text = pair[1]
			box.add_child(check)
			check.toggled.connect(func(value): facts[key] = value; evaluate(facts))
	test_result = label(box,"",15)
	evaluate(facts)

func prepare_playtest() -> String:
	if family != "Dispatch" or job().is_empty():
		return ""
	var errors := Catalog.job_errors(selected,job(),data.Dispatch,item_defs,skill_defs,records)
	if not errors.is_empty():
		status.text = "Fix selected dispatch: "+errors[0]
		return ""
	# The separate game process receives a copy and a disposable profile path.
	var nonce := Crypto.new().generate_random_bytes(8).hex_encode()
	var path := "user://quest_studio_playtest_"+nonce+".json"
	var file := FileAccess.open(path,FileAccess.WRITE)
	if file == null:
		status.text = "Could not prepare the isolated playtest."
		return ""
	file.store_string(JSON.stringify({"id":selected,"job":job(),"nonce":nonce}))
	file.close()
	return ProjectSettings.globalize_path(path)

func playtest_arguments(path: String) -> PackedStringArray:
	return ["--path",ProjectSettings.globalize_path(Catalog.source_path("res://")),"res://tools/quest_studio/playtest.tscn","--",path]

func launch_playtest() -> void:
	var path := prepare_playtest()
	if path.is_empty():
		return
	var pid := OS.create_process(OS.get_executable_path(),playtest_arguments(path))
	status.text = "Isolated game launched with the selected dispatch accepted." if pid>0 else "Unable to start the Godot playtest process."

func sim_count(parent: Node, caption: String, action: Callable) -> void:
	var line := row(parent,caption)
	var input := SpinBox.new()
	input.max_value = 1000
	line.add_child(input)
	input.value_changed.connect(func(value): action.call(int(value)))

func evaluate(facts: Dictionary) -> void:
	var missing := Catalog.blockers(job(),facts)
	test_result.text = "Eligible for settlement  ·  %d scrip" % int(job().fee) if missing.is_empty() else "Return remains open\n" + "\n".join(missing)
	test_result.add_theme_color_override("font_color",GOOD if missing.is_empty() else GOLD)

func open_issue(issue: Array) -> void:
	family = issue[0]
	selected = issue[1]
	tabs.current_tab = 0
	refresh()

func save_draft() -> void:
	if not initialized:
		return
	var file := FileAccess.open(draft_path+".tmp",FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify({"data":data,"hashes":source_hashes,"family":family,"selected":selected,"positions":positions},"",false))
	file.flush()
	file.close()
	DirAccess.rename_absolute(ProjectSettings.globalize_path(draft_path+".tmp"),ProjectSettings.globalize_path(draft_path))

func publish() -> void:
	if not paths.has(family):
		status.text = "This specialist handler is available for inspection."
		return
	for type in paths:
		if FileAccess.get_sha256(paths[type]) != source_hashes[type]:
			status.text = "A campaign source changed outside Quest Studio. Reload or recover a copy before publishing."
			return
	var issues := validation()
	if not issues.is_empty():
		tabs.current_tab = 3
		show_tests()
		status.text = "%d blocking errors. Draft retained." % issues.size()
		return
	var path: String = paths[family]
	if FileAccess.get_sha256(path) != source_hashes[family]:
		status.text = "Source changed outside Quest Studio. Reload or recover a copy before publishing."
		return
	if saved[family] == data[family]:
		status.text = "%s catalogue is already published." % family
		return
	var confirmation := ConfirmationDialog.new()
	confirmation.title = "Publish "+family.to_lower()+" catalogue"
	confirmation.dialog_text = "Write the validated working copy to %s?\nPublished definitions load on the next game launch. Accepted dispatch terms remain saved with the survivor." % path
	confirmation.ok_button_text = "Publish"
	add_child(confirmation)
	var publishing := family
	confirmation.confirmed.connect(func(): write_family(publishing); confirmation.queue_free())
	confirmation.canceled.connect(confirmation.queue_free)
	confirmation.popup_centered()

func write_family(type: String) -> void:
	if saved[type] == data[type]:
		status.text = "No changes to publish."
		return
	var path: String = paths[type]
	if FileAccess.get_sha256(path) != source_hashes[type]:
		status.text = "Source changed while confirming. Draft retained."
		return
	var file := FileAccess.open(path+".tmp",FileAccess.WRITE)
	if file == null:
		status.text = "Could not open temporary catalogue. Draft retained."
		return
	file.store_string(JSON.stringify(data[type],"  ",false)+"\n")
	file.flush()
	var error := file.get_error()
	file.close()
	if error != OK or DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),ProjectSettings.globalize_path(path)) != OK:
		status.text = "Could not publish catalogue. Draft retained."
		return
	source_hashes[type] = FileAccess.get_sha256(path)
	saved[type] = data[type].duplicate(true)
	save_draft()
	refresh_list()
	update_status()
	status.text = "%s published successfully. Available on the next game launch." % type
	if after_publish.is_valid():
		after_publish.call()

func reload_dialog() -> void:
	var confirmation := ConfirmationDialog.new()
	confirmation.title = "Reload project catalogue"
	confirmation.dialog_text = "Reload the current published files? Unpublished edits will be kept in a recovery file. You can recover the selected dispatch as an independent draft."
	confirmation.ok_button_text = "Reload"
	confirmation.add_button("Recover selected as copy",true,"copy")
	add_child(confirmation)
	var recovery := job().duplicate(true) if family == "Dispatch" else {}
	if FileAccess.file_exists(draft_path):
		var previous := Catalog.read_json(draft_path+".conflict") if FileAccess.file_exists(draft_path+".conflict") else Catalog.read_json(draft_path)
		if previous.get("hashes") != source_hashes and previous.get("family") == "Dispatch":
			recovery = previous.get("data",{}).get("Dispatch",{}).get(previous.get("selected",""),{}).duplicate(true)
	confirmation.confirmed.connect(func(): reload_sources(); confirmation.queue_free())
	confirmation.custom_action.connect(func(_action):
		reload_sources()
		if not recovery.is_empty():
			var id := "dispatch_" + Crypto.new().generate_random_bytes(8).hex_encode()
			var region := Catalog.spec(recovery)
			recovery.studio = true
			recovery.zone = region[0]
			recovery.command = region[2]
			recovery.title += " (recovered)"
			recovery.requires_all = []
			recovery.requires_any = []
			for key in ["extra","trusted","civilian"]:
				recovery.erase(key)
			data.Dispatch[id] = recovery
			family = "Dispatch"
			selected = id
			changed()
			refresh()
		confirmation.queue_free()
	)
	confirmation.canceled.connect(confirmation.queue_free)
	confirmation.popup_centered()

func reload_sources() -> void:
	if FileAccess.file_exists(draft_path):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(draft_path),ProjectSettings.globalize_path(draft_path+".recovery"))
	for type in paths:
		data[type] = Catalog.read_json(paths[type])
		source_hashes[type] = FileAccess.get_sha256(paths[type])
	data["Ellis recovery"] = ellis_entries()
	saved = data.duplicate(true)
	history.clear()
	future.clear()
	cache.clear()
	refresh()
	save_draft()
