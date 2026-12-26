extends RefCounted
## Local 60 Hz skeletal takes. The inventory clock, interruption policy,
## part visibility and full-body animation remain with the controller.
const LOCAL := "res://.animation-local/reloads/"
const ROOTS := 5  # receiver, magazine, action and two weapon-local wrists
var library: AnimationLibrary
var take: Animation
var time := 0.0
var weight := 0.0
var attachment := 0.0
var firing_fit := false
var support_fit := false
var indices := PackedInt32Array()
var sides := PackedByteArray()
var roots := PackedByteArray()
var _rig: Skeleton3D
var _last_motion := Transform3D.IDENTITY


static func installed(w) -> bool:
	return (
		OS.has_feature("editor")
		and OS.get_environment("LH_STOCK_RELOADS") != "1"
		and not w.player.remote
		and w._handling != null
		and not w._ar15
		and not w._p9
		and FileAccess.file_exists(LOCAL + w.stack.id + ".res")
	)


func bind(w, path: String) -> bool:
	library = load(path) as AnimationLibrary
	if not library or library.get_meta("version", 0) != 1 or library.get_meta("id", "") != w.stack.id:
		return false
	if (
		not library.has_animation(&"empty")
		or (w.wdef.reload_style != "rocket" and not library.has_animation(&"tactical"))
	):
		return false
	if (
		not w._handling.rest.is_equal_approx(library.get_meta("seat"))
		or not w._handling.closed.is_equal_approx(library.get_meta("closed"))
	):
		return false
	if library.has_meta("upper") and not w._handling.mag.has_node("Upper"):
		var upper := MeshInstance3D.new()
		upper.name = "Upper"
		upper.mesh = library.get_meta("upper")
		upper.transform = library.get_meta("mount")
		upper.layers = 2
		w._handling.mag.add_child(upper)
	support_fit = not w.grip_hands.support.is_equal_approx(library.get_meta("support"))
	firing_fit = not w.grip_hands.firing.is_equal_approx(library.get_meta("firing"))
	return true


func _part(index: int) -> Transform3D:
	return Transform3D(
		Basis(take.rotation_track_interpolate(2 * index + 1, time)),
		take.position_track_interpolate(2 * index, time)
	)


func _feed_time(w) -> float:
	var first := float(w.wdef.reload_start)
	var repeat := float(w.wdef.reload)
	var event: Dictionary = w._reload_events[0]
	var remaining: float = event.t - w.state_t
	if event.ev == "shells_done":
		return first + repeat + clampf(.3 - remaining, 0, .3)
	var span := first if w._shells_in == 0 else repeat
	return (0.0 if w._shells_in == 0 else first) + clampf(span - remaining / w._reload_scale, 0, span)


## Called once after the ordinary hip spring and before the wrist channels.
func apply(w) -> void:
	if w.state == "holstering" and take and weight > 0:
		w.model.transform *= _last_motion
	elif w.state == "reloading" and (not w._handling.shell or not w._reload_events.is_empty()):
		take = library.get_animation(
			&"empty" if w._reload_empty or w.wdef.reload_style == "rocket" else &"tactical"
		)
		var t: float = _feed_time(w) if w._handling.shell else take.length * w.state_t / w.reload_total()
		time = clampf(t, 0, take.length)
		weight = smoothstep(0, .088, time) * (1 - smoothstep(0, .082, time - take.length + .082))
		var hip: Transform3D = library.get_meta("hip")
		_last_motion = hip.affine_inverse() * _part(0)
		w.model.transform *= _last_motion
	else:
		weight = 0
		take = null
		return
	var h = w.grip_hands
	var handling = w._handling
	handling.mag.transform = _part(1)
	handling.action.transform = _part(2)
	var left := _part(3)
	var right := _part(4)
	var source: Transform3D = library.get_meta("support")
	attachment = 0.0
	if support_fit:
		attachment = 1 - smoothstep(.001, .07, source.origin.distance_to(left.origin))
		left = left.interpolate_with(h.support, attachment)
	if firing_fit:
		var original: Transform3D = library.get_meta("firing")
		right = right.interpolate_with(
			h.firing, 1 - smoothstep(.001, .07, original.origin.distance_to(right.origin))
		)
	h.left = left
	h.right = right


func _cache(rig: Skeleton3D) -> bool:
	indices.clear()
	sides.clear()
	roots.clear()
	for i in range(ROOTS, take.get_track_count() / 2):
		var name := String(take.track_get_path(i * 2))
		var b := rig.find_bone(name)
		if b < 0:
			return false
		indices.append(b)
		sides.append(0 if ".L" in name else 1)
		roots.append(1 if rig.get_bone_parent(b) < 0 else 0)
	_rig = rig
	return true


func pose(w) -> void:
	if weight <= 0 or not take:
		return
	var arms = w.arms
	var rig: Skeleton3D = arms.rig
	if _rig != rig and not _cache(rig):
		return
	var channels: Array = w.grip_hands.channels
	var left := weight * (1 - attachment) if channels[0].owner == &"" else 0.0
	var right := weight if not firing_fit and channels[1].owner == &"" else 0.0
	# Compose environment and aim corrections exactly once, at each shoulder.
	var camera: Transform3D = arms.transform
	var delta: Transform3D = camera.affine_inverse() * w.model.transform * _part(0).affine_inverse() * camera
	for j in indices.size():
		var k := left if sides[j] == 0 else right
		if k <= 0:
			continue
		var b := indices[j]
		var key := _part(ROOTS + j)
		if roots[j]:
			key = delta * key
		if k < 1:
			key = rig.get_bone_pose(b).interpolate_with(key, k)
		rig.set_bone_pose(b, key)
