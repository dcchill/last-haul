extends RefCounted
## Shared presentation for fitting, bench and carried gear. No inventory state.
const GOLD := Color("ffb453")
const WHITE := Color("f1f2ed")
const SOFT := Color("b5c3ca")
const INK := Color("0b1015")
const FACE := UITheme.Design.FACE
const MONO := UITheme.Design.MONO
const GROW := Control.SIZE_EXPAND_FILL
const ROOM := preload("res://shaders/fitting_room.gdshader")
static var skin: Theme

static func style() -> Theme:
	if skin:
		return skin
	skin = UITheme.theme().duplicate()
	skin.default_font = FACE
	for kind in ["Button","OptionButton","LineEdit","Label"]:
		skin.set_font("font",kind,FACE)
		skin.set_font_size("font_size",kind,16)
		skin.set_color("font_color",kind,WHITE)
		skin.set_color("font_disabled_color",kind,Color("909ea6"))
		skin.set_color("font_focus_color",kind,WHITE)
		skin.set_color("font_hover_color",kind,GOLD)
		skin.set_color("font_pressed_color",kind,GOLD)
		skin.set_color("font_hover_pressed_color",kind,GOLD)
	for kind in ["Button","OptionButton","LineEdit"]:
		for state in ["normal","hover","pressed","hover_pressed","disabled","focus"]:
			var active: bool = state.contains("pressed")
			var fill := Color("c5d6e30e")
			if state == "disabled": fill = Color("c5d6e309")
			if state == "hover": fill = Color("cfedff23")
			if active: fill = Color("ffad4023")
			var plate := UITheme.surface(fill,GOLD,11,6)
			if active: plate.border_width_left = 3
			if state == "focus":
				plate.draw_center = false
				plate.border_width_left = 2
			skin.set_stylebox(state,kind,plate)
	skin.set_constant("separation","HBoxContainer",6)
	skin.set_constant("separation","VBoxContainer",6)
	skin.set_color("font_placeholder_color","LineEdit",SOFT)
	skin.set_color("caret_color","LineEdit",GOLD)
	skin.set_stylebox("scroll","VScrollBar",UITheme.surface(Color("c3d5da0a"),SOFT,2,1))
	for state in ["grabber","grabber_highlight","grabber_pressed"]:
		skin.set_stylebox(state,"VScrollBar",UITheme.surface(Color("8d999e") if state=="grabber" else GOLD,SOFT,2,3))
	return skin

static func row(parent: Control, gap := 6) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation",gap)
	parent.add_child(h)
	return h

static func column(parent: Control, gap := 6) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation",gap)
	parent.add_child(v)
	return v

static func gap(parent: Control) -> void:
	var empty := Control.new()
	empty.size_flags_horizontal = GROW
	empty.size_flags_vertical = GROW
	empty.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(empty)

static func label(parent: Control, text: String, px := 16, color := WHITE, mono := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font",MONO if mono else FACE)
	l.add_theme_font_size_override("font_size",px)
	l.add_theme_color_override("font_color",color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l

static func rule(parent: Control) -> void:
	var bar := ColorRect.new()
	bar.color = Color("dbe9ed32")
	bar.custom_minimum_size.y = 1
	parent.add_child(bar)

static func button(parent: Control, text: String, cb: Callable, size := 15) -> Button:
	var b := UITheme.button(text,cb)
	b.add_theme_font_size_override("font_size",size)
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	parent.add_child(b)
	return b

static func primary(b: Button) -> void:
	b.add_theme_font_size_override("font_size",17)
	b.custom_minimum_size = Vector2(190,40)
	for state in ["normal","hover","pressed","disabled","focus"]:
		var bg := GOLD if state=="normal" else (WHITE if state=="hover" else Color("d88f35"))
		if state == "disabled": bg = Color("d7e3e520")
		var plate := UITheme.surface(bg,WHITE,16,6)
		if state == "focus":
			plate.draw_center = false
			plate.border_width_bottom = 3
		b.add_theme_stylebox_override(state,plate)
		b.add_theme_color_override("font_color" if state=="normal" else "font_"+state+"_color",INK if state!="disabled" else SOFT)

static func tab(parent: Control, text: String, cb: Callable) -> Button:
	var b := button(parent,text.to_upper(),cb,16)
	b.toggle_mode = true
	b.add_theme_stylebox_override("normal",UITheme.surface(Color.TRANSPARENT,GOLD,14,8))
	b.add_theme_color_override("font_color",SOFT)
	for state in ["pressed","hover_pressed"]:
		var plate := UITheme.surface(Color("ffa9420d"),GOLD,14,8)
		plate.border_width_bottom = 3
		b.add_theme_stylebox_override(state,plate)
	return b

static func scroll(parent: Control, list: Control, width := 0) -> ScrollContainer:
	var viewport := ScrollContainer.new()
	viewport.follow_focus = true
	viewport.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	viewport.size_flags_vertical = GROW
	viewport.custom_minimum_size.x = width
	parent.add_child(viewport)
	list.size_flags_horizontal = GROW
	viewport.add_child(list)
	return viewport

static func room(root: Control, axis := .50, portrait := false) -> VBoxContainer:
	root.theme = style()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if root is PanelContainer:
		root.add_theme_stylebox_override("panel",StyleBoxEmpty.new())
	var bg := ColorRect.new()
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = ROOM
	mat.set_shader_parameter("patina",preload("res://assets/loot/wear/patina.png"))
	mat.set_shader_parameter("axis",axis)
	mat.set_shader_parameter("portrait",portrait)
	bg.material = mat
	root.add_child(bg)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var edge := MarginContainer.new()
	root.add_child(edge)
	edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left","top","right","bottom"]:
		edge.add_theme_constant_override("margin_"+side,28 if side in ["left","right"] else (30 if side=="top" and Game.settings.get("show_fps",false) else 15))
	return column(edge,9)

static func header(parent: Control, text: String) -> HBoxContainer:
	var h := row(parent,7)
	h.custom_minimum_size.y = 44
	var logo := Control.new()
	logo.custom_minimum_size.x = 36
	h.add_child(logo)
	logo.draw.connect(func():
		var o := Vector2(0,logo.size.y*.5-15)
		for i in 3:
			var a := o+Vector2(i*9,0)
			logo.draw_colored_polygon(PackedVector2Array([a+Vector2(0,29),a+Vector2(10,0),a+Vector2(16,0),a+Vector2(6,29)]),GOLD))
	label(h,text,27)
	var divider := label(h,"   /   ",20,Color("75848c"))
	divider.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rule(parent)
	return h

static func light(rig: WorldEnvironment, hero := false) -> void:
	var env := rig.environment
	env.ambient_light_energy = .14 if hero else .19
	# The item bake sky has a nearly white dome. Keep the horizon for metal
	# reflections, but expose the studio independently of the icon pipeline.
	var sky := env.sky.sky_material as ProceduralSkyMaterial
	sky.sky_energy_multiplier = .42 if hero else .29
	sky.ground_energy_multiplier = .44
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = .89 if hero else .84
	var lights := [[Vector3(-42,52,0),1.48,"ffe4c8"],[Vector3(-8,-43,0),.29,"bfd6ee"],[Vector3(-28,-141,0),2.18,"c6e5ff"]]
	for i in 3:
		var lamp := rig.get_child(i) as DirectionalLight3D
		lamp.rotation_degrees = lights[i][0]
		lamp.light_energy = lights[i][1] * ([.91,.67,1.14][i] if hero else 1.)
		lamp.light_color = Color(lights[i][2])
		if i==0:
			lamp.shadow_enabled = true
			lamp.directional_shadow_max_distance = 8.0
			lamp.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
			lamp.light_angular_distance = 3.
			lamp.shadow_normal_bias = .18
			lamp.shadow_bias = .025

static func swatch(parent: Control, name: String, color: Color, selected: bool, cb: Callable, print_type := 0) -> Button:
	var b := button(parent,name,cb,14)
	b.toggle_mode = true
	b.set_pressed_no_signal(selected)
	b.custom_minimum_size.y = 38
	b.size_flags_horizontal = GROW
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	for state in ["normal","hover","pressed","hover_pressed","disabled"]:
		var s := style().get_stylebox(state,"Button").duplicate() as StyleBoxFlat
		s.content_margin_left = 47
		b.add_theme_stylebox_override(state,s)
	b.draw.connect(func():
		var r := Rect2(6,5,33,b.size.y-10)
		b.draw_rect(r,color)
		if print_type > 0:
			for i in 16:
				var pos := r.position+Vector2((i*19+print_type*4)%27,(i*13)%20)
				b.draw_rect(Rect2(pos,Vector2(5+(i%3),4+(i%5))),color.darkened(.46) if i%3 else color.lightened(.27))
		if selected:
			b.draw_polyline(PackedVector2Array([Vector2(15,19),Vector2(20,24),Vector2(31,13)]),WHITE,2.5,true))
	return b

static func metric(parent: Control, title: String, current: String, next: String, gain := 0.) -> void:
	var section := column(parent,0)
	section.size_flags_horizontal = GROW
	label(section,title.to_upper(),13,SOFT,true)
	var h := row(section,5)
	if current != next:
		label(h,current+" →",14,SOFT)
	var ink := UITheme.GOOD if gain>0. else Color("ffa27f")
	label(h,next,20,ink if gain else (GOLD if current!=next else WHITE))
	if gain:
		var meaning: Array = {"Aim time (s)":["Faster","Slower"],"Weight (kg)":["Lighter","Heavier"]}.get(title,["Better","Worse"])
		label(h,meaning[0 if gain>0. else 1],13,ink)
		section.tooltip_text = "Improvement" if gain>0. else "Trade-off"

static func item_button(parent: Control, item: ItemStack, name: String, detail: String, cb: Callable, selected: bool, w := 84) -> Button:
	var b := button(parent,name+"\n"+detail,cb,15)
	b.clip_text = true
	b.custom_minimum_size.y = 72
	b.size_flags_horizontal = GROW
	b.tooltip_text = b.text
	b.toggle_mode = true
	b.set_pressed_no_signal(selected)
	for state in ["","_focus","_hover","_hover_pressed","_pressed","_disabled"]:
		b.add_theme_color_override("font"+state+"_color",Color.TRANSPARENT)
	var content := row(b,9)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 7
	content.offset_right = -6
	var thumb := ItemIcons.rect(item.id,Vector2(w,58),item)
	thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(thumb)
	var copy := column(content,2)
	copy.size_flags_horizontal = GROW
	copy.alignment = BoxContainer.ALIGNMENT_CENTER
	copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var caption := label(copy,name,17,GOLD if selected else WHITE)
	caption.clip_text = true
	caption.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var sub := label(copy,detail,14,SOFT)
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.max_lines_visible = 2
	return b
