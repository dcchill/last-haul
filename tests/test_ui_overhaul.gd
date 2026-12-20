extends RefCounted
## Presentation regression tests. Uses the runner's process-specific profile.
const Feeds := preload("res://scripts/field_os/display_feeds.gd")
const Shell := preload("res://scripts/field_os/shell.gd")
const Field := preload("res://tests/test_field_os.gd")
var t

class Provider extends RefCounted:
	var packet := {}
	var progress := 0
	func visible_snapshot(_channel: StringName) -> Variant:
		return packet
	func visible_assignments() -> Array:
		return [{"id":"demo","title":"Visible survey","state":"active","objectives":[{"progress":progress}]}]

func test_interface_settings_compatibility() -> void:
	# Run the production migration against in-memory files. Avoid writing to
	# the user's settings path or toggling their window mode.
	var old := ConfigFile.new()
	old.set_value("settings", "fullscreen", true)
	t.check(Game.migrate_settings(old), "recognize legacy settings")
	t.eq(old.get_value("settings", "fullscreen"), true, "keep prior window choice")
	var changed := {"ui_quality":0, "ui_scanlines":false, "ui_distortion":false, "ui_reduce_motion":true}
	for key in changed:
		t.check(Game.settings.has(key), "new preference has a fallback")
		t.eq(old.get_value("settings", key, Game.settings[key]), Game.settings[key], "missing preference inherits default")
		old.set_value("settings", key, changed[key])
	var loaded := ConfigFile.new()
	t.eq(loaded.parse(old.encode_to_text()), OK, "decode current settings")
	t.check(not Game.migrate_settings(loaded), "do not reapply migration")
	for key in changed:
		t.eq(loaded.get_value("settings", key), changed[key], "preserve explicit interface choice")

func test_unpublished_data_stays_hidden() -> void:
	var source := Provider.new()
	var providers := {"display":source}
	for channel in Feeds.CHANNELS:
		t.eq(Feeds.snapshot({},channel),{},"no provider")
		t.eq(Feeds.snapshot({"display":42},channel),{},"invalid provider")
		source.packet = {"visible":false,"rows":[1]}
		t.eq(Feeds.snapshot(providers,channel),{},"unpublished data")
		source.packet.visible = true
		var copy := Feeds.snapshot(providers,channel)
		copy.rows.append(2)
		t.eq(source.packet.rows,[1],"read-only snapshot")
	t.eq(Feeds.snapshot(providers,&"unlisted"),{},"no channel discovery")

func test_display_rules() -> void:
	var gate := preload("res://scripts/ui/feedback.gd").new()
	t.check(gate.accept("No signal","warn",10), "first alert")
	t.check(not gate.accept("No signal","warn",2509), "duplicate suppressed")
	t.check(gate.accept("No signal","danger",2510), "escalation retained")
	t.check(gate.accept("No signal","warn",2510), "contextual retry visible")
	for i in 64:
		gate.accept(str(i),"info",2600)
	t.check(gate.recent.size() <= 48, "display history bounded")
	var g := InvGrid.new(2,1)
	var s := ItemStack.create("med_bandage")
	t.eq(g.refusal(s,Vector2i.ZERO,false,true),"","legal placement")
	g.place(s,Vector2i.ZERO,false)
	var next := ItemStack.create(s.id)
	t.eq(g.refusal(next,Vector2i.ZERO,false,true),"Cells occupied","exact drop")
	t.check(g.refusal(next,Vector2i(2,0),false,true).begins_with("Outside grid"),"edge rejection")
	g.max_weight = 0.001
	t.check(g.refusal(next).contains("Weight"),"weight rejection")
	var bag := ItemStack.create("bag_hiker")
	t.check(bag.contents.refusal(bag).contains("itself"),"cycle rejection")
	g.no_containers = true
	t.check(g.refusal(bag).contains("containers"),"storage restrictions take precedence")
	t.eq(g.stacks(),[s],"refusals never mutate storage")

func test_sprint_mode() -> void:
	var old: bool = Game.settings.toggle_sprint
	var intent := DPMIntent.new()
	Game.settings.toggle_sprint = true
	await t.get_tree().physics_frame
	Input.action_press("move_forward")
	Input.action_press("sprint")
	await t.get_tree().physics_frame
	intent.read_local(true)
	t.check(intent.sprint,"press starts sprint")
	Input.action_release("sprint")
	await t.get_tree().physics_frame
	intent.read_local(true)
	t.check(intent.sprint,"sprint toggle survives key release while moving")
	intent.read_local(false)
	t.check(not intent.sprint,"loss of control clears sprint toggle")
	Input.action_release("move_forward")
	Game.settings.toggle_sprint = old

func test_shortcut_ownership() -> void:
	Profile.new_profile()
	Profile.tablet.prefs.keys.map = KEY_F12
	Game.apply_settings()
	t.eq(Game.key_hint("map"),"F12","settings preserve tablet shortcuts")
	var input := InputEventKey.new()
	input.physical_keycode = KEY_F12
	t.check(Game.binding_conflict("interact",input).contains("Map"),"conflict names other action")
	var notes := preload("res://scripts/field_os/manual.gd").entries()
	t.check(notes["Manual / Controls"].contains("F12"),"reference follows current inputs")
	Profile.tablet.prefs.keys.erase("map")
	Game.apply_settings()
	t.eq(Game.key_hint("map"),"M","default restored")

func test_stow_and_priority() -> void:
	var was_initialized: bool = Shell.initialized
	var reduced:bool = Game.settings.ui_reduce_motion
	Game.settings.ui_reduce_motion = false
	Shell.initialized = false
	Profile.new_profile()
	var r := Field.FieldRaid.new()
	r.setup(Raid.roll_conditions(Profile.begin_raid(),[],"everglades"))
	t.add_child(r)
	var tablet = r.inventory_ui
	r.player.view.set_third_person(true)
	t.check(tablet.open("Home"),"cold launch")
	var shell = tablet.shell
	t.check(shell.startup.visible,"cold startup visible")
	tablet._set_open(false)
	t.check(not shell.startup.visible,"stow interrupts boot")
	var before := Profile.loadout.total_value()
	for i in 5:
		Game.settings.ui_reduce_motion = i%2==0
		t.check(tablet.open("Inventory"),"wake")
		tablet._process(0.7)
		await t.get_tree().process_frame
		t.check(not shell.startup.visible,"no repeated boot")
		t.check(not r.player.view.third_person,"held in first person")
		shell.activate("Medical")
		shell.activate("Navigation")
		shell.activate("Home")
		tablet._set_open(false)
		tablet._process(0.5)
		t.check(r.player.view.third_person and not r.player.ui_open,"camera restored")
		t.eq(tablet.device.screen.render_target_update_mode,SubViewport.UPDATE_DISABLED,"screen suspended")
		t.eq(tablet.device.view.render_target_update_mode,SubViewport.UPDATE_DISABLED,"device suspended")
	t.eq(Profile.loadout.total_value(),before,"switching never transfers stock")
	tablet.open("Home")
	shell.activate("Inventory")
	var check_stack: ItemStack = Profile.loadout.all_stacks_flat()[0]
	tablet.panel.filter_items(ItemDB.display_name(check_stack.id).to_upper())
	t.check(tablet.panel.matches_item(check_stack),"case independent inventory query")
	tablet.panel.filter_items("no item by this name")
	t.check(not tablet.panel.matches_item(check_stack),"nonmatch stays in place")
	shell.activate("Field Guide")
	t.eq(shell.page.mem.entry,"Manual / Controls","guide opens voluntarily")
	t.check(not tablet.svc.data.guide.has("Manual / Controls"),"manual stays out of saved records")
	var field: LineEdit = shell.page.left.find_children("*","LineEdit",true,false)[0]
	field.text_changed.emit("Cargo")
	shell.activate("Medical")
	shell.back()
	t.eq(shell.active,"Field Guide","back to previous app")
	t.eq(shell.page.mem.query,"Cargo","guide search survives return")
	shell.back()
	t.eq(tablet.panel.query,"no item by this name","inventory search survives return")
	t.eq(Profile.loadout.total_value(),before,"queries leave loadout intact")
	shell._notice("Emergency",true)
	shell._notice("Routine",false)
	t.check("Emergency" in shell.banner.text,"critical alert retains priority")
	shell._process(6.1)
	shell._notice("Routine",false)
	t.check("Routine" in shell.banner.text,"ordinary alerts resume")
	var svc = tablet.svc
	var source := Provider.new()
	svc.providers.quests = source
	shell.activate("Operations")
	t.check(shell.page.right.get_child_count()>1,"minimal visible assignment renders")
	var alerts:int = svc.data.alerts.size()
	svc._assignment_changes()
	t.eq(svc.data.alerts.size(),alerts,"opening an assignment is silent")
	source.progress += 1
	svc._assignment_changes()
	svc._assignment_changes()
	t.eq(svc.data.alerts.size(),alerts+1,"one update per visible change")
	svc.providers.erase("quests")
	svc._assignment_changes()
	svc.providers.quests = source
	svc._assignment_changes()
	t.eq(svc.data.alerts.size(),alerts+1,"reconnection is silent")
	tablet.abort()
	Shell.initialized = was_initialized
	Game.settings.ui_reduce_motion = reduced
	r.queue_free()
	await t.get_tree().process_frame
