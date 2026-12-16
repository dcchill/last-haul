extends "res://tools/animation_review/m4_inspect.gd"
## Viewmodel targets only. Select a take once when entering the state.
## Preserve the live spring, held-hand solver, event queue and gameplay clock.
const CHECKS := ["check_sweep", "check_glance", "check_reverse"]
const RELOADS := ["reload_arc", "reload_drop", "reload_drift", "reload_rebound"]
const TIMING := [
	Vector4(0.099,0.355,0.479,0.849),
	Vector4(0.052,0.262,0.439,0.76),
	Vector4(0.123,0.384,0.515,0.902),
	Vector4(0.018,0.258,0.398,0.701)
]
var check_index := 0
var reload_index := 0

func _state_pose() -> Array:
	if stack != null and stack.id == "rifle_m4_carbine":
		if state == "inspecting":
			return check_pose(state_t / INSPECT_TIME, check_index)
		if state == "reloading" and not _shell_loading:
			return reload_pose(state_t / maxf(0.001, reload_total()), reload_index)
	return super._state_pose()

static func window(t: float, a: float, b: float, c: float, d: float) -> float:
	return smoothstep(a,b,t) * (1.0 - smoothstep(c,d,t))

static func check_pose(t: float, index: int) -> Array:
	# The lift leads the change in silhouette. Ease the target home ahead of the spring.
	var p: Vector3
	var r: Vector3
	match index:
		0:
			var up := window(t,0.018,0.18,0.75,0.924)
			var tilt := window(t,0.06,0.22,0.405,0.63)
			var pass_over := window(t,0.42,0.65,0.70,0.903)
			var settle := window(t,0.20,0.37,0.38,0.51)
			p = Vector3(-0.091,0.116,0.018)*up + Vector3(0.046,-0.018,0.013)*tilt
			p += Vector3(-0.019,0.008,-0.036)*pass_over + Vector3(-0.016,0.009,0.006)*settle
			r = Vector3(0.24,0.34,-0.05)*up + Vector3(0.044,0.40,-0.62)*tilt
			r += Vector3(0.19,-0.10,0.50)*pass_over + Vector3(-0.062,0.013,-0.075)*settle
		1:
			var rise := window(t,0.0,0.145,0.60,0.812)
			var glance := window(t,0.023,0.19,0.46,0.766)
			var ease_back := window(t,0.264,0.505,0.53,0.767)
			var settle := window(t,0.67,0.786,0.795,0.939)
			p = Vector3(-0.041,0.083,0.040)*rise + Vector3(-0.046,0.028,-0.012)*ease_back
			p += Vector3(0.017,-0.023,-0.011)*settle
			r = Vector3(0.225,0.54,-0.83)*glance + Vector3(0.107,0.14,0.244)*ease_back
			r += Vector3(-0.038,-0.012,0.076)*settle
		_:
			var sweep := window(t,0.012,0.243,0.687,0.922)
			var lead := window(t,0.026,0.185,0.29,0.497)
			var follow := window(t,0.305,0.534,0.65,0.888)
			var arc := window(t,0.285,0.39,0.40,0.55)
			p = Vector3(-0.117,0.136,-0.015)*sweep + Vector3(0.079,-0.026,0.049)*follow
			p += Vector3(0.014,-0.038,-0.012)*arc
			r = Vector3(0.321,0.316,0.0)*sweep + Vector3(0.068,-0.18,0.492)*lead
			r += Vector3(-0.086,0.505,-0.576)*follow
	return [p,r]

static func reload_pose(t: float, index: int) -> Array:
	# Leave the upper silhouette at the edge while the hands move out of view.
	var timing: Vector4 = TIMING[index]
	var down := window(t,timing.x,timing.y,timing.z,timing.w)
	var trail := window(t-0.038,timing.x,timing.y,timing.z,timing.w)
	var lead := window(t,0.0,timing.x+0.036,timing.x+0.041,timing.y)
	var return_arc := sin(PI*clampf((t-timing.z)/(timing.w-timing.z),0.0,1.0))
	var settle := window(t,timing.w-0.095,timing.w,timing.w,minf(0.984,timing.w+0.156))
	var sweep := window(t,timing.y-0.1,timing.z,timing.z+0.025,timing.w)
	var p := Vector3(-0.025,-0.201,0.027)*down
	var r := Vector3(-0.372,0.062,0.0)*trail
	match index:
		0:
			p += Vector3(-0.074,0.046,-0.02)*lead + Vector3(-0.158,0.012,-0.022)*return_arc
			r += Vector3(0.142,0.411,-0.36)*lead + Vector3(0.04,0.363,-0.432)*trail
			r += Vector3(0.081,0.138,-0.121)*sweep
			r += Vector3(0.077,-0.104,0.152)*settle
		1:
			p += Vector3(0.080,-0.026,-0.043)*down + Vector3(0.034,0.055,0.017)*settle
			p += Vector3(-0.083,0.036,0.004)*sweep
			r += Vector3(0.023,-0.204,0.379)*down + Vector3(0.12,0.142,-0.225)*settle
		2:
			p += Vector3(-0.109,0.066,0.026)*lead + Vector3(0.101,0.022,0.031)*return_arc
			r += Vector3(0.158,0.24,0.392)*lead + Vector3(-0.01,-0.17,0.252)*trail
			r += Vector3(0.049,0.348,-0.237)*sweep
			r += Vector3(0.072,0.11,-0.109)*settle
		_:
			var rebound := window(t,0.51,0.695,0.705,0.914)
			p += Vector3(-0.12,-0.017,0.022)*down + Vector3(-0.077,0.083,0.036)*rebound
			p += Vector3(0.088,0.017,-0.028)*sweep
			r += Vector3(0.054,0.50,-0.194)*down + Vector3(0.16,0.372,-0.383)*rebound
	return [p,r]
