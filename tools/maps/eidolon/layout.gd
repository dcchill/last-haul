extends RefCounted
## All positions and sizes of the Eidolon campus. Edit here, then rebuild:
##   godot --headless --path . res://tools/maps/eidolon/build.tscn
## Authority: docs/development/eidolon/headquarters_layout.md, converted from the
## two plan images. Metres, x = east, +z = south, ground y = 0. Rectangles are
## [x1, z1, x2, z2] in world axes.

## Play bounds. ZoneEidolon.BOUNDS must match: 520 x 470 m.
const BOUNDS := [0.0, 0.0, 520.0, 470.0]
## Scenery ground runs this far past the play bounds.
const APRON := 80.0

# ------------------------------------------------------------------ heights
const SUB_FLOOR := -7.0
## Water surfaces sit below ground; the bed is BED_M.
const POND_DEPTH := 1.0
const POND_BED := -1.0
const POND_SURFACE := -0.35

# ------------------------------------------------------------------ POIs (surface)
const HQ := [110.0, 71.0, 279.0, 239.0]
const GARAGE := [350.0, 36.0, 470.0, 95.0]
const RD := [338.0, 174.0, 470.0, 305.0]
const SECURITY_OPS := [296.0, 380.0, 386.0, 458.0]
## Where the garage stair shaft descends (garage SW corner, over the stair entry room).
const STAIR_SHAFT := Vector2(353.0, 86.0)
## The road ramp: descends from the surface apron at RAMP_TOP to the depot's south
## door (deviation from the plan's ramp-bay position, documented in
## headquarters_layout.md — the bay keeps the road and the road-end extract).
## The foot aligns with the depot's south door (x = 57).
const RAMP_TOP := Vector2(57.0, 330.0)
const RAMP_FOOT := Vector2(57.0, 272.0)
const RAMP_WIDTH := 6.0
## The open stair pit east of the garage, over the substructure shaft tunnel.
const GARAGE_PIT := Rect2(330, 80, 26, 24)

## Skybridge: roof-to-roof walkway between HQ and R&D, over the road.
const BRIDGE_Y := 6.6
const BRIDGE := [279.0, 220.0, 338.0, 236.0]
## Roof stair towers (custom, outside the shell): [name, pos].
const TOWERS := [["hq_tower", Vector2(273.0, 232.0)], ["rd_tower", Vector2(344.0, 298.0)]]

# ------------------------------------------------------------------ roads
## Centre lines, west to east / north to south, drawn at ROAD_WIDTH.
const ROADS := [
	# garage south, past the skybridge junction, dog-leg west, south to the ramp bay
	[Vector2(365, 95), Vector2(330, 200), Vector2(318, 228), Vector2(310, 300), Vector2(283, 313), Vector2(288, 380), Vector2(318, 420)],
	# spur: ramp bay south to the road-end extract
	[Vector2(318, 420), Vector2(360, 448), Vector2(395, 462)],
	# west service track to the quiet-pocket extract and the depot ramp
	[Vector2(110, 239), Vector2(60, 220), Vector2(20, 160), Vector2(8, 118)],
	# depot ramp spur: from the main road's south dog-leg west to the ramp head
	[Vector2(283, 313), Vector2(180, 340), Vector2(57, 330)],
]
const ROAD_WIDTH := 7.0
const ROAD_M := 0.012

# ------------------------------------------------------------------ water
## Pond basins: [x1, z1, x2, z2]. The south-west pond stops short of z 330 so the
## depot ramp stands on land.
const PONDS := [
	[0.0, 340.0, 220.0, 470.0],
	[455.0, 0.0, 520.0, 60.0],
	[0.0, 95.0, 14.0, 132.0],
]

# ------------------------------------------------------------------ tree barrier
## The dense ring runs this far inside the bounds.
const TREE_BAND := 16.0
const TREE_HEIGHT := 9.0
const TREE_THICK := 5.0

# ------------------------------------------------------------------ substructure
## ONE level at SUB_FLOOR. The sub building sits at the world origin: its spec
## room coordinates ARE world coordinates (x 30..348, z 55..265).
## The underground lift extract, by the AI core's south hall.
const SUB_LIFT := Vector3(210.0, -6.9, 195.0)
## Switchgear position in the cooling room.
const SUB_SWITCHGEAR := Vector3(120.0, -6.9, 78.0)

# ------------------------------------------------------------------ insertions & extracts
## [id, pos, yaw]. 0 faces north, -90 east, 180 south.
const INSERTIONS := [
	["treeline", Vector2(30, 250), -90.0],
	["north_gate", Vector2(430, 28), 158.0],
	["south_road", Vector2(255, 452), 12.0],
]
## [id, title, pos, radius, countdown, noise, needs_power]
const EXTRACTS := [
	["quiet_pocket", "Quiet Pocket", Vector3(8, 0, 110), 6.0, 10.0, 40.0, false],
	["rd_east", "East of R&D", Vector3(508, 0, 250), 6.0, 10.0, 40.0, false],
	["road_end", "Road End", Vector3(395, 0, 462), 6.0, 10.0, 40.0, false],
	["sub_lift", "Substructure Lift", SUB_LIFT, 5.0, 12.0, 55.0, true],
]

# ------------------------------------------------------------------ raid map
const MAP_WATER := Color(0.16, 0.24, 0.26)
const MAP_TREES := Color(0.13, 0.2, 0.12)
const MAP_ROAD := Color(0.42, 0.42, 0.4)
