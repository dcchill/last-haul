extends RefCounted
## Baked camera, mechanism, palm and finger samples. Only PlayerWeapons
## may schedule shots, change ammunition, choose a slot or finish a reload.
const Kit := preload("res://scripts/art/ar15_kit.gd")
const Handling := preload("res://scripts/player/weapon_handling.gd")
const Pose := preload("res://scripts/player/hand_pose.gd")
const PARTS := ["Mag", "Action", "Bolt", "Trigger", "Cover", "Round"]
const FPS := 60.0
const HIP := Vector3(.133, -.206, -.366)
const AIM_ROLL := 0.78539816
var library: AnimationLibrary
var _parts: Array[Node3D] = []
var _rest: Transform3D
var _motion: Transform3D
var _last: Array[Transform3D] = []
var _digits: Array[Quaternion] = []
var _clip := &""
var _fade := 1.0
var _shot_time := 1.0
var _interval := .083
var _burst := 0
var _recovering := false
var _run_time := 0.0
var _stride := 0.0
var _first_draw: bool
var _hands: Handling.Hands

func _init(model: Node3D, hands: Handling.Hands, first_draw: bool) -> void:
	library = load(Kit.MOTION)
	_first_draw = first_draw
	_hands = hands
	for name in PARTS:
		var node := model.get_node(name) as Node3D
		_parts.append(node)
		hands.profile.moving[name] = node
	for side in 2:
		# Never write into the shared grip resource.
		var pose := Pose.new()
		pose.fingers.resize(15)
		pose.body_fingers.resize(15)
		hands.authored.append(pose)
	_rest = _transform(library.get_animation(&"Fire"),0,0)
	_sample(&"Fire",0.0,0.0,0.0)
	hands.support = hands.left
	hands.firing = hands.right

func fire(seconds: float) -> void:
	# The final stroke of the sequence holds the bolt back. Loop through
	# complete strokes until the controller actually stops firing.
	_burst = (_burst % 14) + 1 if _shot_time < _interval * 1.6 else 0
	_recovering = false
	_interval = seconds
	_shot_time = 0.0

static func reload_frame(f: float, empty: bool) -> float:
	# First movement, fully seated, return to battery. The two takes
	# have different lengths and a different grip on the old magazine.
	var out := 51.0 if empty else 58.0
	var seat := 293.0 if empty else 260.0
	if f < Handling.OUT:
		return remap(f,0.0,Handling.OUT,0.0,out)
	if f < Handling.SEAT:
		return remap(f,Handling.OUT,Handling.SEAT,out,seat)
	if not empty:
		return remap(f,Handling.SEAT,1.0,seat,359.0)
	if f < Handling.CLOSE:
		return remap(f,Handling.SEAT,Handling.CLOSE,seat,361.0)
	return remap(f,Handling.CLOSE,1.0,361.0,436.0)

static func _transform(anim: Animation, index: int, t: float) -> Transform3D:
	return Transform3D(Basis(anim.rotation_track_interpolate(index*2+1,t)),
		anim.position_track_interpolate(index*2,t))

func _sample(clip: StringName, frame: float, dt: float, blend := .105) -> void:
	if clip != _clip:
		_clip = clip
		_fade = 0.0
		_last.assign([_motion])
		for part in _parts:
			_last.append(part.transform)
		_last.append(_hands.left)
		_last.append(_hands.right)
		_digits.clear()
		for pose in _hands.authored:
			_digits.append_array(pose.fingers)
			_digits.append_array(pose.body_fingers)
	_fade = minf(1.0, _fade + dt/blend) if blend > 0.0 else 1.0
	# The body keeps its low two-handed run until the camera's free hand
	# has blended back onto the fore-end.
	_hands.body_on_support = clip == &"Tactical Sprint" or (_hands.body_on_support and _fade < 1.0)
	var k := smoothstep(0.0,1.0,_fade)
	var anim := library.get_animation(clip)
	var t := clampf(frame/FPS,0.0,anim.length)
	for i in 9:
		var pose := _transform(anim,i,t)
		if k < 1.0:
			pose = _last[i].interpolate_with(pose,k)
		if i == 0:
			_motion = pose
		elif i == 7:
			_hands.left = pose
		elif i == 8:
			_hands.right = pose
		else:
			_parts[i-1].transform = pose
	for side in 2:
		var hand: Pose = _hands.authored[side]
		var planted := side == 0 and clip == &"Tactical Sprint"
		var body_clip := library.get_animation(&"Fire") if planted else anim
		for i in 15:
			var index := side*15+i
			var q := anim.rotation_track_interpolate(18+index,t)
			var body := body_clip.rotation_track_interpolate(48+index,0 if planted else t)
			hand.fingers[i] = q if k == 1.0 else _digits[side*30+i].slerp(q,k)
			hand.body_fingers[i] = body if k == 1.0 else _digits[side*30+15+i].slerp(body,k)

func pose(w, dt: float, walk: float, sprint: float, hip: float) -> Transform3D:
	var t: float = w.state_t
	var lower := 0.0
	var moving := 1.0
	var shooting := false
	_run_time = _run_time + dt if sprint > .8 and w.state == "idle" else 0.0
	if w.state != "idle":
		_shot_time = 1.0
	match w.state:
		"drawing":
			var f := clampf(t/w.draw_time(),0,1)
			_sample(&"Draw" if _first_draw else &"Draw 2",f*(218.0 if _first_draw else 60.0),dt,0)
			lower = 1.0-smoothstep(0,.36,f)
		"holstering":
			var f := clampf(t/w.SWAP_TIME,0,1)
			# A switch during an exchange lowers the occupied hands together.
			if _clip not in [&"Reload", &"Reload Empty", &"Inspect", &"Draw"]:
				_sample(&"Holster",50.0*f,dt,.085)
			lower = smoothstep(.08,1.0,f)
		"reloading":
			var f := clampf(t/w.reload_total(),0,1)
			_sample(&"Reload Empty" if w._reload_empty else &"Reload",reload_frame(f,w._reload_empty),dt)
		"inspecting":
			_sample(&"Inspect",615.0*t/w.inspect_time(),dt)
		"clearing":
			# Reuse the two handle strokes of the long presentation.
			_sample(&"Draw",lerpf(15,184,clampf(t/w._clear_time,0,1)),dt)
		_:
			_shot_time += dt
			shooting = _shot_time < .54
			if shooting:
				var frame := _shot_time * 120.0
				if _burst:
					# One recorded recoil per actual shot. After the last,
					# continue along the recovery tail with no ghost cycles.
					var cycle := _shot_time / _interval
					if cycle > 1.0 and not _recovering:
						_recovering = true
						_clip = &"" # Crossfade from the current stroke into the tail.
					frame = 85.0 + (_shot_time-_interval)*174.0 if _recovering else 5.0*(_burst+cycle)
					_sample(&"Fire Sequence",frame,dt,.075 if _recovering else .022)
				else:
					_sample(&"Fire",frame,dt,.018)
			elif sprint > .26:
				var high := _run_time > 1.05
				_stride += dt
				_sample(&"Tactical Sprint" if high else &"Sprint",fposmod(_stride*FPS,178.0 if high else 38.0),dt,.19)
			elif walk > .08:
				_stride += dt * lerpf(.55,1.0,walk)
				_sample(&"Walk",fposmod(_stride*FPS,49.0),dt,.16)
				moving = walk
			else:
				_sample(&"Fire",0,dt,.15)
	_hands.hold = 1.0-smoothstep(.025,.105,_hands.left.origin.distance_to(_hands.support.origin))
	_hands.pouch_exchange = _clip in [&"Reload", &"Reload Empty", &"Inspect"]
	_hands.pouch_magazine = _hands.pouch_exchange
	_parts[5].visible = w.stack.rounds > 0 or (w.state == "reloading" and w._reload_empty and t > w.reload_total()*.36)
	if w.state == "idle":
		# A short burst can end with cartridges still in the magazine.
		# A last round locks open at the back of the stroke without closing first.
		var stroke := minf(5.0 * _shot_time / _interval,5.0)
		if w.stack.rounds == 0 and stroke >= 1.0:
			_parts[2].transform = _transform(library.get_animation(&"Reload Empty"),3,0)
		else:
			_parts[2].transform = _transform(library.get_animation(&"Fire Sequence"),3,stroke/FPS)
	var weight := moving * lerpf(.32 if shooting else 0.0,1.0,hip) if w.state == "idle" else 1.0
	var pose := _rest.interpolate_with(_motion,weight)
	pose.origin = (pose.origin-_rest.origin) + (HIP-w.HIP_POS)*hip + Vector3.DOWN*.31*lower
	pose.basis = pose.basis * _rest.basis.inverse() * Basis.IDENTITY.slerp(_rest.basis,hip)
	return pose
