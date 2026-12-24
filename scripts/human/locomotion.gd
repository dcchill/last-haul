extends RefCounted
## In-place curves drive weight transfer. Feet advance from the last planted point
## to a predicted touchdown in world space. The actor remains the only root owner.
const Rig := preload("res://scripts/human/rig.gd")
const A := preload("res://scripts/player/player_animator.gd")
static var curves: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/human_gaits.json"))
var strike := -1
var surface := ["",""]
var phase := 0.0
var leg_stress := 0.0
var velocity := Vector3.ZERO
var angular := 0.0
var weight := 0.0
var gait := "stand_idle"
var pelvis := Vector3.ZERO
var hips := Basis.IDENTITY
var chest := Basis.IDENTITY
var ankle := [Vector3.ZERO,Vector3.ZERO]
var boot := [Basis.IDENTITY,Basis.IDENTITY]
var contact := [true,true]
var planted := [Vector3.INF,Vector3.INF]
var _direction := [Vector3.FORWARD,Vector3.FORWARD]
var _swing := [0.0,0.0]
var _height := Vector2.ZERO
var _normal := [Vector3.UP,Vector3.UP]
var _ray := PhysicsRayQueryParameters3D.new()
var _last := Vector3.INF
var _forward := Vector3.FORWARD
var _pitch := Vector2.ZERO
var _balance := Vector3.ZERO
var _turn := Vector3.ZERO
var _shift := Vector3.ZERO
var _sink := 0.0
var _in_place := 0
var _step := 0.0
var _swing_speed := Vector2.ZERO
var _clearance := Vector2.ZERO
var _armed := [true,true]
var _moving := false
var _previous := [Vector3.INF,Vector3.INF]
var _forecast := [Vector3.ZERO,Vector3.ZERO]

func _init() -> void:
	_ray.collision_mask = DPMEnv.WORLD_AND_DOORS

func reset() -> void:
	_last = Vector3.INF
	phase = 0
	weight = 0
	velocity = Vector3.ZERO
	_swing.fill(0.0)
	contact.fill(true)
	planted.fill(Vector3.INF)
	_normal.fill(Vector3.UP)
	_height = Vector2.ZERO
	_pitch = Vector2.ZERO
	_shift = Vector3.ZERO
	_balance = Vector3.ZERO
	_turn = Vector3.ZERO
	_sink = 0
	_step = 0
	_moving = false
	_previous.fill(Vector3.INF)
	_armed.fill(true)
	_swing_speed = Vector2.ZERO
	_clearance = Vector2.ZERO
	pelvis = Vector3.ZERO
	hips = Basis.IDENTITY
	chest = Basis.IDENTITY
	boot.fill(Basis.IDENTITY)

func _clip(v: Vector3, speed: float, low: bool) -> String:
	var side := absf(v.x)>absf(v.z)
	if low:
		if side:
			return "crouch_left" if v.x<0 else "crouch_right"
		return "crouch_fwd" if v.z<=0 else "crouch_back"
	if side:
		return ("stand_left_" if v.x<0 else "stand_right_")+("walk" if speed<1.2 else "run")
	if v.z>0:
		return "stand_back_walk" if speed<1.65 else "stand_back_run"
	return "stand_walk" if speed<1.5 else "stand_brisk" if speed<2.65 else "stand_run" if speed<4.5 else "stand_sprint"

func advance(actor: Node3D, rig: Rig, dt: float, speed: float, crouch: float, tempo: float, lod: int, suspended: bool) -> void:
	strike = -1
	var frame := actor.global_transform if actor.is_inside_tree() else actor.transform
	var forward := -frame.basis.z.normalized()
	if frame.origin.distance_squared_to(_last)>2.25:
		reset()
	var fresh := _last == Vector3.INF
	var inverse := frame.affine_inverse()
	# Preserve support in world height over discrete stair and rubble root steps.
	var root_delta := 0.0 if fresh else clampf((frame.origin.y-_last.y)/frame.basis.y.length(),-.26,.26)
	if not suspended:
		_height -= Vector2.ONE*root_delta
		_sink -= root_delta
	var local := Vector3.FORWARD*speed if fresh else -(inverse*_last)/maxf(.001,dt)
	local.y = 0
	if speed<.08:
		local = Vector3.ZERO
	elif local.length_squared()<.001:
		local = Vector3.FORWARD*speed
	local = local.limit_length(7.2)
	angular = 0.0 if fresh else clampf(_forward.signed_angle_to(forward,Vector3.UP)/maxf(.001,dt),-5,5)
	_last = frame.origin
	_forward = forward
	var blend := 1-exp(-dt*12)
	var accel := (local-velocity).limit_length(1.6)
	velocity = velocity.lerp(local,blend)
	var pace := velocity.length()
	var walking := local.length()>.1 and not suspended
	weight = lerpf(weight,1.0 if walking else 0.0,blend)
	var rows: Dictionary = A.data().gaits["crouch" if crouch>.5 else "stand"]
	var side := absf(velocity.x)/maxf(.01,pace)
	var stride := lerpf(A._row(rows.back if velocity.z>0 else rows.fwd,pace),A._row(rows.side,pace),side*side)
	var rate := clampf(pace/maxf(.2,stride)*tempo,.7,2.16)
	var support := lerpf(.54,.28,smoothstep(.95,3.6,pace))
	if walking:
		# Choose a lead foot from rest. A brief stop or reversal during
		# deceleration retains the current phase and planted support.
		if not _moving and weight < .28:
			phase = .26 if local.x>=0 else .76
		phase = fposmod(phase+dt*rate,1.0)
	_moving = walking
	gait = _clip(velocity,pace,crouch>.5) if walking else "crouch_idle" if crouch>.5 else "stand_idle"
	var shift := Vector3.ZERO
	var turn := Vector3.ZERO
	var upper := Vector3.ZERO
	var curve := [0.0,0.0,0.0,0.0]
	if walking:
		var track: Array = curves[gait]
		var at := phase*track.size()
		var a: Array = track[int(at)]
		var b: Array = track[(int(at)+1)%track.size()]
		for j in 3:
			shift[j] = lerpf(a[j],b[j],at-int(at))
			turn[j] = lerpf(a[j+3],b[j+3],at-int(at))
			upper[j] = lerpf(a[j+6],b[j+6],at-int(at))
		for j in 4:
			curve[j] = lerpf(a[j+9],b[j+9],at-int(at))
	_shift = _shift.lerp(shift,blend)
	_turn = _turn.lerp(turn,blend)
	hips = Basis.from_euler(_turn*Vector3(.15,.72,.35))
	var tilt := upper*Vector3(.55,.4,.32)+Vector3(accel.z*.05,-velocity.x*.05,-accel.x*.05)
	_balance = _balance.lerp(tilt,blend)
	chest = Basis.from_euler(_balance)
	var lead := velocity*(support*.5/rate)
	lead.x = clampf(lead.x,-.205,.205)
	lead.z = clampf(lead.z,-.255,.255)
	var slope := Vector3.ZERO
	for i in 2:
		var key := "Left" if i==0 else "Right"
		var rest := rig.point(key+"Foot")
		var home := rest
		home.x = lerpf(home.x,signf(home.x)*lerpf(.108,.211,side),weight)
		home.z = lerpf(home.z,.014,weight)
		if fresh or suspended:
			planted[i] = frame*rest
			_direction[i] = forward
		var u := fposmod(phase+i*.5,1.0)
		if walking:
			_step = 0
			if u<support:
				_armed[i] = true
			var trail: Vector3 = (inverse*planted[i]-home).slide(Vector3.UP)
			var release := trail.length()>.28 and trail.dot(local)<0
			if contact[i] and (_armed[i] and u>=support or release):
				# Finish at the next contact even if a sharp turn forced early release.
				_armed[i] = false
				_swing_speed[i] = clampf(rate/maxf(1.0-u,.16),1.55,4.1)
			if _swing_speed[i]>0:
				_swing[i] = minf(1,_swing[i]+dt*_swing_speed[i])
		elif not suspended:
			var dist: float = (inverse*planted[i]-home).slide(Vector3.UP).length()
			if not contact[i] or (_step==0 and (dist>.06 or forward.dot(_direction[i])<.92)):
				if _step==0:
					_step = .001
					_in_place = i
				_swing[i] = minf(1,_swing[i]+dt*4.8)
		var w: float = _swing[i]
		var reach := home+lead if walking else home
		var target := frame*reach
		if walking and w>0:
			# Predict the remaining travel, so horizontal velocity approaches zero at strike.
			target += frame.basis*velocity*((1.0-w)/maxf(1.55,_swing_speed[i]))
		var angle := angular*.095 if w>0 else 0.0
		target = frame.origin+(target-frame.origin).rotated(Vector3.UP,angle)
		if contact[i]:
			_forecast[i] = target
		else:
			_forecast[i] = _forecast[i].lerp(target,1-exp(-dt*23))
		var point: Vector3 = planted[i].lerp(_forecast[i],smoothstep(0,1,w))
		if w>0 and _previous[i]!=Vector3.INF:
			point = _previous[i].move_toward(point,dt*maxf(3.2,pace*2.9))
		_previous[i] = point
		var dir: Vector3 = _direction[i].lerp(forward.rotated(Vector3.UP,angle),smoothstep(0,1,w))
		if w>=1 and walking:
			strike = i
		if w>=1 or suspended:
			_swing_speed[i] = 0
			_armed[i] = false
			planted[i] = point
			_direction[i] = dir
			_swing[i] = 0
			if _in_place==i:
				_step = 0
		contact[i] = _swing[i]==0 and not suspended
		var lift := sin(PI*w)
		var height := .052 if not walking else clampf(.045+float(curve[i*2])-.113,.067,.27)
		_clearance[i] = move_toward(_clearance[i],height*lift,dt*2.45)
		var goal := inverse*point
		goal.y = rest.y
		if lod<=1 and actor.is_inside_tree() and not suspended:
			_ground(actor,frame,goal,i,1.0 if fresh else 1-exp(-dt*28))
		else:
			_height[i] = lerpf(_height[i],0,blend)
			_normal[i] = _normal[i].lerp(Vector3.UP,blend).normalized()
		goal.y += _height[i]+_clearance[i]
		ankle[i] = goal
		var yaw := clampf(forward.signed_angle_to(dir,Vector3.UP),-.6,.6) if dir.length_squared()>.01 else 0.0
		_pitch[i] = lerpf(_pitch[i],clampf(curve[2*i+1],-.85,.32)*lift,blend)
		boot[i] = Basis(Quaternion(Vector3.UP,_normal[i]))*Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,_pitch[i])
		slope += _normal[i]*.5
	chest = Basis(Vector3.RIGHT,clampf(-slope.z*.19,-.1,.1))*chest
	var drop := minf(_height.x,_height.y)
	pelvis = _shift*Vector3(.64,.76,.35)
	# Native injuries identify the pair of legs, never a specific side.
	pelvis.y -= clampf(leg_stress,0,1)*weight*(.025+.018*cos(phase*TAU))
	# Lower by the actual reach shortfall of either support, with a slower release.
	for i in 2:
		var key := "Left" if i==0 else "Right"
		var lengths: Vector2 = rig.lengths[key+"UpLeg"]
		var pivot := rig.point("Hips")
		var start := pivot+hips*(rig.point(key+"UpLeg")-pivot)+pelvis
		var diff: Vector3 = start-ankle[i]
		var span := lengths.x+lengths.y-.003
		var max_y := sqrt(maxf(.01,span*span-diff.x*diff.x-diff.z*diff.z))
		drop = minf(drop,max_y-diff.y+crouch*.45)
	_sink = lerpf(_sink,clampf(drop,-.23,.09),1.0 if fresh else 1-exp(-dt*(38 if drop<_sink else 14)))
	_sink = minf(_sink, maxf(drop+.003,-.23))
	pelvis.y += _sink

func _ground(actor: Node3D, frame: Transform3D, point: Vector3, i: int, k: float) -> void:
	var probe := frame*Vector3(point.x,0,point.z)
	_ray.from = probe+Vector3.UP*.34
	_ray.to = probe+Vector3.DOWN*.38
	var space := actor.get_world_3d().direct_space_state
	var hit := space.intersect_ray(_ray)
	var h := 0.0
	var normal := Vector3.UP
	surface[i] = ""
	if not hit.is_empty() and hit.normal.y>.67:
		surface[i] = String(hit.collider.get_meta("surface","concrete"))
		h = clampf((hit.position.y-probe.y)/frame.basis.y.length(),-.22,.245)
		normal = (frame.basis.inverse()*hit.normal).normalized()
	# Probe ahead of the toe during swing. Raise before the ankle reaches a riser.
		if not contact[i] and velocity.z<-.15:
			var ahead := frame.basis*Vector3.FORWARD*.135
			_ray.from += ahead
			_ray.to += ahead
			var toe := space.intersect_ray(_ray)
			if not toe.is_empty() and toe.normal.y>.68:
				var rise: float = (toe.position.y-hit.position.y)/frame.basis.y.length()
				if rise>.105 and rise<.26:
					h = minf(.30,h+rise*smoothstep(0,.3,_swing[i]))
	_height[i] = lerpf(_height[i],h,k)
	_normal[i] = _normal[i].lerp(normal,k).normalized()
