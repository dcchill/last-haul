class_name WeaponModPanel
extends Control
## Fits and strips weapon parts, over the inventory. Everything can be changed in the hub. In a raid
## only what needs no bench can, and each change takes a moment, makes a little noise and stops if
## the panel closes or the player is hurt.

signal closed

const Studio := preload("res://scripts/art/item_studio.gd")

var stack: ItemStack
var loadout: Loadout
var other: InvGrid = null
var player: Player = null

var _rail := preload("res://scripts/ui/rail_controls.gd").new()
var _vp: SubViewport
var _pivot: Node3D
var _slots: VBoxContainer
var _choices: VBoxContainer
var _stats: GridContainer
var _notes: Label
var _msg: Label
var _bar: ProgressBar
var _selected := ""
var _pending := Callable()
var _refresh_pending := false
var _left := 0.0
var _total := 0.0

func setup(s: ItemStack, l: Loadout, other_grid: InvGrid, p: Player) -> void:
	stack = s
	loadout = l
	# In a raid the other grid is a container or corpse; parts only move to and from what is carried.
	other = other_grid if p == null else null
	player = p
	if player != null:
		player.condition.damaged.connect(_on_hurt)
	loadout.changed.connect(_inventory_changed)
	if other != null:
		other.changed.connect(_inventory_changed)
	_build()
	_refresh()

func _inventory_changed() -> void:
	if not _refresh_pending:
		_refresh_pending = true
		_refresh_inventory.call_deferred()

func _refresh_inventory() -> void:
	if _refresh_pending and is_inside_tree() and not is_queued_for_deletion():
		if not _accessible():
			close()
		else:
			_refresh()

func _accessible() -> bool:
	return loadout.holds(stack) or (other != null and other.contains(stack))

func _build() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(UITheme.backdrop())
	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	row.offset_left = 12
	row.offset_top = 12
	row.offset_right = -12
	row.offset_bottom = -12
	row.add_theme_constant_override("separation", 8)
	add_child(row)
	var left := UITheme.section(row, ItemDB.display_name(stack.id), Vector2(420, 0))
	(left.get_parent() as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var holder := SubViewportContainer.new()
	holder.stretch = true
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	holder.custom_minimum_size = Vector2(380, 180)
	holder.gui_input.connect(_turn)
	left.add_child(holder)
	var guide := Control.new()
	guide.mouse_filter = MOUSE_FILTER_IGNORE
	guide.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	holder.add_child(guide)
	guide.draw.connect(func():
		UITheme.Design.bracket(guide,Rect2(Vector2.ZERO,guide.size).grow(-4),UITheme.MED,18)
		UITheme.Design.ruler(guide,Rect2(20,guide.size.y-16,guide.size.x-40,12),UITheme.LINE,12))
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	Studio.backdrop(holder)
	# The container's resize can arrive before the stretched viewport has its size.
	_vp.size_changed.connect(_frame_model)
	holder.add_child(_vp)
	_studio()
	_rail.attach(holder)
	_rail.changed.connect(_move_rail)
	left.add_child(_rail)
	_stats = GridContainer.new()
	_stats.columns = 6
	_stats.add_theme_constant_override("h_separation", 8)
	_stats.add_theme_constant_override("v_separation", 0)
	left.add_child(_stats)
	_notes = UITheme.wrapped("", UITheme.DIM)
	left.add_child(_notes)
	_bar = ProgressBar.new()
	_bar.max_value = 1.0
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0, 6)
	_bar.visible = false
	left.add_child(_bar)
	_msg = UITheme.wrapped("Drag to turn the weapon.", UITheme.DIM)
	left.add_child(_msg)
	left.add_child(UITheme.button("Done", close, 120))
	var list := ScrollContainer.new()
	list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	UITheme.section(row, "Mounts", Vector2(250, 0)).add_child(list)
	_slots = VBoxContainer.new()
	list.add_child(_slots)
	var pick := UITheme.section(row, "Compatible parts", Vector2(320, 0))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	pick.add_child(sc)
	_choices = VBoxContainer.new()
	_choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(_choices)

func _studio() -> void:
	Studio.light(_vp, true)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0.0, 1.5)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size=0.7
	_vp.add_child(cam)
	_pivot = Node3D.new()
	_pivot.rotation_degrees = Vector3(8, 64, 0)
	_vp.add_child(_pivot)

func _frame_model() -> void:
	if not is_instance_valid(_pivot) or not _pivot.is_inside_tree():
		return
	var bounds := AABB()
	for mesh in _pivot.find_children("*","MeshInstance3D",true,false):
		if not mesh.is_visible_in_tree():
			continue
		var aabb: AABB = mesh.global_transform * mesh.get_aabb()
		bounds = bounds.merge(aabb) if bounds.has_volume() else aabb
	var cam := _vp.get_camera_3d()
	if cam and bounds.has_volume():
		cam.position = bounds.get_center() + Vector3(0, 0, 2)
		cam.size = Studio.fit(bounds.size.x, bounds.size.y, Vector2(_vp.size))
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_rail.surface.queue_redraw()

func _move_rail(slot: String, target: Array, expected: String) -> void:
	if stack.parts.has(slot) and not locked(slot):
		_act(WeaponParts.Rails.move.bind(stack,slot,target,expected),WeaponParts.swap_time(stack.parts[slot]))

func _turn(e: InputEvent) -> void:
	if _rail.handle(e):
		return
	if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_pivot.rotation.y += e.relative.x * 0.01
		_pivot.rotation.x = clampf(_pivot.rotation.x + e.relative.y * 0.01, -0.9, 0.9)
		_frame_model()

## Where parts come from and go back to.
func grids() -> Array:
	var out := []
	if other != null:
		out.append(other)
	out.append_array(loadout.carried_grids().filter(func(g): return not g.no_containers))
	return out

func locked(slot: String) -> bool:
	return player != null and slot in WeaponParts.BENCH

func _refresh() -> void:
	_refresh_pending = false
	_show_stats(stack)
	for c in _slots.get_children():
		_slots.remove_child(c)
		c.queue_free()
	var open := WeaponParts.editor_slots(stack)
	if not _selected in open:
		_selected = open[0] if not open.is_empty() else ""
	_show_model(stack)
	for slot in open:
		_slots.add_child(UITheme.label(String(WeaponParts.LABEL[slot]), 13, UITheme.ACCENT if slot == _selected else UITheme.DIM))
		var part: ItemStack = stack.parts.get(slot)
		var b := UITheme.button(UITheme.fit(ItemDB.display_name(part.id) if part else "Empty", 210), _select.bind(slot), 226)
		_slots.add_child(b)
	_list_choices()

func _show_model(s: ItemStack) -> void:
	for c in _pivot.get_children():
		_pivot.remove_child(c)
		c.queue_free()
	var m := WeaponModels.build_stack(s)
	_pivot.add_child(m)
	_rail.present(s,_selected if s==stack else "",m)
	var muzzle := m.get_node_or_null("Muzzle") as Node3D
	m.position = Vector3(0, 0.03, -(muzzle.position.z + 0.3) * 0.5 if muzzle else 0.0)
	_frame_model()

func _select(slot: String) -> void:
	_selected = slot
	_refresh()

func _list_choices() -> void:
	for c in _choices.get_children():
		_choices.remove_child(c)
		c.queue_free()
	if not stack.unresolved_parts.is_empty():
		_choices.add_child(UITheme.wrapped(WeaponParts.UNRESOLVED,UITheme.WARN,280))
		return
	if _selected == "":
		return
	var fitted: ItemStack = stack.parts.get(_selected)
	if fitted != null:
		_finish_button(fitted)
		if AROptic.is_ar(fitted.id):
			_choices.add_child(UITheme.wrapped(AROptic.status(fitted), UITheme.TEXT, 280))
	if locked(_selected):
		_choices.add_child(UITheme.wrapped("Needs a bench. Change this in the settlement.", UITheme.DIM, 280))
		return
	if fitted != null:
		var result := WeaponParts.evaluate(stack,_selected,null,"remove")
		if result.code != "ok":
			_choices.add_child(UITheme.wrapped(result.message,UITheme.WARN,280))
			return
		var hint := WeaponParts.returns_hint(stack,_selected,null)
		var remove := UITheme.button("Remove", _act.bind(_change.bind(_selected,null,WeaponParts.signature(stack),fitted), WeaponParts.swap_time(fitted)), 120)
		remove.mouse_entered.connect(_preview.bind(_selected, null))
		remove.mouse_exited.connect(_restore)
		_choices.add_child(remove)
		if hint != "":
			_choices.add_child(UITheme.wrapped(hint, UITheme.WARN, 280))
		_choices.add_child(HSeparator.new())
	var ids := WeaponParts.compatible_ids(stack,_selected)
	var any := false
	for g in grids():
		for s: ItemStack in g.stacks():
			var p := WeaponParts.part_of(s)
			if s.id not in ids:
				continue
			any = true
			_choice(s, p)
	if not any:
		var text := WeaponParts.empty_hint(stack,_selected) if ids.is_empty() else "No compatible attachments in your inventory."
		_choices.add_child(UITheme.wrapped(text, UITheme.DIM, 280))

## Refresh the inventory sources at commit time. A field action can take seconds.
func _change(slot: String, part: ItemStack, expected: String, old: ItemStack) -> String:
	if slot != _selected or locked(slot) or WeaponParts.signature(stack) != expected or stack.parts.get(slot) != old:
		return "The weapon changed"
	if part == null:
		return WeaponParts.remove(stack,slot,grids())
	if WeaponParts.part_of(part).get("slot") != slot:
		return "Wrong slot"
	return WeaponParts.fit(stack,part,grids())

func _choice(s: ItemStack, p: Dictionary) -> void:
	var row := HBoxContainer.new()
	row.add_child(ItemIcons.rect(s.id,Vector2(72,36),s))
	var b := UITheme.button(UITheme.fit(ItemDB.display_name(s.id), 190), _act.bind(_change.bind(_selected,s,WeaponParts.signature(stack),stack.parts.get(_selected)), WeaponParts.swap_time(s)), 205)
	b.tooltip_text = ItemDB.display_name(s.id)
	b.mouse_entered.connect(_preview.bind(_selected, s))
	b.mouse_exited.connect(_restore)
	row.add_child(b)
	_choices.add_child(row)
	var hint := WeaponParts.returns_hint(stack,_selected,s)
	if hint != "":
		_choices.add_child(UITheme.wrapped(hint,UITheme.WARN,280))
	var rarity := String(s.def().rarity)
	var info := "%s · %+.2f kg" % [rarity.capitalize(), s.total_weight() - (stack.parts[_selected].total_weight() if stack.parts.has(_selected) else 0.0)]
	if player != null:
		info += " · %.1fs" % WeaponParts.swap_time(s)
	_choices.add_child(UITheme.wrapped(info, ItemDB.RARITY_COLOR.get(rarity, UITheme.DIM), 280))
	var lines := [WeaponStats.describe(p.get("mods", {}))]
	if AROptic.is_ar(s.id):
		lines.append(AROptic.status(s))
	lines.append_array(WeaponStats.describe_conditions(p))
	if p.has("durability"):
		lines.append("Wear %d/%d shots%s" % [ceili(s.durability), int(p.durability), " · spent" if WeaponStats.depleted(s) else ""])
	var note := "\n".join(lines.filter(func(x): return x != ""))
	if note != "":
		_choices.add_child(UITheme.wrapped(note, UITheme.DIM, 280))

## Cosmetic only: cycles the finish of a fitted part that takes one.
func _finish_button(part: ItemStack) -> void:
	var finishes: Array = WeaponParts.part_of(part).get("finishes", [])
	if finishes.is_empty():
		return
	var all: Array = [""] + finishes
	var next := String(all[(all.find(part.finish) + 1) % all.size()])
	_choices.add_child(UITheme.button("Finish: %s" % (part.finish.capitalize() if part.finish != "" else "Factory"), func():
		if not _accessible() or stack.parts.get(_selected) != part:
			return
		part.finish = next
		loadout.changed.emit()
		if player == null:
			Profile.save()
		_refresh(), 200))

func _preview(slot: String, part: ItemStack) -> void:
	if slot != _selected or locked(slot):
		return
	var result := WeaponParts.evaluate(stack,slot,part,"fit" if part else "remove")
	if result.code != "ok":
		return
	var trial := ItemStack.create(stack.id)
	var plan: Dictionary = result.plan
	trial.parts = plan.parts
	trial.rail_positions = plan.positions
	trial.finish = stack.finish
	trial.fouling = stack.fouling
	trial.optic = stack.optic
	_show_model(trial)
	_show_stats(stack, trial)

func _restore() -> void:
	_show_model(stack)
	_show_stats(stack)

## Which entry of the weapon block each stat moves, to show it against the bare definition.
const STAT_KEY := {"vr": "recoil_v", "hr": "recoil_h", "erg": "handling", "sw": "sway", "stb": "stability", "sd": "aim_drain",
	"ns": "noise", "hfs": "spread_hip", "heat": "heat", "flash": "flash", "range": "range", "heat_penalty": "heat_penalty"}

## A stat as a multiplier of the gun's own definition.
func _ratio(w: Dictionary, stat: String) -> float:
	var base: Dictionary = stack.def().weapon
	var key := String(STAT_KEY[stat])
	var unit := 0.0 if key in ["recoil_v", "recoil_h", "handling", "noise", "spread_hip", "aim_drain"] else 1.0
	var from := float(base.get(key, unit))
	return float(w.get(key, from)) / from if from > 0.0 else 1.0

## Current stats, and what they would become while a part is pointed at. Green is better.
func _show_stats(now_stack: ItemStack, trial: ItemStack = null) -> void:
	for c in _stats.get_children():
		_stats.remove_child(c)
		c.queue_free()
	var now := WeaponParts.effective(now_stack)
	var next := WeaponParts.effective(trial) if trial != null else {}
	for stat in WeaponStats.ids():
		var a := _ratio(now, stat)
		var b := _ratio(next, stat) if trial != null else a
		_cell(WeaponStats.label(stat), "%+d%%" % roundi((a - 1.0) * 100.0), "%+d%%" % roundi((b - 1.0) * 100.0), (b - a) * WeaponStats.better(stat), trial != null)
	var aim_a := float(now.get("ads_time", 0.0))
	var aim_b := float(next.get("ads_time", aim_a))
	_cell("Aim time", "%.2fs" % aim_a, "%.2fs" % aim_b, aim_a - aim_b, trial != null)
	var kg_a := now_stack.total_weight()
	var kg_b := trial.total_weight() + (kg_a - _parts_weight(now_stack) - float(now_stack.def().weight)) if trial != null else kg_a
	_cell("Weight", "%.2f kg" % kg_a, "%.2f kg" % kg_b, kg_a - kg_b, trial != null)
	var shown := trial if trial != null else now_stack
	var notes := []
	for p: ItemStack in shown.parts.values():
		notes.append_array(WeaponStats.describe_conditions(WeaponParts.part_of(p)))
	if not WeaponParts.has_barrel(shown):
		notes.append("No barrel: it cannot fire.")
	elif WeaponParts.sight_kind(shown) == "none":
		notes.append("Nothing to aim through.")
	_notes.text = "\n".join(notes)
	_notes.visible = not notes.is_empty()

func _parts_weight(s: ItemStack) -> float:
	var kg := 0.0
	for p: ItemStack in s.parts.values():
		kg += p.total_weight()
	return kg

## One stat in the two-across table: name, value, and the new value when a part is pointed at.
func _cell(title: String, value: String, after: String, gain: float, comparing: bool) -> void:
	_stats.add_child(UITheme.label(title, 16, UITheme.DIM))
	_stats.add_child(UITheme.label(value, 16, UITheme.TEXT))
	var changed := comparing and after != value
	_stats.add_child(UITheme.label("> " + after if changed else "", 16, UITheme.GOOD if gain > 0.0 else UITheme.WARN))

# ------------------------------------------------------------------ changes

func _act(change: Callable, seconds := WeaponParts.FIELD_TIME) -> void:
	if _pending.is_valid():
		return
	if player == null:
		_apply(change)
		return
	if player.weapons.stack == stack and player.weapons.state != "idle":
		_say("Wait until the weapon is ready", UITheme.WARN)
		return
	_pending = change
	_rail.locked = true
	_left = seconds
	_total = seconds
	_bar.value = 0.0
	_bar.visible = true
	_say("Changing " + String(WeaponParts.LABEL.get(_selected,_selected)).to_lower()+"…", UITheme.ACCENT)
	Stimuli.emit(player.global_position, WeaponParts.FIELD_NOISE * player.character.mod("handling_noise_mult"), "interaction", player)

func _process(dt: float) -> void:
	if not _pending.is_valid():
		return
	if not is_visible_in_tree():
		close()
		return
	_left -= dt
	_bar.value = 1.0 - _left / maxf(0.01, _total)
	if _left <= 0.0:
		var change := _pending
		_pending = Callable()
		_rail.locked = false
		_bar.visible = false
		# Drawing or reloading it again mid-swap spoils the work; nothing has moved yet.
		if player.weapons.stack == stack and player.weapons.state != "idle":
			_say("Interrupted", UITheme.DANGER)
			return
		_apply(change)

func _apply(change: Callable) -> void:
	# The weapon may have been dropped or sold while this was open.
	if not _accessible():
		close()
		return
	var why: String = change.call()
	Sfx.ui("ui_place" if why == "" else "ui_error", -10.0)
	_say(why if why != "" else str(WeaponParts.LABEL.get(_selected,_selected))+" updated", UITheme.WARN if why != "" else UITheme.GOOD)
	loadout.changed.emit()
	if other != null:
		other.changed.emit()
	if player == null:
		Profile.save()
	_refresh()

func _say(text: String, col: Color) -> void:
	_msg.text = text
	_msg.add_theme_color_override("font_color", col)

func _on_hurt(_amount: float, _dir: Vector3, _info: DamageInfo) -> void:
	_rail.locked = false
	if _pending.is_valid():
		_pending = Callable()
		_bar.visible = false
		_say("Interrupted", UITheme.DANGER)

func close() -> void:
	_pending = Callable()
	closed.emit()
	queue_free()
