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
var history: Array[String] = []
var memory := {}
var rebind := ""
var _remaining := 0.0
var _next := 0.0
var _pending := false
static var initialized := false
var startup:Control
var _boot_time := 0.0
var _critical := false
var _interference := false
const Design := preload("res://scripts/ui/instruments.gd")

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
	layout.offset_top = 9
	add_child(layout)
	var header := UI.row(layout)
	Design.brand(header,"FIELD","FIELD OS",UI.GOLD,34)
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
	startup = Control.new()
	startup.mouse_filter = MOUSE_FILTER_IGNORE
	startup.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	startup.draw.connect(_boot)
	startup.hide()
	add_child(startup)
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
	draw_line(Vector2(16,46), Vector2(size.x-16,46), UI.COLORS[prefs.theme].lightened(0.27))

func _boot() -> void:
	var a := clampf(_boot_time*7,0,1)
	startup.draw_rect(Rect2(Vector2.ZERO,size),Color("101915"))
	Design.emblem(startup,"FIELD",Vector2(104,140),94,UI.GOLD)
	startup.draw_string(Design.FACE,Vector2(226,220),"FIELD OS",HORIZONTAL_ALIGNMENT_LEFT,-1,98,UI.TEXT)
	Design.ruler(startup,Rect2(104,274,1140,14),UI.DIM)
	var rows := ["FOT-08   /   LOCAL START","Display   %s" % host.device.RES,"Archive   %d MB" % svc.capacity(),"Mounted   %d applications" % prefs.apps.size(),"Ready     "+active]
	for i in rows.size():
		if _boot_time<0.72-i*0.085:
			startup.draw_string(Design.MONO,Vector2(110,358+56*i),">  "+rows[i],HORIZONTAL_ALIGNMENT_LEFT,-1,28,UI.GOLD if i==4 else UI.TEXT)
	startup.modulate.a = a

func startup_sequence() -> void:
	if initialized:
		return
	initialized = true
	if not Game.settings.ui_reduce_motion:
		_boot_time = 0.72
		startup.show()
	if prefs.audio:
		Design.SOUND.play("boot","Home",0.0,host.player)

func _notice(text: String, critical: bool) -> void:
	if _critical and _remaining>0 and not critical:
		return
	_critical = critical
	banner.text = ("!  " if critical else ">  ") + text
	banner.add_theme_color_override("font_color",UI.RED if critical else UI.GOLD)
	_remaining = 6.0 if critical else 3.8
	if critical and prefs.critical and host.is_open:
		Design.SOUND.play("urgent",active)
		host.device.refresh(0.5)
	elif host.is_open and prefs.audio:
		Design.SOUND.play("notice",active)

func _process(dt: float) -> void:
	if startup.visible:
		_boot_time -= dt
		startup.visible = _boot_time>0 and host.is_open
		startup.queue_redraw()
	_remaining -= dt
	_next -= dt
	if _next <= 0.0:
		_next = 0.3
		var affected:bool = svc.jammed or svc.radio_blocked
		if active=="Network" and affected and not _interference:
			host.device.refresh(0.48)
		_interference=affected and active=="Network"
		var unread := 0
		for m in svc.data.mail:
			unread += int(m.unread)
		status.text = "%s     %02d UNREAD     %s" % [("BUNKER LAN" if svc.computer() else "UPLINK" if svc.online() else "LOCAL" if svc.link != "" else "OFFLINE"), unread, Time.get_time_string_from_system().left(5)]
		if _remaining <= 0:
			banner.text = ""
			banner.add_theme_color_override("font_color",UI.GOLD)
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
	# A change of network or transfer state must not interrupt a field copy
	# being read or replayed. The Reference tab still needs a normal rebuild.
	if page and page.live.has("reader") and page.mem.get("records", false):
		return
	if host.is_open and active not in ["Inventory","Navigation"]:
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

func back() -> void:
	if not history.is_empty() and not host.panel.dragging() and not is_instance_valid(host.panel.mod_panel):
		activate(history.pop_back(),false)

func activate(id: String, remember := true) -> void:
	if host.panel.dragging() or is_instance_valid(host.panel.mod_panel):
		return
	if id == "Inventory" and active == id and host.panel.visible:
		return
	var changed := active!=id
	if remember and changed and active != "":
		history.append(active)
		if history.size() > 12:
			history.pop_front()
	suspend()
	active = id
	if changed:
		var screen:Dictionary=svc.Displays.snapshot(svc.providers,&"device_condition")
		if not screen.is_empty():
			host.device.refresh(clampf(float(screen.get("fault",0)),0,1))
		Design.reveal(content,id)
		if prefs.audio:
			Design.SOUND.play("launch",id,Infection.level(Profile.infection)*0.01 if id=="HELIX" else 0.0)
	title.add_theme_color_override("font_color",Design.accent(id))
	prefs.last = id
	title.text = "  /   " + id.to_upper()
	for child in bar.get_children():
		bar.remove_child(child)
		child.queue_free()
	if not history.is_empty():
		UI.button(bar,"Back",back).tooltip_text = history.back()
	for app in ["Home"] + prefs.pins:
		var b := UI.button(bar,app,activate.bind(app),app==id)
		b.add_theme_font_size_override("font_size",18)
		b.custom_minimum_size.y=50
		if app!=id:
			b.add_theme_stylebox_override("normal",UITheme.surface(Color.TRANSPARENT,UI.GOLD,13,6))
		else:
			b.add_theme_stylebox_override("normal",UITheme.surface(UI.GOLD,UI.GOLD,13,6))
			b.add_theme_color_override("font_color",Design.INK)
		var action:String = {"Inventory":"inventory","Navigation":"map","Medical":"field_medical","Operations":"field_operations"}.get(app,"")
		if action!="":
			b.tooltip_text = Game.binding_label(action)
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
			var why := Game.binding_conflict(rebind,e)
			if why != "":
				_notice(why + "  /  Retry or Esc",false)
				return true
			prefs.keys[rebind] = e.physical_keycode
			Store.bind_keys(prefs)
		rebind = ""
		refresh()
	return true
