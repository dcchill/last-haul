extends RefCounted
## Controls shared by full-screen stations and FIELD OS. Filtering never changes game data.
static func search(parent: Control, hint: String, current: String, changed: Callable) -> LineEdit:
	var field := LineEdit.new()
	field.placeholder_text = hint
	field.clear_button_enabled = true
	field.max_length = 64
	field.text = current
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.text_changed.connect(changed)
	field.text_submitted.connect(func(_term): field.release_focus())
	parent.add_child(field)
	return field

static func matches(term: String, description: String) -> bool:
	for word in term.to_lower().split(" ",false):
		if not description.containsn(word):
			return false
	return true

static func require(button: Button, reason: String) -> Button:
	button.disabled = reason != ""
	if button.disabled:
		button.tooltip_text = reason
		button.text = reason
	button.clip_text = true
	return button

static func restore_scroll(scroll: ScrollContainer, offset: int) -> void:
	if offset > 0:
		scroll.sort_children.connect(func(): scroll.scroll_vertical = offset, CONNECT_ONE_SHOT)
