extends MeshInstance3D
## Preview-only. Triangles are cached in the space of each moving part.
var _lines := ImmediateMesh.new()
var _targets := []
var _model: Node3D

func _ready() -> void:
	mesh = _lines
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.vertex_color_use_as_albedo = true
	ink.no_depth_test = true
	ink.render_priority = 100
	material_override = ink

func bind(model: Node3D) -> void:
	_model = model
	_targets.clear()
	for part in model.get_children():
		if not part is Node3D:
			continue
		var faces := PackedVector3Array()
		for mi: MeshInstance3D in part.find_children("*", "MeshInstance3D", true, false):
			faces.append_array(part.global_transform.affine_inverse() * mi.global_transform * mi.mesh.get_faces())
		if not faces.is_empty():
			var triangles := TriangleMesh.new()
			if triangles.create_from_faces(faces):
				_targets.append([part, triangles])

func _line(a: Vector3, b: Vector3, color: Color) -> void:
	_lines.surface_set_color(color)
	_lines.surface_add_vertex(a)
	_lines.surface_add_vertex(b)

func _axes(frame: Transform3D, size: float) -> void:
	for i in 3:
		_line(frame.origin,frame.origin + frame.basis[i] * size,[Color.TOMATO,Color.GREEN_YELLOW,Color.DEEP_SKY_BLUE][i])

func draw_contacts(hands, arms) -> String:
	transform = _model.transform
	var local: Transform3D = _model.global_transform.affine_inverse() * arms.rig.global_transform
	var rig: Skeleton3D = arms.rig
	_lines.clear_surfaces()
	if not visible:
		return ""
	_lines.surface_begin(Mesh.PRIMITIVE_LINES)
	var warnings := PackedStringArray()
	for side in 2:
		var target: Transform3D = hands.left if side == 0 else hands.right
		var anchor: Transform3D = hands.profile.anchors[side]
		var chain: Array = arms._chains[side]
		var wrist: Vector3 = local * rig.get_bone_global_pose(chain[4]).origin
		var elbow: Vector3 = local * rig.get_bone_global_pose(chain[2]).origin
		var shoulder: Vector3 = local * rig.get_bone_global_pose(chain[0]).origin
		_axes(anchor,0.055)
		_axes(target,0.035)
		_line(anchor.origin, wrist, Color.GOLD)
		_line(elbow, wrist, Color.CYAN)
		var reach: float = arms._rest[chain[0]].origin.distance_to(arms._rest[chain[2]].origin) + arms._rest[chain[2]].origin.distance_to(arms._rest[chain[4]].origin)
		if wrist.distance_to(target.origin) > 0.002 or wrist.distance_to(shoulder) > reach - 0.001:
			warnings.append("%s at reach limit" % ["Left","Right"][side])
		# The camera mesh ends at the shoulder. Its forward travel only
		# exposes that seam when it crosses the player view's lower edge.
		var cap := _model.transform * shoulder
		var half_height := -cap.z * tan(deg_to_rad(float(Game.settings.fov)*0.5))
		if cap.z < -0.02 and absf(cap.x) < half_height * 1.778 and absf(cap.y) < half_height:
			warnings.append("%s shoulder in player view" % ["Left","Right"][side])
		if (wrist-elbow).angle_to(target.basis.y) > PI/2:
			warnings.append("%s wrist over 90°" % ["Left","Right"][side])
	var hits := PackedStringArray()
	for key in arms._finger_keys:
		var joint: Transform3D = local * rig.get_bone_global_pose(key[0])
		var tip: Vector3 = joint.origin + joint.basis.y * [0.019,0.017,0.018,0.017,0.014][key[3]]
		if key[6] < 2:
			tip = local * rig.get_bone_global_pose(rig.get_bone_children(key[0])[0]).origin
		for pair in _targets:
			if not pair[0].visible:
				continue
			var inv: Transform3D = pair[0].transform.affine_inverse()
			if not pair[1].intersect_segment(inv * joint.origin, inv * tip).is_empty():
				_line(joint.origin, tip, Color.RED)
				hits.append("%s / %s" % [String(key[5]).trim_prefix("DEF-"),pair[0].name])
				break
	if not hits.is_empty():
		warnings.append("Possible clipping\n" + "\n".join(hits))
	_lines.surface_end()
	return "\n".join(warnings)
