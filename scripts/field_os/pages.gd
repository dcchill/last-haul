extends VBoxContainer
## Short-lived presentation. Per-app selections live in shell memory.
const Design := preload("res://scripts/ui/instruments.gd")
const Art := preload("res://scripts/field_os/plates.gd")
const Press := preload("res://scripts/ui/press.gd")
const UI := preload("res://scripts/field_os/ui.gd")
const Evidence := preload("res://scripts/lore/evidence.gd")
const Reader := preload("res://scripts/field_os/evidence_reader.gd")
const Flow := preload("res://scripts/ui/workflow.gd")
const Manual := preload("res://scripts/field_os/manual.gd")
const Operations := preload("res://scripts/field_os/operations.gd")
var shell
var host
var svc
var mem: Dictionary
var data: Dictionary
var prefs: Dictionary
var raid: Raid
var player: Player
var map: MapScreen
var active: String
var live := {}
var feed
var media
var left: VBoxContainer
var right: VBoxContainer

func initialize(owner_shell, state: Dictionary) -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	shell = owner_shell
	host = shell.host
	svc = host.svc
	player = host.player
	map = host.map_screen
	raid = host.raid
	mem = state
	data = svc.data
	prefs = data.prefs
	active = shell.active

func activate() -> void:
	match active:
		"Home": home()
		"Settings": settings()
		"Navigation": navigation()
		"Medical": medical()
		"Field Guide": field_guide()
		"HELIX": helix()
		"Inventory": pass
		"Alerts":
			split()
			head(left, "NOTIFICATION HISTORY")
			if data.alerts.is_empty():
				Art.add(left,"Alerts",UI.GOLD,260)
				body(left,"No notifications")
			for text in data.alerts:
				body(left, text)
			head(right, "TRANSFER QUEUE")
			tasks(right)
		_: extra()
	if right and right.get_parent() is ScrollContainer:
		Flow.restore_scroll(right.get_parent(),mem.get("detail_scroll",0))
	refresh_data()

func deactivate() -> void:
	if live.has("assay"):
		mem.hx_page = live.assay.page
		mem.hx_family = live.assay.id
	if feed:
		feed.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if media:
		media.stop()
	if map.get_parent() != host.shell.content:
		map.reparent(host.shell.content, false)
		map.hide()
	if right and right.get_parent() is ScrollContainer:
		mem.detail_scroll = right.get_parent().scroll_vertical
	if left:
		mem.scroll = left.get_parent().scroll_vertical

func split(ratio := 1.0) -> void:
	var row := UI.row(self)
	UI.grow(row)
	left = UI.column(row, ratio)
	right = UI.column(row)
	left.get_parent().set_deferred("scroll_vertical", mem.get("scroll", 0))

func head(c, s: String) -> void:
	var label := UI.label(c,s,26 if c.get_child_count()==0 else 22,Design.accent(active),true)
	label.add_theme_font_override("font",Design.FACE)

func body(c, s: String) -> Label:
	return UI.label(c, s, 20, UI.TEXT, true)

func choose(key: String, value) -> void:
	mem[key] = value
	if right and right.get_parent() is ScrollContainer:
		right.get_parent().scroll_vertical = 0
	shell.refresh()

func change(key: String, value) -> void:
	prefs[key] = value
	shell.reskin()
	shell.refresh()

func report(why: String) -> void:
	if why != "":
		svc.notify(why)
	shell.refresh()

func home() -> void:
	var picture := Control.new()
	picture.mouse_filter=MOUSE_FILTER_IGNORE
	picture.material=Press.additive()
	add_child(picture)
	picture.draw.connect(_cover.bind(picture))
	live.cover=picture
	var grid := GridContainer.new()
	grid.columns = 2
	grid.custom_minimum_size.x = 808
	grid.add_theme_constant_override("h_separation",18)
	grid.add_theme_constant_override("v_separation",3)
	grid.size_flags_vertical=SIZE_EXPAND_FILL
	grid.size_flags_horizontal=SIZE_SHRINK_END
	add_child(grid)
	for i in prefs.apps.size():
		var id: String = prefs.apps[i]
		var b := UI.button(grid, "", shell.activate.bind(id))
		UI.grow(b)
		b.add_theme_stylebox_override("normal",StyleBoxEmpty.new())
		b.mouse_default_cursor_shape=CURSOR_POINTING_HAND
		b.draw.connect(_tile.bind(b,id,i))
	var foot := UI.label(self,("  "+String(data.alerts[0])) if not data.alerts.is_empty() else "  FOT–08   /   PERSONAL UNIT",18,UI.DIM)
	foot.clip_text=true

func _cover(c:Control) -> void:
	var location:String=raid.zone.display_name if raid else "Bunker"
	var accent:=UI.GOLD
	c.draw_texture_rect(Press.PORTER,Rect2(16,2,448,421),false,Color(accent,0.86))
	var sz := 56
	while sz>26 and Design.FACE.get_string_size(location.to_upper(),HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x>474:
		sz-=2
	c.draw_string(Design.FACE,Vector2(25,462),location.to_upper(),HORIZONTAL_ALIGNMENT_LEFT,474,sz,UI.TEXT)
	var data_rows:=[["HEALTH","%d / %d"%[Profile.health,Profile.max_health()]],["SPACE FREE","%d MB"%(svc.capacity()-svc.used())],["TRANSFERS",str(svc.jobs.size()) if not svc.jobs.is_empty() else "IDLE"]]
	for n in data_rows.size():
		c.draw_string(Design.MONO,Vector2(27,508+33*n),data_rows[n][0],HORIZONTAL_ALIGNMENT_LEFT,-1,19,UI.DIM)
		c.draw_string(Design.MONO,Vector2(228,508+33*n),data_rows[n][1],HORIZONTAL_ALIGNMENT_LEFT,-1,21,accent if n==2 else UI.TEXT)

func _tile(b: Button, id: String, i: int) -> void:
	var gold:Color = UI.GOLD if b.is_hovered() else Design.ACCENTS.get(id,UI.GREEN)
	var mid:=b.size.y*0.5
	var pos:=Vector2(17,mid-23)
	var shortcut:String = {"Inventory":"inventory","Navigation":"map","Medical":"field_medical","Operations":"field_operations"}.get(id,"")
	var code := Game.key_hint(shortcut) if shortcut!="" else ""
	if code!="":
		b.draw_string(Design.MONO,Vector2(b.size.x-96,mid),code,HORIZONTAL_ALIGNMENT_RIGHT,80,19,UI.GOLD)
	b.draw_string(Design.FACE,Vector2(87,mid),id,HORIZONTAL_ALIGNMENT_LEFT,-1,30,UI.TEXT)
	var sub := "PINNED" if id in prefs.pins else "INSTALLED"
	if id=="deCay" and not DeCay.online(svc):
		sub="LOCKED   /   BUNKER PC"
	elif id=="Messages":
		sub="%d UNREAD"%data.mail.filter(func(m):return m.unread).size()
	elif id=="Network":
		sub=svc.link if svc.link else "OFFLINE"
	b.draw_string(Design.MONO,Vector2(89,mid+27),sub,HORIZONTAL_ALIGNMENT_LEFT,292,17,gold)
	if i<10:
		b.draw_dashed_line(Vector2(86,b.size.y),Vector2(b.size.x-20,b.size.y),Color(UI.DIM,0.25),1,3)
	b.draw_set_transform(pos,0,Vector2.ONE*1.95)
	var paths := {
		"Inventory":[[3,6,7,6,7,2,17,2,17,6,21,6,21,22,3,22,3,6],[3,12,21,12],[12,10,12,15]],
		"Navigation":[[2,21,11,2,21,21,11,16,2,21]], "Medical":[[9,2,15,2,15,9,22,9,22,15,15,15,15,22,9,22,9,15,2,15,2,9,9,9,9,2]],
		"Operations":[[2,12,9,19,22,4],[2,4,10,4],[15,20,22,20]],
		"HELIX":[[4,1,6,6,18,17,20,23],[20,1,18,6,6,17,4,23],[7,4,17,4],[7,20,17,20]],
		"Intelligence":[[1,20,1,4,9,4,12,8,23,8,23,20,1,20],[1,11,23,11]],
		"Network":[[1,8,6,5,12,4,18,5,23,8],[5,13,12,10,19,13],[9,18,12,16,15,18],[11,21,13,21]],
		"Field Guide":[[12,21,1,18,1,3,12,6,23,3,23,18,12,21,12,6]],
		"Messages":[[1,4,23,4,23,20,1,20,1,4,12,14,23,4]],
		"Hardware":[[4,4,20,4,20,20,4,20,4,4],[8,8,16,8,16,16,8,16,8,8]],
		"deCay":[[1,3,5,3,8,16,20,16,23,7,6,7],[8,21,11,21],[17,21,20,21]],
		"Settings":[[2,5,22,5],[2,12,22,12],[2,19,22,19],[7,2,7,8],[16,9,16,15],[9,16,9,22]]}
	for path in paths[id]:
		var pts := PackedVector2Array()
		for n in range(0,path.size(),2):
			pts.append(Vector2(path[n],path[n+1]))
		b.draw_polyline(pts, gold, 2.1, true)
	b.draw_set_transform(Vector2.ZERO)

func settings() -> void:
	split()
	Design.brand(left,"FIELD","PREFERENCES",UI.GOLD,46)
	head(left, "DISPLAY   /   BRIGHTNESS")
	var slider := HSlider.new()
	slider.min_value = 0.35
	slider.max_value = 1.3
	slider.step = 0.01
	slider.value = prefs.brightness
	slider.value_changed.connect(func(v): prefs.brightness = v)
	left.add_child(slider)
	for pair in [["theme",["Pine","Slate","Sand"]],["wall",["Plain","Grid","Rings"]],["case",["Olive","Desert","Graphite"]]]:
		var row := UI.row(left)
		for i in 3:
			UI.button(row, pair[1][i], change.bind(pair[0], i), prefs[pair[0]] == i)
	for pair in [["audio","Button sounds"],["critical","Critical alerts"],["heading","Heading up"]]:
		UI.button(left, pair[1] + ("    ON" if prefs[pair[0]] else "    OFF"), change.bind(pair[0], not prefs[pair[0]]))
	head(left,"SHORTCUTS   /   ESC TO CANCEL")
	for action in shell.Store.BINDINGS:
		var code: int = prefs.keys.get(action, shell.Store.BINDINGS[action])
		UI.button(left, action.capitalize() + "    /    " + OS.get_keycode_string(code), _bind.bind(action))
	head(right, "LAUNCHER ORDER   /   UP TO FIVE PINS")
	for id in prefs.apps:
		var h := UI.row(right)
		UI.grow(UI.label(h, id))
		UI.button(h, "Up", _move.bind(id, -1))
		UI.button(h, "Down", _move.bind(id, 1))
		UI.button(h, "Unpin" if id in prefs.pins else "Pin", _pin.bind(id), id in prefs.pins)

func _bind(action: String) -> void:
	shell.rebind = action
	svc.notify("Press a key for " + action.capitalize())

func _move(id: String, step: int) -> void:
	var i: int = prefs.apps.find(id)
	prefs.apps.erase(id)
	prefs.apps.insert(posmod(i + step, 12), id)
	shell.refresh()

func _pin(id: String) -> void:
	if id in prefs.pins:
		prefs.pins.erase(id)
	elif prefs.pins.size() < 5:
		prefs.pins.append(id)
	else:
		svc.notify("Unpin an app first")
	shell.refresh()

func navigation() -> void:
	if not raid:
		split()
		head(left, "SURVEY ARCHIVE")
		for id in data.maps:
			if id == "bunker":
				continue
			var chart: Dictionary = data.maps[id]
			body(left, "%s   /   %s\n%d locations   ·   %d annotations   ·   %d plans" % [id.capitalize(), "Detailed" if chart.detail else "Basic", chart.pois.size(), chart.notes.size(), chart.plans.size()])
		head(right, "POSITIONING")
		body(right, "Live navigation starts at deployment. Personal markings and acquired plans are retained between raids.")
		return
	var tools := UI.row(self)
	for id in ["Pan","Pin","Route","Draw"]:
		UI.button(tools, id, _tool.bind(id), map.tool == id)
	UI.button(tools, "Undo", map.undo)
	UI.button(tools, map.icon, func():
		var icons := ["+", "◆", "!", "×"]
		map.icon = icons[(icons.find(map.icon)+1)%4]
		tools.get_child(5).text = map.icon)
	var edit := LineEdit.new()
	edit.placeholder_text = "Label"
	edit.max_length = 32
	edit.text = map.caption
	edit.size_flags_horizontal = SIZE_EXPAND_FILL
	edit.text_changed.connect(func(t): map.caption = t)
	tools.add_child(edit)
	UI.button(tools, "Roads " + ("+" if map.roads else "−"), _layer.bind("roads"), map.roads)
	UI.button(tools, "Notes " + ("+" if map.notes else "−"), _layer.bind("notes"), map.notes)
	UI.button(tools, "Heading up" if prefs.heading else "North up", _orient)
	if ResourceLoader.exists("res://data/field_maps/"+svc.zone_id+"_aerial.res"):
		UI.button(tools, "Relief" if map.satellite else "Aerial", _layer.bind("satellite"))
	if not svc.chart.plans.is_empty() and "Plan reader" in data.software:
		var floors := UI.row(self)
		UI.button(floors, "Surface", map.floor_select.bind(""))
		if svc.zone_id=="whiteout":
			var selector := OptionButton.new()
			var ids: Array = svc.chart.plans.keys()
			selector.add_item("Visited floors")
			for id in ids:
				selector.add_item(svc.chart.plans[id].title)
			selector.item_selected.connect(func(i): map.floor_select(ids[i-1] if i>0 else ""))
			floors.add_child(selector)
		else:
			for id in svc.chart.plans:
				UI.button(floors, svc.chart.plans[id].title, map.floor_select.bind(id))
	var h := UI.row(self)
	UI.grow(h)
	map.reparent(h, false)
	UI.grow(map)
	map.open()
	var ledger := UI.column(h)
	ledger.get_parent().get_parent().custom_minimum_size.x = 310
	ledger.get_parent().get_parent().size_flags_horizontal = SIZE_FILL
	head(ledger,"SURVEY  /  "+("DETAILED" if svc.chart.detail else "BASIC"))
	body(ledger,raid.zone.display_name)
	var layers := UI.row(ledger)
	UI.button(layers,"Fit map",_fit_map)
	UI.button(layers,"Buildings " + ("+" if map.buildings else "−"),_layer.bind("buildings"),map.buildings)
	if Coop.phase == "active" and Coop.world:
		head(ledger,"SQUAD")
		for id in Coop.roster:
			var member: Dictionary = Coop.roster[id]
			body(ledger,"Survivor %s    %s" % [id,member.state if member.live else "Disconnected"])
		UI.button(ledger,"Share last pin or route",func():
			if not svc.chart.notes.is_empty():
				Coop.world.share(svc.chart.notes.back()))
	head(ledger,"EXTRACTION SITES")
	if svc.zone_id == "woodlands":
		body(ledger,"Exploration only. No extraction points are available.")
	elif map._sites.any(func(site): return map.charted(site.id)):
		body(ledger,"At a beacon, hold %s to signal. Remain in the zone until departure." % Game.key_hint("interact"))
	else:
		body(ledger,"No sites charted")
	for site in map._sites:
		if not map.charted(site.id):
			continue
		var b := UI.button(ledger,site.name,_center.bind(site.pos))
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		live["exit:"+site.id] = UI.label(ledger,"",17,UI.DIM,true)
	if not svc.chart.pois.is_empty():
		head(ledger,"VISITED")
		var known: Array = svc.chart.pois.keys()
		known.sort()
		for title in known:
			if _known_position(title) == null:
				body(ledger,title)
				continue
			var place := UI.button(ledger,title,_locate.bind(title))
			place.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head(ledger,"KEY")
	body(ledger,"+   Personal pin\nLine   Saved route or sketch")
	head(ledger,"FIELD NOTES")
	body(ledger,"Wheel to zoom. Right click to end a route.")
	for id in raid.zone.discovery_notes:
		if Profile.has_discovery(id):
			body(ledger,raid.zone.discovery_notes[id])
	live.nav = UI.label(self, "", 18, UI.DIM)
	live.nav.clip_text = true

func _fit_map() -> void:
	map.zoom = 1
	map.pan = Vector2.ZERO
	map.queue_redraw()

func _center(pos: Vector2) -> void:
	map.floor_select("")
	map.zoom = 3
	map.pan = Vector2.ZERO
	map.pan = map.size*0.5 - map.transform_map()*pos
	map.queue_redraw()

func _tool(id: String) -> void:
	map._stroke = {}
	map.tool = id
	shell.activate("Navigation")

func _orient() -> void:
	prefs.heading = not prefs.heading
	shell.activate("Navigation")

func _layer(id: String) -> void:
	map.set(id, not map.get(id))
	shell.activate("Navigation")

func clock() -> String:
	var limit := float(raid.conditions.get("time_limit", 0))
	var t := int(maxf(0, limit - raid.elapsed) if limit > 0 else raid.elapsed)
	return "%s %02d:%02d" % ["Remaining" if limit > 0 else "Elapsed", t / 60, t%60]


const PARTS := {"torso":[0,0,27,59], "arm_l":[-64,11,13,57], "arm_r":[64,11,13,57],
	"shoulder_l":[-46,-53,21,16], "shoulder_r":[46,-53,21,16], "leg_l":[-24,140,18,82], "leg_r":[24,140,18,82]}

func medical() -> void:
	var h := UI.row(self)
	UI.grow(h)
	var diagram := Control.new()
	h.add_child(UI.grow(diagram))
	diagram.material=Press.additive()
	diagram.draw.connect(_body.bind(diagram))
	diagram.gui_input.connect(_part.bind(diagram))
	live.diagram = diagram
	right = UI.column(h,1.45)
	live.heading = UI.label(right,"VITAL SIGNS",52,UI.TEXT)
	head(right, "ESTIMATED VITALS")
	live.vitals = body(right, "")
	live.resources = body(right, "")
	live.resources.add_theme_color_override("font_color",UI.GREEN)
	live.injuries = body(right,"")
	head(right, "REGIONAL EXAM   /   SELECT ON FIGURE")
	var region: String = mem.get("part","torso")
	live.region = body(right, "")
	head(right, "CARRIED TREATMENTS")
	var found := false
	for item in player.loadout.all_stacks_flat():
		if compatible(region,item):
			found = true
			UI.button(right, ItemDB.display_name(item.id) + "    /    Apply", _treat.bind(region,item))
			UI.label(right,ItemDraw.treatment(item),18,UI.DIM,true)
	if not found:
		body(right,"No indicated treatment carried for this region.")
	UI.button(right,"Refresh exam",shell.refresh)
	body(right,"Bleeding and overall health are systemic. Kits treat all eligible regions.")

func compatible(region: String, item: ItemStack) -> bool:
	if not player.loadout.holds(item) or player.condition.can_use(item) != "":
		return false
	var m: Dictionary = item.def().get("medical", {})
	var floor_value: float = player.character.injury_floors().get(region,0.0)
	if m.get("limb_treat",0) > 0 and LimbInjuries.sev(Profile.injuries,region) > floor_value:
		return true
	return region == "torso" and ((m.get("stop_bleed",false) and player.condition.bleeding) or (m.get("heal",0) > 0 and Profile.health < player.condition.max_health()))

func _treat(region: String, item: ItemStack) -> void:
	if compatible(region,item):
		host.use_item(item)
	else:
		report("Treatment no longer indicated")

func _part(e: InputEvent,c: Control) -> void:
	if e is InputEventMouseButton and e.pressed:
		for key in PARTS:
			var p: Array = PARTS[key]
			var rect := Rect2(c.size*0.5 + Vector2(p[0]-p[2],p[1]-p[3]-36),Vector2(p[2],p[3])*2)
			if rect.grow(5).has_point(e.position):
				choose("part",key)
				break

func _body(c: Control) -> void:
	var at := c.size*0.5
	var font := Design.MONO
	for y in range(30,int(c.size.y),30):
		c.draw_line(Vector2(10,y),Vector2(c.size.x-10,y),Color(0.45,0.65,0.6,0.09))
	var origin := at - Vector2(0,36)
	c.draw_texture_rect(preload("res://assets/ui/press/scan.png"),Rect2(origin-Vector2(123,152),Vector2(246,394)),false,Color("86ad9c"))
	var shapes := {
		"head":[-12,-73,-13,-83,-23,-98,-24,-122,-17,-136,-7,-140,9,-140,20,-132,24,-119,22,-98,13,-84,13,-73],
		"torso":[-12,-77,-38,-63,-46,-29,-36,11,-40,45,-32,62,-6,72,7,72,32,62,40,45,36,11,46,-29,38,-63,12,-77],
		"shoulder":[39,-63,58,-58,68,-49,71,-32,49,-28],
		"arm":[49,-25,71,-29,74,-9,76,11,82,28,81,61,85,73,83,87,75,92,69,78,65,78,65,67,68,59,57,24,58,13],
		"leg":[6,76,38,62,42,92,36,136,40,158,32,208,42,221,41,229,17,229,14,210,13,180,9,160,11,137,4,101]}
	for part in shapes:
		var outline: Array = shapes[part]
		for side in [-1,1]:
			var key: String = part
			if part in ["head","torso"]:
				if side < 0:
					continue
			else:
				key += "_l" if side < 0 else "_r"
			var points := PackedVector2Array()
			for i in range(0,outline.size(),2):
				points.append(origin+Vector2(outline[i]*side,outline[i+1]))
			var ink: Color = [UI.GREEN, UI.GOLD, UI.RED][LimbInjuries.band(LimbInjuries.sev(Profile.injuries,key))]
			if key=="head":
				ink = UI.DIM
			c.draw_colored_polygon(points,Color(ink,0.45 if key==mem.get("part","torso") else 0.14))
			points.append(points[0])
			c.draw_polyline(points,ink,1.6,true)
	for key in PARTS:
		var p: Array = PARTS[key]
		var middle := origin + Vector2(p[0],p[1])
		var col: Color = [UI.GREEN, UI.GOLD, UI.RED][LimbInjuries.band(LimbInjuries.sev(Profile.injuries,key))]
		var dir := -1 if p[0] <= 0 else 1
		var pos := middle+Vector2(97*dir, -110 if key=="torso" else 0)
		c.draw_line(middle,pos,UI.TEXT,1.5)
		if dir < 0:
			pos.x -= 77
		c.draw_string(font,pos,LimbInjuries.SHORT[key],HORIZONTAL_ALIGNMENT_LEFT,-1,17,col)
		if key == mem.get("part","torso"):
			c.draw_circle(middle,9,UI.GOLD,false,2.5,true)

func helix() -> void:
	var assay := preload("res://scripts/ui/helix/assay.gd").new()
	assay.player = player
	assay.page = mem.get("hx_page","Overview")
	assay.id = mem.get("hx_family","overdrive")
	add_child(assay)
	live.assay = assay

func extra() -> void:
	if active=="Operations":
		Operations.tabs(self)
	if active=="deCay" and not (svc.providers.has("market") and svc.computer()):
		var app = preload("res://scripts/decay/app.gd").new()
		add_child(app)
		app.open(self)
		return
	split(0.76 if active in ["Messages","Intelligence","Network"] else 0.95)
	if active in ["Intelligence","Network"]:
		var dept := "SECURITY" if active=="Network" else "RESEARCH"
		Design.brand(left,"EIDOLON","EIDOLON",Design.ICE,58)
		UI.label(left,dept,22,Design.ICE)
		left.get_parent().get_parent().add_theme_stylebox_override("panel",UITheme.surface(Color("162631ab"),Design.ICE,22,20))
		right.get_parent().get_parent().add_theme_stylebox_override("panel",UITheme.surface(Color.TRANSPARENT,Design.ICE,22,20))
	elif active=="Hardware":
		Design.brand(left,"FIELD","FOT–08",Design.RUST,42)
		var fitted:=[]
		for slot in ["storage","communications","positioning","interface"]:
			fitted.append(svc.tier(slot)>0)
		Art.add(left,active,Design.RUST,194,fitted)
	elif active=="Messages":
		Design.brand(right,"FIELD","MAIL   /   "+str(data.mail.size()),UI.GOLD,32)
		if mem.get("message",{}).is_empty():
			Art.add(right,active,UI.GOLD,294)
			body(right,"Select a received message or request a stock list from an available trader.")
	match active:
		"Intelligence": intelligence()
		"Network": network()
		"Messages": messages()
		"Hardware": hardware()
		"Operations": operations()
		"deCay":
			left.get_parent().get_parent().add_theme_stylebox_override("panel",UITheme.surface(Color("30291b96"),UI.GOLD,26,20))
			svc.providers.market.populate(left,right)

func hardware() -> void:
	head(left,"EXPANSION BAYS")
	for slot in ["storage","communications","positioning","interface"]:
		var tier: int = svc.tier(slot)
		head(left,slot.to_upper())
		if tier == 0:
			body(left,"Standard   /   Bay empty")
		else:
			var module_name := ItemDB.display_name(data.modules[slot].id)
			UI.button(left,"%s   /   Remove" % module_name,_fit.bind(slot,null))
		for item in player.loadout.all_stacks_flat():
			if item.def().get("field_module",{}).get("slot") == slot:
				UI.button(left,"Install   /   "+ ItemDB.display_name(item.id),_fit.bind(slot,item))
	head(right,"STORAGE   /   %.1f OF %d MB RESERVED" % [svc.used(),svc.capacity()])
	head(right,"APPLICATION REGISTRY")
	for id in prefs.apps:
		var status := "Installed"
		if id == "deCay" and not DeCay.online(svc):
			status = "Unavailable  /  PC"
		if id == "deCay" and Profile.decay.is_empty():
			status = "Install relay at PC"
		body(right,id+"     ·     "+status)
	if "Plan reader" not in data.licenses:
		body(right,"Plan reader   /   Locked • Acquire terminal software")
	for name in data.licenses:
		if name in data.software:
			body(right,name+"   /   Installed")
		elif svc.jobs.has("install/"+name):
			body(right,name+"   /   Installing")
		else:
			UI.button(right,"Install   /   "+name,_install.bind(name))

func _install(id: String) -> void:
	report(svc.install(id))

func _fit(slot: String,item: ItemStack) -> void:
	report(svc.fit(slot,item))

func tasks(c) -> void:
	if svc.jobs.is_empty():
		body(c,"No pending transfers")
	for id in svc.jobs:
		var j: Dictionary = svc.jobs[id]
		UI.button(c,"Cancel   /   "+j.file.title,_cancel.bind(id))
		live["job:"+id] = body(c,"")

func _cancel(id: String) -> void:
	svc.jobs.erase(id)
	shell.refresh()

func intelligence() -> void:
	head(left,"LOCAL STORAGE   /   %.1f OF %d MB" % [svc.used(),svc.capacity()])
	var filter := OptionButton.new()
	var kinds := ["All","document","image","audio","dataset","floorplan","credential","map","software"]
	for kind in kinds:
		filter.add_item(kind.capitalize())
	filter.selected = kinds.find(mem.get("filter","All"))
	filter.item_selected.connect(func(i): choose("filter",kinds[i]))
	left.add_child(filter)
	var files := []
	for id in data.files:
		var f: Dictionary = data.files[id]
		if mem.get("filter","All") in ["All",f.type]:
			files.append(id)
	if mem.get("file") not in files:
		mem.file = "" if files.is_empty() else files[0]
	for id in files:
		var b := UI.button(left,data.files[id].title,choose.bind("file",id),id==mem.file)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if svc.at_pc():
		UI.button(left,"Synchronize recovered files",svc.sync)
	elif not raid:
		body(left,"Use the personal computer to synchronize recovered files.")
	head(left,"TRANSFER QUEUE")
	tasks(left)
	if files.is_empty():
		Art.add(right,"Archive",Design.ICE,278)
		head(right,"NO MATCHING FILES")
		body(right,"Read field documents or connect to an authorized network to acquire files. Unsynchronized files are lost on death.")
		return
	var file: Dictionary = data.files[mem.file]
	head(right,"%s   /   %s   /   %.2f MB" % [file.type.to_upper(),file.state.to_upper(),file.mb])
	body(right,file.time)
	UI.label(right,file.get("display_title",file.title),26,UI.GREEN,true)
	if raid and Coop.world and Coop.phase=="active" and mem.file.begins_with("record/"):
		var id: String = mem.file.trim_prefix("record/")
		if Coop.world.readable.has(id):
			UI.button(right,"Share document by radio",func():
				if svc.gain()>0.0:
					Coop.request("forward",{"id":id})
				else:
					svc.notify("No radio signal"))
	if file.get("quest","") != "":
		body(right,"Assignment  /  "+file.quest)
	if file.has("trade"):
		body(right,"Requested by  /  "+file.trade.trader)
		UI.button(right,"Submit to trader",_sell.bind(mem.file))
	if file.has("body"):
		body(right,file.body)
	if file.has("path") and ResourceLoader.exists(file.path):
		if file.type == "audio":
			media = AudioStreamPlayer.new()
			media.stream = load(file.path)
			add_child(media)
			UI.button(right,"Play",media.play)
			UI.button(right,"Stop",media.stop)
		elif file.type in ["image","floorplan"]:
			var image := TextureRect.new()
			image.texture = load(file.path)
			image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			image.custom_minimum_size.y = 320
			right.add_child(image)
	UI.button(right,"Confirm deletion" if mem.get("delete") == mem.file else "Delete file",_delete.bind(mem.file))

func _delete(id: String) -> void:
	if mem.get("delete") == id:
		data.files.erase(id)
		mem.erase("delete")
		svc.save()
	else:
		mem["delete"] = id
	shell.refresh()

func _sell(id: String) -> void:
	report(svc.trade(id))

func field_guide() -> void:
	var tabs := UI.row(self)
	var records := Evidence.discovered()
	var reading: bool = mem.get("records", false)
	UI.button(tabs, "← Reference", choose.bind("records", false), not reading)
	UI.button(tabs, "Records  %02d →" % records.size(), choose.bind("records", true), reading)
	if reading:
		var reader := Reader.new()
		add_child(reader)
		reader.build(tabs, mem, records)
		live.reader = reader
	else:
		split(0.76)
		guide()

func _input(event: InputEvent) -> void:
	if active != "Field Guide" or not event is InputEventKey or not event.pressed:
		return
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return
	var key: Key = event.keycode if event.keycode else event.physical_keycode
	if key in [KEY_LEFT, KEY_RIGHT]:
		if (key == KEY_RIGHT) != live.has("reader"):
			choose("records", key == KEY_RIGHT)
			get_viewport().set_input_as_handled()
	elif live.has("reader") and key in [KEY_UP,KEY_DOWN,KEY_PAGEUP,KEY_PAGEDOWN,KEY_HOME,KEY_END,KEY_PLUS,KEY_EQUAL,KEY_KP_ADD,KEY_MINUS,KEY_KP_SUBTRACT,KEY_ENTER,KEY_KP_ENTER]:
		live.reader.key(key, event.echo)
		get_viewport().set_input_as_handled()

func guide() -> void:
	for s in player.loadout.all_stacks_flat():
		var d: Dictionary = s.def()
		if d.has("desc"):
			data.guide["Equipment / "+ItemDB.display_name(s.id)] = d.desc
	for id in Profile.discoveries:
		var r: Dictionary = RecordNote.RECORDS.get(id,{})
		if r.get("unlock","") != "":
			data.guide["Research / "+r.title] = r.unlock
	var entries: Dictionary = data.guide.duplicate()
	entries.merge(Manual.entries(),true)
	head(left,"FIELD GUIDE   /   %d ENTRIES" % entries.size())
	var buttons := {}
	var empty := UI.label(left,"No matching records",20,UI.DIM)
	var filter := func(t: String):
		mem.query = t
		var found := 0
		for key in buttons:
			buttons[key].visible = Flow.matches(t,key+" "+str(entries[key]))
			found += int(buttons[key].visible)
		empty.visible = found == 0
	Flow.search(left,"Search titles and text",mem.get("query",""),filter)
	var labels := entries.keys()
	labels.sort()
	labels = labels.filter(func(k): return k.begins_with("Manual / ")) + labels.filter(func(k): return not k.begins_with("Manual / "))
	if not entries.has(mem.get("entry","")):
		mem.entry = "Manual / Controls"
	for key in labels:
		var b := UI.button(left,key,choose.bind("entry",key),mem.get("entry")==key)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		buttons[key] = b
	filter.call(mem.get("query",""))
	if not labels.is_empty():
		var key = mem.entry
		for stack in player.loadout.all_stacks_flat():
			if key=="Equipment / "+ItemDB.display_name(stack.id):
				var icon:=ItemIcons.rect(stack.id,Vector2(250,209),stack)
				icon.size_flags_horizontal=SIZE_SHRINK_BEGIN
				right.add_child(icon)
				break
		UI.label(right,key,34,UI.GOLD,true)
		body(right,entries.get(key,""))

func messages() -> void:
	head(left,"RECEIVED   /   "+("CONNECTED" if svc.online() else "OFFLINE"))
	for m in data.mail:
		UI.button(left,("●  " if m.unread else "")+m.from+"    "+m.time,_read.bind(m))
	var message: Dictionary = mem.get("message",{})
	if not message.is_empty():
		head(right,message.from)
		if message.anomaly:
			var signal_label := UI.label(right,"//   E I D O S   ·   SIGNAL DRIFT",18,UI.GOLD)
			Design.reveal(signal_label,"HELIX")
		body(right,message.body)
	head(left,"TRADER DIRECTORY")
	if svc.online():
		for shop in Trading.SHOPS:
			UI.button(left,Trading.SHOPS[shop],_stock.bind(shop))
	else:
		body(left,"Connect to retrieve new messages.")
	if svc.providers.has("dialogue") and svc.online():
		svc.providers.dialogue.populate(right,svc)

func _read(m: Dictionary) -> void:
	m.unread = false
	choose("message",m)

func _stock(shop: String) -> void:
	if not svc.online():
		return
	var lines := []
	for id in Trading.stock(shop):
		if Trading.locked(id) == "":
			lines.append("%s   /   %s" % [ItemDB.display_name(id),UITheme.money(Trading.price(id))])
	var title: String = Trading.SHOPS[shop]
	var msg := "Stock inquiry\n\n" + ("No listed stock." if lines.is_empty() else "\n".join(lines))
	svc.message("stock/"+shop+"/"+str(msg.hash()),title,msg)
	for m in data.mail:
		if m.from == title and m.body == msg:
			_read(m)
			break

func operations() -> void:
	if Operations.show_section(self):
		return
	head(left,"DEPLOYMENT")
	if raid:
		Press.summary(left,svc.zone_id,raid.zone.display_name,UI.GREEN,476)
		live.time=UI.label(left,clock(),32,UI.GOLD,true)
		body(left,"Containers searched   /   %d\nItems recovered   /   %d" % [raid.stats.containers_searched,raid.stats.items_found])
		if svc.zone_id == "woodlands":
			body(left,"Exploration only. No extraction points are available.")
		UI.button(left,"View chart" if svc.zone_id == "woodlands" else "View extraction locations",shell.activate.bind("Navigation"))
	else:
		Art.add(left,"Archive",UI.GREEN,224)
		body(left,"Plan a deployment at the expedition desk.")
	Operations.summary(self)
	for section in AircraftIntel.sections(raid):
		head(left,section[0])
		body(left,"\n".join(section[1]))
	var relay := not Profile.decay.is_empty() and not DeCay.underground()
	if relay:
		head(right,"deCay / Private relay")
		body(right,"Deliver reliable trade to earn access to restricted listings.")
		body(right,"Relay %d/3    Sales %d/5    Deliveries %d/3" % [Profile.decay.level,Profile.decay.rep,Profile.decay.get("delivered",0)])
		UI.button(right,"Open deCay",shell.activate.bind("deCay"))
	if not svc.providers.has("quests"):
		return
	var assignments:Array=svc.providers.quests.visible_assignments()
	if assignments.is_empty():
		return
	head(right,"LOCAL ASSIGNMENTS")
	for q in assignments:
		if q.has("source"):
			UI.label(right,String(q.source).to_upper(),19,Design.ICE,true)
		head(right,("TRACKED   /   " if data.tracked == q.id else "") + q.state+"   /   "+q.title)
		if q.get("description","") != "":
			body(right,q.description)
		if svc.chart.pois.has(q.get("location","")):
			body(right,"Known location · " + q.location)
		for objective in q.objectives:
			var objective_line := body(right,("Optional   /   " if objective.get("optional",false) else "")+str(objective.progress))
			objective_line.add_theme_stylebox_override("normal",UITheme.surface(Color(UI.GREEN,0.07),UI.GREEN,10,6,3))
		if q.has("rewards") and q.rewards is Array:
			for reward in q.rewards:
				if reward is String:
					body(right,reward)
		for action in q.get("actions",[]):
			UI.button(right,"Stop tracking" if action == "track" and data.tracked == q.id else action.capitalize(),_quest.bind(q.id,action))
		if raid and _known_position(q.get("location","")) != null:
			UI.button(right,"View location",_locate.bind(q.location))

func _quest(id: String, action: String) -> void:
	if action == "track":
		data.tracked = "" if data.tracked == id else id
		shell.refresh()
	elif svc.online():
		report(svc.providers.quests.perform(id,action))
	else:
		svc.notify("Connection required")

func _known_position(title: String) -> Variant:
	if not raid or not svc.chart.pois.has(title):
		return null
	for poi in raid.zone.map_data.pois:
		if poi.name == title:
			return poi.pos
	for building in raid.zone.map_data.buildings:
		if building.name == title:
			return building.rect.get_center()
	return null

func _locate(title: String) -> void:
	var pos = _known_position(title)
	if pos == null:
		return
	if active != "Navigation":
		shell.activate("Navigation")
	_center(pos)

func network() -> void:
	head(left,"LOCAL NETWORKS")
	body(left,"Outside link available" if svc.online() else "Local access only" if svc.station else "Offline")
	for node in svc.nearby:
		UI.button(left,node.station_id+"    /    "+node.sector,_select_station.bind(node.station_id),node==svc.station)
	for node in get_tree().get_nodes_in_group("field_stations"):
		if node.wired and node.live() and node.global_position.distance_to(player.global_position)<=2.4 and node!=svc.station:
			UI.button(left,"Connect cable   /   "+node.station_id,_wire.bind(node))
	if svc.station:
		var node = svc.station
		head(left,"AVAILABLE TRANSFERS")
		for id in node.catalog:
			var f: Dictionary = node.catalog[id]
			if svc.allowed(node,f.get("requires",{})):
				UI.button(left,"%s    /    %.1f MB" % [f.title,f.mb],_request.bind(node,id))
		for item in player.loadout.all_stacks_flat():
			if item.def().has("field_access"):
				UI.button(left,"Present "+ItemDB.display_name(item.id),_access.bind(item))
		head(right,node.sector.to_upper()+"    /    DEVICES")
		for id in node.devices:
			var d: Dictionary = node.devices[id]
			var row := UI.row(right)
			live["reading:"+id] = UI.grow(body(row,id))
			if d.command.is_valid():
				UI.button(row,"Send command",_command.bind(node,id))
			if is_instance_valid(d.camera):
				UI.button(row,"View",choose.bind("camera",id))
				if mem.get("camera") == id and svc.valid_device(node,id):
					_camera(node,id,d)
	else:
		body(left,"No facility link. Move into coverage or connect at a powered wired terminal.")
		Art.add(right,"Network",Design.ICE,286)
		head(right,"DISCONNECTED   /   LAST READINGS")
		if svc.readings.is_empty():
			body(right,"No previous readings on this device.")
		for id in svc.readings:
			body(right,"STALE   "+id+"   "+svc.readings[id])
	tasks(left)

func _select_station(id: String) -> void:
	svc.active_id = id
	mem.erase("camera")
	svc.scan()
	shell.refresh()

func _access(item: ItemStack) -> void:
	report(svc.access_tool(item))

func _wire(node) -> void:
	if is_instance_valid(node) and node.connect_cable(player):
		_select_station(node.station_id)

func _request(node,id: String) -> void:
	if svc.connected(node):
		report(svc.request(id))

func _command(node,id: String) -> void:
	if svc.connected(node):
		svc.command(id)

func _camera(node,id: String,d: Dictionary) -> void:
	var holder := SubViewportContainer.new()
	holder.custom_minimum_size.y = 310
	holder.stretch = true
	if svc.zone_id=="whiteout":
		holder.stretch_shrink = 3
	right.add_child(holder)
	feed = SubViewport.new()
	feed.world_3d = player.get_world_3d()
	holder.add_child(feed)
	var cam := Camera3D.new()
	cam.cull_mask = d.camera.cull_mask & ~PlayerBody.FP_ONLY_LAYER
	# A remote, intermittently refreshed feed cannot converge a second
	# SDFGI field. Keep the raid sky and fog on a local camera override.
	var env := player.get_world_3d().environment
	if env:
		cam.environment = Graphics.GI.secondary_environment(env)
	feed.add_child(cam)
	cam.global_transform = d.camera.global_transform
	cam.fov = d.camera.fov
	if svc.zone_id=="whiteout":
		cam.far = d.camera.far
	live.feed = [node,id,cam,holder]
	var controls := UI.row(right)
	UI.button(controls,"Stop",choose.bind("camera",""))
	for key in d.rules.get("ptz",{}):
		UI.button(controls,key,_ptz.bind(node,id,key))

func _ptz(node,id: String,key: String) -> void:
	if svc.valid_device(node,id):
		var move: Callable = node.devices[id].rules.ptz[key]
		if move.is_valid():
			move.call()

func _process(_dt: float) -> void:
	if not feed:
		return
	var f: Array = live.feed
	if not svc.valid_device(f[0],f[1]) or not is_instance_valid(f[0].devices[f[1]].camera):
		feed.render_target_update_mode = SubViewport.UPDATE_DISABLED
		f[3].hide()
		feed = null
		mem.erase("camera")
		shell.refresh()
		return
	if svc.zone_id=="whiteout":
		feed.render_target_update_mode = SubViewport.UPDATE_ONCE if Engine.get_process_frames()%6==0 else SubViewport.UPDATE_DISABLED
	var source: Camera3D = f[0].devices[f[1]].camera
	f[2].global_transform = source.global_transform
	f[2].fov = source.fov
	var env := player.get_world_3d().environment
	if env and f[2].environment:
		for key in ["fog_light_color","fog_density","fog_sun_scatter","ambient_light_energy",
				"volumetric_fog_enabled","volumetric_fog_density","tonemap_exposure","adjustment_saturation","adjustment_contrast"]:
			if f[2].environment.get(key)!=env.get(key):
				f[2].environment.set(key,env.get(key))

func refresh_data() -> void:
	if live.has("reader"):
		live.reader.update_status()
	if live.has("cover"):
		var key:=[Profile.health,Profile.max_health(),svc.capacity(),svc.used(),svc.jobs.size()]
		if live.get("last_cover",[])!=key:
			live.last_cover=key
			live.cover.queue_redraw()
	if live.has("time"):
		live.time.text = clock()
	if live.has("nav"):
		var signal_name := "GPS" if not svc.underground else "Local"
		if not svc.positioning(map.floor_id):
			signal_name = "STALE  "+svc.fixes.you.time if svc.fixes.has("you") else "No fix"
		var weather := "%s    %.1f °C" % [raid.conditions.get("weather",""),raid.thermal.state.ambient_c]
		if svc.zone_id=="whiteout":
			weather = raid.zone.local_weather(raid)
		live.nav.text = "%s     /     %s     /     %s     /     %s" % [raid.zone.display_name,clock(),weather,signal_name]
	if live.has("region"):
		var region: String = mem.get("part","torso")
		var s := LimbInjuries.sev(Profile.injuries,region)
		var state: String = ["Minor","Injured","Severe"][LimbInjuries.band(s)] if s>0 else "Clear"
		live.region.text = LimbInjuries.LABEL[region]+"     /     "+state
		var wounds := []
		for part in PARTS:
			var severity := LimbInjuries.sev(Profile.injuries,part)
			if severity > 0:
				wounds.append("%s · %s" % [LimbInjuries.LABEL[part],["Minor","Injured","Severe"][LimbInjuries.band(severity)]])
		live.injuries.text = "\n".join(wounds) if not wounds.is_empty() else "No regional injuries"
		live.diagram.queue_redraw()
		var pulse := 70 + roundi((1-player.stamina/maxf(1,player.max_stamina))*65) + (18 if player.condition.bleeding else 0)
		var symptoms := []
		if player.condition.bleeding:
			symptoms.append("Bleeding")
		if player.condition.drowsy>0:
			symptoms.append("Drowsy")
		if player.condition.contaminated:
			symptoms.append("Contaminated")
		if player.exhausted:
			symptoms.append("Exhausted")
		if Infection.is_critical(Profile.infection):
			symptoms.append("HELIX unstable")
		live.resources.text="Energy %d%%%s   /   Hydration %d%%%s" % [Profile.energy," · hungry" if Profile.energy < 35 else "",Profile.hydration," · thirsty" if Profile.hydration < 35 else ""]
		live.resources.add_theme_color_override("font_color",UI.GOLD if minf(Profile.energy,Profile.hydration) < 35 else UI.GREEN)
		live.resources.text += "\nThermal state · %s   /   HELIX %d%%" % [player.thermal.body.condition().name,Infection.level(Profile.infection)]
		var reading := "%.1f °C" % player.thermal.body.core_c
		if svc.zone_id=="whiteout" and player.loadout.count_item("wo_probe")==0:
			reading = "No probe"
		live.vitals.text = "~%d bpm     /     %s     /     %s\n%s" % [pulse,reading,EcgMonitor.WORD[EcgMonitor.current(player)],"    ".join(symptoms)]
	for key in live:
		if key.begins_with("adaptation:"):
			var slot:=int(String(key).get_slice(":",1))
			if slot<player.helix.slot_count():
				var st:Dictionary=player.helix.status(slot)
				if not st.empty:
					var timing:String=st.reason if st.reason!="" else "Ready"
					if st.active:
						timing="Active %ds" % ceili(st.active_left)
					elif st.cooldown_left>0:
						timing="Recovery %ds" % ceili(st.cooldown_left)
					live[key].text=st.name+"   /   "+timing
		if key.begins_with("exit:"):
			live[key].text = map.exit_status(key.substr(5))
		if key.begins_with("job:") and svc.jobs.has(key.substr(4)):
			var j: Dictionary = svc.jobs[key.substr(4)]
			live[key].text = "%d%%   /   %s" % [100*j.elapsed/j.file.get("seconds",3),"Paused" if j.paused else "In progress"]
		if key.begins_with("reading:"):
			var id: String = key.substr(8)
			if svc.valid_device(svc.station,id):
				svc.readings[id] = str(svc.station.devices[id].read.call())+"    "+svc.stamp()
				live[key].text = id+"   /   "+svc.readings[id]
			else:
				live[key].text = id+"   /   Unavailable"
