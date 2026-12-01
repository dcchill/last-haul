extends RefCounted
## All positions and sizes of the Shipping Terminal. Edit here, then rebuild:
##   godot --headless --path . res://tools/maps/terminal/build.tscn
## Plan: docs/development/Terminal Map/MAP_PLAN.md.
##
## Positions are sketch pixels (origin top-left, x = east, y = south) unless a name
## ends in _M (metres). Rectangles are [x1, y1, x2, y2], as in the plan.

const METERS_PER_PIXEL := 0.25
## The sketch pixel that becomes the world origin: the centre of the play bounds.
const ORIGIN := Vector2(925, 800)
## Play bounds. ZoneTerminal.BOUNDS must match: 462.5 x 400 m.
const BOUNDS := [0, 0, 1850, 1600]
## Scenery ground and sea run this far past the play bounds, so no edge is close by.
const APRON := 600

# ------------------------------------------------------------------ ground and water

## Forest grass lies north of this line and port pavement south of it.
const GRASS_SOUTH := 665
## The quay edge, west to east. The first and last points are carried out across the apron.
const COAST := [Vector2(0, 1448), Vector2(837, 1448), Vector2(1150, 1135), Vector2(1850, 1135)]
## Heights in metres. Land is at 0. The quay must be too high to climb from the water
## anywhere but a ladder. The most a swimmer can reach is 0.95 m above the surface (when
## barely deep enough to swim), so keep the water well over 1 m below the quay top.
const WATER_LEVEL_M := -1.6
const SEABED_M := -4.5

## The only ways out of the water: points on the coastline. None go east of the east
## fence, or a swimmer could get round it. Move or add to these freely, then run
## check.tscn.
const LADDERS := [Vector2(180, 1448), Vector2(993.5, 1291.5), Vector2(1300, 1135)]
## How far each ladder reaches below the quay top.
const LADDER_DROP_M := 2.4

const GRASS_MATERIAL := "grass"
const PAVEMENT_MATERIAL := "concrete"
const ROAD_MATERIAL := "asphalt"
const QUAY_MATERIAL := "concrete_dark"
const SEABED_MATERIAL := "dirt"

# ------------------------------------------------------------------ roads

## Straight roads. Where two overlap, the one listed first keeps the surface.
const ROADS := {
	# The plan has x 797 to 1793. It runs on past the crashed cars, across the scenery
	# apron at both ends, so it carries on into the distance.
	"Highway": [-600, 27, 2450, 106],
	# The plan ends this at y 665. It runs on to 684 to pass through the open Customs
	# Gate and meet the port north street.
	"AccessRoad": [1055, 106, 1115, 684],
	"PortNorthStreet": [100, 684, 1850, 737],
	"PortMiddleStreet": [100, 920, 1850, 980],
	"WestCrossStreet": [485, 737, 545, 1365],
	"GateStreet": [1054, 684, 1113, 1060],
	"EastCrossStreet": [1495, 684, 1537, 980],
}
## The south street, the diagonal and the foot of the gate street, as one bent road with
## rounded corners: the centre line, west to east.
const SOUTH_LOOP := [Vector2(100, 1365), Vector2(795, 1365), Vector2(1083.5, 1067), Vector2(1083.5, 1030)]
const SOUTH_LOOP_WIDTH := 59.5
## Road surfaces sit this far above the ground, and paint above the roads.
const ROAD_M := 0.012
const PAINT_M := 0.018
const LINE_WIDTH_M := 0.2
const DASH_M := 3.0
const GAP_M := 3.0
## Dashed lines: [material, from, to]. The highway has four lanes.
const LINES := [
	["road_line", Vector2(-600, 66.5), Vector2(2450, 66.5)],
	["paint_white", Vector2(-600, 46.75), Vector2(2450, 46.75)],
	["paint_white", Vector2(-600, 86.25), Vector2(2450, 86.25)],
	["road_line", Vector2(1085, 110), Vector2(1085, 660)],
]

# ------------------------------------------------------------------ barriers

## No barrier is lower than this. A standing player climbs 2.05 m and a jump adds about
## 0.86 m, so keep a wide margin. check.tscn tests every barrier against it.
const BARRIER_MIN_M := 4.0

## Chainlink fences: [name, from, to]. The north fence starts at the train (see
## train_x_at) rather than the plan's x 100, which would leave a gap beside it. The east
## fence runs from the north fence to y 1154, where the east boat's near side will be,
## not the plan's 1142.
const FENCE_HEIGHT_M := 4.0
const NORTH_FENCE_Y := 675.0
const GATE_WEST_X := 1029.0
const GATE_EAST_X := 1146.0
const BOUNDS_EAST_X := 1854.0
const EAST_FENCE_X := 1487.5
const EAST_FENCE_SOUTH := 1154.0
## Long fences are built in runs no longer than this, because a fence stops being drawn
## when the middle of its run is far away.
const FENCE_RUN_M := 30.0

## Customs Gate, open. Posts either side of the access road and a beam over it.
const GATE_POSTS := [[1029, 659, 1055, 687], [1115, 659, 1146, 687]]
const GATE_HEIGHT_M := 5.0
const GATE_BEAM := [1029, 665, 1146, 681]
const GATE_BEAM_M := 1.0
const GATE_POST_MATERIAL := "concrete_panel"
const GATE_BEAM_MATERIAL := "metal_olive"

## The crashed train's centre line, north to south. The plan ends it at (72, 1397); the
## last point carries it past the quay so there is no walking round it.
const TRAIN := [Vector2(102, 437), Vector2(73, 860), Vector2(95, 1160), Vector2(72, 1397), Vector2(70, 1478)]
const TRAIN_WIDTH_M := 3.2
const TRAIN_HEIGHT_M := 4.5
const TRAIN_CAR_M := 16.0
## Cars are joined by narrower blocks, so there is no way between them.
const COUPLER_M := 1.2
const COUPLER_WIDTH_M := 1.6
const TRAIN_MATERIAL := "rust"
## The freight cars take these in turn, so the train does not read as one slab.
const TRAIN_MATERIALS := ["rust", "metal_olive", "rust", "metal_blue", "metal_grey", "rust"]
const COUPLER_MATERIAL := "steel_dark"

## Pile-ups across the highway: the plan's diagonals, carried out to both highway edges.
const CAR_ROWS := {
	"CarsWest": [Vector2(880.6, 27), Vector2(825.3, 106)],
	"CarsEast": [Vector2(1706, 27), Vector2(1736, 106)],
}
const CAR_ROW_HEIGHT_M := 4.0
const CAR_ROW_WIDTH_M := 2.2
const CAR_LENGTH_M := 4.4
## Each row runs this far into the trees at both ends, closing the corners.
const CAR_OVERSHOOT_M := 1.2
const CAR_MATERIALS := ["metal_grey", "rust", "metal_blue", "metal_olive"]

## The tree border: placeholder slabs filling the sketch's dark green, traced from it.
const TREE_HEIGHT_M := 5.0
const TREE_THICK_M := 1.0
const TREE_MATERIAL := "vegetation_dark"
## The edges the player meets, each in the direction that has the trees on its LEFT
## (seen from above). The collision is built outward from these lines.
const TREE_EDGES := {
	# From the north fence up the west side to the highway's south edge.
	"West": [Vector2(203, 678), Vector2(203, 665), Vector2(180, 634), Vector2(133, 529), Vector2(130, 420),
		Vector2(156, 342), Vector2(203, 302), Vector2(226, 294), Vector2(275, 297), Vector2(313, 312),
		Vector2(349, 338), Vector2(394, 391), Vector2(420, 476), Vector2(460, 549), Vector2(492, 538),
		Vector2(638, 533), Vector2(681, 526), Vector2(722, 490), Vector2(751, 446), Vector2(753, 389),
		Vector2(767, 366), Vector2(844, 297), Vector2(897, 290), Vector2(924, 276), Vector2(971, 191),
		Vector2(998, 106)],
	"HighwaySouthWest": [Vector2(998, 106), Vector2(825.3, 106)],
	"HighwayNorth": [Vector2(880.6, 27), Vector2(1706, 27)],
	"HighwaySouthEast": [Vector2(1736, 106), Vector2(1620, 106)],
	# From the highway round the eastern bay to the east edge of the map.
	"East": [Vector2(1620, 106), Vector2(1640, 219), Vector2(1640, 270), Vector2(1618, 335), Vector2(1585, 367),
		Vector2(1531, 396), Vector2(1440, 394), Vector2(1409, 402), Vector2(1398, 432), Vector2(1362, 459),
		Vector2(1328, 501), Vector2(1319, 525), Vector2(1325, 548), Vector2(1575, 548), Vector2(1604, 525),
		Vector2(1708, 465), Vector2(1738, 456), Vector2(1763, 456), Vector2(1790, 440), Vector2(1856, 438)],
}
## The outer side of each slab. Each band is the named edges followed by these points.
const TREE_BANDS := {
	"West": {"edges": ["West", "HighwaySouthWest"], "outer": [Vector2(825.3, 118), Vector2(859, 127),
		Vector2(803, 149), Vector2(747, 199), Vector2(701, 262), Vector2(669, 325), Vector2(633, 378),
		Vector2(593, 418), Vector2(530, 462), Vector2(487, 456), Vector2(470, 434), Vector2(461, 399),
		Vector2(455, 296), Vector2(447, 264), Vector2(430, 224), Vector2(409, 194), Vector2(339, 160),
		Vector2(251, 137), Vector2(159, 136), Vector2(126, 151), Vector2(100, 182), Vector2(100, 670)]},
	"North": {"edges": ["HighwayNorth"], "outer": [Vector2(1664, 0), Vector2(878, 0)]},
	"East": {"edges": ["HighwaySouthEast", "East"], "outer": [Vector2(1856, 375), Vector2(1805, 397),
		Vector2(1684, 407), Vector2(1666, 417), Vector2(1631, 459), Vector2(1581, 482), Vector2(1478, 496),
		Vector2(1445, 492), Vector2(1449, 478), Vector2(1464, 468), Vector2(1522, 456), Vector2(1575, 454),
		Vector2(1615, 443), Vector2(1641, 419), Vector2(1670, 356), Vector2(1734, 195)]},
}

## The invisible wall just outside the play bounds, from below the seabed to above the
## navigation bake, so no navmesh forms on top of it.
const WALL_TOP_M := 20.0
const WALL_THICK_M := 1.0

## Raid map colours.
const MAP_TREES := Color(0.1, 0.19, 0.11, 0.85)
const MAP_FENCE := Color(0.62, 0.62, 0.58, 0.9)
const MAP_TRAIN := Color(0.45, 0.62, 0.66, 0.95)
const MAP_CARS := Color(0.5, 0.3, 0.42, 0.95)
const MAP_BASE := Color(0.5, 0.25, 0.2, 0.55)
## The raid map's highway stops at the pile-ups: x of its two ends.
const MAP_HIGHWAY_X := [853.0, 1721.0]
## Half the gap left in a raid map street where the east fence crosses it.
const MAP_FENCE_GAP := 4.0

## The train's centre line as a smooth curve through TRAIN, in sketch pixels.
static func train_curve(per_span := 24) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in TRAIN.size() - 1:
		var a: Vector2 = TRAIN[i]
		var b: Vector2 = TRAIN[i + 1]
		var before: Vector2 = TRAIN[i - 1] if i > 0 else a * 2.0 - b
		var after: Vector2 = TRAIN[i + 2] if i + 2 < TRAIN.size() else b * 2.0 - a
		for k in per_span:
			out.append(a.cubic_interpolate(b, before, after, float(k) / per_span))
	out.append(TRAIN[-1])
	return out

## The x of the train's centre line at sketch height y.
static func train_x_at(y: float) -> float:
	var curve := train_curve()
	for i in curve.size() - 1:
		if y >= curve[i].y and y <= curve[i + 1].y:
			return lerpf(curve[i].x, curve[i + 1].x, inverse_lerp(curve[i].y, curve[i + 1].y, y))
	return curve[0].x if y < curve[0].y else curve[-1].x

## Every fence as [name, from, to], in sketch pixels.
static func fences() -> Array:
	return [
		["NorthWest", Vector2(train_x_at(NORTH_FENCE_Y), NORTH_FENCE_Y), Vector2(GATE_WEST_X + 2.0, NORTH_FENCE_Y)],
		["NorthEast", Vector2(GATE_EAST_X - 2.0, NORTH_FENCE_Y), Vector2(BOUNDS_EAST_X, NORTH_FENCE_Y)],
		["East", Vector2(EAST_FENCE_X, NORTH_FENCE_Y), Vector2(EAST_FENCE_X, EAST_FENCE_SOUTH)],
	]

# ------------------------------------------------------------------ stage 3: buildings, containers, boats

## Plan rectangles of the enterable buildings; each is built from its floor plan in
## specs.gd and centred on its rectangle, long axis east-west.
const BUILDINGS := {
	"warehouse_a": [564, 764, 1039, 894],
	"warehouse_b": [1120, 758, 1468, 899],
}

## The Collector's compound: a wall of stacked containers round a courtyard, centred on
## this plan rectangle. The sheds inside are BASE_BUILDINGS, placed by their offset from its
## centre in metres (x east, y south).
const BASE := [132, 1021, 387, 1191]
const BASE_SIZE_M := Vector2(62, 42)
const BASE_BUILDINGS := {
	"collector_lair": Vector2(13, -12),
	"collector_barracks": Vector2(-16, 4),
	"collector_shop": Vector2(14, 10),
}
## The container left out of each wall to make its gate, counted from the west or north end.
const BASE_GATES := {"N": 4, "S": 7, "E": 3, "W": 1}

## Container stacks. [name, rect, rows run along X?]. Rows come in touching pairs with a
## walking aisle between pairs, and a cross aisle every few containers.
const CONTAINER_BLOCKS := {
	"Containers1": [[120, 765, 465, 893], true],
	"Containers2": [[141, 1227, 384, 1303], true],
	"Containers3Bar": [[585, 1018, 972, 1090], true],
	"Containers3Stem": [[593, 1090, 754, 1308], false],
}
const CONTAINER_LENGTH_M := 6.06
const CONTAINER_WIDTH_M := 2.44
const CONTAINER_HEIGHT_M := 2.6
## Space between the two rows of a pair, and between pairs.
const CONTAINER_PAIR_GAP_M := 0.22
const CONTAINER_AISLE_M := 2.6
## A cross aisle after this many containers in a row, and its width.
const CONTAINER_RUN := 3
const CONTAINER_CROSS_M := 3.0
## A single container is 2.6 m: a player can climb onto one. Anything this close to a
## barrier or the quay edge is stacked at least two high, so there is no stepping stone.
const CONTAINER_NEAR_BARRIER_M := 14.0
## Only variants that keep the 2.44 x 2.6 x 6.06 m box: "alt" and "dent" change its size, so
## stacks would float or overlap. Colour comes from remapping the material.
const CONTAINER_VARIANTS := ["shipping_container", "shipping_container#rust", "shipping_container#mat_metal_olive",
	"shipping_container#mat_metal_blue,rust", "shipping_container#mat_metal_red", "shipping_container#mat_metal_grey,rust"]

## The boats are stadium shapes in the water: [name, rect]. The deck is DECK_M above the quay.
const BOATS := {
	"SouthBoat": [293, 1459, 870, 1558],
	"EastBoat": [1166, 1154, 1808, 1253],
}
const DECK_M := 1.2
const HULL_BOTTOM_M := -2.2
const HULL_MATERIAL := "rust"
const DECK_MATERIAL := "metal_grey"
const RAIL_HEIGHT_M := 1.1
## Ramps from the quay to a deck, each [boat, x, quay y]. They run south from the quay.
const RAMPS := {
	"SouthRamp": ["SouthBoat", 515.0],
	"EastRamp": ["EastBoat", 1400.0],
}
const RAMP_WIDTH_M := 3.6
## How far the ramp starts inland of the coastline, and how far it reaches onto the deck.
const RAMP_LAND_M := 4.5
const RAMP_DECK_M := 1.0
## The east boat has a tall wall along its north edge, round the east end, from this x
## east, so nobody can jump from the deck to the quay east of the east fence. It is taller
## than any cargo stacked on the deck, so cargo is no way over it.
const EAST_WALL_X := 1450.0
const EAST_WALL_H := 6.0
const HELIPAD := Vector2(1735, 1205)
const HELIPAD_RADIUS_M := 7.0

# ------------------------------------------------------------------ stage 4: insertions and extracts

## [id, sketch pixel, yaw degrees (0 north, 90 west, 180 south, -90 east), on the deck?].
const INSERTIONS := [
	["highway", Vector2(1560, 76), 90.0, false],
	["south_boat", Vector2(690, 1510), 0.0, true],
	["forest", Vector2(330, 520), -135.0, false],
]
## [id, title, beacon pixel, zone radius m, countdown s, noise m, on the deck?].
const EXTRACTS := [
	["highway_west", "Highway Roadblock", Vector2(903, 64), 7.0, 12.0, 45.0, false],
	["west_gate", "West Gate", Vector2(115, 953), 6.0, 12.0, 45.0, false],
	["helipad", "Port Helipad", Vector2(1735, 1205), 7.0, 20.0, 80.0, true],
]

# ------------------------------------------------------------------ player

## Where the player starts until stage 4 adds real insertions: on the access road in the
## forest, facing south toward the gate.
const DEV_SPAWN := Vector2(1085, 600)
const DEV_SPAWN_YAW := 180.0

## Raid map tints.
const MAP_SEA := Color(0.17, 0.25, 0.27)
const MAP_FOREST := Color(0.3, 0.42, 0.28, 0.2)
const MAP_PORT := Color(0.55, 0.55, 0.52, 0.16)

# ------------------------------------------------------------------ conversion

## Sketch pixel to world (x, z) in metres.
static func w(p: Vector2) -> Vector2:
	return (p - ORIGIN) * METERS_PER_PIXEL

static func w3(p: Vector2, y := 0.0) -> Vector3:
	var q := w(p)
	return Vector3(q.x, y, q.y)

## A plan rectangle [x1, y1, x2, y2] as a world rect.
static func rect(r: Array) -> Rect2:
	var a := w(Vector2(r[0], r[1]))
	return Rect2(a, w(Vector2(r[2], r[3])) - a)

## The coastline in sketch pixels, carried out to both edges of the apron.
static func coast() -> Array:
	var out: Array = [Vector2(BOUNDS[0] - APRON, COAST[0].y)]
	out.append_array(COAST)
	out.append(Vector2(BOUNDS[2] + APRON, COAST[-1].y))
	return out
