extends Control
const UI := preload("res://scripts/field_os/ui.gd")
const Store := preload("res://scripts/field_os/store.gd")
const Pages := preload("res://scripts/field_os/pages.gd")
var host
var svc
var prefs: Dictionary
var active := ""
var content := Control.new()
var bar := HBoxContainer.new()
var status: Label
var banner: Label
var title: Label
var page
var memory := {}
var rebind := ""
var _remaining := 0.0
var _next := 0.0
var _pending := false

func setup(h) -> void:
	host = h
	svc = h.svc
	prefs = svc.data.prefs
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var layout := VBoxContainer.new()
	layout.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	layout.offset_left = 16
	layout.offset_right = -16
	layout.offset_bottom = -10
	layout.offset_top = 7
	add_child(layout)
	var header := UI.row(layout)
	UI.label(header, "▰  FIELD OS", 23, UI.GOLD)
	title = UI.label(header, "", 21)
	banner = UI.label(header, "", 18, UI.GOLD)
	banner.clip_text = true
	banner.size_flags_horizontal = SIZE_EXPAND_FILL
	status = UI.label(header, "", 17, UI.DIM)
	layout.add_child(UI.grow(content))
	layout.add_child(bar)
	content.add_child(h.panel)
	h.map_screen.svc = svc
	content.add_child(h.map_screen)
	svc.notice.connect(_notice)
	svc.changed.connect(refresh)
	reskin()

func reskin() -> void:
	theme = UI.skin(prefs.theme)
	host.panel.theme = theme
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), UI.COLORS[prefs.theme].darkened(0.64))
	if prefs.wall == 1:
		for x in range(0, int(size.x), 38):
			draw_line(Vector2(x,0), Vector2(x,size.y), Color(1,1,1,0.055))
		for y in range(0, int(size.y), 38):
			draw_line(Vector2(0,y), Vector2(size.x,y), Color(1,1,1,0.055))
	elif prefs.wall == 2:
		for i in 30:
			draw_arc(size * Vector2(0.82,0.7), i*38, 0, TAU, 100, Color(0.8,1,0.9,0.09), 2)
	draw_line(Vector2(16,41), Vector2(size.x-16,41), UI.COLORS[prefs.theme].lightened(0.27))

func _notice(text: String, critical: bool) -> void:
	banner.text = "    " + text
	_remaining = 4.0
	if critical and prefs.critical and host.is_open:
		Sfx.ui("ui_error", -14)

func _process(dt: float) -> void:
	_remaining -= dt
	_next -= dt
	if _next <= 0.0:
		_next = 0.3
		var unread := 0
		for m in svc.data.mail:
			unread += int(m.unread)
		status.text = "%s     %02d UNREAD     %s" % [svc.link if svc.link != "" else "OFFLINE", unread, Time.get_time_string_from_system().left(5)]
		if _remaining <= 0:
			banner.text = ""
			if not svc.jobs.is_empty():
				var job: Dictionary = svc.jobs.values()[0]
				banner.text = "    %s   %d%%   %s" % [job.file.title, 100*job.elapsed/job.file.get("seconds",3), "PAUSED" if job.paused else ""]
		if page:
			page.refresh_data()

func refresh() -> void:
	if not _pending and host.is_open and active not in ["Inventory", "Navigation"]:
		_pending = true
		_rebuild.call_deferred()

func _rebuild() -> void:
	_pending = false
	if host.is_open:
		activate(active)

func suspend() -> void:
	rebind = ""
	host.panel.hide()
	host.map_screen.hide()
	if page:
		page.deactivate()
		content.remove_child(page)
		page.queue_free()
		page = null

func activate(id: String) -> void:
	if host.panel.dragging() or is_instance_valid(host.panel.mod_panel):
		return
	if id == "Inventory" and active == id and host.panel.visible:
		return
	suspend()
	active = id
	prefs.last = id
	title.text = "  /   " + id.to_upper()
	for child in bar.get_children():
		bar.remove_child(child)
		child.queue_free()
	for app in ["Home"] + prefs.pins:
		UI.button(bar, app, activate.bind(app), app == id)
	var spacer := Control.new()
	bar.add_child(UI.grow(spacer))
	UI.button(bar, "Alerts", activate.bind("Alerts"), id == "Alerts")
	UI.button(bar, "Close", host._set_open.bind(false))
	if id == "Inventory":
		host.panel.show()
		host.panel.rebuild()
	else:
		page = Pages.new()
		content.add_child(page)
		memory.get_or_add(id, {})
		page.initialize(self, memory[id])
		page.activate()
	_next = 0.0

func bind_key(e: InputEvent) -> bool:
	if rebind == "":
		return false
	if e is InputEventKey and e.pressed and not e.echo:
		if e.physical_keycode != KEY_ESCAPE:
			if e.physical_keycode in [DevConsole.TOGGLE_KEY, KEY_W, KEY_A, KEY_S, KEY_D, KEY_SHIFT, KEY_CTRL, KEY_ALT, KEY_R, KEY_F]:
				_notice("Reserved gameplay key",false)
				return true
			for action in Game.ACTIONS:
				if action == "build_catalog" and rebind == "inventory":
					continue
				if action != rebind and InputMap.event_is_action(e, action):
					_notice("Already assigned", false)
					return true
			prefs.keys[rebind] = e.physical_keycode
			Store.bind_keys(prefs)
		rebind = ""
		refresh()
	return true
