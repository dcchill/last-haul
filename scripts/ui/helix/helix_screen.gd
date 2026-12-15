extends Control
## HELIX, Adaptive Evolution: the whole mutation tree on one screen. Presentation only.
## Rules stay in HelixProgression and Profile; establishing goes back to the hub.

signal closed
## Emitted after the loadout was changed here, so the hub can redraw.
signal changed

const MutationNode = preload("res://scripts/ui/helix/helix_node.gd")
const Body = preload("res://scripts/ui/helix/helix_body.gd")
const Icons = preload("res://scripts/ui/helix_icons.gd")

const HEADER := 60.0
const REPORT := 458.0
const READOUT_H := 95.0
const Design := preload("res://scripts/ui/instruments.gd")
const COST := Color(0.93, 0.53, 0.45)

## func(fid) -> String: the hub's establish action. "" on success.
var establish: Callable
var nodes: Array = []
var sel_fid := ""
var sel_tier := 1

var _tree: Control
var _body: Body
var _panel: PanelContainer
var _content: VBoxContainer
var _title: Label
var _scan: VBoxContainer
var _scan_pct: Label
var _scan_stage: Label
var _scan_note: Label
var _scan_bar: ProgressBar
var _notice := ""

func _ready() -> void:
	theme = UITheme.theme()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg:=ColorRect.new()
	bg.color=Color("0c0e13")
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(bg)
	var bar := HBoxContainer.new()
	bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	bar.offset_left = 32
	bar.offset_right = -14
	bar.offset_top = 14
	bar.add_theme_constant_override("separation", 16)
	add_child(bar)
	UITheme.Design.brand(bar,"EIDOLON","EIDOLON",UITheme.Design.ICE,34)
	var sub := UITheme.label("HELIX    /    ADAPTIVE EVOLUTION",22,UITheme.BIO)
	sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(sub)
	bar.add_child(_button("Back [Esc]", close))
	_tree = Control.new()
	_tree.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tree.offset_top = HEADER
	_tree.offset_bottom = -12.0
	_tree.offset_right = -REPORT
	_tree.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tree.draw.connect(_draw_tree)
	_tree.resized.connect(_layout)
	add_child(_tree)
	_body = Body.new()
	_tree.add_child(_body)
	_build_scan()
	for fid in HelixDB.family_ids():
		for t in HelixDB.tier_count(fid):
			var n: Control = MutationNode.new()
			n.setup(fid, t + 1)
			n.picked.connect(select)
			_tree.add_child(n)
			nodes.append(n)
	var window := UITheme.window(self,"")
	window.add_theme_constant_override("separation",12)
	_title = window.get_node("Title")
	_title.add_theme_font_size_override("font_size",28)
	_title.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	_title.custom_minimum_size.y=40
	_title.add_theme_color_override("font_color",Color("f4e8e3"))
	_panel = window.get_parent()
	_panel.add_theme_stylebox_override("panel",UITheme.surface(Color("201c25"),UITheme.BIO,21,18))
	_panel.set_anchors_preset(PRESET_RIGHT_WIDE)
	_panel.offset_left=-REPORT
	_panel.offset_right=0
	_panel.custom_minimum_size.x=REPORT
	_panel.offset_top=HEADER
	_panel.offset_bottom=0
	UITheme.Design.reveal(self,"HELIX")
	_content = VBoxContainer.new()
	_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 9)
	window.add_child(_content)
	var ids := _branches(false) + _branches(true)
	if sel_fid == "" and not ids.is_empty():
		sel_fid = ids[0]
	refresh()
	_layout()

## Induced families above the passive branch.
func _branches(passive: bool) -> Array:
	return HelixDB.family_ids().filter(func(f): return HelixDB.is_passive(f) == passive)

func _build_scan() -> void:
	_scan = VBoxContainer.new()
	_scan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scan.add_theme_constant_override("separation", 2)
	_tree.add_child(_scan)
	var top := HBoxContainer.new()
	_scan.add_child(top)
	_scan_stage = UITheme.label("", UITheme.BODY, UITheme.DIM)
	_scan_stage.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_scan_stage)
	_scan_pct = UITheme.label("",36)
	top.add_child(_scan_pct)
	_scan_bar = ProgressBar.new()
	_scan_bar.show_percentage = false
	_scan_bar.custom_minimum_size.y = 5
	_scan.add_child(_scan_bar)
	_scan_note = UITheme.label("", UITheme.BODY, UITheme.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	_scan_note.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_scan_note.clip_text = true
	_scan_note.mouse_filter = Control.MOUSE_FILTER_PASS
	_scan.add_child(_scan_note)

# ------------------------------------------------------------------ layout & drawing

func _node_pos(fid: String, tier: int) -> Vector2:
	var passive := HelixDB.is_passive(fid)
	var group := _branches(passive)
	var half := _tree.size.y*0.5
	var y := (half if passive else 0.0)+35.0+(half-38.0)*(group.find(fid)+0.5)/group.size()
	return UITheme.snap(Vector2(_tree.size.x-184+(tier-1)*66,y))

func _monitor_rect() -> Rect2:
	return Rect2(0,0,_tree.size.x-436,_tree.size.y)

func _layout() -> void:
	if _body == null:
		return
	for n in nodes:
		n.position = _node_pos(n.fid,n.tier)-MutationNode.SIZE*0.5
	var m := _monitor_rect()
	_body.position = Vector2(0,0)
	_body.size = m.size-Vector2(0,READOUT_H)
	_scan.position = Vector2(40,m.size.y-READOUT_H)
	_scan.size = Vector2(m.size.x-80,0)
	_tree.queue_redraw()

func _draw_tree() -> void:
	var m := _monitor_rect()
	var severity := clampf(Infection.level(Profile.infection)*0.01,0,1)
	var tint := Design.ICE.lerp(UITheme.BIO,severity)
	var center := Vector2(m.size.x*0.5,(m.size.y-READOUT_H)*0.5)
	var extent := _body.scan_size()
	var reach := Infection.tier(Profile.infection)
	var r := minf(182,m.size.x*0.46)
	for i in 2:
		_tree.draw_arc(center,r+i*13,-2.95,2.79,128,Color(tint,0.13),1.0,true)
	for i in 90:
		var d:=Vector2.from_angle(TAU*i/90)
		_tree.draw_line(center+d*r,center+d*(r+(9 if i%5==0 else 3)),Color(tint,0.4))
	for passive in [false,true]:
		var y := m.size.y*0.5 if passive else 0.0
		var label := "BIOLOGICAL ADAPTATIONS" if passive else "INDUCED MUTATIONS"
		_tree.draw_string(Design.FACE,Vector2(m.end.x,y+26),label,HORIZONTAL_ALIGNMENT_LEFT,-1,19,tint)
		var group := _branches(passive)
		for fid: String in group:
			var pos := _node_pos(fid,1)
			var slot := HelixProgression.slot_of(fid,Profile.helix_loadout)
			var lit := slot>=0 and reach>0 and not Infection.adaptation_dampened(Profile.infection)
			var active := sel_fid==fid
			var col := UITheme.BIO if active else (UITheme.GOOD if lit else Color("a3a4aa"))
			var k := group.find(fid)+(4 if passive else 0)
			var anchor:Vector2 = [Vector2(0.08,-0.24),Vector2(0.035,-0.42),Vector2(0.22,-0.13),Vector2(0.07,-0.08),Vector2(0.11,-0.18),Vector2(0.14,-0.07),Vector2(0.06,0.02),Vector2(0.08,0.22)][k]
			var source := center + anchor * extent
			var edge := Vector2(m.end.x-14,pos.y)
			var elbow := Vector2(maxf(source.x+6,edge.x-absf(source.y-edge.y)*0.6),source.y)
			_tree.draw_polyline(PackedVector2Array([source,elbow,edge]),Color(col,0.9 if active else 0.23),1.4,true)
			_tree.draw_circle(source,4 if active else 2.5,col)
			_tree.draw_string(Design.FACE,Vector2(m.end.x,pos.y+6),HelixDB.family_name(fid),HORIZONTAL_ALIGNMENT_LEFT,221,20,col)
			if slot>=0:
				_tree.draw_string(Design.MONO,Vector2(m.end.x,pos.y+25),"["+HelixController.key_label(slot)+"]",HORIZONTAL_ALIGNMENT_LEFT,-1,14,col)
			for t in range(1,HelixDB.tier_count(fid)):
				_tree.draw_line(_node_pos(fid,t)+Vector2(20,0),_node_pos(fid,t+1)-Vector2(20,0),Color(col,0.8 if active else 0.3),1.4)

# ------------------------------------------------------------------ state

func select(fid: String, tier: int) -> void:
	UITheme.Design.SOUND.play("launch","HELIX",Infection.level(Profile.infection)*0.01)
	UITheme.Design.reveal(_panel,"HELIX",0.65)
	sel_fid = fid
	sel_tier = tier
	_notice = ""
	refresh()

## Re-reads the profile into the whole screen.
func refresh() -> void:
	var inf: Dictionary = Profile.infection
	var crit := Infection.is_critical(inf)
	for n in nodes:
		n.refresh(Profile)
		n.selected = n.fid == sel_fid and n.tier == sel_tier
	_body.show_infection(Infection.stage_index(inf), crit)
	var saturation:=clampf(Infection.level(inf)*0.01,0,1)
	_panel.add_theme_stylebox_override("panel",UITheme.surface(Color("17222b").lerp(Color("321626"),saturation),UITheme.BIO,21,18))
	_scan_stage.text = Infection.stage_name(inf)
	_scan_pct.text = "%d%%" % int(Infection.level(inf))
	_scan_pct.add_theme_color_override("font_color", UITheme.DANGER if crit else UITheme.TEXT)
	_scan_bar.value = Infection.level(inf)
	_scan_bar.add_theme_stylebox_override("fill", UITheme.fill_box(UITheme.DANGER if crit else UITheme.BIO))
	var note: Array = []
	if crit:
		note.append("Unstable healing")
	elif Infection.adaptation_dampened(inf):
		note.append("Suppressed %d%%" % int(inf.suppression))
	else:
		note.append(["No symptoms yet", "Tremor, coughing", "Stamina loss", "Health loss", "Unstable"][mini(Infection.stage_index(inf), 4)])
	_scan_note.text = note[0]
	_scan_note.tooltip_text = String(Infection.stage(inf).get("desc", ""))
	_scan_note.add_theme_color_override("font_color", UITheme.DANGER if crit else (UITheme.WARN if Infection.stage_index(inf) >= 3 else UITheme.DIM))
	_build_panel()
	_tree.queue_redraw()

# ------------------------------------------------------------------ information panel

## What the status badge says about the selected stage, and in which colour.
func status_of(fid: String, tier: int) -> Array:
	var inf: Dictionary = Profile.infection
	var node_state: int = MutationNode.state_of(fid, tier, Profile)
	if fid not in Profile.adaptations:
		return ["Ready to establish", UITheme.WARN] if HelixProgression.unlock_blocker(fid, Profile) == "" else ["Not established", UITheme.DIM]
	if node_state == MutationNode.State.ACTIVE:
		return ["Unstable expression", UITheme.DANGER] if Infection.is_critical(inf) else ["Active", UITheme.GOOD]
	if node_state == MutationNode.State.DORMANT:
		return ["Threshold unmet", COST]
	if HelixProgression.slot_of(fid, Profile.helix_loadout) >= 0 and Infection.adaptation_dampened(inf):
		return ["Suppressed", UITheme.DANGER]
	return ["Expressed", UITheme.BIO]

## {benefits, costs}: lines of text built from the same numbers the controller uses.
static func effects_of(fid: String, tier: int) -> Dictionary:
	var d := HelixDB.tier_def(fid, tier)
	var good: Array = []
	var bad: Array = []
	for l in HelixEffects.describe(d.get("effects", {}), float(d.get("duration", 0))):
		(good if l.good else bad).append(l.text)
	var af: Dictionary = d.get("after", {})
	if not af.is_empty():
		bad.append("%s for %d s: %s" % [af.label, int(af.duration), HelixEffects.summary(af.get("effects", {}))])
	if float(d.get("activity", 0)) >= 3.0:
		bad.append("Infection activity +%d" % int(round(float(d.activity))))
	if float(d.get("cost", 0)) > 0.0:
		bad.append("HELIX +%d%% per activation" % int(d.cost))
	return {"benefits": good, "costs": bad}

func _build_panel() -> void:
	for c in _content.get_children():
		_content.remove_child(c)
		c.queue_free()
	if sel_fid == "":
		return
	var f: Dictionary = HelixDB.family(sel_fid)
	var d := HelixDB.tier_def(sel_fid, sel_tier)
	var passive := HelixDB.is_passive(sel_fid)
	var status := status_of(sel_fid, sel_tier)
	_title.text = "%s    /    %s" % [String(d.name).to_upper(),HelixController._roman(sel_tier)]
	var head := HBoxContainer.new()
	_content.add_child(head)
	var icon := TextureRect.new()
	icon.texture = Icons.icon(sel_fid)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(24, 24)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.modulate = UITheme.BIO
	head.add_child(icon)
	var meta := UITheme.label("%s · %s · Stage %s · Needs HELIX %d%%" % [String(f.name)+"  /  "+String(f.branch),
		"Biological adaptation" if passive else "Induced mutation", HelixController._roman(sel_tier), int(HelixDB.tier_min(sel_tier))], UITheme.BODY, UITheme.DIM)
	meta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(meta)
	var owned:bool=sel_fid in Profile.adaptations
	var actions := VBoxContainer.new()
	_content.add_child(actions)
	if not owned:
		actions.add_child(_establish_button())
	var badge := UITheme.label(status[0], UITheme.BODY, status[1])
	badge.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
	badge.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	actions.add_child(badge)
	var desc := _text(String(d.get("desc", "")), UITheme.TEXT)
	desc.tooltip_text = String(f.get("blurb", ""))
	desc.mouse_filter = Control.MOUSE_FILTER_STOP
	_content.add_child(desc)
	# Scrolls only if a long record ever outgrows the panel.
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_content.add_child(scroll)
	var cols := VBoxContainer.new()
	cols.add_theme_constant_override("separation", 16)
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(cols)
	var fx := effects_of(sel_fid, sel_tier)
	var good := _column(cols, "Benefits", UITheme.BIO, 1.0)
	for line in fx.benefits:
		good.add_child(_text("+ " + line, UITheme.TEXT))
	if not passive:
		good.add_child(_text("Lasts %d s · cooldown %d s" % [int(d.duration), ceili(float(d.cooldown))], UITheme.DIM))
	var bad := _column(cols, "Costs", UITheme.DANGER, 1.15)
	for line in fx.costs:
		bad.add_child(_text("− " + line, COST))
	if owned:
		_expression_controls(_column(cols, "Expression control", UITheme.BIO, 1.2))
		return
	var raises := int(HelixDB.family(sel_fid).get("unlock", {}).get("severity", 0))
	var heading := "Requirements" if raises <= 0 else "Requirements · permanent, raises HELIX %d%%" % raises
	_requirements(_column(cols, heading, UITheme.WARN, 1.65))

func _column(parent: Node, title: String, col: Color, ratio: float) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_stretch_ratio = ratio
	parent.add_child(v)
	var head := UITheme.wrapped(title.to_upper(),col)
	head.add_theme_font_override("font",UITheme.Design.FACE)
	head.add_theme_font_size_override("font_size",18)
	v.add_child(head)
	return v

func _text(s: String, col: Color) -> Label:
	var l := UITheme.wrapped(s, col)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l

## A kit button that never takes keyboard focus, so Space and Enter can't press it.
func _button(s: String, cb: Callable) -> Button:
	var b := UITheme.button(s, cb)
	b.focus_mode = Control.FOCUS_NONE
	return b

## Sits beside the status badge, so it is never scrolled out of sight.
func _establish_button() -> Button:
	var fid := sel_fid
	var blocker := HelixProgression.unlock_blocker(fid, Profile)
	var b := _button("Establish %s" % HelixDB.family_name(fid), func():
		if establish.is_valid():
			_notice = establish.call(fid)
		refresh())
	b.disabled = blocker != ""
	b.tooltip_text = blocker
	return b

func _requirements(v: VBoxContainer) -> void:
	_add_notice(v)
	for r in HelixProgression.requirements(sel_fid, Profile):
		v.add_child(_text(("✓ " if r.met else "× ") + r.text, UITheme.GOOD if r.met else COST))

func _expression_controls(v: VBoxContainer) -> void:
	var fid := sel_fid
	var slot := HelixProgression.slot_of(fid, Profile.helix_loadout)
	v.add_child(_text("Established · " + ("equipped [%s]" % HelixController.key_label(slot) if slot >= 0 else "not equipped"), UITheme.TEXT))
	var row := HFlowContainer.new()
	v.add_child(row)
	for i in Profile.helix_loadout.size():
		var slot_i := i
		var other := String(Profile.helix_loadout[i].family)
		var b := _button("In slot [%s]" % HelixController.key_label(i) if slot == i else "Equip to [%s]" % HelixController.key_label(i), func():
			_notice = Profile.equip_adaptation(slot_i, fid)
			_commit())
		b.disabled = slot == i
		if other != "" and other != fid:
			b.tooltip_text = "Holds %s" % HelixDB.family_name(other)
		row.add_child(b)
	if slot >= 0:
		var row2 := HFlowContainer.new()
		v.add_child(row2)
		var cap := int(Profile.helix_loadout[slot].cap)
		row2.add_child(UITheme.label("Max stage", UITheme.BODY, UITheme.DIM))
		for t in HelixDB.max_tier():
			var stage := t + 1
			var cb := _button(HelixController._roman(stage), func():
				Profile.set_adaptation_cap(slot, stage)
				_commit())
			cb.custom_minimum_size.x = 40
			cb.toggle_mode = true
			cb.set_pressed_no_signal(stage == cap)
			row2.add_child(cb)
		row2.add_child(_button("Unequip", func():
			Profile.equip_adaptation(slot, "")
			_commit()))
	_add_notice(v)

func _add_notice(v: VBoxContainer) -> void:
	if _notice != "":
		v.add_child(_text(_notice, UITheme.WARN))

func _commit() -> void:
	Profile.save()
	changed.emit()
	refresh()

# ------------------------------------------------------------------ closing

func close() -> void:
	closed.emit()
	queue_free()

## Runs before the bunker's own handler, so Esc and Tab leave this screen first.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or event.is_echo():
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel") or event.is_action_pressed("inventory"):
		get_viewport().set_input_as_handled()
		close()
