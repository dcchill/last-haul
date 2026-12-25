extends RefCounted
## First-person carry in camera space. Phase follows the feet. The three
## components of the gun trail the shoulders by different amounts.
const SPRINT_BLEND := .24

# Sprint yaw, horizontal tuck, stride amplitude, inspection roll and pull.
const PROFILE := {
	"smg_hornet": [.31, .064, .94, 1.12, .115],
	"smg_vektor_m45": [.34, .062, .90, .98, .094],
	"pistol_p9": [.29, .048, 1.0, .64, .135],
	"shotgun_farmhand": [.43, .049, .82, .93, .065],
	"rifle_rem700": [.45, .042, .76, .85, .054],
	"rifle_ak47": [.38, .058, .89, 1.03, .085],
	"rifle_galil": [.40, .060, .86, 1.00, .078],
	"rifle_m16_service": [.43, .044, .91, 1.08, .083],
	"rifle_mcx": [.32, .065, .98, 1.13, .108],
	"rifle_parallax": [.47, .051, .68, .83, .047],
	"launcher_rook": [.52, .071, .54, .55, -.036],
}

var id: String
var profile: Array
var _light: bool
var _sprint_time := 0.0
var _high := 0.0
var _swing := 0.0
var _shot_t := 1.0
var _recoil := Vector3.ZERO
var _roll := 0.0
var _weight := 1.0

func _init(item_id: String) -> void:
	id = item_id
	var family: String = ItemDB.weapon(id).get("pose",id)
	profile = PROFILE[family]
	_light = family in ["smg_hornet","smg_vektor_m45","rifle_mcx","rifle_ak47","rifle_galil"] and not id.begins_with("lmg_")

func advance(dt: float, running: bool, phase: float, heft: float) -> void:
	_weight = clampf(sqrt(heft), .84, 1.45)
	_sprint_time = _sprint_time + dt if running else 0.0
	# Bring compact weapons up after the first two steps. Recover the
	# support hand before the regular sprint-to-aim blend finishes.
	var lift := _light and _weight < 1.24 and _sprint_time > .94 * _weight
	_high = move_toward(_high, 1.0 if lift else 0.0, dt / (.28 if lift else .155))
	_swing = sin(phase-.45)

func high_carry() -> float:
	return smoothstep(0.0,1.0,_high)

func run(phase: float) -> Transform3D:
	var side := cos(phase+.30)
	var rise := -cos(phase*2.0-.42) - .38*sin(phase)
	var drive := sin(phase-.32)
	var k: float = profile[2]/_weight
	var p := Vector3(profile[1],-.176,-.336)
	var r := Vector3(-.095,profile[0],.58*k)
	p += Vector3(.031*side, .013*rise, -.011*rise+.006*drive)*k
	r += Vector3(-.037*rise, .118*drive, .116*sin(phase+.53)-.042*rise)*k
	if id == "launcher_rook" or id.begins_with("lmg_"):
		p += Vector3(-.056,-.042,-.115)
		r.z *= .55
	elif _high > 0.0:
		var high := high_carry()
		var raised := Vector3(.177+.018*side,-.184+.012*rise,-.408+.019*drive)
		var tilt := Vector3(.77-.044*rise,.21+.127*drive,.05+.18*sin(phase+.87))
		p = p.lerp(raised,high)
		r = r.lerp(tilt,high)
		# Clear the chest on the way up, before bringing the butt back in.
		p.z -= .045*sin(PI*high)
	return Transform3D(Basis.from_euler(r),p)

func grip_weight() -> float:
	return 1.0 - smoothstep(0,.44,_high)

func free_hand(left: Transform3D, weapon: Transform3D) -> Transform3D:
	var release := smoothstep(.015,.78,_high)
	# Swing from the elbow with the thumb leading. The loose glove turns
	# inward on the upstroke and drops below the lens on the downstroke.
	var loose := Transform3D(Basis.from_euler(Vector3(-.18-.07*_swing,-1.38-.22*_swing,.77-.31*_swing)),
		Vector3(-.11+.022*_swing,-.37+.07*_swing,-.34-.035*_swing))
	var target := weapon.affine_inverse() * loose
	var wrist := left.interpolate_with(target,release)
	wrist.origin.x -= .07*sin(PI*release)
	return wrist

func stride(phase: float, amount: float, sprint: float, hip: float) -> Transform3D:
	var walk := Transform3D.IDENTITY
	if amount > 0.0:
		var k: float = amount*profile[2]/_weight
		var rise := -cos(2.0*phase-.2)
		var shift := cos(phase+.57)
		# The stock travels in on the leading foot and rolls back over
		# the support wrist on the return. Each footfall has its own depth.
		walk.origin = Vector3(.016*shift, .0065*rise, -.005*rise-.009*sin(phase))*k
		walk.basis = Basis.from_euler(Vector3(.018+.033*cos(phase-.7)+.012*rise,
			.022+.052*sin(phase+.1), .123+.035*sin(phase+.76)) * k)
	if sprint > 0.0:
		var moving := run(phase)
		moving.origin -= PlayerWeapons.HIP_POS
		walk = walk.interpolate_with(moving,sprint)
	return Transform3D.IDENTITY.interpolate_with(walk,hip)

## Only the rendered receiver moves here. An automatic burst inherits
## residual setback but cannot restart a second round or drive the camera.
func fire(strength: float, side: float) -> void:
	var carry := 1.0-smoothstep(.025,.15,_shot_t)
	_recoil = Vector3(clampf(side,-1.0,1.0),clampf(strength,.35,1.4),carry)
	_roll = -.053 if side < 0 else .053
	_shot_t = 0.0

func shot(dt: float, ads: float) -> Transform3D:
	if _shot_t >= .34:
		return Transform3D.IDENTITY
	_shot_t += dt/_weight
	var t := _shot_t
	# A short rearward impulse, a later muzzle peak and a smaller
	# counter-rotation after the stock meets the shoulder.
	var drive := smoothstep(0,.029,t) * (1.0-smoothstep(.035,.139,t))
	var rise := smoothstep(0,.037,t) * (1.0-smoothstep(.04,.11,t))
	var check := smoothstep(.07,.145,t) * (1.0-smoothstep(.145,.254,t))
	var settle := smoothstep(.18,.226,t) * (1.0-smoothstep(.226,.34,t))
	var k := _recoil.y * lerpf(1.0,.25,ads) / _weight
	var back := drive - .146*check + .052*settle + .27*_recoil.z*(1.0-smoothstep(.025,.11,t))
	var pos := Vector3(.003*_recoil.x*drive,.004*(rise-check),.035*back)*k
	var rot := Vector3(.047*rise-.011*check, .021*_recoil.x*(drive-check), _roll*(.56*rise-check))*k
	return Transform3D(Basis.from_euler(rot),pos)

func inspect(f: float) -> Array:
	# Read the upper first. Turn the far side into the light, check the
	# magazine, then drive the support hand forward to find the sights.
	var lift := smoothstep(.008,.15,f) * (1.0-smoothstep(.796,.966,f))
	var sweep := smoothstep(.15,.31,f)
	var flip := smoothstep(.345,.55,f)
	var roll := smoothstep(.312,.524,f)
	var return_turn := smoothstep(.67,.798,f)
	var turn := 4.0*flip*(1.0-flip)
	var catch := smoothstep(.506,.553,f)*(1.0-smoothstep(.553,.642,f))
	var seat := smoothstep(.814,.928,f)*(1.0-smoothstep(.928,1.0,f))
	var cant: float = profile[3]
	var pull: float = profile[4]
	var p := Vector3(-.038,.089,pull*.81).lerp(Vector3(-.11,.112,pull*.63),flip)
	var r := Vector3(.31,.55,-cant).lerp(Vector3(.32,.44,.81*cant),flip)
	if id == "pistol_p9":
		p = Vector3(-.066,.13,pull).lerp(Vector3(-.142,.11,pull),flip)
		r = Vector3(.38,1.08,-cant).lerp(Vector3(.49,-.47,cant),flip)
	r.z = lerpf(-cant,.81*cant,roll)
	p += Vector3(-.04,.017,.022)*sweep*(1.0-flip) + Vector3(-.036,-.048,-.04)*turn
	r += Vector3(-.135,.12,.15)*turn + Vector3(.06,-.083,-.109)*sweep
	r += Vector3(.045,-.01,.12)*catch + Vector3(-.13,-.16,-.41)*return_turn
	p += Vector3(.033,-.026,.018)*return_turn
	return [p*lift + Vector3(.008,-.018,-.031)*seat,r*lift + Vector3(-.075,.02,-.086)*seat]
