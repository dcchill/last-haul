extends HBoxContainer
## A local index of field copies, separate from transferable Intelligence files.
const Evidence := preload("res://scripts/lore/evidence.gd")
const Store := preload("res://scripts/field_os/store.gd")
const UI := preload("res://scripts/field_os/ui.gd")
const Design := preload("res://scripts/ui/instruments.gd")

var memory: Dictionary
var records := {}
var buttons := {}
var headings := {}
var article: VBoxContainer
var body: Label
var replay: Button
var smaller: Button
var larger: Button
var _playing := ""

func build(bar: HBoxContainer, state: Dictionary, ids: Array) -> void:
	memory = state
	UI.grow(self)
	var index := UI.column(self, 0.56)
	article = UI.column(self)
	if ids.is_empty():
		UI.label(index, "NO RECORDS", 26, UI.GOLD)
		UI.label(article, "Inspect a notice to copy the papers and recordings beside it. Copies stay here when you leave a raid.", 26, UI.TEXT, true)
		return

	UI.label(bar, "   ↑ ↓  Select    PgUp/Dn  Scroll", 18, UI.DIM).size_flags_horizontal = SIZE_EXPAND_FILL
	replay = UI.button(bar, "", _toggle)
	smaller = UI.button(bar, "A−", _resize.bind(-1))
	larger = UI.button(bar, "A+", _resize.bind(1))
	smaller.tooltip_text = "Smaller text  [−]"
	larger.tooltip_text = "Larger text  [+]"

	# Group copies by the place where they were found, regardless of pickup order.
	var sites := {}
	for id in ids:
		var item := Evidence.record(id)
		sites.get_or_add(item.zone + "/" + item.site, []).append(item)
	for entries in sites.values():
		var first: Dictionary = entries[0]
		var title := UI.label(index, first.zone.to_upper() + "   /   " + first.poi, 19, UI.GREEN, true)
		for item in entries:
			records[item.id] = item
			headings[item.id] = title
			var caption: String = ("RX  " if item.kind == "radio" else "") + item.title
			var b := UI.button(index, caption, select.bind(item.id))
			b.add_theme_font_override("font", Design.FACE)
			b.add_theme_font_size_override("font_size", 22)
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.add_theme_stylebox_override("normal", UITheme.surface(Color.TRANSPARENT, UI.GOLD, 12, 7))
			buttons[item.id] = b
	select(memory.record if records.has(memory.get("record")) else records.keys()[0])
	# Allow the wrapped rows to take their final height before scrolling.
	get_tree().process_frame.connect(_reveal_selection, CONNECT_ONE_SHOT)

func _reveal_selection() -> void:
	if is_inside_tree():
		var current: Button = buttons[memory.record]
		var scroll: ScrollContainer = current.get_parent().get_parent()
		scroll.ensure_control_visible(headings[memory.record])
		scroll.ensure_control_visible(current)

func select(id: String) -> void:
	if not records.has(id):
		return
	if buttons.has(memory.get("record")):
		var old: Button = buttons[memory.record]
		old.add_theme_stylebox_override("normal", UITheme.surface(Color.TRANSPARENT, UI.GOLD, 12, 7))
		old.remove_theme_color_override("font_color")
		if memory.record != id:
			_stop_replay()
	memory.record = id
	var active: Button = buttons[id]
	active.add_theme_stylebox_override("normal", UITheme.surface(Color("463c25"), UI.GOLD, 12, 7, 5))
	active.add_theme_color_override("font_color", UI.GOLD)
	_reveal_selection()
	for child in article.get_children():
		article.remove_child(child)
		child.queue_free()
	article.get_parent().scroll_vertical = 0

	var item: Dictionary = records[id]
	replay.visible = item.kind == "radio" and Evidence.voiced(id)
	var category: String = item.status
	if item.kind == "radio":
		category = "Current broadcast" if item.mode == "current" else "Archived recording"
		category += "   /   Transcript" if replay.visible else "   /   Text only"
		update_status()
	UI.label(article, item.date + "   /   " + category.to_upper(), 19, UI.GREEN, true)
	UI.label(article, item.title, 36, UI.GOLD, true)
	UI.label(article, item.source, 21, UI.DIM, true)
	article.add_child(HSeparator.new())
	body = UI.label(article, item.body, 22, UI.TEXT, true)
	body.add_theme_font_override("font", UITheme.font())
	body.add_theme_constant_override("line_spacing", 4)
	_resize(0)

	# Links never reveal a title or a count for unseen material.
	var heading := false
	for other in records.values():
		if other.id == id:
			continue
		var same_site: bool = other.zone == item.zone and other.site == item.site
		if not same_site and other.id not in item.get("related", []) and id not in other.get("related", []):
			continue
		if not heading:
			article.add_child(HSeparator.new())
			UI.label(article, "RELATED COPIES", 18, UI.DIM)
			heading = true
		var link := UI.button(article, other.title, select.bind(other.id))
		link.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _resize(step: int) -> void:
	var prefs: Dictionary = Profile.tablet.prefs
	var last := Store.READER_SIZES.size() - 1
	prefs.reader_size = clampi(prefs.reader_size + step, 0, last)
	body.add_theme_font_size_override("font_size", Store.READER_SIZES[prefs.reader_size])
	smaller.disabled = prefs.reader_size == 0
	larger.disabled = prefs.reader_size == last

func _toggle() -> void:
	if Evidence.current() == memory.record:
		Evidence.stop()
		_playing = ""
	else:
		Evidence.play(memory.record)
		_playing = memory.record
	update_status()

func update_status() -> void:
	if replay and replay.visible:
		replay.text = "Stop  [Enter]" if Evidence.current() == memory.record else "Replay  [Enter]"

func _stop_replay() -> void:
	if _playing != "" and _playing == Evidence.current():
		Evidence.stop()
	_playing = ""

func _exit_tree() -> void:
	_stop_replay()

func key(code: Key, echo: bool) -> void:
	if records.is_empty():
		return
	var scroll: ScrollContainer = article.get_parent()
	match code:
		KEY_UP, KEY_DOWN:
			var ids := records.keys()
			var pos := ids.find(memory.record) + (1 if code == KEY_DOWN else -1)
			if pos >= 0 and pos < ids.size():
				select(ids[pos])
		KEY_PAGEUP, KEY_PAGEDOWN:
			scroll.scroll_vertical += int(scroll.size.y * 0.85) * (1 if code == KEY_PAGEDOWN else -1)
		KEY_HOME: scroll.scroll_vertical = 0
		KEY_END: scroll.scroll_vertical = ceili(scroll.get_v_scroll_bar().max_value)
		KEY_PLUS, KEY_EQUAL, KEY_KP_ADD: _resize(1)
		KEY_MINUS, KEY_KP_SUBTRACT: _resize(-1)
		KEY_ENTER, KEY_KP_ENTER:
			if replay.visible and not echo:
				_toggle()
