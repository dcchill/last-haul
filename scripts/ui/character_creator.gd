extends Control
## New Game character creator: a survivor's personnel record, filled in one page at a time
## beside a live 3D preview. Nothing is saved or erased until the player presses Begin, so
## backing out leaves an existing save untouched.

const STEPS := [
	{"id": "look", "name": "Appearance"},
	{"id": "background", "name": "Occupation"},
	{"id": "body", "name": "Body and senses", "cats": ["physical", "sensory"]},
	{"id": "mind", "name": "Mind", "cats": ["psychological"]},
	{"id": "habits", "name": "Habits", "cats": ["lifestyle"]},
	{"id": "history", "name": "Training and history", "cats": ["professional", "medical"]},
	{"id": "skills", "name": "Starting skills"},
	{"id": "summary", "name": "Review"},
]
const PANEL_W := 700.0
const INNER_W := 630.0

var look := SurvivorLook.default_look()
var background := "office_worker"
var command := "East"
var traits: Array = []
var trait_params: Dictionary = {}
var step := 0

var _stage: Node3D
var _model: SurvivorModel
var _yaw := 0.0
var _dragging := false
var _spin := true
var _title: Label
var _tabs: Array = []
var _page: VBoxContainer
var _scroll: ScrollContainer
var _detail: VBoxContainer
var _ledger: Label
var _problem: Label
var _back: Button
var _next: Button
## Buttons on the page now, by option or trait id.
var _buttons: Dictionary = {}
var _focus_id := ""

func _ready() -> void:
	theme = UITheme.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_preview()
	var marks:=Control.new()
	marks.mouse_filter=MOUSE_FILTER_IGNORE
	marks.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(marks)
	marks.draw.connect(func():
		var bottom:=marks.size.y-80.0
		for i in 49:
			var p:=Vector2(65,bottom-(bottom-128)*i/48)
			marks.draw_line(p,p+Vector2(32 if i%6==0 else 10,0),Color(UITheme.DIM,0.64))
		var origin:=Vector2(0.5*marks.size.x-344,bottom-30)
		for i in 54:
			var angle:=PI*i/53
			var axis:=Vector2(190*cos(angle),54*sin(angle))
			marks.draw_line(origin+axis,origin+axis*(1.12 if i%6==0 else 1.04),Color(UITheme.DIM,0.66),2))
	var index := VBoxContainer.new()
	index.position = Vector2(30,26)
	index.mouse_filter=MOUSE_FILTER_IGNORE
	add_child(index)
	UITheme.Design.brand(index,"FIELD","PERSONNEL",UITheme.ACCENT,36)
	index.add_child(UITheme.label("Drag to rotate",15,UITheme.DIM))
	_build_panel()
	go_step(0)

func _process(dt: float) -> void:
	if _spin and not _dragging and not Game.settings.ui_reduce_motion:
		_yaw += dt * 0.45
	if _stage != null:
		_stage.rotation.y = _yaw

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		back()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
		if event.pressed:
			_spin = false
	elif event is InputEventMouseMotion and _dragging:
		_yaw += event.relative.x * 0.01

func _build_preview() -> void:
	var svc := SubViewportContainer.new()
	svc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	svc.stretch = true
	svc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(svc)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	svc.add_child(vp)
	var root := Node3D.new()
	vp.add_child(root)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.075, 0.08, 0.078)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.64, 0.62)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-42, 28, 0)
	key.light_energy = 1.5
	key.shadow_enabled = true
	root.add_child(key)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-18, 165, 0)
	rim.light_color = Color(0.85, 0.42, 0.3)
	rim.light_energy = 0.55
	root.add_child(rim)
	var floor_mesh := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.1
	disc.bottom_radius = 1.15
	disc.height = 0.04
	disc.radial_segments = 72
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.043, 0.052, 0.046)
	mat.roughness = 0.95
	disc.material = mat
	floor_mesh.mesh = disc
	floor_mesh.position.y = -0.02
	root.add_child(floor_mesh)
	_stage = Node3D.new()
	# Starts facing the camera (the body's forward is -Z, the camera sits on +Z).
	_yaw = PI
	_stage.rotation.y = _yaw
	root.add_child(_stage)
	_model = SurvivorModel.create(look)
	if _model != null:
		_stage.add_child(_model)
	var cam := Camera3D.new()
	cam.fov = 30.0
	root.add_child(cam)
	# Aimed right of the model, so it stands in the open space left of the panel.
	cam.look_at_from_position(Vector3(1.28, 1.1, 5.0), Vector3(1.28, 0.92, 0), Vector3.UP)
	cam.current = true

func _build_panel() -> void:
	var v := UITheme.window(self, "Survivor record")
	v.add_theme_constant_override("separation", 8)
	_title = v.get_node("Title")
	_title.add_theme_font_size_override("font_size",38)
	var panel := v.get_parent() as Control
	panel.add_theme_stylebox_override("panel",UITheme.surface(Color("101414ea"),UITheme.DIM,24,18))
	panel.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
	panel.offset_left = -PANEL_W - 24
	panel.offset_right = -24
	panel.offset_top = 16
	panel.offset_bottom = -16
	var strip := HBoxContainer.new()
	strip.add_theme_constant_override("separation", 4)
	v.add_child(strip)
	for i in STEPS.size():
		var b := UITheme.button(str(i + 1), go_step.bind(i), 0)
		b.toggle_mode = true
		b.tooltip_text = STEPS[i].name
		b.add_theme_stylebox_override("normal",UITheme.surface(Color.TRANSPARENT,UITheme.LINE,8,6))
		var chosen:=UITheme.surface(Color.TRANSPARENT,UITheme.ACCENT,8,6)
		chosen.border_width_bottom=3
		b.add_theme_stylebox_override("pressed",chosen)
		b.add_theme_color_override("font_pressed_color",UITheme.ACCENT)
		b.text = "%02d" % (i+1)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		strip.add_child(b)
		_tabs.append(b)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(_scroll)
	_page = VBoxContainer.new()
	_page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page.add_theme_constant_override("separation", 6)
	_scroll.add_child(_page)
	_detail = VBoxContainer.new()
	_detail.add_theme_constant_override("separation", 2)
	_detail.custom_minimum_size.y = 118
	v.add_child(_detail)
	_ledger = UITheme.label("", 14, UITheme.DIM)
	v.add_child(_ledger)
	_problem = UITheme.wrapped("", UITheme.DANGER, INNER_W)
	_problem.visible = false
	v.add_child(_problem)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	_back = _expand(row, UITheme.button("Back", back, 0))
	_expand(row, UITheme.button("Random survivor", randomize_survivor, 0))
	_next = _expand(row, UITheme.button("Next", next, 0))

func _expand(row: Control, b: Button) -> Button:
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(b)
	return b

# ------------------------------------------------------------------ navigation

func go_step(i: int) -> void:
	step = clampi(i, 0, STEPS.size() - 1)
	_focus_id = ""
	_rebuild()
	_scroll.follow_focus = true
	_scroll.scroll_vertical = 0
	UITheme.Design.reveal(_page,"Personnel")

func next() -> void:
	if step == STEPS.size() - 1:
		begin_game()
	else:
		go_step(step + 1)

## The previous page, or the menu from the first. Choices are kept either way until then.
func back() -> void:
	if step > 0:
		go_step(step - 1)
	elif Game.main:
		Game.main.show_screen("menu")

# ------------------------------------------------------------------ choices

func choose_background(id: String) -> void:
	if BackgroundDB.has(id):
		background = id
	_rebuild()

## Adds or removes a trait. Returns why it couldn't be added, or "".
func toggle_trait(id: String) -> String:
	var why := ""
	if id in traits:
		traits.erase(id)
	else:
		why = TraitManager.blocker(traits, id, background)
		if why == "":
			traits.append(id)
	trait_params = TraitManager.sanitize_params(trait_params, traits)
	_focus_id = id
	_refresh(why)
	return why

func choose_region(id: String, region: String) -> void:
	trait_params[id] = region
	trait_params = TraitManager.sanitize_params(trait_params, traits)
	_refresh()

## A complete valid survivor to review and change.
func randomize_survivor(rng: RandomNumberGenerator = null) -> void:
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var b := TraitManager.random_build(rng)
	background = b.background
	traits = b.traits
	trait_params = b.params
	look = SurvivorLook.default_look()
	_rebuild()

## Everything stopping this survivor from being confirmed.
func errors() -> Array:
	var out := TraitManager.validate(traits, background)
	if not BackgroundDB.has(background):
		out.push_front("Choose an occupation.")
	return out

## The survivor as they would start, for the review pages.
func draft() -> CharacterProgression:
	var c := CharacterProgression.new()
	c.apply_identity(background, traits, trait_params)
	return c

## Starts the new game with this survivor, replacing any previous save.
func begin_game() -> void:
	var bad := errors()
	if not bad.is_empty():
		Sfx.ui("ui_error")
		_refresh(bad[0])
		return
	if not Profile.claim_save() or not Coop.Journal.new(Profile.save_path).recover(Profile):
		_refresh("Save unavailable. Close other sessions and check your backups.")
		return
	Profile.new_profile()
	Profile.career.command = command
	Profile.look = SurvivorLook.sanitize(look)
	Profile.character.apply_identity(background, traits, trait_params)
	Profile.character.apply_start_state(Profile.infection, Profile.injuries)
	if not Profile.save():
		_refresh("Could not save this character. Check disk space and try again.")
		return
	Game.goto_hub("operations")

# ------------------------------------------------------------------ pages

## Rebuilds the page for the current step.
func _rebuild() -> void:
	for c in _page.get_children():
		_page.remove_child(c)
		c.queue_free()
	_buttons = {}
	var s: Dictionary = STEPS[step]
	_title.text = "%02d    /    %s" % [step+1,String(s.name).to_upper()]
	match s.id:
		"look": _page_look()
		"background": _page_background()
		"skills": _page_skills()
		"summary": _page_summary()
		_: _page_traits(s.cats)
	_refresh()

func _heading(text: String) -> void:
	_page.add_child(UITheme.label(text, 15, UITheme.ACCENT))

func _grid() -> GridContainer:
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 4)
	_page.add_child(g)
	return g

func _option(grid: GridContainer, id: String, text: String, cb: Callable, hover := "") -> Button:
	var b := UITheme.button(text, cb, 0)
	b.toggle_mode = true
	b.clip_text = true
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if hover != "":
		var read := func():
			_focus_id = hover
			_refresh_detail()
		b.mouse_entered.connect(read)
		b.focus_entered.connect(read)
		b.tooltip_text = text
	grid.add_child(b)
	_buttons[id] = b
	return b

func _page_look() -> void:
	_heading("Act I    /    New Recruit    ·    JCC    ·    Autumn 2036")
	var postings := _grid()
	for side in ["East","West"]:
		_option(postings,"jcc:"+side,"East   /   Rowan" if side=="East" else "West   /   Harlow",_post.bind(side))
	_page.add_child(UITheme.wrapped("Your command gives more weight to your reports. Your posting stays on file.",UITheme.DIM,INNER_W))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	_page.add_child(row)
	for i in 3:
		var angle := PI * (1.0 - i * 0.5)
		var b := _expand(row, UITheme.button(["Front", "Side", "Back view"][i], _turn.bind(angle), 0))
		if _model == null or DisplayServer.get_name() == "headless":
			continue
		# One exposure per angle. All cameras share the actual survivor and lighting.
		var view := SubViewport.new()
		view.world_3d = _stage.get_world_3d()
		view.size = Vector2i(384, 448)
		view.render_target_update_mode = SubViewport.UPDATE_ONCE
		view.gui_disable_input = true
		b.add_child(view)
		var camera := Camera3D.new()
		camera.fov = 23.0
		view.add_child(camera)
		camera.current = true
		var face := Vector3(0, 1.56, 0)
		var offset := Vector3(0, 0.04, 1.58).rotated(Vector3.UP, _stage.rotation.y - angle)
		camera.look_at_from_position(face + offset, face, Vector3.UP)
		var photo := TextureRect.new()
		photo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		photo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		photo.texture = view.get_texture()
		b.custom_minimum_size.y = 256
		b.add_child(photo)
		photo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		photo.offset_bottom = -36
		# Keep the standard text and keyboard focus of the original buttons.
		for state in ["normal", "hover", "focus", "pressed"]:
			var style := b.get_theme_stylebox(state).duplicate() as StyleBox
			style.content_margin_top = 224
			b.add_theme_stylebox_override(state, style)

func _post(side: String) -> void:
	command = side
	_refresh()

func _turn(angle: float) -> void:
	_spin = false
	_yaw = angle

func _page_background() -> void:
	_page.add_child(UITheme.wrapped("You scavenged before you joined the JCC. What was your trade before the war? It shapes your starting skills and what you recognize.", UITheme.DIM, INNER_W))
	var g := _grid()
	for id in BackgroundDB.ids():
		_option(g, "bg:" + id, BackgroundDB.background_name(id), choose_background.bind(id), id)

func _page_traits(cats: Array) -> void:
	for cat in TraitDB.categories():
		if cat.id not in cats:
			continue
		_heading(cat.name)
		var g := _grid()
		var ids := TraitDB.in_category(cat.id)
		var by_cost := func(a, b): return TraitDB.cost(a) < TraitDB.cost(b)
		var ready := ids.filter(TraitDB.is_selectable)
		ready.sort_custom(by_cost)
		for id in ready:
			var b := _option(g, id, "%s  %s" % [TraitDB.trait_name(id), cost_text(id)], toggle_trait.bind(id), id)
			if TraitDB.is_drawback(id):
				b.add_theme_color_override("font_color", UITheme.WARN)
		for id in ids:
			if not TraitDB.is_selectable(id):
				var pending := _option(g,id,TraitDB.trait_name(id)+"  /  Unavailable",func(): pass,id)
				pending.disabled = true
				pending.tooltip_text = "Requires " + String(TraitDB.entry(id).get("pending","additional access"))

static func cost_text(id: String) -> String:
	var c := TraitDB.cost(id)
	return "%+d" % c if c != 0 else "0"

func _page_skills() -> void:
	_page.add_child(UITheme.wrapped("From your occupation and training. Everything else is learned by doing it.", UITheme.DIM, INNER_W))
	CharacterProfileUI.skills(_page, draft().skills, INNER_W)

func _page_summary() -> void:
	_heading("JCC   /   "+command+"ern Command")
	var c := draft()
	CharacterProfileUI.fill(_page, c, INNER_W)
	CharacterProfileUI.skills(_page, c.skills, INNER_W, true)

# ------------------------------------------------------------------ state

func _refresh(problem := "") -> void:
	for i in _tabs.size():
		(_tabs[i] as Button).set_pressed_no_signal(i == step)
	for id: String in _buttons:
		var b: Button = _buttons[id]
		var on: bool = id in traits or id == "bg:" + background or id=="jcc:"+command
		b.set_pressed_no_signal(on)
		if TraitDB.has(id):
			var open: bool = on or TraitManager.blocker(traits, id, background) == ""
			b.modulate.a = 1.0 if open else 0.55
	var left := TraitManager.points_left(traits)
	_ledger.text = "Points left %d    Spent %d    Refunded %d/%d    Drawbacks %d/%d" % [left, TraitManager.spent(traits), TraitManager.refunded(traits), TraitDB.refund_cap(), TraitManager.drawbacks(traits), TraitDB.max_drawbacks()]
	_ledger.add_theme_color_override("font_color", UITheme.DANGER if left < 0 else UITheme.DIM)
	var bad := errors()
	if problem == "" and not bad.is_empty():
		problem = bad[0]
	_problem.text = problem
	_problem.visible = problem != ""
	_back.text = "Back" if step > 0 else "Menu"
	_next.text = "Begin" if step == STEPS.size() - 1 else "Next"
	_refresh_detail()

## The box under the list: what the option under the mouse, or just chosen, means.
func _refresh_detail() -> void:
	for c in _detail.get_children():
		_detail.remove_child(c)
		c.queue_free()
	var s: Dictionary = STEPS[step]
	_detail.visible = s.id not in ["skills", "summary"]
	if s.id == "look":
		var o := SurvivorLook.entry(SurvivorLook.OUTFITS, look.outfit)
		var h := SurvivorLook.entry(SurvivorLook.HEADS, look.head)
		_detail.add_child(UITheme.wrapped("%s %s" % [o.blurb, h.blurb], UITheme.DIM, INNER_W))
	elif s.id == "background":
		_detail_background(_focus_id if BackgroundDB.has(_focus_id) else background)
	elif s.has("cats"):
		_detail_trait(_focus_id)

func _detail_background(id: String) -> void:
	var d := BackgroundDB.entry(id)
	_detail.add_child(UITheme.label(d.name, 14))
	_detail.add_child(UITheme.wrapped(d.desc, UITheme.DIM, INNER_W))
	var xp := []
	for sk in d.xp:
		xp.append("%s +%d XP" % [SkillDB.skill_name(sk), int(d.xp[sk])])
	_detail.add_child(UITheme.wrapped(" · ".join(xp), UITheme.GOOD, INNER_W))

func _detail_trait(id: String) -> void:
	if not TraitDB.has(id):
		_detail.add_child(UITheme.wrapped("Point at a trait to read it. Benefits cost points, drawbacks give them back. You may leave points unspent.", UITheme.DIM, INNER_W))
		return
	var d := TraitDB.entry(id)
	var kind := "Special. " if d.get("special", false) else ("Mixed. " if d.get("mixed", false) else "")
	_detail.add_child(UITheme.wrapped("%s: %s%s" % [d.name, kind, d.desc], UITheme.TEXT, INNER_W))
	if TraitDB.is_pending(id):
		_detail.add_child(UITheme.wrapped("Not available yet. It needs %s." % d.pending, UITheme.WARN, INNER_W))
		return
	var parts := TraitDB.describe(id).map(func(l): return l.text)
	_detail.add_child(UITheme.wrapped(" · ".join(parts), UITheme.WARN if TraitDB.is_drawback(id) else UITheme.GOOD, INNER_W))
	if id in traits and d.get("choice", "") == "region":
		_detail.add_child(_region_row(id))
	elif id not in traits:
		var why := TraitManager.blocker(traits, id, background)
		if why != "":
			_detail.add_child(UITheme.wrapped(why, UITheme.DANGER, INNER_W))

func _region_row(id: String) -> Control:
	var o := OptionButton.new()
	for r in TraitDB.REGIONS:
		o.add_item(LimbInjuries.LABEL[r])
	o.select(TraitDB.REGIONS.find(trait_params.get(id, TraitDB.REGIONS[0])))
	o.item_selected.connect(func(i): choose_region(id, TraitDB.REGIONS[i]))
	return o
