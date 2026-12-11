class_name DPMFreeAim
extends RefCounted
## Independent weapon aim inside an elliptical region around the camera, with a physical (spring) weapon.
##
## Three orientations, all (yaw, pitch) in degrees, +x right and +y up, relative to the camera:
##   intended: where the mouse has put the weapon. Moves instantly with input, so input is never delayed.
##   actual:   the physical weapon, a damped spring chasing `intended`. Shots and the viewmodel use this.
##   camera:   `feed` returns what the camera must turn by.
## Inside the soft threshold the weapon takes all of the mouse. Past it the camera takes a growing share of
## the outward motion, all of it at the boundary, so turning is never limited and nothing is clamped abruptly.
## Pure maths with no nodes, so it is deterministic and testable at any frame rate.

const SUBSTEP := 0.004
const MAX_DEVIATION := 6.0  # default; profiles set max_dev

var intended := Vector2.ZERO
var actual := Vector2.ZERO
var velocity := Vector2.ZERO
## The ellipse in force, eased toward `target_limit` so a change of state never snaps.
var limit := Vector2(12.0, 8.0)
var target_limit := Vector2(12.0, 8.0)
var soft := 0.65
## Share of outward motion the camera always takes, so looking around never waits for the weapon to reach its boundary.
var base_share := 0.0
var freq := 9.0
var damping := 0.9
var absorb_rate := 9.0
## Rate the intended offset recentres when not firing (1/s); 0 never recentres.
var autocenter := 0.0
var limit_rate := 10.0
## Fraction of each camera turn the weapon lags behind (heavier guns trail more), and how far it may lag.
var drag := 0.0
var max_dev := MAX_DEVIATION

## Normalised distance to the boundary: 1 is on the ellipse.
func radius(v: Vector2) -> float:
	var l := limit.max(Vector2(0.001, 0.001))
	return sqrt((v.x / l.x) * (v.x / l.x) + (v.y / l.y) * (v.y / l.y))

## Share of outward motion the camera takes: 0 up to the soft threshold, 1 at the boundary.
func camera_share(r: float) -> float:
	var t := clampf((r - soft) / maxf(0.001, 1.0 - soft), 0.0, 1.0)
	return base_share + (1.0 - base_share) * t * t * (3.0 - 2.0 * t)

## Applies one mouse movement (degrees). Returns how far the camera turns.
func feed(delta: Vector2) -> Vector2:
	var cam := Vector2.ZERO
	var l2 := limit * limit
	var g := Vector2(intended.x / l2.x, intended.y / l2.y)
	if delta != Vector2.ZERO:
		# Near the centre the outward direction is the direction of travel itself.
		var gn := g.normalized() if radius(intended) > 0.03 else delta.normalized()
		var out := maxf(0.0, delta.dot(gn))
		cam = gn * out * camera_share(radius(intended))
	intended += delta - cam
	cam += _clip()
	_drag(cam)
	return cam

## The camera turned; a weapon with mass stays behind in the world, then the spring drags it back.
func _drag(cam: Vector2) -> void:
	actual -= cam * drag

## Pulls a weapon that is outside the ellipse back onto it; the excess is the camera's.
func _clip() -> Vector2:
	var r := radius(intended)
	if r <= 1.0:
		return Vector2.ZERO
	var inside := intended / r
	var excess := intended - inside
	intended = inside
	return excess

## Advances the weapon one frame. Returns the camera turn from a shrinking boundary (entering ADS),
## which hands the weapon's offset to the camera instead of snapping it.
func step(dt: float, fired_recently := false) -> Vector2:
	var h := minf(dt, 0.1)
	limit = limit.lerp(target_limit, 1.0 - exp(-limit_rate * h))
	var cam := Vector2.ZERO
	var r := radius(intended)
	if r > 1.0:
		var inside := intended / r
		var share := 1.0 - exp(-absorb_rate * h)
		var take := (intended - inside) * share
		intended -= take
		cam = take
		_drag(cam)
	if autocenter > 0.0 and not fired_recently:
		intended *= exp(-autocenter * h)
	var w := TAU * freq
	var steps := clampi(ceili(h / SUBSTEP), 1, 32)
	var sh := h / steps
	for i in steps:
		velocity += ((intended - actual) * w * w - velocity * 2.0 * damping * w) * sh
		actual += velocity * sh
	# A burst of recoil can flip the muzzle only so far from where the player is aiming.
	var dev := actual - intended
	if dev.length() > max_dev:
		actual = intended + dev.normalized() * max_dev
	return cam

## Adds an angular kick to the physical weapon only (recoil, hits): it never moves the intended aim.
func kick(deg_per_s: Vector2) -> void:
	velocity += deg_per_s

func reset() -> void:
	intended = Vector2.ZERO
	actual = Vector2.ZERO
	velocity = Vector2.ZERO

## Camera roll in degrees from the weapon's sideways velocity, limited and smooth.
func roll_deg(gain: float, max_deg: float) -> float:
	return clampf(-velocity.x * gain, -max_deg, max_deg)
