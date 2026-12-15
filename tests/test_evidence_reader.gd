extends RefCounted

const Evidence := preload("res://scripts/lore/evidence.gd")
const Store := preload("res://scripts/field_os/store.gd")
const FieldTest := preload("res://tests/test_field_os.gd")
var t

class TestReceiver extends Node:
	var playing_id := ""
	func replay(id: String) -> void:
		playing_id = id
	func stop() -> void:
		playing_id = ""

func _key(tablet, code: Key, echo := false) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	event.echo = echo
	tablet._input(event)

func test_spatial_strip() -> void:
	var strip := preload("res://scripts/field_os/radio_strip.gd").new()
	t.add_child(strip)
	var caption := Evidence.record("qw_north")
	var packet := {"name": caption.source, "channel": caption.date, "strength": 0.8, "no_meter": true}
	strip.reset(packet)
	strip.sample(0.5, caption.body)
	t.eq(strip.caption, caption.body, "full caption without a signal trace")
	t.eq(strip.level, 0.0, "no meter data invented")
	strip.sample(0, "")
	t.eq(strip.caption, "", "caption toggle clears text")
	packet.erase("no_meter")
	strip.reset(packet)
	strip.sample(0.5, caption.body)
	t.check(strip.level > 0.0, "regular receiver keeps the meter")
	strip.queue_free()

func test_field_copies() -> void:
	Profile.new_profile()
	t.eq(Store.restore({}).evidence, [], "legacy tablet starts with no copied notes")
	t.eq(Store.restore({"evidence": 3}).evidence, [], "wrong collection type falls back")
	t.eq(Store.restore({"prefs":{"reader_size": 400}}).prefs.reader_size,
		Store.READER_SIZES.size()-1, "saved reading size remains in range")
	var raid := FieldTest.FieldRaid.new()
	raid.setup(Raid.roll_conditions(Profile.begin_raid(), [], "everglades"))
	t.add_child(raid)
	var receiver := TestReceiver.new()
	raid.add_child(receiver)
	Evidence.attach(receiver)
	var tablet = raid.inventory_ui
	t.check(not tablet.open_evidence("qw_intake"), "cannot inspect an undiscovered record")
	var ids := ["qw_intake", "qw_mittens", "qw_relocation"]
	var rows := ids.map(func(id): return Evidence.record(id))
	t.check(Evidence.copy(rows) and Evidence.copy(rows), "same site can be inspected twice")
	t.eq(Profile.tablet.evidence, ids, "one copy per record")
	t.check(tablet.open_evidence("qw_intake"), "inspect directly in Field Guide")
	tablet._process(0.7)
	await t.get_tree().process_frame
	var reader = tablet.shell.page.live.reader
	t.eq(reader.records.keys(), ids, "index contains only discovered copies")
	t.eq(reader.body.text, rows[0].body, "selected notice text")
	_key(tablet, KEY_DOWN)
	t.eq(reader.body.text, rows[1].body, "projected keyboard selects the adjacent note")
	for link in reader.article.get_children():
		if link is Button:
			t.check(link.text in [rows[0].title,rows[2].title], "unknown related titles stay hidden")
	_key(tablet, KEY_EQUAL)
	t.eq(reader.body.get_theme_font_size("font_size"), Store.READER_SIZES[2], "larger reading text")
	_key(tablet, KEY_PLUS)
	_key(tablet, KEY_PLUS)
	await t.get_tree().process_frame
	await t.get_tree().process_frame
	_key(tablet, KEY_PAGEDOWN)
	t.check(reader.article.get_parent().scroll_vertical > 0, "keyboard scrolls large type")
	_key(tablet, KEY_HOME)
	t.eq(reader.article.get_parent().scroll_vertical, 0, "return to start")
	_key(tablet, KEY_MINUS)
	_key(tablet, KEY_MINUS)
	_key(tablet, KEY_DOWN)
	t.eq(reader.body.text, rows[2].body, "transcript readable without playback")
	_key(tablet, KEY_ENTER)
	_key(tablet, KEY_ENTER, true)
	t.eq(receiver.playing_id, "qw_relocation", "key repeat cannot cancel playback")
	tablet.svc.changed.emit()
	await t.get_tree().process_frame
	t.eq(receiver.playing_id, "qw_relocation", "unrelated service refresh leaves replay intact")
	reader.replay.pressed.emit()
	t.eq(receiver.playing_id, "", "stop control")
	reader.replay.pressed.emit()
	tablet._set_open(false)
	tablet._process(0.5)
	t.check(not raid.player.ui_open and receiver.playing_id == "", "stowing ends replay and restores control")
	t.check(tablet.open("Field Guide"), "revisit")
	tablet._process(0.7)
	t.eq(tablet.shell.page.live.reader.body.text, rows[2].body, "resume reading")
	_key(tablet, KEY_LEFT)
	await t.get_tree().process_frame
	t.check(not tablet.shell.page.live.has("reader"), "existing guide remains available")
	_key(tablet, KEY_RIGHT)
	await t.get_tree().process_frame
	t.check(tablet.shell.page.live.has("reader"), "records accessible from guide")
	tablet.abort()
	raid.queue_free()
	await t.get_tree().process_frame
	Profile.load_save()
	t.check(Profile.recovered_mia, "interrupted deployment")
	t.eq(Evidence.discovered(), ids, "field copies survive interrupted deployment")
	t.eq(Profile.tablet.prefs.reader_size, 2, "font size restored from profile")
	Profile.new_profile()
