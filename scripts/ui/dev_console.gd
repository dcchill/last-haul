class_name DevConsole
extends CanvasLayer
## Developer console, toggled with the ` key. Main only creates it in debug builds.
## The game pauses while it is open. Cheats last until the raid ends. Given items are
## ordinary items: they follow the usual extraction rules and can end up in the save.

const TOGGLE_KEY := KEY_QUOTELEFT
const MAX_GIVE := 999
const USAGE := {
	"help": "help - list commands",
	"godmode": "godmode [on|off] - take no damage (raid only)",
	"noclip": "noclip [on|off] - fly through walls; jump rises, crouch sinks (raid only)",
	"walkspeed": "walkspeed [m/s|reset] - set walk speed; other speeds scale with it (raid only)",
	"give": "give <item_id> [count] - to inventory first, then stash in the bunker",
	"items": "items [filter] - list item ids",
	"heal": "heal - full health, no bleeding or injuries",
	"helix_unlock": "helix_unlock - establish every HELIX adaptation",
	"bunker": "bunker [materials|recipes|furniture|room|complete|inspect|storage|validate|reset] - construction tools",
	"clear": "clear - empty the console",
}

var is_open := false
var _root: Control
var _log: RichTextLabel
var _entry: LineEdit
var _history: PackedStringArray = []
var _history_at := 0
var _was_paused := false
var _was_mouse := Input.MOUSE_MODE_VISIBLE

func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_root.visible = false
	_print("Type help for commands.")

func _build() -> void:
	_root = PanelContainer.new()
	_root.theme = UITheme.theme()
	_root.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_root.offset_bottom = 360.0
	var back := StyleBoxFlat.new()
	back.bg_color = Color(UITheme.BG, 0.94)
	back.border_color = UITheme.LINE
	back.border_width_bottom = 2
	back.set_content_margin_all(10)
	_root.add_theme_stylebox_override("panel", back)
	add_child(_root)
	var v := VBoxContainer.new()
	_root.add_child(v)
	_log = RichTextLabel.new()
	_log.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_log.scroll_following = true
	_log.selection_enabled = true
	_log.focus_mode = Control.FOCUS_NONE
	v.add_child(_log)
	_entry = LineEdit.new()
	_entry.placeholder_text = "command"
	_entry.keep_editing_on_text_submit = true
	_entry.text_submitted.connect(_on_submitted)
	v.add_child(_entry)

# ------------------------------------------------------------------ input

## Runs before the GUI and the game, so the console's own keys never reach either.
func _input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed:
		return
	if key.physical_keycode == TOGGLE_KEY:
		if not key.echo:
			set_open(not is_open)
	elif not is_open:
		return
	else:
		match key.keycode:
			KEY_ESCAPE: set_open(false)
			KEY_UP: _recall(-1)
			KEY_DOWN: _recall(1)
			KEY_TAB: _complete()
			_: return
	get_viewport().set_input_as_handled()

func set_open(on: bool) -> void:
	if on == is_open:
		return
	is_open = on
	_root.visible = on
	if on:
		_was_paused = get_tree().paused
		_was_mouse = Input.mouse_mode
		get_tree().paused = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_entry.clear()
		_entry.grab_focus()
		_entry.edit()
	else:
		_entry.release_focus()
		get_tree().paused = _was_paused
		Input.mouse_mode = _was_mouse

func _on_submitted(text: String) -> void:
	_entry.clear()
	var line := text.strip_edges()
	if line == "":
		return
	_history.append(line)
	_history_at = _history.size()
	_print("> " + line)
	var out := run(line)
	if out != "":
		_print(out)

func _recall(step: int) -> void:
	if _history.is_empty():
		return
	_history_at = clampi(_history_at + step, 0, _history.size())
	_set_line(_history[_history_at] if _history_at < _history.size() else "")

## Tab completes a command name, or the item id after give.
func _complete() -> void:
	var words := _entry.text.split(" ")
	var pool: Array = []
	if words.size() == 1:
		pool = USAGE.keys()
	elif words.size() == 2 and words[0] == "give":
		pool = ItemDB.items.keys()
	var stem: String = words[-1]
	var found := pool.filter(func(c: String): return c.begins_with(stem))
	if found.is_empty():
		return
	found.sort()
	var common: String = found[0]
	for c: String in found:
		while not c.begins_with(common):
			common = common.left(-1)
	if found.size() == 1:
		words[-1] = common + " "
	else:
		words[-1] = common
		_print("  ".join(PackedStringArray(found)))
	_set_line(" ".join(words))

func _set_line(text: String) -> void:
	_entry.text = text
	_entry.caret_column = text.length()

func _print(text: String) -> void:
	_log.add_text(text + "\n")

# ------------------------------------------------------------------ commands

## Runs one command line and returns what to show.
func run(line: String) -> String:
	var args := line.strip_edges().to_lower().split(" ", false)
	if args.is_empty():
		return ""
	var cmd: String = args[0]
	args.remove_at(0)
	match cmd:
		"help": return "\n".join(PackedStringArray(USAGE.values()))
		"godmode", "god": return _godmode(args)
		"noclip": return _noclip(args)
		"walkspeed": return _walkspeed(args)
		"give": return _give(args)
		"items": return _items(args)
		"heal": return _heal()
		"helix_unlock": return _helix_unlock()
		"bunker": return BuildDev.run(args)
		"clear":
			_log.clear()
			return ""
	return "Unknown command '%s'. Type help." % cmd

## The living player of the current raid, or null.
func _player() -> Player:
	if Game.raid == null or not is_instance_valid(Game.raid.player) or Game.raid.player.dead:
		return null
	return Game.raid.player

## Reads an optional on|off argument. Without one the value flips. Null if unreadable.
func _toggle(args: PackedStringArray, now: bool) -> Variant:
	if args.is_empty():
		return not now
	if args[0] in ["on", "1", "true"]:
		return true
	if args[0] in ["off", "0", "false"]:
		return false
	return null

func _godmode(args: PackedStringArray) -> String:
	var p := _player()
	if p == null:
		return "Needs a live raid."
	var on: Variant = _toggle(args, p.condition.god_mode)
	if on == null:
		return USAGE.godmode
	p.condition.god_mode = on
	if on:
		p.condition.bleeding = false
	return "God mode " + ("on" if on else "off")

func _noclip(args: PackedStringArray) -> String:
	var p := _player()
	if p == null:
		return "Needs a live raid."
	var on: Variant = _toggle(args, p.noclip)
	if on == null:
		return USAGE.noclip
	p.set_noclip(on)
	return "Noclip " + ("on" if on else "off")

func _walkspeed(args: PackedStringArray) -> String:
	var p := _player()
	if p == null:
		return "Needs a live raid."
	var normal: float = p.dpm.cfg.walk_speed
	if args.is_empty():
		return "Walk speed %.2f m/s (normal %.2f)" % [normal * p.dev_speed_scale, normal]
	if args[0] == "reset":
		p.dev_speed_scale = 1.0
		return "Walk speed reset to %.2f m/s" % normal
	if not args[0].is_valid_float() or args[0].to_float() <= 0.0:
		return USAGE.walkspeed
	var speed := clampf(args[0].to_float(), 0.1, 50.0)
	p.dev_speed_scale = speed / normal
	return "Walk speed %.2f m/s" % speed

func _give(args: PackedStringArray) -> String:
	if args.is_empty() or (args.size() > 1 and not args[1].is_valid_int()):
		return USAGE.give
	var id: String = args[0]
	if not ItemDB.has(id):
		var close := _matching_ids(id)
		return "No item '%s'.%s" % [id, " Did you mean: " + ", ".join(close.slice(0, 8)) if not close.is_empty() else " Try items."]
	var count := clampi(args[1].to_int() if args.size() > 1 else 1, 1, MAX_GIVE)
	var p := _player()
	if Game.raid != null and p == null:
		return "No living player to give to."
	# At the menus the profile may not be loaded yet, so saving would overwrite the save.
	if p == null and Game.main != null and not (Game.main.current != null and Game.main.current.has_method("refresh")):
		return "Give works in a raid or at the settlement."
	var left := count
	var given := 0
	var dropped := 0
	while left > 0:
		var s := ItemStack.create(id, left)
		var n := s.count
		left -= n
		if p != null:
			if not p.loadout.add_auto(s):
				# add_auto may have merged part of the stack before running out of room.
				dropped += s.count
				Game.raid.spawn_loose_item(s, p.global_position)
		elif not Profile.store_item(s):
			break
		given += n
	var name_x := "%s x%d" % [ItemDB.display_name(id), given]
	if p != null:
		return "Gave " + name_x + (" (%d dropped at your feet: no room)" % dropped if dropped > 0 else "")
	if given > 0:
		Profile.save()
		_refresh_screen()
	return "Added %s to inventory (overflow to stash)%s" % [name_x, "" if given == count else " (inventory and stash full)"]

## Rebuilds the settlement so it shows what the stash now holds.
func _refresh_screen() -> void:
	if Game.main != null and Game.main.current != null and Game.main.current.has_method("refresh"):
		Game.main.current.refresh()

func _matching_ids(filter: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for id: String in ItemDB.items:
		if filter in id or filter in ItemDB.display_name(id).to_lower():
			out.append(id)
	out.sort()
	return out

func _items(args: PackedStringArray) -> String:
	var found := _matching_ids(" ".join(args))
	if found.is_empty():
		return "No matching items."
	var lines: PackedStringArray = []
	for id in found:
		lines.append("%s - %s" % [id, ItemDB.display_name(id)])
	return "\n".join(lines)

func _heal() -> String:
	Profile.health = Profile.max_health()
	Profile.injuries = LimbInjuries.new_state()
	var p := _player()
	if p != null:
		p.condition.bleeding = false
		p.stamina = p.max_stamina
		p.exhausted = false
	return "Healed."

func _helix_unlock() -> String:
	var unlocked := 0
	for fid in HelixDB.family_ids():
		if fid not in Profile.adaptations:
			Profile.adaptations.append(fid)
			unlocked += 1
	for i in Profile.helix_loadout.size():
		if Profile.helix_loadout[i].family == "":
			for fid in HelixDB.family_ids():
				if HelixProgression.slot_of(fid, Profile.helix_loadout) < 0:
					Profile.helix_loadout[i].family = fid
					break
	Profile.save()
	Profile.changed.emit()
	return "Unlocked %d HELIX adaptations." % unlocked
