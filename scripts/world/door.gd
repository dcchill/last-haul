class_name Door
extends Node3D
## Hinged door. Blocks movement, sight and (weakly) bullets. Infected can force
## doors open, which is loud and slow — closing a door buys time.

signal toggled(is_open: bool)

var is_open := false
var width := 1.0
var height := 2.1
var panel: AnimatableBody3D
var _swing := 1.0
var _tween: Tween
var material := "wood"
var label := "door"
## A locked door only opens for someone carrying the item with this id. It is never forced, and the key is kept.
var key_id := ""
var locked := false

## Doors are drawn only this close to the camera.
const VIS_RANGE := 55.0

## Origin is the hinge at floor level; the door spans +X.
func setup(w: float, h: float, mat := "wood", open := false, swing := 1.0) -> void:
	width = w
	height = h
	material = mat
	_swing = swing
	panel = AnimatableBody3D.new()
	panel.sync_to_physics = false
	panel.collision_layer = 1 << 6
	panel.collision_mask = 0
	panel.set_meta("surface", "wood" if mat == "wood" else "metal")
	panel.set_meta("pen_resist", 14.0 if mat == "wood" else 28.0)
	panel.set_meta("thickness", 0.05)
	Interactables.tag(panel, self)
	add_child(panel)
	var mk := MeshKit.new()
	var body_mat := "wood" if mat == "wood" else ("metal_grey" if mat == "metal" else mat)
	mk.box(body_mat, Vector3(w * 0.5, h * 0.5, 0), Vector3(w - 0.02, h - 0.02, 0.045), 0.008)
	if mat == "wood":
		mk.box("wood_dark", Vector3(w * 0.5, h * 0.72, 0.024), Vector3(w * 0.7, h * 0.32, 0.006))
		mk.box("wood_dark", Vector3(w * 0.5, h * 0.3, 0.024), Vector3(w * 0.7, h * 0.36, 0.006))
	else:
		mk.box("glass_dirty", Vector3(w * 0.5, h * 0.7, 0), Vector3(w * 0.45, h * 0.22, 0.05))
		mk.box("steel", Vector3(w * 0.5, h * 0.45, 0.03), Vector3(w * 0.7, 0.04, 0.04))
	for z in [-0.04, 0.04]:
		mk.box("steel", Vector3(w - 0.1, 1.0, z), Vector3(0.12, 0.025, 0.025))
	var mi := mk.build_instance()
	mi.visibility_range_end = VIS_RANGE
	mi.visibility_range_end_margin = 5.0
	mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	panel.add_child(mi)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(w - 0.04, h - 0.04, 0.06)
	cs.shape = bs
	cs.position = Vector3(w * 0.5, h * 0.5, 0)
	panel.add_child(cs)
	add_to_group("doors")
	if open:
		is_open = true
		panel.rotation.y = deg_to_rad(95.0 * _swing)

## Dresses the door with an architecture-kit leaf (style "solid", "glazed", "security" or
## "airlock") in place of the code-built panel mesh. Collision, hinge and swing are unchanged:
## the kit leaf has its origin on the hinge and spans +X like this node, and is stretched to
## the door's width and height.
func apply_kit_leaf(style := "solid", options: Dictionary = {}) -> bool:
	var leaf := "kit_inst_doorleaf_%s_155" % style
	if panel == null or not KitLib.has(leaf):
		return false
	for c in panel.get_children():
		if c is MeshInstance3D:
			c.queue_free()
	var node := KitLib.instance(leaf, {"solid": false, "variant": options.get("variant", "dirty"), "wear": options.get("wear", "")})
	var size := KitLib.size_of(leaf)
	node.scale = Vector3((width - 0.02) / size.x, (height - 0.02) / size.y, 1.0)
	node.position = Vector3(0.01, 0.01, 0.0)
	for mi: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		mi.visibility_range_end = VIS_RANGE
		mi.visibility_range_end_margin = 5.0
		mi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.name = "KitLeaf"
	panel.add_child(node)
	return true

func get_prompt(p) -> String:
	if locked:
		return "Unlock door (%s)" % ItemDB.display_name(key_id) if _has_key(p) else "Locked"
	return "Close door" if is_open else "Open door"

func _has_key(p) -> bool:
	return p != null and p.get("loadout") != null and p.loadout.count_item(key_id) > 0

## Fits a lock. The door is shut and stays shut until the key is used on it.
func lock_with(item_id: String) -> void:
	key_id = item_id
	locked = true

func interact(p) -> void:
	if locked:
		if not _has_key(p):
			Sfx.play_at("door_open", global_position + Vector3.UP, -14.0, 12.0)
			if Game.raid != null:
				Game.raid.notify("Locked. It needs the %s." % ItemDB.display_name(key_id), "info")
			return
		locked = false
		if Game.raid != null:
			Game.raid.notify("Unlocked with the %s." % ItemDB.display_name(key_id), "info")
	toggle(p.global_position if p else global_position, false, CharacterProgression.of(p).mod("handling_noise_mult"))

## `quiet` scales the noise of opening or closing it by hand.
func toggle(from_pos: Vector3, forced: bool, quiet := 1.0) -> void:
	is_open = not is_open
	toggled.emit(is_open)
	var target := 0.0
	if is_open:
		# Swing away from whoever opens it.
		var local := to_local(from_pos)
		var dir := -1.0 if local.z > 0.0 else 1.0
		target = deg_to_rad(95.0 * dir)
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(panel, "rotation:y", target, 0.18 if forced else 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	Sfx.play_at("door_bash" if forced else "door_open", global_position + Vector3.UP, 0.0 if forced else -6.0, 30.0)
	Stimuli.emit(global_position, 22.0 if forced else 6.0 * quiet, "door_bash" if forced else "door", null)

## Infected use this. Returns true once the door is open.
func force_open(from_pos: Vector3) -> void:
	if not is_open and not locked:
		toggle(from_pos, true)

## World-space centre of the doorway (for AI checks).
func doorway_center() -> Vector3:
	return global_transform * Vector3(width * 0.5, 1.0, 0)
