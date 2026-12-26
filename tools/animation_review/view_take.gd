extends RefCounted
## Review-only playback. The controller still owns state, time and ammunition.
var animation := Animation.new()
var parts: Array[Node3D] = []
var indices := PackedInt32Array()
var rig: Skeleton3D
var contacts := true
var digits := true
var arm_motion := true
var receiver := true

func bind(w: PlayerWeapons, path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or data.get("id") != w.stack.id or data.get("fps") != 60:
		return false
	if not data.get("tracks") is Array or not data.get("frames") is Array:
		return false
	var names: Array = data.tracks
	if names.slice(0,4) != [".","Mag","Action","Trigger"] or data.frames.size()<2:
		return false
	rig = w.arms.rig
	if names.size() != 4 + rig.get_bone_count():
		return false
	animation.length = (data.frames.size()-1)/60.0
	for i in names.size():
		if i < 4:
			var node := w.model.get_node_or_null(names[i]) as Node3D
			if not node:
				return false
			parts.append(node)
		else:
			var b := rig.find_bone(names[i])
			if b < 0 or b in indices:
				return false
			indices.append(b)
		var target := NodePath(names[i]) if i<4 else NodePath("Hands/Skeleton3D:"+names[i])
		animation.track_set_path(animation.add_track(Animation.TYPE_POSITION_3D),target)
		animation.track_set_path(animation.add_track(Animation.TYPE_ROTATION_3D),target)
	for f in data.frames.size():
		if not data.frames[f] is Array:
			return false
		var row: Array = data.frames[f]
		if row.size()!=names.size():
			return false
		for i in row.size():
			if not row[i] is Array or row[i].size()!=7:
				return false
			var a: Array = row[i]
			for value in a:
				if not (value is float or value is int) or not is_finite(value):
					return false
			if absf(Quaternion(a[4],a[5],a[6],a[3]).length_squared()-1.0)>.0001:
				return false
			var q := Quaternion(a[4],a[5],a[6],a[3]).normalized()
			animation.position_track_insert_key(i*2,f/60.0,Vector3(a[0],a[1],a[2]))
			animation.rotation_track_insert_key(i*2+1,f/60.0,q)
	var upper := OS.get_environment("LH_REVIEW_MAG_TOP")
	if upper != "":
		if w.stack.id != "smg_vektor_m45" or not _preview_upper(upper):
			return false
	return true

# The installed exterior ends at the well. Preview the covered section on
# the same animated pivot, without replacing the shared assembly resource.
func _preview_upper(path: String) -> bool:
	if not path.is_absolute_path() or path.get_extension() != "glb":
		return false
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	if document.append_from_file(path,state) != OK:
		return false
	var root := document.generate_scene(state)
	if not root:
		return false
	var meshes := root.find_children("*","MeshInstance3D",true,false)
	if meshes.size() != 1 or root.find_children("*","AnimationPlayer",true,false).size() > 0:
		root.free()
		return false
	var upper := meshes[0] as MeshInstance3D
	upper.layers = 2
	parts[1].add_child(root)
	return true

func sample(phase: float) -> void:
	var t := clampf(phase,0,1)*animation.length
	for i in parts.size():
		if (i==0 and receiver) or (i!=0 and contacts):
			parts[i].transform = Transform3D(Basis(animation.rotation_track_interpolate(2*i+1,t)),
				animation.position_track_interpolate(2*i,t))
	for j in indices.size():
		var index := indices[j]
		if not digits or not arm_motion:
			var label := rig.get_bone_name(index)
			var finger := label.begins_with("DEF-f_") or label.begins_with("DEF-thumb")
			if (finger and not digits) or (not finger and not arm_motion):
				continue
		var i := j+parts.size()
		rig.set_bone_pose_position(index,animation.position_track_interpolate(2*i,t))
		rig.set_bone_pose_rotation(index,animation.rotation_track_interpolate(2*i+1,t))
	_adapt(phase)

# Only the Vektor pilot has registered contacts. Derive the support delta
# from its planted frame and the actual ItemStack before starting playback.
var arms: PlayerWeapons.ViewHands
var support: Transform3D
var author_grip: Transform3D
var fit_left := false
var sight_delta := Vector3.ZERO
var fitted_digits := {}
var shoulder_indices := PackedInt32Array()
var wrist_index := -1
var adaptation := true

func calibrate(w: PlayerWeapons, take: String) -> void:
	if w.stack.id != "smg_vektor_m45":
		return
	arms = w.arms
	support = w.grip_hands.support
	wrist_index = rig.find_bone("DEF-hand.L")
	for key in arms._finger_keys:
		if key[4]:
			fitted_digits[key[0]] = rig.get_bone_pose_rotation(key[0])
	for chain in arms._chains:
		shoulder_indices.append(chain[0])
	var original := w.model.transform
	sample(1.0 if take=="draw" else 0.0)
	author_grip = w.model.transform.affine_inverse()*arms.transform*rig.get_bone_global_pose(wrist_index)
	fit_left = author_grip.origin.distance_to(support.origin)>.0002
	if take=="aim":
		var sight := w.model.get_node("Sight") as Node3D
		var depth: float = {"scope":.05,"dot":.13,"bead":.17,"iron":.22}.get(w.model.get_meta("sight_kind","iron"),.2)
		var end := animation.position_track_interpolate(0,animation.length)
		sight_delta = Vector3.FORWARD*(depth+float(w.model.get_meta("sight_travel",0.0)))-sight.position-end
		sight_delta -= w.model.get_meta("eyepiece_offset",Vector3.ZERO)
	w.model.transform = original
	w._pose_view_arms()

func _adapt(phase: float) -> void:
	if not arms or not adaptation or not receiver or not arm_motion:
		return
	if sight_delta.length_squared()>.00000001:
		var offset := sight_delta*smoothstep(0.0,1.0,phase)
		parts[0].position += offset
		for b in shoulder_indices:
			rig.set_bone_pose_position(b,rig.get_bone_pose_position(b)+arms.transform.basis.inverse()*offset)
	if not fit_left:
		return
	var local := arms.transform.affine_inverse()*parts[0].transform
	var wrist := rig.get_bone_global_pose(wrist_index)
	var dist := wrist.origin.distance_to(local*author_grip.origin)
	var weight := 1.0-smoothstep(.001,.07,dist)
	if weight<=0:
		return
	# The whole arm follows a changed support target only at the rail.
	# Fade the change to zero before a reach can take ownership.
	var chain: Array = arms._chains[0]
	var saved: Array[Transform3D] = []
	if weight<1:
		for i in 5:
			saved.append(rig.get_bone_pose(chain[i]))
	arms._arm(0,local*support.origin,local.basis*support.basis,false,local.basis*Vector3.DOWN,1,1)
	if weight<1:
		for i in 5:
			var b: int = chain[i]
			rig.set_bone_pose(b,saved[i].interpolate_with(rig.get_bone_pose(b),weight))
	if digits:
		for b in fitted_digits:
			rig.set_bone_pose_rotation(b,rig.get_bone_pose_rotation(b).slerp(fitted_digits[b],weight))
