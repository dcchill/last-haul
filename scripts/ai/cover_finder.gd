class_name CoverFinder
extends RefCounted
## Finds and scores cover spots around a scav. Pure logic: it reads physics and navigation
## through a passed-in World3D, holds no presentation, and takes its randomness in as a
## RandomNumberGenerator, so a host can own the simulation later.
##
## A search is incremental: CoverFinder.start builds a CoverSearch that evaluates a few
## candidate points per physics tick, and a static budget caps how many searches and
## candidates run across every scav in one physics frame.

const Routes := preload("res://scripts/raid/raid_routes.gd")

enum Kind { NONE, LOW, TALL }

## Rings of candidate points around the scav, in metres.
const MIN_RING := 2.0
const MAX_RING := 11.0
const RING_STEP := 1.5
## A navmesh snap further than this from the raw point is rejected.
const SNAP_MAX := 1.6
## A path must end within this of the point for it to count as reachable.
const REACH_END := 1.0
## Side step for a tall-cover firing line, in metres.
const PEEK_MIN := 0.8
const PEEK_MAX := 1.2
## A collider at or below this pen_resist is concealment (bullets pass), not cover.
const CONCEAL_PEN := 20.0
## World and doors: the layers a cover ray tests.
const MASK := 1 | (1 << 6)
## Ray heights, before body_scale: crouched, torso, standing eye.
const RAY_HEIGHTS := [0.6, 1.0, 1.5]

## Per-frame budget shared by every search.
const MAX_SEARCHES_PER_FRAME := 2
const MAX_CANDIDATES_PER_FRAME := 6

static var _budget_frame := -1
static var _searches := 0
static var _candidates := 0

## Builds a search around `origin`, or returns null when this frame's search budget is spent.
static func start(world: World3D, origin: Vector3, threat_eye: Vector3, body_scale: float, exclude: Array, taken: Callable, rng: RandomNumberGenerator, routes: Routes = Routes.new()) -> CoverSearch:
	if not can_start_search():
		return null
	spend_search()
	var search := CoverSearch.new()
	search.world = world
	search.routes = routes
	search.origin = origin
	search.threat_eye = threat_eye
	search.body_scale = body_scale
	search.exclude = exclude
	search.taken = taken
	search.rng = rng
	search.points = _ring_points(origin, rng)
	return search

## Whether a ray from the threat's eye to a point is stopped by solid cover. Concealment
## (a low pen_resist collider, such as a fence) is looked through, not counted as cover.
static func blocked(world: World3D, from: Vector3, to: Vector3, exclude: Array) -> bool:
	var space := world.direct_space_state
	var dir := to - from
	var cur := from
	var excl := exclude.duplicate()
	var guard := 0
	while guard < 4:
		guard += 1
		var q := PhysicsRayQueryParameters3D.create(cur, to, MASK)
		q.exclude = excl
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			return false
		var col: Object = hit.collider
		var resist := 9999.0
		if col != null and col.has_meta("pen_resist"):
			resist = float(col.get_meta("pen_resist"))
		if resist <= CONCEAL_PEN:
			excl.append(hit.rid)
			var at: Vector3 = hit.position
			cur = at + dir.normalized() * 0.03
			continue
		return true
	return false

## Classifies one point: LOW when crouched is hidden but standing is clear, TALL when every
## height is blocked and a side step gives a firing line. Returns {} for no cover.
static func evaluate(world: World3D, threat_eye: Vector3, p: Vector3, body_scale: float, exclude: Array, rng: RandomNumberGenerator, routes: Routes = Routes.new()) -> Dictionary:
	var s := body_scale
	var b0 := blocked(world, threat_eye, p + Vector3.UP * (RAY_HEIGHTS[0] * s), exclude)
	var b1 := blocked(world, threat_eye, p + Vector3.UP * (RAY_HEIGHTS[1] * s), exclude)
	var b2 := blocked(world, threat_eye, p + Vector3.UP * (RAY_HEIGHTS[2] * s), exclude)
	if b0 and b1 and b2:
		var peek := side_step(world, threat_eye, p, s, exclude, rng, routes)
		if peek == Vector3.INF:
			return {}
		return {"kind": Kind.TALL, "peek": peek}
	if b0 and b1 and not b2:
		return {"kind": Kind.LOW, "peek": p}
	return {}

## A point about 0.8-1.2 m to one side of `p`, on the navmesh, with a clear firing line.
static func side_step(world: World3D, threat_eye: Vector3, p: Vector3, s: float, exclude: Array, rng: RandomNumberGenerator, routes: Routes = Routes.new()) -> Vector3:
	var flat := p - threat_eye
	flat.y = 0.0
	if flat.length() < 0.01:
		return Vector3.INF
	var side := flat.normalized().cross(Vector3.UP).normalized()
	var dist := rng.randf_range(PEEK_MIN, PEEK_MAX)
	var first := side
	var second := -side
	if rng.randf() < 0.5:
		first = -side
		second = side
	var map := world.navigation_map
	for dir in [first, second]:
		var raw: Vector3 = p + dir * dist
		var q := routes.closest(map, raw)
		if q.distance_to(raw) > SNAP_MAX:
			continue
		if blocked(world, q + Vector3.UP * (1.5 * s), threat_eye, exclude):
			continue
		return q
	return Vector3.INF

## Higher is better: protection, a short path, a good firing angle, not moving closer, spacing.
static func score(kind: int, p: Vector3, peek: Vector3, threat_eye: Vector3, origin: Vector3, path: PackedVector3Array) -> float:
	var s := 0.0
	if kind == Kind.TALL:
		s += 1.0
	elif kind == Kind.LOW:
		s += 0.65
	var plen := 0.0
	for i in range(1, path.size()):
		plen += path[i].distance_to(path[i - 1])
	s += (1.0 - clampf(plen / MAX_RING, 0.0, 1.0)) * 0.6
	var now := Vector2(origin.x - threat_eye.x, origin.z - threat_eye.z).length()
	var then := Vector2(p.x - threat_eye.x, p.z - threat_eye.z).length()
	var closer := clampf((now - then) / 4.0, -1.0, 1.0)
	s -= maxf(0.0, closer) * 0.8
	var to_t := threat_eye - p
	to_t.y = 0.0
	var to_p := peek - p
	to_p.y = 0.0
	if to_t.length() > 0.01 and to_p.length() > 0.01:
		s += (1.0 - absf(to_t.normalized().dot(to_p.normalized()))) * 0.3
	return s

static func can_start_search() -> bool:
	_reset_budget()
	return _searches < MAX_SEARCHES_PER_FRAME

static func spend_search() -> void:
	_reset_budget()
	_searches += 1

## Takes up to `want` candidate slots from this frame's shared budget, returning how many.
static func take_candidates(want: int) -> int:
	_reset_budget()
	var used := mini(want, maxi(0, MAX_CANDIDATES_PER_FRAME - _candidates))
	_candidates += used
	return used

static func _reset_budget() -> void:
	var f := Engine.get_physics_frames()
	if f != _budget_frame:
		_budget_frame = f
		_searches = 0
		_candidates = 0

static func _ring_points(origin: Vector3, rng: RandomNumberGenerator) -> Array:
	var pts: Array = []
	var rings := int((MAX_RING - MIN_RING) / RING_STEP) + 1
	for r in rings:
		var radius := MIN_RING + RING_STEP * float(r)
		var count := maxi(6, int(TAU * radius / 2.0))
		for k in count:
			var ang := TAU * float(k) / float(count) + rng.randf_range(-0.08, 0.08)
			pts.append(origin + Vector3(cos(ang) * radius, 0.0, sin(ang) * radius))
	for a in range(pts.size() - 1, 0, -1):
		var b := rng.randi_range(0, a)
		var tmp: Variant = pts[a]
		pts[a] = pts[b]
		pts[b] = tmp
	return pts

## One incremental search. Call tick() each physics frame; it evaluates a few candidates and
## sets done when finished. best holds the winning spot, its kind and (for tall) the peek.
class CoverSearch extends RefCounted:
	var world: World3D
	var routes: Routes
	var origin := Vector3.ZERO
	var threat_eye := Vector3.ZERO
	var body_scale := 1.0
	var exclude: Array = []
	var taken := Callable()
	var rng: RandomNumberGenerator
	var points: Array = []
	var i := 0
	var best: Dictionary = {}
	var done := false

	func tick() -> void:
		if done:
			return
		var budget := CoverFinder.take_candidates(CoverFinder.MAX_CANDIDATES_PER_FRAME)
		if budget <= 0:
			return
		var end := mini(i + budget, points.size())
		while i < end:
			_evaluate(points[i])
			i += 1
		if i >= points.size():
			done = true

	func _evaluate(raw: Vector3) -> void:
		var map := world.navigation_map
		var p := routes.closest(map, raw)
		if p.distance_to(raw) > CoverFinder.SNAP_MAX:
			return
		var from := routes.closest(map, origin)
		var path := routes.path_on_mesh(map, from, p)
		if path.is_empty() or path[path.size() - 1].distance_to(p) > CoverFinder.REACH_END:
			return
		if taken.is_valid() and bool(taken.call(p)):
			return
		var res := CoverFinder.evaluate(world, threat_eye, p, body_scale, exclude, rng, routes)
		if res.is_empty():
			return
		var kind: int = res.get("kind", CoverFinder.Kind.NONE)
		var peek: Vector3 = res.get("peek", p)
		var sc := CoverFinder.score(kind, p, peek, threat_eye, origin, path)
		if best.is_empty() or sc > float(best.get("score", -1.0)):
			best = {"pos": p, "kind": kind, "peek": peek, "score": sc}