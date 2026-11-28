class_name DPMIK
extends RefCounted
## Analytic two-bone IK shared by legs and arms.

## Returns the middle joint for a chain from root toward target, bending toward pole.
## Out-of-reach targets are clamped, so bone lengths never change.
static func solve(root: Vector3, target: Vector3, upper: float, lower: float, pole: Vector3) -> Vector3:
	var to := target - root
	var dist := to.length()
	var dir := to / dist if dist > 0.0001 else Vector3.DOWN
	var reach := clampf(dist, absf(upper - lower) + 0.001, upper + lower - 0.001)
	var along := (upper * upper - lower * lower + reach * reach) / (2.0 * reach)
	var height := sqrt(maxf(upper * upper - along * along, 0.0))
	var bend := pole - dir * pole.dot(dir)
	if bend.length_squared() < 0.0001:
		bend = dir.cross(Vector3.RIGHT)
		if bend.length_squared() < 0.0001:
			bend = dir.cross(Vector3.FORWARD)
	return root + dir * along + bend.normalized() * height

## Where the chain's end actually lands for this target.
static func reach_point(root: Vector3, target: Vector3, upper: float, lower: float) -> Vector3:
	var to := target - root
	var dist := to.length()
	if dist < 0.0001:
		return root + Vector3.DOWN * absf(upper - lower)
	return root + to / dist * clampf(dist, absf(upper - lower) + 0.001, upper + lower - 0.001)
