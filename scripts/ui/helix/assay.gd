extends VBoxContainer
## Same clinical workspace for the physical tablet and the medical bench.
const UI = preload("res://scripts/field_os/ui.gd")
const Body = preload("res://scripts/ui/helix/helix_body.gd")
const HX = preload("res://scripts/helix/helix_progression.gd")
const Readout = preload("res://scripts/ui/helix/assay_readout.gd")
const Icons = preload("res://scripts/ui/helix_icons.gd")
const VIOLET := Color("d6b4cd")
const ICE := Color("b1d5da")
var player: Player
var page := "Overview"
var id := "overdrive"
var selected_slot := 0
var sample := "Motor"
var view := ""
var pending := ""
var message := ""
var listen := -1
var live: Label
var trend: Control
var age := 0.0
var left: VBoxContainer
var right: VBoxContainer
var nodes := []
var observed_wounds := {}
var displayed_levels := {}

func _ready() -> void:
	UI.grow(self)
	Profile.changed.connect(refresh_levels, CONNECT_DEFERRED)
	rebuild()

func refresh_levels() -> void:
	if displayed_levels != Profile.genome.levels:
		show_view(view)

func pick(family: String) -> void:
	id = family
	open("Pathways")

func open(tab: String) -> void:
	page = tab
	show_view("")

func show_view(mode: String) -> void:
	view = mode
	message = ""
	pending = ""
	listen = -1
	rebuild()

# FIELD OS is sampled again on the physical tablet. Compensate for the smaller type.
func font_size(px: int) -> int:
	return px+3 if player and page!="Overview" else px

func line(c, value: String, color := UI.TEXT, px := 18) -> Label:
	return UI.label(c,value,font_size(px),color,true)

func action(c, value: String, callback: Callable, selected := false) -> Button:
	var button := UI.button(c,value,callback,selected)
	button.focus_mode = FOCUS_ALL
	button.add_theme_font_size_override("font_size",font_size(17))
	button.clip_text = true
	button.tooltip_text = value
	button.size_flags_horizontal = SIZE_EXPAND_FILL
	return button

func editable() -> bool:
	return not Profile.raid_in_progress and not Profile.coop_pending and (player==null or player.safe_mode)

func rebuild() -> void:
	displayed_levels = Profile.genome.levels.duplicate()
	for child in get_children():
		remove_child(child)
		child.queue_free()
	nodes.clear()
	var tabs := UI.row(self)
	for tab in ["Overview","Pathways","Loadout","Laboratory","Inspection"]:
		action(tabs,tab,open.bind(tab),tab==page)
	live = line(self,"",ICE,18)
	update_readout()
	if message!="":
		line(self,message,VIOLET)
	var content := UI.row(self)
	UI.grow(content)
	left = UI.column(content,.91)
	right = UI.column(content,1.16)
	for col in [left,right]:
		col.get_parent().get_parent().add_theme_stylebox_override("panel",UI.box(Color("171920c9"),12))
	match page:
		"Overview","Inspection": overview()
		"Laboratory": archive()
		"Pathways": library()
		"Loadout": loadout()

func update_readout() -> void:
	var g := Profile.genome
	var level := Infection.level(Profile.infection)
	match page:
		"Pathways":
			live.text = "  %d adaptation points (AP)     ·     Infection %.1f%%"%[g.points,level]
		"Laboratory":
			live.text = "  %d scrip     ·     %d AP     ·     %d of %d samples analyzed"%[Profile.currency,g.points,g.knowledge.size(),HelixDB.data().research.size()]
		"Loadout":
			live.text = "  Passive capacity   %d of %d used     ·     Infection %.1f%%"%[HX.used(g),HX.capacity(g),level]
		"Inspection":
			live.text = "  Infection %.1f%%     ·     Instability %.1f%%     ·     Suppression %.1f%%"%[level,g.instability,Profile.infection.suppression]
		_:
			live.text = "  HX   %.2f%%  %s     /     IS   %.2f%%  %s     /     %d AP     /     Capacity %d · %d"%[level,HelixDB.band(level),g.instability,HelixDB.band(g.instability,true),g.points,HX.used(g),HX.capacity(g)]
	if page!="Overview" and not editable():
		live.text += "     ·     Edit in the bunker"
	if g.crisis>0:
		live.text += "    SUPPRESSANT  %.1f s"%g.crisis

func _process(dt: float) -> void:
	age += dt
	if age>.25 and is_instance_valid(live):
		age = 0
		update_readout()
		if is_instance_valid(trend):
			trend.queue_redraw()
		if page=="Inspection" and observed_wounds!=Profile.injuries:
			rebuild()
			return
		if page in ["Overview","Inspection"]:
			for row in nodes:
				row.label.text = inspection(row.index)

func overview() -> void:
	var body := Body.new()
	body.custom_minimum_size.y = 330
	left.add_child(body)
	body.show_infection(Infection.stage_index(Profile.infection),Profile.genome.instability>=80)
	# Positions use the fitted radiograph height, independent of tablet resolution.
	var landmarks := [Vector2(-.06,.25),Vector2(.0,-.43),Vector2(.065,-.24),
		Vector2(-.04,-.09),Vector2(.098,-.31),Vector2(.19,-.04)]
	var captions := [Vector2(-1,.28),Vector2(-1,-.41),Vector2(1,-.21),
		Vector2(-1,-.08),Vector2(1,-.40),Vector2(1,.07)]
	var tags := []
	var build := HX.equipped(Profile)
	for i in 6:
		var path: String = HelixDB.data().paths[i]
		var chosen := build.filter(func(fid): return HelixDB.family(fid).branch==path)
		var tag := action(body,path,pathway.bind(path),not chosen.is_empty())
		tag.tooltip_text = path
		for fid in chosen:
			tag.tooltip_text += "\n"+HelixDB.family_name(fid)
		tags.append(tag)
	var layer := Control.new()
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(layer)
	layer.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	layer.draw.connect(func():
		var scale_y := body.scan_size().y
		var width := minf(body.size.x*.32,165)
		for i in 6:
			var point: Vector2 = body.size*.5+landmarks[i]*scale_y
			var inward: bool = captions[i].x<0
			var y: float = body.size.y*.5+captions[i].y*scale_y
			var edge := Vector2(width if inward else body.size.x-width,y)
			var button: Button = tags[i]
			button.size = Vector2(width,36)
			button.position = Vector2(0 if inward else body.size.x-width,y-button.size.y*.5)
			var color := VIOLET if button.tooltip_text.contains("\n") else ICE
			layer.draw_polyline(PackedVector2Array([edge,Vector2(lerpf(edge.x,point.x,.5),y),point]),color,1.3,true)
			layer.draw_circle(point,4,color))
	if page=="Inspection":
		inspect_host()
		return
	line(right,"EIDOLON    /    HOST ASSAY",ICE,24)
	line(right,"Health %.1f / %.1f     Energy %.1f     Water %.1f"%[Profile.health,Profile.max_health(),Profile.energy,Profile.hydration])
	line(right,"Suppression %.1f%%    /    %d learned"%[Profile.infection.suppression,Profile.adaptations.size()],VIOLET)
	line(right,"Infection limits expression. Learned levels remain after treatment. Instability rises with exertion and settles at rest.")
	if not Profile.genome.knowledge.is_empty():
		line(right,"EIDOS   /   %d tissue profiles recorded. Host cognition persists."%Profile.genome.knowledge.size(),UI.DIM)
	line(right,"EXPRESSION",ICE,21)
	for i in Profile.helix_loadout.size():
		nodes.append({"index":i,"label":line(right,inspection(i))})
	for fid in Profile.genome.passives:
		line(right,HelixDB.family_name(fid),VIOLET)
	line(right,"INFECTION    /    15 s intervals",ICE,18)
	trend = Control.new()
	trend.custom_minimum_size.y = 100
	right.add_child(trend)
	trend.draw.connect(draw_samples)
	var samples: Array = Profile.tablet.samples
	for i in range(samples.size()-1,maxi(-1,samples.size()-5),-1):
		line(right,"%s    %.2f%%"%samples[i],UI.DIM,16)

func draw_samples() -> void:
	var samples: Array = Profile.tablet.samples
	var points := PackedVector2Array()
	for n in 6:
		var y := n*trend.size.y/5
		trend.draw_line(Vector2(0,y),Vector2(trend.size.x,y),Color("45414b"))
	for i in samples.size():
		points.append(Vector2((i+1)*trend.size.x/(samples.size()+1),trend.size.y*(1-samples[i][1]/100.0)))
	if points.size()>1:
		trend.draw_polyline(points,VIOLET,2,true)
	for point in points:
		trend.draw_circle(point,3,ICE)

func inspection(i: int) -> String:
	var fid: String = Profile.helix_loadout[i].family
	var key := HelixController.key_label(i)
	if fid=="":
		return key+"    /    Empty"
	if not player or player.safe_mode:
		return key+"    /    "+HelixDB.family_name(fid)
	var s := player.helix.status(i)
	if s.empty:
		return key+"    /    Empty"
	var state: String = s.reason if s.reason!="" else "Ready"
	if s.active:
		state = "%s  %.1f s"%[s.active_name,s.active_left]
	if page=="Inspection":
		if s.active:
			state = "Active for %.1f s"%s.active_left
		elif s.cooldown_left>0:
			state = "Ready in %d s"%ceili(s.cooldown_left)
		elif state=="Ready":
			state += "   ·   +%s instability"%Readout.number(s.cost)
		return "%s    %s   ·   %s"%[key,s.name,state]
	return "%s    %s    /    %.2f IS    /    %s"%[key,s.name,s.cost,state]

func pathway(path: String, passive := false) -> void:
	for fid in HelixDB.family_ids():
		if HelixDB.family(fid).branch==path and HelixDB.is_passive(fid)==passive:
			pick(fid)
			return

func section(parent: Control, title: String) -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = 2
	parent.add_child(gap)
	line(parent,title,ICE,24)

func values(parent: Control, data: Dictionary, color := UI.TEXT) -> void:
	for key in data:
		var row := UI.row(parent)
		line(row,key,UI.DIM,19).size_flags_horizontal = SIZE_EXPAND_FILL
		UI.label(row,str(data[key]),font_size(19),color)

# Give status a separate column. Long names may wrap without obscuring the state.
func choice(parent: Control, title: String, state: String, callback: Callable, selected := false, color := ICE) -> Button:
	var button := action(parent,"",callback,selected)
	button.tooltip_text = title+"   "+state
	button.accessibility_name = button.tooltip_text
	var row := UI.row(button)
	row.mouse_filter = MOUSE_FILTER_IGNORE
	row.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	row.offset_left = 16
	row.offset_right = -14
	var heading := line(row,title,UI.GOLD if selected else UI.TEXT,19)
	heading.size_flags_horizontal = SIZE_EXPAND_FILL
	heading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UI.label(row,state,font_size(17),UI.GOLD if selected else color)
	button.custom_minimum_size.y = 42
	heading.minimum_size_changed.connect(func():
		button.custom_minimum_size.y = maxf(42,heading.get_minimum_size().y+8))
	return button

func library() -> void:
	var f := HelixDB.family(id)
	var passive := HelixDB.is_passive(id)
	var g := Profile.genome
	var level := int(g.levels.get(id,0))
	line(left,"Choose a pathway",ICE,24)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation",6)
	grid.add_theme_constant_override("v_separation",6)
	left.add_child(grid)
	for path in HelixDB.data().paths:
		action(grid,path,pathway.bind(path,passive),path==f.branch).alignment = HORIZONTAL_ALIGNMENT_CENTER
	var modes := UI.row(left)
	for mode in [false,true]:
		var title := "Passive" if mode else "Active"
		action(modes,title,pathway.bind(f.branch,mode),passive==mode).alignment = HORIZONTAL_ALIGNMENT_CENTER
	var graph := VBoxContainer.new()
	graph.add_theme_constant_override("separation",3)
	left.add_child(graph)
	var links := {}
	var build := HX.equipped(Profile)
	var families := HelixDB.family_ids().filter(func(fid):
		return HelixDB.family(fid).branch==f.branch and HelixDB.is_passive(fid)==passive)
	for entry in ordered_tree(families):
		var fid: String = entry.id
		var node := HelixDB.family(fid)
		var count := int(g.levels.get(fid,0))
		var state := "Learned" if passive else "Level %d"%count
		if count==0:
			state = ("Available" if HX.unlock_blocker(fid,Profile)=="" else "Locked") if editable() else "Unlearned"
		elif fid in build:
			state = "Equipped" if passive else "Equipped · Lv %d"%count
		var row := UI.row(graph)
		if not passive:
			var indent := Control.new()
			indent.custom_minimum_size.x = 4 + entry.depth*18
			row.add_child(indent)
		var button := choice(row,node.name,state,pick.bind(fid),fid==id,UI.DIM if state=="Locked" else ICE)
		links[fid] = button
		nodes.append({"fid":fid,"button":button})
	graph.draw.connect(draw_links.bind(graph,links))
	graph.sort_children.connect(graph.queue_redraw)
	var header := UI.row(right)
	var texture := Icons.icon(id)
	if texture:
		var glyph := TextureRect.new()
		glyph.texture = texture
		glyph.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		glyph.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		glyph.custom_minimum_size.x = 38
		glyph.modulate = HelixDB.family_color(id).lightened(.3)
		header.add_child(glyph)
	line(header,f.name,UI.TEXT,31).size_flags_horizontal = SIZE_EXPAND_FILL
	var evo: String = g.evolutions.get(id,"")
	var d := HelixDB.expressed(id,maxi(1,level),evo)
	if view!="":
		var back := action(header,"‹  Back",show_view.bind(""))
		back.size_flags_horizontal = SIZE_SHRINK_END
		back.custom_minimum_size.x = 104
		if view=="Effects":
			effect_sheet(d,level,evo)
		else:
			evolutions(f,level,evo)
		return
	if passive:
		var status := "Equipped" if id in build else ("Learned" if level else "Unlearned")
		line(right,"Passive   ·   Uses %d capacity   ·   %s"%[f.capacity,status],ICE,19)
		if evo!="":
			line(right,evo,UI.GOLD,20)
		line(right,"Needs %d%% infection to work."%f.minimum,UI.DIM)
		values(right,Readout.effects(d.effects))
	else:
		var status := "Level %d of %d"%[level,HelixDB.tier_count(id)] if level else "Unlearned"
		if evo!="":
			status += "   ·   "+evo
		var threshold := maxf(f.minimum,HelixDB.tier_min(level) if level>1 else 0)
		line(right,status+"   ·   %d%% infection required"%threshold,ICE,18)
		line(right,Readout.DESCRIPTION.get(id,f.blurb),UI.TEXT,20)
		if level:
			var actual := usable_level(level)
			if not actual:
				line(right,"Dormant until suppression drops." if Infection.adaptation_dampened(Profile.infection) else "Dormant at your current infection.",VIOLET)
			elif actual<level:
				line(right,"Currently limited to level %d by %s."%[actual,"infection" if Infection.tier(Profile.infection)<level and actual==maxi(1,Infection.tier(Profile.infection)) else "your slot"],VIOLET)
	if level<HelixDB.tier_count(id):
		if level:
			section(right,"Level %d upgrade"%(level+1))
			values(right,Readout.changes(d,HelixDB.expressed(id,level+1,evo)),ICE)
		purchase(f,level)
	var more := UI.row(right)
	action(more,"Full effects",show_view.bind("Effects"))
	if not f.evolutions.is_empty():
		action(more,"Evolutions",show_view.bind("Evolutions"))
	if level:
		action(more,"Manage loadout",manage.bind(id))

func usable_level(level: int) -> int:
	if Infection.adaptation_dampened(Profile.infection) or Infection.level(Profile.infection)<HelixDB.family(id).minimum:
		return 0
	var slot := HX.slot_of(id,Profile.helix_loadout)
	var cap := int(Profile.helix_loadout[slot].cap) if slot>=0 else HelixDB.max_tier()
	return mini(level,mini(cap,maxi(1,Infection.tier(Profile.infection))))

func purchase(f: Dictionary, level: int) -> void:
	var cost := int(HelixDB.data().points[level])
	var ready := true
	if level and not HelixDB.is_passive(id):
		var threshold := maxf(f.minimum,HelixDB.tier_min(level+1))
		if threshold>Infection.level(Profile.infection):
			line(right,"Needs %d%% infection to use level %d."%[threshold,level+1],VIOLET)
	if not level:
		section(right,"To learn")
		if f.requires!="" and f.requires not in Profile.adaptations:
			action(right,"Learn "+HelixDB.family_name(f.requires)+" first  ›",pick.bind(f.requires))
			ready = false
		for req in HX.requirements(id,Profile):
			var state: String = req.get("progress","Recovered" if req.met else "Missing")
			values(right,{req.text:state},UI.GREEN if req.met else UI.GOLD)
			ready = ready and req.met
		if f.unlock.get("potential",0)>Profile.infection.potential:
			line(right,"Unsuppressed infection builds adaptation potential.",UI.DIM,17)
		if f.unlock.get("severity",0)>0:
			line(right,"Learning adds %d%% infection."%f.unlock.severity,VIOLET)
	for key in HX.required_research(id,level+1):
		if key not in Profile.genome.knowledge:
			action(right,"Research "+key+" in the laboratory  ›",research.bind(key))
			ready = false
	if cost>Profile.genome.points:
		line(right,"Earn %d more AP through research or field work."%(cost-Profile.genome.points),UI.GOLD)
		ready = false
	if ready and editable():
		var title: String = "Upgrade to level %d"%(level+1) if level else "Learn "+f.name
		spend("learn",id,str(level),title+"   ·   %d AP"%cost)
	else:
		line(right,"Cost   %d AP"%cost,ICE)

func effect_sheet(d: Dictionary,level: int,evo: String) -> void:
	var passive := HelixDB.is_passive(id)
	var actual := level if passive else usable_level(level)
	if actual and actual<level:
		section(right,"Currently usable at level %d"%actual)
		values(right,Readout.rows(HelixDB.expressed(id,actual,evo)))
	section(right,"Passive effects" if passive else ("Level %d"%level if level else "Level 1 preview"))
	values(right,Readout.rows(d))
	if d.has("after"):
		section(right,"%s after use   ·   %s s"%[d.after.label,Readout.number(d.after.duration)])
		values(right,Readout.effects(d.after.effects),VIOLET)
	for kind in ["conflicts","synergies"]:
		for pair in HelixDB.data()[kind]:
			if id in pair:
				var other: String = pair[1] if id==pair[0] else pair[0]
				action(right,("Excludes " if kind=="conflicts" else "Pairs with ")+HelixDB.family_name(other),pick.bind(other))

func evolutions(f: Dictionary, level: int, evo: String) -> void:
	var passive := HelixDB.is_passive(id)
	var required := 1 if passive else 4
	var tier := maxi(level,required)
	var base := HelixDB.expressed(id,tier,"")
	var ready: bool = editable() and level>=required and "Eidolon" in Profile.genome.knowledge
	if level<required or "Eidolon" not in Profile.genome.knowledge:
		line(right,"Requires Eidolon research and level %d."%required,UI.GOLD)
	if not passive:
		line(right,"Base level %d comparison   ·   +10%% instability cost"%tier,UI.DIM)
	if evo!="":
		line(right,"Wait %d s between changes."%HelixDB.num("respec_seconds"),VIOLET)
	for branch in f.evolutions:
		var delta := Readout.changes(base,HelixDB.expressed(id,tier,branch))
		delta.erase("Base instability")
		if ready and evo!=branch:
			spend(branch,id,evo,"Choose "+branch+("   ·   %d scrip"%HelixDB.num("respec_fee") if evo!="" else ""),false)
		else:
			line(right,branch+("   ·   Selected" if evo==branch else ""),UI.GOLD if evo==branch else ICE,21)
		values(right,delta)

# Keep siblings with their prerequisite so connector lines never cross another tree.
func ordered_tree(families: Array, parent := "", depth := 0) -> Array:
	var result := []
	for fid in families:
		if HelixDB.family(fid).requires==parent:
			result.append({"id":fid,"depth":depth})
			result.append_array(ordered_tree(families,fid,depth+1))
	return result

func draw_links(graph: Control, links: Dictionary) -> void:
	for fid in links:
		var pre: String = HelixDB.family(fid).requires
		if not links.has(pre):
			continue
		var a: Vector2 = links[pre].get_parent().position + links[pre].position
		var b: Vector2 = links[fid].get_parent().position + links[fid].position
		a.x += 7
		a.y += links[pre].size.y
		b.y += links[fid].size.y*.5
		graph.draw_polyline(PackedVector2Array([a,Vector2(a.x,b.y),b]),VIOLET,2)

func manage(fid: String) -> void:
	var i := HX.slot_of(fid,Profile.helix_loadout)
	if i<0 and not HelixDB.is_passive(fid):
		i = maxi(0,HX.slot_of("",Profile.helix_loadout))
	select_slot(i)

func select_slot(i: int) -> void:
	selected_slot = i
	open("Loadout")

func loadout() -> void:
	var g := Profile.genome
	# Keep a mutation opened from Pathways in reach even in a full career.
	var owned := Profile.adaptations.duplicate()
	if id in owned:
		owned.erase(id)
		owned.push_front(id)
	line(left,"Active slots",ICE,24)
	for i in Profile.helix_loadout.size():
		var fid: String = Profile.helix_loadout[i].family
		var key := HelixController.key_label(i)
		var title := HelixDB.family_name(fid) if fid!="" else "Empty"
		choice(left,key+"     "+title,"Level %d"%g.levels[fid] if fid!="" else "",select_slot.bind(i),i==selected_slot)
	section(left,"Passives")
	choice(left,"Manage passives" if editable() else "View passives","%d equipped"%g.passives.size(),select_slot.bind(-1),selected_slot==-1)
	for fid in g.passives:
		values(left,{HelixDB.family_name(fid):"%d capacity"%HelixDB.family(fid).capacity})
	if selected_slot==-1:
		line(right,"Passive mutations",UI.TEXT,28)
		line(right,"Equipped passives work automatically once you reach their infection threshold.")
		var learned := false
		for fid in owned:
			if not HelixDB.is_passive(fid):
				continue
			learned = true
			var enabled: bool = fid in g.passives
			var f := HelixDB.family(fid)
			var state := "Remove" if enabled else "Equip"
			var callback := change.bind("disable" if enabled else "enable",fid,"")
			if not editable():
				state = "Equipped" if enabled else "Learned"
				callback = pick.bind(fid)
			choice(right,f.name,state+" · %d capacity"%f.capacity,callback,enabled)
			values(right,Readout.effects(HelixDB.expressed(fid,1,g.evolutions.get(fid,"")).effects))
		if not learned:
			line(right,"Learn your first passive in Pathways.",UI.GOLD)
		action(right,"Browse passives  ›",pathway.bind(HelixDB.family(id).branch,true))
		return
	var slot: Dictionary = Profile.helix_loadout[selected_slot]
	var key := HelixController.key_label(selected_slot)
	line(right,"Slot %d   ·   %s"%[selected_slot+1,key],UI.TEXT,28)
	if editable():
		var actions := UI.row(right)
		action(actions,"Change key",bind_input.bind(selected_slot))
		if slot.family!="":
			action(actions,"Clear slot",equip.bind(selected_slot,""))
	if slot.family!="":
		line(right,"Limit this slot without losing learned levels." if editable() else "Slot limit",UI.DIM)
		if editable():
			var caps := UI.row(right)
			for n in range(1,HelixDB.max_tier()+1):
				action(caps,"Max" if n==HelixDB.max_tier() else str(n),change.bind("limit",str(selected_slot),str(n)),n==slot.cap).alignment = HORIZONTAL_ALIGNMENT_CENTER
		else:
			line(right,"Highest usable level" if slot.cap==HelixDB.max_tier() else "Up to level %d"%slot.cap)
	section(right,"Choose an ability" if editable() else "Learned abilities")
	var found := false
	for fid in owned:
		if HelixDB.is_passive(fid):
			continue
		found = true
		var other := HX.slot_of(fid,Profile.helix_loadout)
		var state := "Equip" if editable() else "View"
		if other==selected_slot:
			state = "Equipped"
		elif other>=0:
			state = ("Swap with " if editable() and slot.family!="" else ("Move from " if editable() else "On "))+HelixController.key_label(other)
		var callback := equip.bind(selected_slot,fid) if editable() and other!=selected_slot else pick.bind(fid)
		choice(right,HelixDB.family_name(fid),state,callback,other==selected_slot)
	if not found:
		line(right,"Learn your first active mutation in Pathways.",UI.GOLD)
	action(right,"Browse active mutations  ›",pathway.bind(HelixDB.family(id).branch))

func research(key: String) -> void:
	sample = key
	open("Laboratory")

func archive() -> void:
	var g := Profile.genome
	var cfg := HelixDB.data()
	line(left,"Tissue research",ICE,24)
	for key in cfg.research:
		var r: Dictionary = cfg.research[key]
		var state := "Ready"
		if key in g.knowledge:
			state = "Analyzed"
		elif Profile.stash.count_of(r.item)<1:
			state = "Need sample"
		elif r.has("record") and not r.record.any(Profile.has_discovery):
			state = "Need record"
		elif not g.lab:
			state = "Need lab"
		choice(left,key,state,research.bind(key),key==sample,UI.GREEN if state=="Ready" else UI.DIM)
	var record: Dictionary = cfg.research[sample]
	var done: bool = sample in g.knowledge
	line(right,sample+" research",UI.TEXT,30)
	if done:
		line(right,"Analyzed   ·   "+ItemDB.display_name(record.item),UI.GREEN,19)
		section(right,"Lab notes")
		line(right,record.text,UI.TEXT,20)
	else:
		line(right,"Analyze one sample to earn 3 AP and increase passive capacity by 2, up to %d."%cfg.capacity_max,UI.TEXT,19)
		section(right,"Required sample")
		var count := Profile.stash.count_of(record.item)
		values(right,{ItemDB.display_name(record.item):"%d in stash"%count},UI.GREEN if count else UI.GOLD)
	if record.has("record"):
		var recovered: Array = record.record.filter(Profile.has_discovery)
		if recovered.is_empty():
			line(right,"Recover a MedTac research record or the Borealis C02 custody receipt.",UI.GOLD)
		for k in recovered:
			line(right,RecordNote.RECORDS[k].title,VIOLET)
	if not g.lab:
		section(right,"Install the lab")
		line(right,"Upgrade the medical bench before analyzing tissue.")
		if editable() and Profile.currency>=cfg.lab_fee:
			spend("lab","","","Install lab   ·   %d scrip"%cfg.lab_fee)
		else:
			line(right,"Installation costs %d scrip."%cfg.lab_fee,UI.GOLD)
	elif not done and editable() and Profile.stash.count_of(record.item)>0 and (not record.has("record") or record.record.any(Profile.has_discovery)):
		spend("analyze",sample,"","Analyze "+sample+"   ·   Use 1 sample")
	section(right,"Unlocks")
	if sample=="Eidolon":
		line(right,"Levels 4 and 5, Predator Form and evolution choices.")
	else:
		line(right,"Level 3 and advanced mutations in the "+sample+" pathway.")
		action(right,"View "+sample+" pathway  ›",pathway.bind(sample))
	var remaining := ceili(g.rest_until-Time.get_unix_time_from_system())
	if remaining>0:
		line(right,"Evolution changes available in %d s."%remaining,VIOLET)

func inspect_host() -> void:
	observed_wounds = Profile.injuries.duplicate(true)
	line(right,"Injuries",ICE,26)
	var wounds := {}
	for part in LimbInjuries.REGIONS:
		var amount := LimbInjuries.sev(Profile.injuries,part)
		if amount>0:
			wounds[LimbInjuries.LABEL[part]] = "%.1f%% severity"%(100*amount)
	if wounds.is_empty():
		line(right,"No injuries detected.",UI.GREEN,20)
	else:
		values(right,wounds,UI.RED)
	section(right,"Active slots")
	for i in Profile.helix_loadout.size():
		nodes.append({"index":i,"label":line(right,inspection(i),UI.TEXT,19)})
	section(right,"Equipped passives")
	if Profile.genome.passives.is_empty():
		line(right,"None equipped.",UI.DIM)
	for fid in Profile.genome.passives:
		line(right,HelixDB.family_name(fid),UI.TEXT,19)
	action(right,"View loadout  ›",open.bind("Loadout"))

var transaction := []
func spend(op: String,fid: String,expected: String,label: String,primary := true) -> void:
	if pending==label:
		line(right,label+"?",UI.GOLD,20)
		var dialog := UI.row(right)
		var button := action(dialog,"Confirm",commit,true)
		var scroll := right.get_parent() as ScrollContainer
		scroll.ensure_control_visible.call_deferred(button)
		action(dialog,"Cancel",show_view.bind(view))
	elif pending=="":
		action(right,label,confirm.bind(op,fid,expected,label),primary)
	else:
		line(right,op,UI.DIM)

func confirm(op: String,fid: String,expected: String,label: String) -> void:
	transaction = [op,fid,expected]
	pending = label
	rebuild()

func commit() -> void:
	if pending!="" and editable():
		change.callv(transaction)

func change(op: String,fid: String,expected: String) -> void:
	if not editable():
		return
	listen = -1
	pending = ""
	var offset: int = right.get_parent().scroll_vertical
	message = Profile.mutate(op,fid,expected)
	if player and message=="":
		player.helix.setup(Profile.helix_loadout)
	rebuild()
	if op in ["enable","disable"]:
		right.get_parent().set_deferred("scroll_vertical",offset)

func equip(slot: int,fid: String) -> void:
	if editable():
		change("slot",fid,str(slot))

func bind_input(slot: int) -> void:
	listen = slot
	message = "Press a free key or Escape"
	rebuild()

func _input(event: InputEvent) -> void:
	if listen<0 or not event is InputEventKey or not event.pressed or event.echo:
		return
	get_viewport().set_input_as_handled()
	message = ""
	if event.physical_keycode!=KEY_ESCAPE:
		var name_id := "helix_%d"%(listen+1)
		for key in Game.ACTIONS:
			if key!=name_id and InputMap.event_is_action(event,key):
				message = "Already assigned to "+key.capitalize()
		if message=="":
			Game.rebind(name_id,Game.binding_of(event))
	listen = -1
	rebuild()
