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
	shell._notice("Emergency",true)
	shell._notice("Routine",false)
	t.check("Emergency" in shell.banner.text,"critical alert retains priority")
	shell._process(6.1)
	shell._notice("Routine",false)
	t.check("Routine" in shell.banner.text,"ordinary alerts resume")
	var svc = tablet.svc
	var source := Provider.new()
	svc.providers.quests = source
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
