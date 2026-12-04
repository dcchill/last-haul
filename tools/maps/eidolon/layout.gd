extends RefCounted
## Positions of the Eidolon campus. Edit here (and in specs.gd / underground.gd),
## then rebuild:
##   godot --headless --path . res://tools/maps/eidolon/build.tscn
## Authority: headquarters_plan.png and headquarters_underground_plan.png. Both are
## 1200 px drawings of the same ground, so one scale serves both: world = px * 0.3.
## Metres, x = east, +z = south, surface ground y = 0. Brief:
## docs/development/eidolon/brief.md.

const S := 0.3

static func px(x: float, y: float) -> Vector2:
	return Vector2(x, y) * S

static func line(points: Array) -> Array:
	var out: Array = []
	for i in range(0, points.size(), 2):
		out.append(px(points[i], points[i + 1]))
	return out

## Play bounds. ZoneEidolon.BOUNDS must match.
const BOUNDS := Rect2(0, 0, 360, 360)
## Scenery ground runs this far past the play bounds.
const APRON := 130.0

## The one underground level.
const SUB := -8.0

# ------------------------------------------------------------------ openings in the ground
## The vehicle ramp trench inside the security compound: floor -8 at the west end,
## ground level at the east end.
const TRENCH := Rect2(209.7, 280.95, 46.0, 12.0)
## The stair house on the plan's gold marker; the shaft below it is open to it.
const STAIR_HOUSE := Rect2(290.7, 98.4, 21.3, 12.3)

## The ground inside this rect is the river terrain, which draws and collides itself.
const TERRAIN := Rect2(-130, 174, 262, 316)
const WATER_LEVEL := -0.35
const WATER_DEPTH := 1.35
## The river and wetland, from the plan's blue shape (px).
static func water() -> Array:
	return line([-420, 560, -60, 540, 0, 590, 14, 680, 44, 738, 100, 766, 180, 788, 258, 822,
		292, 862, 308, 900, 372, 936, 408, 974, 424, 1040, 424, 1200, 410, 1420, -80, 1560, -420, 1500])

## Dense forest barriers (px), the plan's dark green. Each runs past the play bounds.
static func forests() -> Array:
	return [
		line([-420, -420, 1620, -420, 1620, 330, 1210, 330, 1150, 250, 1136, 125, 1115, 66, 900, 44, 760, 40,
			722, 108, 640, 130, 540, 134, 430, 150, 340, 128, 298, 60, 150, 68, 0, 70, -420, 80]),
		line([-420, 250, 0, 272, 40, 320, 72, 385, 86, 450, 80, 520, 100, 600, 118, 660, 205, 692, 300, 730,
			382, 800, 450, 852, 500, 900, 524, 985, 525, 1200, 525, 1620, 424, 1620, 424, 1040, 408, 974,
			372, 936, 308, 900, 292, 862, 258, 822, 180, 788, 100, 766, 44, 738, 14, 680, 0, 590, -420, 560]),
		line([1048, 1620, 1050, 960, 1044, 862, 1062, 778, 1100, 726, 1150, 714, 1210, 730, 1620, 720, 1620, 1620]),
	]

# ------------------------------------------------------------------ surface footprints
const HQ_COURT := Rect2(117, 88, 45, 46)
const RD_COURT := Rect2(261, 152, 39, 39)
const GARAGE := Rect2(233, 27, 99, 41)
const BRIDGE := Rect2(199.15, 160.5, 34.7, 6.0)
const BRIDGE_Y := 4.5
## The security compound's fence.
const COMPOUND := Rect2(199, 266, 66, 82)

# ------------------------------------------------------------------ roads
const ROAD_W := 9.0
## [name, width, points in px, continues beyond the bounds]
static func roads() -> Array:
	return [
		["Spine", 9.0, line([826, 276, 826, 330, 816, 352, 790, 366, 748, 368, 724, 374, 713, 392, 713, 732,
			720, 754, 742, 767, 790, 768, 900, 768, 922, 776, 930, 796, 930, 1200, 930, 1420, 960, 1620])],
		["BaySpur", 8.0, line([930, 1107, 858, 1107])],
		["StairSpur", 5.0, line([1004, 280, 1004, 332])],
	]

## Paved areas: [rect in metres, material].
static func paving() -> Array:
	return [
		# the garage apron
		[Rect2(233, 68.4, 97, 19.5), "asphalt"],
		# the security compound's yard and ramp apron
		[Rect2(240, 268.5, 22.6, 72), "concrete"],
		[Rect2(206, 295, 34, 4.4), "concrete"],
		# HQ south forecourt and west service lane
		[Rect2(112, 172, 74, 15), "sidewalk"],
		[Rect2(70, 60, 7.5, 112), "asphalt"],
		[Rect2(77.5, 172, 34.5, 7), "asphalt"],
		[Rect2(186, 176, 23, 7), "asphalt"],
		# R&D loading yard
		[Rect2(262, 219.5, 70, 6.5), "concrete"],
		[Rect2(329, 130, 17, 96), "concrete"],
		[Rect2(219, 219.5, 43, 5.0), "sidewalk"],
	]

# ------------------------------------------------------------------ insertions & extracts
## [id, x, z, yaw]. 0 faces north, -90 east, 180 south.
const INSERTIONS := [
	["treeline", 26.0, 122.0, -90.0],
	["north_gate", 346.0, 90.0, 100.0],
	["south_road", 168.0, 336.0, 20.0],
]
## [id, title, pos, radius, countdown, noise, needs_power]
const EXTRACTS := [
	["quiet_pocket", "Quiet Pocket", Vector3(7, 0, 56), 5.5, 10.0, 30.0, false],
	["rd_east", "East of R&D", Vector3(352, 0, 174), 6.0, 10.0, 45.0, false],
	["road_end", "Road End", Vector3(279, 0, 354), 5.5, 10.0, 40.0, false],
	["sub_lift", "Substructure Lift", Vector3(222.0, -7.94, 203.5), 3.5, 12.0, 55.0, true],
]
## The switchgear in the cooling room.
const SWITCHGEAR := Vector3(176.0, -7.94, 99.5)

# ------------------------------------------------------------------ raid map
const MAP_WATER := Color(0.16, 0.24, 0.26)
const MAP_TREES := Color(0.13, 0.2, 0.12)
const MAP_ROAD := Color(0.42, 0.42, 0.4)
const MAP_PAVING := Color(0.3, 0.31, 0.31)
