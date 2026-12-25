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
var _slots: GridContainer
var _zoom := 1.0
var _offset := Vector2.ZERO
var _heading: Label
const Art := preload("res://scripts/ui/armory_style.gd")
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
	mouse_filter = Control.MOUSE_FILTER_STOP
	var root := Art.room(self,.35)
	var head := Art.header(root,"FIELD KIT")
	Art.label(head,ItemDB.display_name(stack.id),22)
	Art.gap(head)
	Art.label(head,"CARRIED ONLY" if player else "INVENTORY",14,Art.SOFT,true)
	Art.primary(Art.button(head,"Done",close))
	var row := Art.row(root,26)
	row.size_flags_vertical = Art.GROW
	var left := Art.column(row)
	left.size_flags_horizontal = Art.GROW
	var holder := SubViewportContainer.new()
	holder.stretch = true
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	holder.custom_minimum_size = Vector2(380, 180)
	holder.gui_input.connect(_turn)
	left.add_child(holder)
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.transparent_bg = true
	_vp.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	# The container's resize can arrive before the stretched viewport has its size.
	_vp.size_changed.connect(_frame_model)
	holder.add_child(_vp)
	_studio()
	_rail.attach(holder)
	_rail.changed.connect(_move_rail)
	left.add_child(_rail)
	_stats = GridContainer.new()
	_stats.columns = 9
	_stats.add_theme_constant_override("h_separation", 8)
	_stats.add_theme_constant_override("v_separation", 0)
	Art.rule(left)
	_heading = Art.label(left,"",14,Art.GOLD,true)
	left.add_child(_stats)
	_notes = UITheme.wrapped("", UITheme.DIM)
	left.add_child(_notes)
	_bar = ProgressBar.new()
	_bar.max_value = 1.0
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0, 6)
	_bar.visible = false
	left.add_child(_bar)
	_msg = Art.label(left,"Drag to turn   /   Right drag to pan   /   Scroll to zoom   /   Double-click to frame",15,Art.SOFT)
	_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var right := Art.column(row,9)
	right.custom_minimum_size.x = 363
	Art.label(right,"MOUNTS",15,Art.GOLD,true)
	_slots = GridContainer.new()
	_slots.columns = 2
	_slots.add_theme_constant_override("h_separation",10)
	Art.scroll(right,_slots).size_flags_stretch_ratio = 1.35
	Art.rule(right)
	Art.label(right,"COMPATIBLE PARTS",15,Art.GOLD,true)
	_choices = VBoxContainer.new()
	Art.scroll(right,_choices)

func _studio() -> void:
	Art.light(Studio.light(_vp, true))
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
		cam.position = bounds.get_center() + Vector3(_offset.x, _offset.y, 2)
		cam.size = Studio.fit(bounds.size.x, bounds.size.y, Vector2(_vp.size)) / _zoom
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_rail.surface.queue_redraw()

func _move_rail(slot: String, target: Array, expected: String) -> void:
	if stack.parts.has(slot) and not locked(slot):
		_act(WeaponParts.Rails.move.bind(stack,slot,target,expected),WeaponParts.swap_time(stack.parts[slot]))

func _turn(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		if e.double_click:
			_zoom = 1.
			_offset = Vector2.ZERO
			_pivot.rotation_degrees = Vector3(8,64,0)
			_frame_model()
			return
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			_zoom = clampf(_zoom * (1.16 if e.button_index == MOUSE_BUTTON_WHEEL_UP else .86),.55,6.)
			_frame_model()
			return
	if e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_RIGHT:
		_offset += Vector2(-e.relative.x,e.relative.y)*_vp.get_camera_3d().size/maxf(1,_vp.size.y)
		_frame_model()
		return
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
		Art.label(_slots,WeaponParts.LABEL[slot],15,Art.GOLD if slot == _selected else Art.SOFT)
		var part: ItemStack = stack.parts.get(slot)
		var b := Art.button(_slots,ItemDB.display_name(part.id) if part else "Empty",_select.bind(slot))
		b.toggle_mode = true
		b.set_pressed_no_signal(slot == _selected)
		b.size_flags_horizontal = Art.GROW
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		b.tooltip_text = b.text
	_list_choices()

func _show_model(s: ItemStack) -> void:
	for c in _pivot.get_children():
		_pivot.remove_child(c)
		c.queue_free()
	var m := WeaponModels.build_stack(s)
	_pivot.add_child(m)
	_rail.present(s,_selected if s==stack else "",m)
	for mesh in _rail.meshes:
		mesh.material_overlay = null
	var muzzle := m.get_node_or_null("Muzzle") as Node3D
	m.position = Vector3(0, 0.03, -(muzzle.position.z + 0.3) * 0.5 if muzzle else 0.0)
	_frame_model()

func _select(slot: String) -> void:
	_selected = slot
	_choices.get_parent().scroll_vertical = 0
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
	var info := "Owned   /   %+.2f kg" % (s.total_weight() - (stack.parts[_selected].total_weight() if stack.parts.has(_selected) else 0.0))
	if player != null:
		info += "   /   %.1fs" % WeaponParts.swap_time(s)
	var change := _change.bind(_selected,s,WeaponParts.signature(stack),stack.parts.get(_selected))
	var b := Art.item_button(_choices,s,ItemDB.display_name(s.id),info,_act.bind(change,WeaponParts.swap_time(s)),false)
	b.tooltip_text = ItemDB.display_name(s.id)
	b.toggle_mode = false
	b.mouse_entered.connect(_preview.bind(_selected,s))
	b.mouse_exited.connect(_restore)
	b.focus_entered.connect(_preview.bind(_selected,s))
	b.focus_exited.connect(_restore)
	var hint := WeaponParts.returns_hint(stack,_selected,s)
	if hint != "":
		_choices.add_child(UITheme.wrapped(hint,UITheme.WARN,280))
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
	_heading.text = "INSTALLED   /   PREVIEW" if trial else "INSTALLED   /   EFFECTS AGAINST BASE"
	var now := WeaponParts.effective(now_stack)
	var next := WeaponParts.effective(trial) if trial != null else {}
	for stat in WeaponStats.ids():
		var a := _ratio(now, stat)
		var b := _ratio(next, stat) if trial != null else a
		if is_equal_approx(a,1.) and is_equal_approx(b,1.):
			continue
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

func _cell(title: String, value: String, after: String, gain: float, comparing: bool) -> void:
	Art.label(_stats,title,15,Art.SOFT).size_flags_horizontal = Art.GROW
	Art.label(_stats,value,15)
	var changed := comparing and after != value
	Art.label(_stats,"→ " + after if changed else "",15,UITheme.GOOD if gain > 0.0 else UITheme.WARN)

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
