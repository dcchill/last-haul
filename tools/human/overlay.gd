extends Control
## Review-only instrumentation. Never loaded by a raid.
var subject: ScavModel
var desired := Vector3.ZERO
var pose_us := 0
var hz := 0.0
var _updates := 0
var _time := 0.0
var skeleton := true
var show_help := true
var _camera: Camera3D

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func _process(dt: float) -> void:
	if not visible or not is_instance_valid(subject):
		return
	_time += dt
	if _time>.45:
		hz = maxf(0,subject.schedule.updates-_updates)/_time
		_updates = subject.schedule.updates
		_time = 0
	queue_redraw()

func _line(a: Vector3,b: Vector3,color: Color) -> void:
	if _camera.is_position_behind(a) or _camera.is_position_behind(b):
		return
	draw_line(_camera.unproject_position(a),_camera.unproject_position(b),color,2,true)

func _marker(point: Vector3,color: Color) -> void:
	if point.is_finite() and not _camera.is_position_behind(point):
		draw_circle(_camera.unproject_position(point),5,color)

func _draw() -> void:
	_camera = get_viewport().get_camera_3d()
	if not _camera or not is_instance_valid(subject):
		return
	var m := subject.motion
	var e := subject.expression
	var claim := subject.interaction
	if skeleton:
		var sk := subject.skeleton
		for chain: Array in subject.rig.chains.values():
			var prev := Vector3.INF
			for key in chain:
				var id: int = subject.rig.index[subject.rig.bones[key]]
				var point := sk.to_global(sk.get_bone_global_pose(id).origin)
				if prev!=Vector3.INF:
					_line(prev,point,Color.AQUAMARINE)
				prev = point
		for i in 2:
			_marker(subject.to_global(m.ankle[i]),Color.LIME if m.contact[i] else Color.CORAL)
			_marker(m._forecast[i],Color.GOLD)
			if is_instance_valid(subject._weapon):
				_marker(subject._weapon.to_global(subject._grip_l if i==0 else subject._grip_r),Color.SKY_BLUE)
		if is_instance_valid(claim.support):
			_marker(claim.support.to_global(claim.local.origin),Color.MAGENTA)
		_line(subject.global_position,subject.global_position+desired*.55,Color.YELLOW)
		_line(subject.global_position,subject.to_global(m.velocity*.5),Color.LIME)
	var lines := [
		"%s   /   %s   /   LOD %s" % [subject.kind,e.identity,subject.schedule.level],
		"%s   phase %.2f   blend %.2f" % [m.gait,m.phase,m.weight],
		"local m/s   %.2f   %.2f     yaw %.2f" % [m.velocity.x,m.velocity.z,m.angular],
		"feet  %s    hips %+.0f mm" % [str(m.contact),m.pelvis.y*1000],
		"aim %.2f    crouch %.2f    kick %.2f" % [subject._aim_blend,subject._crouch,subject._recoil],
		"contact %s %.2f    reload %.2f" % [claim.kind,claim.weight,subject._reload_progress],
		"confidence %.2f    vigilance %.2f" % [e.traits.confidence,e.traits.vigilance],
		"cold %.2f   fatigue %.2f   pain %.2f" % [e.cold,e.fatigue,e.wound],
		"gaze %.2f %.2f    idle %s" % [e.gaze.x,e.gaze.y,e.ACTIONS[e.gesture] if e.weight>0 else "rest"],
		"%.1f poses/s    group %d us    %d fps" % [hz,pose_us,Engine.get_frames_per_second()],
		"Travel curves   /   pose search disabled"
	]
	if show_help:
		lines.append_array(["1–4 routes   5 side   6 first person","7 idle   8 back   9 free player   0 reset","N add   Tab select   L light   H help","B bones   I impulse   R reload   F1 HUD"])
	draw_rect(Rect2(12,12,335,lines.size()*22+16),Color(.02,.035,.05,.84))
	for i in lines.size():
		draw_string(ThemeDB.fallback_font,Vector2(24,36+i*22),lines[i],HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color.WHITE)
