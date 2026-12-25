class_name BuildUI
extends Control
## Windows for the bunker construction system: the catalog, the manage popup for one piece,
## the shared storage browser, a container screen and a plain info panel. One window is open at
## a time. The UI only asks the service to do things; it holds no state beyond what is selected.

signal opened
signal closed
signal said(text: String)

const FINISH_TAB := "__finishes"
const OWNED_TAB := "__owned"
const ALL_TAB := "__all"
const MAX_ROWS := 200

var service: BuildService
var mode: BuildMode
var world: BuildWorld
var thumbs: BuildThumbs
var filter := "all"      # all | owned | ready | missing | locked | trader
var search_focus := false

var kind := ""            # catalog | manage | storage | container | text
var tab := ALL_TAB
var selected := ""
var variant := ""
var search := ""
var manage_id := ""
var container_id := ""
var station_slot := "tray"
var station_gun: ItemStack
var station_archive := false
var _body: Control
var _msg: Label
var _msg_text := ""

func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	hide()

func setup(svc: BuildService, build_mode: BuildMode, build_world: BuildWorld, t: BuildThumbs) -> void:
	service = svc
	mode = build_mode
	world = build_world
	thumbs = t
	theme = UITheme.theme()
	service.changed.connect(_on_changed)

func is_open() -> bool:
	return visible

# ------------------------------------------------------------------ opening and closing

func open_catalog() -> void:
	kind = "catalog"
	_show()

func open_manage(iid: String) -> void:
	if not service.st().instances.has(iid):
		return
	kind = "manage"
	manage_id = iid
	_show()

func open_storage() -> void:
	kind = "storage"
	_show()

func open_station(iid: String, capability: String) -> void:
	if capability not in ["display","crafting"] or not world.pieces.has(iid):
		return
	manage_id = iid
	kind = capability
	station_slot = "tray"
	station_gun = null
	station_archive = false
	_msg_text = ""
	_show()

func open_container(iid: String) -> void:
	var inst: Dictionary = service.st().instances.get(iid, {})
	if inst.is_empty() or not service.st().containers.has(String(inst.container)):
		return
	kind = "container"
	container_id = iid
	_show()

func open_text(title: String, text: String) -> void:
	kind = "text"
	manage_id = ""
	_msg_text = ""
	_show({"title": title, "text": text})

var _extra: Dictionary = {}

func _show(extra := {}) -> void:
	_extra = extra
	var was := visible
	show()
	_rebuild()
	if not was:
		UITheme.Design.reveal(self,"Build")
		UITheme.Design.SOUND.play("launch","Build")
		opened.emit()

var gunsmith

func request_leave() -> void:
	if is_instance_valid(gunsmith):
		gunsmith.request_leave()
	else:
		close()

func close() -> void:
	if not visible:
		return
	_clear()
	hide()
	closed.emit()

func _clear() -> void:
	gunsmith = null
	if _body != null:
		_body.queue_free()
		_body = null

func _on_changed(_k: String, _id: String) -> void:
	if visible and kind != "container":
		_rebuild.call_deferred()

func refresh() -> void:
	_rebuild.call_deferred()

## Rebuild after typing in the search box, keeping the caret in it.
func refresh_soon() -> void:
	search_focus = true
	_rebuild.call_deferred()

func say(text: String) -> void:
	said.emit(text)
	_msg_text = text
	if _msg != null and is_instance_valid(_msg):
		_msg.text = text

# ------------------------------------------------------------------ shell

func _rebuild() -> void:
	if not visible:
		return
	_clear()
	var dim := UITheme.backdrop(0.82)
	_body = dim
	add_child(dim)
	var title := ""
	var vp := get_viewport_rect().size
	var min_size := Vector2(clampf(vp.x * 0.92, 900.0, 1560.0), clampf(vp.y * 0.88, 520.0, 960.0))
	match kind:
		"catalog": title = "BUILD CATALOG"
		"manage": title = "MANAGE"
		"storage": title = "BUNKER STORAGE"
		"container": title = "CONTAINER"
		"display": title = "FIELD CASE"
		"crafting": title = "WEAPON MAINTENANCE"
		"text": title = String(_extra.get("title", ""))
	if kind == "text" and title == "Gunsmith":
		var bench := preload("res://scripts/gunsmith/panel.gd").new()
		gunsmith = bench
		bench.setup(world.pieces.get(_extra.text), close)
		dim.add_child(bench)
		return
	if kind == "text":
		min_size = Vector2(minf(vp.x - 24, 1080), minf(vp.y - 24, 644)) if title=="Garage" else Vector2(520,220)
	elif kind == "manage":
		min_size = Vector2(560, 380)
	elif kind in ["display","crafting"]:
		min_size = Vector2(908, minf(vp.y * .88,710))
	var holder := CenterContainer.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.add_child(holder)
	var box := UITheme.window(holder, title, min_size)
	box.get_node("Title").text = "BUNKER    /    "+title.to_upper()
	box.get_node("Title").add_theme_color_override("font_color",UITheme.Design.RUST)
	box.get_parent().add_theme_stylebox_override("panel",UITheme.surface(Color("131b1af7"),Color("7d624b"),14,12))
	if kind=="catalog":
		box.get_node("Title").text="BUNKER    /    CONSTRUCTION"
		box.get_node("Title").add_theme_font_size_override("font_size",26)
	match kind:
		"catalog": _catalog(box)
		"manage":
			var scroll := ScrollContainer.new()
			scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			scroll.size_flags_vertical = SIZE_EXPAND_FILL
			box.add_child(scroll)
			var detail := VBoxContainer.new()
			detail.size_flags_horizontal = SIZE_EXPAND_FILL
			scroll.add_child(detail)
			_manage(detail)
		"storage": _storage(box)
		"container": _container(box)
		"display", "crafting":
			preload("res://scripts/build/station_panel.gd").populate(self, box, world.pieces.get(manage_id))
		"text":
			if title=="Garage":
				box.add_child(preload("res://scripts/ui/garage_view.gd").new())
			else:
				box.add_child(UITheme.wrapped(String(_extra.get("text","")),UITheme.TEXT,480))
	_msg = UITheme.label(_msg_text, 14, UITheme.WARN)
	box.add_child(_msg)
	box.add_child(UITheme.button("Close", close, 140))

# ------------------------------------------------------------------ catalog

func _catalog(box: VBoxContainer) -> void:
	var cat := BuildCatalog.new()
	box.add_child(cat)
	var vp := get_viewport_rect().size
	cat.setup(self, clampf(vp.x * 0.92, 900.0, 1560.0) - 36.0, clampf(vp.y * 0.88, 520.0, 960.0) - 120.0)
	if search_focus and cat._search != null:
		search_focus = false
		cat._search.grab_focus.call_deferred()
		cat._search.caret_column = cat._search.text.length()

## Ids shown in the middle of the catalog for the current category, filter and search.
func visible_ids() -> Array:
	var out: Array = []
	var q := search.strip_edges().to_lower()
	if tab == FINISH_TAB:
		for id in BuildDefs.finish_ids():
			if bool(BuildDefs.finish(id).get("default", false)):
				continue
			if q == "" or String(BuildDefs.finish(id).name).to_lower().contains(q):
				out.append(id)
		return out
	for id in BuildDefs.buildable_ids():
		var def := BuildDefs.buildable(id)
		if tab == OWNED_TAB:
			if int(service.st().owned.get(id, 0)) <= 0:
				continue
		elif tab != ALL_TAB and String(def.get("category", "")) != tab:
			continue
		if q != "" and not String(def.name).to_lower().contains(q):
			continue
		var st := String(service.catalog_status(id).status)
		match filter:
			"owned":
				if st != "owned" and int(service.st().owned.get(id, 0)) <= 0:
					continue
			"ready":
				if st != "ready":
					continue
			"missing":
				if st != "missing_materials":
					continue
			"locked":
				if st != "locked_blueprint" and st != "locked_progress":
					continue
			"trader":
				if String(def.method) != "purchase_only":
					continue
		out.append(id)
	out.sort_custom(func(a, b): return _rank(a) < _rank(b))
	return out

## Display order: what you can do now first, then what is short, then what is out of reach.
func _rank(id: String) -> int:
	return {"owned": 0, "ready": 1, "missing_materials": 2, "locked_blueprint": 3, "locked_progress": 3, "purchase_only": 4, "upgrade_only": 5}.get(String(service.catalog_status(id).status), 6)

# ------------------------------------------------------------------ manage

func _manage(box: VBoxContainer) -> void:
	var inst: Dictionary = service.st().instances.get(manage_id, {})
	if inst.is_empty():
		box.add_child(UITheme.label("That is not there any more.", 15, UITheme.WARN))
		return
	var def := BuildDefs.buildable(String(inst.def))
	var vname := String(BuildDefs.variants(def).get(inst.variant, {}).get("name", ""))
	box.add_child(UITheme.label("%s%s" % [String(def.name), (" - " + vname) if vname != "" else ""], 20, UITheme.ACCENT))
	var phase := String(inst.phase)
	var up: Dictionary = inst.upgrade
	if def.get("desc","") != "" and (phase != "completed" or not def.has("commission")):
		box.add_child(UITheme.wrapped(def.desc,UITheme.DIM,510))
	for cap in def.get("capabilities",[]):
		if cap.type == "gunsmith" and phase == "completed":
			var services := ["Assembly"]
			if cap.tier >= 2:
				services.append("Range")
			if cap.tier >= 3:
				services.append("Finishes and batch work")
			box.add_child(UITheme.wrapped(" · ".join(services)+"   /   %d%% parts fee" % cap.fee,UITheme.DIM,510))
		elif cap.type != "gunsmith" and BuildCaps.TYPES.has(cap.type):
			box.add_child(UITheme.wrapped(BuildCaps.TYPES[cap.type],UITheme.DIM,510))
	if not up.is_empty():
		var next := BuildDefs.buildable(up.target)
		box.add_child(UITheme.wrapped("Upgrade   /   "+next.name+"\n"+next.get("desc",""),UITheme.ACCENT,510))
	var line := ""
	match phase:
		"under_construction":
			var p := service.progress(inst)
			line = "Under construction: %s left." % BuildDefs.duration_text(p.remaining)
		"ready_to_finalize":
			line = "Construction is finished. Finalize to use it."
		"completed":
			line = "Complete"
			if not up.is_empty():
				var pu := service.progress(up)
				line = "Upgrade in progress · current facilities remain available · %s left." % BuildDefs.duration_text(pu.remaining) if not pu.ready else "Upgrade finished. Finalize it."
	var remaining := UITheme.wrapped(line,UITheme.TEXT,510)
	box.add_child(remaining)
	if phase=="under_construction" or not up.is_empty():
		var bar := ProgressBar.new()
		bar.max_value=1.0
		bar.step=0.001
		bar.value=service.progress(inst if phase=="under_construction" else up).frac
		bar.custom_minimum_size.y=18
		bar.add_theme_stylebox_override("fill",UITheme.fill_box(UITheme.Design.RUST))
		box.add_child(bar)
		var clock := Timer.new()
		clock.wait_time=0.5
		clock.autostart=true
		clock.timeout.connect(func():
			if visible and kind=="manage" and service.st().instances.has(manage_id):
				var job:Dictionary=inst if phase=="under_construction" else up
				if job.has("done"):
					var timing := service.progress(job)
					bar.value=timing.frac
					var task := "Construction" if phase=="under_construction" else "Upgrade"
					remaining.text=task+" finished. Finalize it." if timing.ready else task+"   /   "+BuildDefs.duration_text(timing.remaining)+" left.")
		bar.add_child(clock)
	var how := "built from raw materials" if String(inst.provenance.get("method", "")) == "constructed" else "bought packed"
	box.add_child(UITheme.label("Origin: " + how, 14, UITheme.DIM))
	var kids := service.st().children_of(manage_id)
	if not kids.is_empty():
		box.add_child(UITheme.label("%d item(s) resting on it." % kids.size(), 14, UITheme.DIM))
	var actions := HFlowContainer.new()
	actions.add_theme_constant_override("h_separation", 8)
	box.add_child(actions)
	if phase == "ready_to_finalize":
		actions.add_child(UITheme.button("Finalize", func():
			world.finalize(manage_id)
			_rebuild(), 200))
	if phase == "completed" and up.is_empty():
		actions.add_child(UITheme.button("Relocate (free)", func():
			var id := manage_id
			close()
			mode.start_relocating(id), 200))
		if BuildDefs.is_storage(def) and service.st().containers.has(String(inst.container)):
			actions.add_child(UITheme.button("Open storage", func(): open_container(manage_id), 200))
		for opt: Dictionary in service.upgrade_options(manage_id):
			var target := BuildDefs.buildable(opt.target)
			var check := service.upgrade_check(manage_id,opt.id)
			var column := VBoxContainer.new()
			actions.add_child(column)
			var time := BuildDefs.duration_text(opt.duration) if opt.duration > 0 else "Ready now"
			var upgrade := UITheme.button("%s · %s" % [opt.name,time], func():
				var r := service.begin_upgrade(manage_id, String(opt.id))
				say(("Ready to finalize." if opt.duration == 0 else "Upgrade started.") if r.ok else String(r.reason))
				_rebuild(), 380)
			column.add_child(upgrade)
			column.add_child(UITheme.wrapped(BuildDefs.cost_text(opt.cost)+"\n"+str(target.get("desc","")),UITheme.DIM,380))
			if not check.ok:
				column.add_child(UITheme.wrapped(check.reason,UITheme.WARN,380))
		var blockers := service.dismantle_blockers(manage_id)
		var d := UITheme.button("Dismantle (materials returned)", func():
			var r := service.dismantle(manage_id)
			if r.ok:
				close()
				mode.flash("Dismantled: materials returned.")
			else:
				say(String(r.reason)), 300)
		d.disabled = not blockers.is_empty()
		actions.add_child(d)
		if not blockers.is_empty():
			box.add_child(UITheme.wrapped("Cannot dismantle yet: " + "; ".join(PackedStringArray(blockers)) + ".", UITheme.WARN, 520))
	elif phase == "completed" and not up.is_empty():
		var pu2 := service.progress(up)
		if pu2.ready:
			actions.add_child(UITheme.button("Finalize upgrade", func():
				world.finalize_upgrade(manage_id)
				_rebuild(), 220))
		actions.add_child(UITheme.button("Cancel upgrade (refund)", func():
			var r := service.cancel_upgrade(manage_id)
			say("Upgrade cancelled." if r.ok else String(r.reason))
			_rebuild(), 260))
	elif phase != "completed":
		actions.add_child(UITheme.button("Cancel (full refund)", func():
			var r := service.cancel(manage_id)
			if r.ok:
				close()
				mode.flash("Cancelled: materials returned.")
			else:
				say(String(r.reason)), 260))

# ------------------------------------------------------------------ storage browser

func _storage(box: VBoxContainer) -> void:
	box.add_child(UITheme.wrapped("Everything you carry, the stash and every container, in one list. Moving an item here moves the real stack.", UITheme.DIM, 760))
	var field := LineEdit.new()
	field.placeholder_text = "Search by name"
	field.text = search
	field.custom_minimum_size = Vector2(320, 0)
	field.text_changed.connect(func(t: String):
		search = t
		_fill_storage.call_deferred())
	box.add_child(field)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(780, 380)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	_storage_list = VBoxContainer.new()
	_storage_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_storage_list)
	_fill_storage()

var _storage_list: VBoxContainer

func _fill_storage() -> void:
	if _storage_list == null or not is_instance_valid(_storage_list):
		return
	for c in _storage_list.get_children():
		c.queue_free()
	var rows: Array = service.inv.listing(search)
	var sources: Array = service.inv.sources()
	var shown := 0
	for r: Dictionary in rows:
		if shown >= MAX_ROWS:
			_storage_list.add_child(UITheme.label("... %d more. Narrow the search." % (rows.size() - shown), 14, UITheme.DIM))
			break
		shown += 1
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		_storage_list.add_child(line)
		line.add_child(ItemIcons.rect(String(r.id), Vector2(54, 28)))
		var name := UITheme.label("%s ×%d" % [r.name, int(r.count)], 15)
		name.custom_minimum_size = Vector2(280, 0)
		line.add_child(name)
		var where := UITheme.label(String(r.source), 14, UITheme.DIM)
		where.custom_minimum_size = Vector2(160, 0)
		line.add_child(where)
		var opt := OptionButton.new()
		opt.add_item("Move to...")
		var keys: Array = [""]
		for s: Dictionary in sources:
			if String(s.key) != String(r.key):
				opt.add_item(String(s.label))
				keys.append(String(s.key))
		var stack: ItemStack = r.stack
		opt.item_selected.connect(func(i: int):
			if i <= 0:
				return
			var res := service.transfer(stack, String(keys[i]))
			say("Moved." if res.ok else String(res.reason)))
		line.add_child(opt)
	if rows.is_empty():
		_storage_list.add_child(UITheme.label("Nothing found.", 15, UITheme.DIM))

# ------------------------------------------------------------------ container

func _container(box: VBoxContainer) -> void:
	var inst: Dictionary = service.st().instances.get(container_id, {})
	var grid: InvGrid = service.st().containers.get(String(inst.get("container", "")))
	if grid == null:
		box.add_child(UITheme.label("That container is gone.", 15, UITheme.WARN))
		return
	var def := BuildDefs.buildable(String(inst.get("def", "")))
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(1000, 560)
	box.add_child(holder)
	var panel := InventoryPanel.new()
	holder.add_child(panel)
	panel.setup(Profile.loadout, "hub")
	panel.set_other(grid, String(def.get("name", "Container")))
	panel.notice.connect(say)
	if not grid.changed.is_connected(_container_changed):
		grid.changed.connect(_container_changed)

func _container_changed() -> void:
	if visible and kind == "container":
		service.profile.save()
