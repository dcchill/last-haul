@tool
class_name ArchRules
extends RefCounted
## Connection compatibility and geometric tolerances. Everything that decides whether two
## sockets may meet lives here, so the snapping engine and the validator cannot disagree.
##
## The kinds of socket are DATA: the catalog's `socket_kinds` table (tools/arch/catalog_lib.py)
## names, per kind, which kinds it accepts (`pair`), its layer (structural, architectural or
## decorative), how a made connection is judged (`match`: point, line or face) and which extra
## check applies. A component that needs a new kind of connection adds a row there and needs
## no change to the assembly engine.

const THICKNESS_TOL := 0.06
const HEIGHT_TOL := 0.02
const POSITION_TOL := 0.012
const PLANE_TOL := 0.02
const MIN_OVERLAP := 0.3
## Collision volumes of different parts may overlap by this much before it is a defect.
const INTERSECTION_TOL := 0.02
## A wall standing on a floor or under a ceiling must be covered over this fraction.
const SPAN_TOL := 0.05
## Two surfaces that must be at one level (floor edge to floor edge, wall foot to floor).
const LEVEL_TOL := 0.02

const LAYERS := ["structural", "architectural", "decorative"]

static func kinds() -> Dictionary:
	return ArchCatalog.document().get("socket_kinds", {})

static func has_kind(kind: String) -> bool:
	return kinds().has(kind)

static func kind_info(kind: String) -> Dictionary:
	return kinds().get(kind, {})

static func layer_of(kind: String) -> String:
	return kind_info(kind).get("layer", "structural")

static func pair_of(kind: String) -> Array:
	return kind_info(kind).get("pair", [])

## Whether kind `a` accepts kind `b` (the table is written symmetrically, and checked so).
static func pairs_with(a: String, b: String) -> bool:
	return b in pair_of(a)

## Whether two sockets could ever connect, before any placement: kind, categories, and
## the size they share. Returns {ok, code, msg}.
static func compatible(a: ArchSocket, pa: ArchPart, b: ArchSocket, pb: ArchPart) -> Dictionary:
	if not pairs_with(a.kind, b.kind):
		return _no("kind", "%s socket '%s' does not accept %s socket '%s'" % [a.kind, a.id, b.kind, b.id])
	for pair in [[pa, pb], [pb, pa]]:
		var lim: PackedStringArray = (pair[0] as ArchPart).def.only_categories
		if not lim.is_empty() and not (pair[1] as ArchPart).def.category in lim:
			return _no("category", "%s refuses %s" % [(pair[0] as ArchPart).id(), (pair[1] as ArchPart).category()])
	match String(kind_info(a.kind).get("check", "")):
		"wall_end":
			if absf(a.width - b.width) > THICKNESS_TOL:
				return _no("thickness", "wall thickness %.3f does not meet %.3f" % [a.width, b.width])
			var lower_ok := (a.tags.has("accept_lower") and b.height <= a.height + HEIGHT_TOL) or (b.tags.has("accept_lower") and a.height <= b.height + HEIGHT_TOL)
			if absf(a.height - b.height) > HEIGHT_TOL and not lower_ok:
				return _no("height", "wall height %.2f does not meet %.2f" % [a.height, b.height])
		"trim":
			# The face is the socket of the wall side; the mount is the piece's own.
			var face := a if String(kind_info(a.kind).get("role", "")) == "host" else b
			var trim := b if face == a else a
			if trim.width > face.width + SPAN_TOL:
				return _no("span", "trim run %.2f longer than its wall face %.2f" % [trim.width, face.width])
			if trim.height > 0.0 and face.height > 0.0 and trim.height > face.height + SPAN_TOL:
				return _no("span", "piece %.2f m tall does not fit a face %.2f m tall" % [trim.height, face.height])
		"bearing":
			if absf(a.width - b.width) > 0.6:
				return _no("bearing", "bearing widths %.2f and %.2f differ too much" % [a.width, b.width])
	return {"ok": true, "code": "", "msg": ""}

## Whether two sockets, both in world space, coincide as a made connection. Walls must
## meet end to end on one line; floor and ceiling edges need only share a line and overlap;
## a mounted piece (trim, panel, duct) must lie on its host's face plane.
static func coincident(a: ArchSocket, b: ArchSocket) -> Dictionary:
	if a.normal.dot(b.normal) > -0.99:
		return _no("normals", "normals do not oppose (dot %.2f)" % a.normal.dot(b.normal))
	var gap := a.position - b.position
	var info := kind_info(a.kind)
	match String(info.get("match", "point")):
		"point":
			var tol: float = float(info.get("tol", POSITION_TOL))
			if gap.length() > tol:
				return _no("gap", "sockets %.3f m apart" % gap.length())
		"mount":
			# On the host's face along its length: free along the tangent only.
			gap -= gap.project(a.tangent())
			if gap.length() > float(info.get("tol", 0.06)):
				return _no("gap", "sockets %.3f m apart" % gap.length())
		"face":
			# On the host's face anywhere along it and at any height.
			gap -= gap.project(a.tangent())
			gap.y = 0.0
			if gap.length() > float(info.get("tol", 0.06)):
				return _no("gap", "sockets %.3f m off the face plane" % gap.length())
		"line":
			var tang := a.tangent()
			var across := gap - gap.project(tang)
			across.y = 0.0
			if across.length() > PLANE_TOL:
				return _no("plane", "edges %.3f m off a common line" % across.length())
			var span := _overlap(a, b)
			var need := MIN_OVERLAP if a.kind == b.kind else minf(a.width, b.width) - SPAN_TOL
			if span < need:
				return _no("overlap", "edges overlap %.2f m, need %.2f" % [span, need])
			match String(info.get("level", "")):
				"equal":
					if absf(gap.y) > LEVEL_TOL:
						return _no("level", "surfaces %.3f m apart in height" % absf(gap.y))
	return {"ok": true, "code": "", "msg": ""}

## Length of the shared stretch of two collinear edge sockets.
static func _overlap(a: ArchSocket, b: ArchSocket) -> float:
	var tang := a.tangent()
	var ca := a.position.dot(tang)
	var cb := b.position.dot(tang)
	return minf(ca + a.width * 0.5, cb + b.width * 0.5) - maxf(ca - a.width * 0.5, cb - b.width * 0.5)

static func _no(code: String, msg: String) -> Dictionary:
	return {"ok": false, "code": code, "msg": msg}

## Rows of the table that disagree with themselves: an unknown partner, an asymmetric pair, a
## missing field. Empty when the table is sound.
static func check_table() -> PackedStringArray:
	var errs := PackedStringArray()
	var table := kinds()
	for k: String in table:
		var row: Dictionary = table[k]
		if not String(row.get("layer", "")) in LAYERS:
			errs.append("kind %s has layer '%s'" % [k, row.get("layer", "")])
		if not String(row.get("match", "")) in ["point", "line", "mount", "face"]:
			errs.append("kind %s has match '%s'" % [k, row.get("match", "")])
		for p in row.get("pair", []):
			if not table.has(p):
				errs.append("kind %s pairs with unknown kind %s" % [k, p])
			elif not k in table[p].get("pair", []):
				errs.append("kind %s accepts %s but not the other way round" % [k, p])
	return errs
