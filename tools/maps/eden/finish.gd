extends RefCounted
## Phase 4 of the campus: its PBR finishes and its lighting. Wall linings, floor and ceiling
## materials per room, kit light fittings with their lamps, reflection probes and the grime
## the weather and the leaks left. Drawing only, apart from the bollards.

const Gen := preload("res://tools/maps/everglades/gen.gd")

## Legacy keys the shells are drawn with -> the library. "concrete_in" and "panel_in" are
## concrete that stayed dry, so it has no rain streaks.
const RENAME := {
	"concrete": "pbr_concrete@weathered", "concrete_panel": "pbr_concrete_light@weathered",
	"concrete_dark": "pbr_concrete_dark@abandoned", "concrete_white": "pbr_concrete_light@aged",
	"concrete_in": "pbr_concrete@aged", "panel_in": "pbr_concrete_light@aged",
	"metal_black": "pbr_metal_painted_black@weathered", "metal_grey": "pbr_metal_painted_grey@aged",
	"metal_blue": "pbr_metal_painted_blue@weathered", "rust": "pbr_steel_dark@rusted",
	"glass_dirty": "pbr_glass_smoked@dirty", "roof_felt": "pbr_asphalt_dark@aged", "dirt": "pbr_soil_dark",
	"brick": "pbr_brick_red@weathered", "brick_pale": "pbr_brick_repair@dirty",
	"wood": "pbr_wood_oak@weathered", "wood_dark": "pbr_wood_dark@weathered", "plywood": "pbr_wood_pine@aged",
	"asphalt": "pbr_asphalt_worn@weathered", "sidewalk": "pbr_concrete_light@dirty",
	"paint_white": "pbr_plastic_white@dirty", "road_line": "pbr_plastic_yellow@dirty",
	"mattress": "pbr_fabric_tan@dirty", "panel_mauve": "pbr_drywall_grey@aged",
}
## The palm house kept clearer glass than the offices.
const GLASSHOUSE := {"glass_dirty": "pbr_glass_green@dirty"}

## upper/lower: wall keys, split at `dado` metres. light: emissive of a live fitting and the
## lamp's colour and energy. live: share of fittings still burning. mood: ZoneGrade override.
const FINISHES := {
	"lab": {"upper": "pbr_drywall_white@abandoned", "lower": "pbr_tile_white@dirty", "dado": 1.6, "floor": "pbr_tile_grey@aged",
		"ceiling": "pbr_drywall_white@aged", "glow": "light_cool", "color": Color(0.86, 0.97, 0.92), "energy": 1.5, "live": 0.55, "mood": "clinical"},
	"clinic": {"upper": "pbr_drywall_green@abandoned", "lower": "pbr_tile_teal@dirty", "dado": 2.1, "floor": "pbr_tile_cream@aged",
		"ceiling": "pbr_drywall_white@aged", "glow": "light_cool", "color": Color(0.86, 0.97, 0.92), "energy": 1.4, "live": 0.45, "mood": "clinical"},
	"office": {"upper": "pbr_drywall_cream@abandoned", "lower": "", "dado": 0.0, "floor": "pbr_fabric_blue@aged",
		"ceiling": "pbr_drywall_white@aged", "glow": "light_office", "color": Color(1.0, 0.93, 0.82), "energy": 1.4, "live": 0.4, "mood": ""},
	"director": {"upper": "pbr_drywall_cream@abandoned", "lower": "pbr_wood_dark@aged", "dado": 1.2, "floor": "pbr_fabric_red@aged",
		"ceiling": "pbr_drywall_white@aged", "glow": "light_warm", "color": Color(1.0, 0.80, 0.55), "energy": 1.3, "live": 0.35, "mood": ""},
	"tech": {"upper": "pbr_drywall_grey@abandoned", "lower": "", "dado": 0.0, "floor": "pbr_plastic_grey@aged",
		"ceiling": "pbr_concrete@aged", "glow": "light_cool", "color": Color(0.86, 0.97, 0.92), "energy": 1.5, "live": 0.55, "mood": ""},
	"corridor": {"upper": "pbr_drywall_white@abandoned", "lower": "pbr_metal_painted_green@dirty", "dado": 1.15, "floor": "pbr_plastic_beige@aged",
		"ceiling": "pbr_concrete@aged", "glow": "light_panel", "color": Color(0.96, 0.95, 0.88), "energy": 1.3, "live": 0.6, "mood": ""},
	"hall": {"upper": "pbr_concrete_light@aged", "lower": "", "dado": 0.0, "floor": "pbr_tile_grey@aged",
		"ceiling": "pbr_concrete_light@aged", "glow": "light_panel", "color": Color(0.96, 0.95, 0.88), "energy": 1.8, "live": 0.5, "mood": ""},
	"public": {"upper": "pbr_drywall_cream@abandoned", "lower": "pbr_wood_oak@abandoned", "dado": 1.1, "floor": "pbr_wood_oak@aged",
		"ceiling": "pbr_drywall_white@aged", "glow": "light_office", "color": Color(1.0, 0.93, 0.82), "energy": 1.7, "live": 0.55, "mood": ""},
	"kids": {"upper": "pbr_drywall_blue@abandoned", "lower": "pbr_drywall_mauve@abandoned", "dado": 1.1, "floor": "pbr_fabric_green@aged",
		"ceiling": "pbr_drywall_white@aged", "glow": "light_office", "color": Color(1.0, 0.93, 0.82), "energy": 1.3, "live": 0.4, "mood": ""},
	"plant": {"upper": "pbr_concrete@dirty", "lower": "", "dado": 0.0, "floor": "pbr_concrete_dark@aged",
		"ceiling": "pbr_concrete@aged", "glow": "light_warm", "color": Color(1.0, 0.87, 0.68), "energy": 1.4, "live": 0.4, "mood": ""},
	"cold": {"upper": "pbr_stainless@dirty", "lower": "", "dado": 0.0, "floor": "pbr_concrete_dark@aged",
		"ceiling": "pbr_stainless@aged", "glow": "light_cool", "color": Color(0.86, 0.97, 0.92), "energy": 0.8, "live": 0.0, "mood": "clinical"},
}

const ROOMS := {
	"hq": {"botany": "lab", "prep": "lab", "cold": "cold", "water": "lab", "envlab": "lab", "corridor": "corridor", "workshop": "plant",
		"electrical": "plant", "mechanical": "plant", "equipment": "plant", "lockers": "clinic", "atrium": "hall", "security": "office",
		"restrooms": "clinic", "eastlobby": "hall", "eaststair": "plant", "observation": "clinic"},
	"hq2": {"archive": "office", "comms": "tech", "server": "tech", "ops": "tech", "corridor2": "corridor", "break": "office",
		"openoffice": "office", "office_a": "office", "office_b": "office", "atrium": "hall", "lobby2": "hall", "restrooms2": "clinic",
		"anteroom": "director", "eaststair2": "plant", "conference": "director", "director": "director"},
	"vc": {"exhibit": "public", "storage": "plant", "office": "office", "restrooms": "clinic", "gift": "public", "lobby": "public", "kids": "kids"},
}
## Rooms with metal, tile or gloss enough to need their own reflections.
const PROBES := ["hq/atrium", "hq/corridor", "hq/water", "hq/envlab", "hq/observation", "hq2/ops", "hq2/director", "vc/exhibit", "vc/lobby"]
## Tall rooms hang their fittings on rods at this height above their floor.
const HUNG := {"hq/atrium": 7.4, "vc/exhibit": 4.6}
const EMERGENCY := Color(1.0, 0.66, 0.30)
const FLICKER := preload("res://scripts/world/flicker.gd")
const LINE_T := 0.012
const LINE_OFF := 0.003

static func of(prefix: String, id: String) -> Dictionary:
	return FINISHES[ROOMS[prefix][id]]

static func door_leaf(low: String, high: String) -> String:
	if low == "" or high == "" or low in ["electrical", "server", "cold"] or high in ["electrical", "server", "cold"]:
		return "security"
	for id: String in [low, high]:
		if id in ["ops", "envlab", "water", "botany", "security", "office", "office_a", "office_b", "openoffice", "conference"]:
			return "glazed"
	return "solid"

# ------------------------------------------------------------------ walls

## Half the thickness of the wall on each side of `id`.
static func _inner(finder: RefCounted, id: String, r: Array) -> Rect2:
	var half := {"N": 0.08, "S": 0.08, "E": 0.08, "W": 0.08}
	for e: Dictionary in finder.edges:
		if (e.low == id or e.high == id) and (e.low == "" or e.high == ""):
			half[finder._side_of(e, id)] = 0.2
	return Rect2(r[0] + half.W, r[1] + half.N, r[2] - r[0] - half.W - half.E, r[3] - r[1] - half.N - half.S)

## The finish of every wall face inside the rooms of one storey, cut round the openings.
## `top_of` gives the ceiling of a room; a void room starts at `floor_y` like any other.
static func linings(shell: Gen.Shell, finder: RefCounted, openings: Dictionary, rooms: Dictionary, prefix: String, floor_y: float, top_of: Callable) -> void:
	for id: String in rooms:
		var f := of(prefix, id)
		var inner := _inner(finder, id, rooms[id])
		var top: float = top_of.call(id)
		for i in finder.edges.size():
			var e: Dictionary = finder.edges[i]
			if e.low != id and e.high != id:
				continue
			var along_x: bool = e.axis == "x"
			var thick := 0.4 if (e.low == "" or e.high == "") else 0.16
			var off: float = (1.0 if e.high == id else -1.0) * (thick * 0.5 + LINE_OFF + LINE_T * 0.5)
			# North-south linings stop short, so the two never fill the same corner.
			var trim := 0.0 if along_x else LINE_OFF + LINE_T
			var lo := maxf(e.lo, (inner.position.x if along_x else inner.position.y) + trim)
			var hi := minf(e.hi, (inner.end.x if along_x else inner.end.y) - trim)
			var from := lo
			for o: Array in openings[i]:
				var a := clampf(o[0], lo, hi)
				var b := clampf(o[1], lo, hi)
				_panel(shell, f, e, off, from, a, floor_y, top, floor_y)
				var head: float = floor_y + {"door": 2.14, "shut": 2.14, "arch": 2.8, "entry": 3.2, "dock": 3.1, "window": 3.1}[o[2]]
				if o[2] == "window":
					_panel(shell, f, e, off, a, b, floor_y, floor_y + 0.9, floor_y)
				_panel(shell, f, e, off, a, b, head, top, floor_y)
				from = maxf(from, b)
			_panel(shell, f, e, off, from, hi, floor_y, top, floor_y)

static func _panel(shell: Gen.Shell, f: Dictionary, e: Dictionary, off: float, u0: float, u1: float, y0: float, y1: float, floor_y: float) -> void:
	if u1 - u0 < 0.02 or y1 - y0 < 0.02:
		return
	var split: float = floor_y + float(f.dado)
	var spans := [[y0, y1, f.upper]]
	if f.lower != "":
		if y1 <= split:
			spans = [[y0, y1, f.lower]]
		elif y0 < split:
			spans = [[y0, split, f.lower], [split, y1, f.upper]]
	for s: Array in spans:
		var u := (u0 + u1) * 0.5
		var y: float = (s[0] + s[1]) * 0.5
		var centre := Vector3(u, y, e.at + off) if e.axis == "x" else Vector3(e.at + off, y, u)
		var size := Vector3(u1 - u0, s[1] - s[0], LINE_T) if e.axis == "x" else Vector3(LINE_T, s[1] - s[0], u1 - u0)
		shell.box(s[2], centre, size)

# ------------------------------------------------------------------ lights

static func lamp(parent: Node3D, pos: Vector3, colour: Color, energy: float, reach: float, flickers := false, fade := 30.0) -> void:
	var l := OmniLight3D.new()
	l.light_color = colour
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.2
	l.light_indirect_energy = 4.0
	l.distance_fade_enabled = true
	l.distance_fade_begin = fade
	l.distance_fade_length = 10.0
	Gen.node(Gen.group(parent, "Lights"), l, "Lamp")
	l.position = pos
	if flickers:
		var n := Node.new()
		n.set_script(FLICKER)
		Gen.node(l, n, "Flicker")

## Where the fittings of a room go: mid-bay between the beams along its long side.
static func _grid(r: Rect2) -> Array:
	var along_x := r.size.x >= r.size.y
	var long := r.size.x if along_x else r.size.y
	var short := r.size.y if along_x else r.size.x
	var bays := maxi(1, int(long / 3.4))
	var step := 1 if bays <= 2 else 2
	var rows := [0.5] if short < 9.0 else [0.27, 0.73]
	var out := []
	for k in range(0, bays, step):
		var t := (k + 0.5) / bays
		for s: float in rows:
			out.append(Vector2(lerpf(r.position.x, r.end.x, t), lerpf(r.position.y, r.end.y, s)) if along_x else Vector2(lerpf(r.position.x, r.end.x, s), lerpf(r.position.y, r.end.y, t)))
	return out

## The fittings of one room, appended to `items` for its storey's kit piece, with a lamp
## under each that still burns and the room's probe. `ceiling` is the soffit height.
static func light_room(shell: Gen.Shell, parent: Node3D, items: Array, prefix: String, id: String, rect: Rect2, floor_y: float, ceiling: float, given: Array = []) -> void:
	var f := of(prefix, id)
	var key := "%s/%s" % [prefix, id]
	var r := rect.grow(-0.2)
	var hung: bool = HUNG.has(key)
	var y: float = floor_y + HUNG[key] if hung else ceiling - 0.02
	var points := _grid(r) if given.is_empty() else given
	var basis := Basis.IDENTITY if r.size.x >= r.size.y else Basis(Vector3.UP, PI * 0.5)
	# An exact share of the fittings still burns, picked by a stable shuffle.
	var order := range(points.size())
	order.sort_custom(func(i, j): return hash("eden|%s|%d" % [key, i]) < hash("eden|%s|%d" % [key, j]))
	var burning: Array = order.slice(0, ceili(points.size() * float(f.live)))
	for k in points.size():
		var p: Vector2 = points[k]
		var live := k in burning
		var swap := {"light_panel": f.glow if live else "pbr_plastic_white@dirty"}
		items.append(["kit_ind_light_batten_120", Transform3D(basis, Vector3(p.x, y, p.y)), {"lights": false, "solid": false, "swap": swap}])
		if hung:
			for dx: float in [-0.45, 0.45]:
				var at := Vector3(p.x, 0, p.y) + basis * Vector3(dx, 0, 0)
				shell.box("metal_black", Vector3(at.x, (y + ceiling) * 0.5, at.z), Vector3(0.02, ceiling - y, 0.02))
		if live:
			var reach := 11.0 if hung else clampf((ceiling - floor_y) * 2.0, 6.5, 8.5)
			lamp(parent, Vector3(p.x, y - 0.35, p.y), f.color, minf(float(f.energy) * (1.35 if hung else 1.0), 2.0), reach, posmod(hash(key) + k, 3) == 0)
	if key in PROBES:
		var probe := ReflectionProbe.new()
		probe.size = Vector3(rect.size.x, ceiling - floor_y, rect.size.y)
		probe.interior = true
		probe.box_projection = true
		probe.max_distance = 28.0
		probe.update_mode = ReflectionProbe.UPDATE_ONCE
		probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
		probe.position = Vector3(rect.get_center().x, (floor_y + ceiling) * 0.5, rect.get_center().y)
		Gen.node(Gen.group(parent, "Lights"), probe, "Probe")

## An amber exit lamp over each outside door, on the room side.
static func exits(parent: Node3D, items: Array, finder: RefCounted, openings: Dictionary, floor_y: float) -> void:
	for i in finder.edges.size():
		var e: Dictionary = finder.edges[i]
		if not (e.low == "" or e.high == ""):
			continue
		var inward := 1.0 if e.low == "" else -1.0
		for o: Array in openings[i]:
			if o[2] == "window":
				continue
			var u: float = (o[0] + o[1]) * 0.5
			var head: float = floor_y + {"door": 2.14, "shut": 2.14, "arch": 2.8, "entry": 3.2, "dock": 3.1}[o[2]]
			var at: float = e.at + inward * 0.218
			var pos := Vector3(u, head + 0.2, at) if e.axis == "x" else Vector3(at, head + 0.2, u)
			var yaw := (0.0 if inward > 0.0 else PI) if e.axis == "x" else inward * PI * 0.5
			items.append(["kit_inst_light_emergency_030", Transform3D(Basis(Vector3.UP, yaw), pos), {"lights": false, "solid": false}])
			var out := Vector3(0, -0.1, inward * 0.25) if e.axis == "x" else Vector3(inward * 0.25, -0.1, 0)
			lamp(parent, pos + out, EMERGENCY, 0.5, 3.5, false, 22.0)

static func kit_piece(parent: Node3D, node_name: String, items: Array, floor_y: float) -> void:
	if not items.is_empty():
		Gen.piece(parent, "map_kit", node_name, Transform3D.IDENTITY, {"items": items, "floor_y": floor_y})

## A waist-high path light; `live` ones still run on their own cells.
static func bollard(shell: Gen.Shell, parent: Node3D, at: Vector2, live: bool) -> void:
	shell.solid("metal_black", Vector3(at.x, 0.38, at.y), Vector3(0.16, 0.76, 0.16), "metal")
	shell.box("light_warm" if live else "pbr_plastic_white@dirty", Vector3(at.x, 0.84, at.y), Vector3(0.12, 0.16, 0.12))
	shell.box("metal_black", Vector3(at.x, 0.94, at.y), Vector3(0.2, 0.04, 0.2))
	if live:
		lamp(parent, Vector3(at.x, 1.1, at.y), Color(1.0, 0.80, 0.55), 0.9, 5.0, false, 45.0)

# ------------------------------------------------------------------ grime

static func decal(parent: Node3D, texture: String, xf: Transform3D, size: Vector2, alpha: float, depth := 0.3) -> void:
	var d := Decal.new()
	d.texture_albedo = load("res://assets/textures/decals/%s.png" % texture)
	d.size = Vector3(size.x, depth, size.y)
	d.modulate = Color(1, 1, 1, alpha)
	d.normal_fade = 0.35
	d.upper_fade = 0.15
	d.lower_fade = 0.15
	d.distance_fade_enabled = true
	d.distance_fade_begin = 32.0
	d.cull_mask = 1044479
	Gen.node(Gen.group(parent, "Decals"), d, "Decal")
	d.transform = xf

## Rain streaks below the coping, on the stretches of outside wall between the openings.
static func streaks(parent: Node3D, finder: RefCounted, openings: Dictionary, top_of: Callable, spacing := 7.0) -> void:
	for i in finder.edges.size():
		var e: Dictionary = finder.edges[i]
		if not (e.low == "" or e.high == ""):
			continue
		var room: String = e.low if e.low != "" else e.high
		var out := -1.0 if e.low == "" else 1.0
		var top: float = top_of.call(room)
		var n := int((e.hi - e.lo) / spacing)
		for k in n:
			var roll := posmod(hash("streak|%s|%.1f|%d" % [room, e.at, k]), 100)
			var u: float = lerpf(e.lo, e.hi, (k + 0.2 + roll * 0.006) / n)
			if openings[i].any(func(o): return o[2] != "window" and u > o[0] - 1.0 and u < o[1] + 1.0):
				continue
			var normal := Vector3(0, 0, out) if e.axis == "x" else Vector3(out, 0, 0)
			var face: float = e.at + out * 0.2
			var h := 2.0 + (roll % 5) * 0.3
			var pos := Vector3(u, top - h * 0.5, face) if e.axis == "x" else Vector3(face, top - h * 0.5, u)
			var basis := Basis(normal.cross(Vector3.DOWN), normal, Vector3.DOWN)
			decal(parent, ["streaks", "drips", "drips_b", "leak_stain"][roll % 4], Transform3D(basis, pos), Vector2(1.0 + (roll % 3) * 0.5, h), 0.85)

## Tracked-in dirt and standing leaks on a floor.
static func floor_grime(parent: Node3D, key: String, rect: Rect2, floor_y: float) -> void:
	var count := clampi(int(rect.get_area() / 70.0), 1, 3)
	for k in count:
		var h := posmod(hash("grime|%s|%d" % [key, k]), 1000000)
		var p := Vector2(rect.position.x + rect.size.x * (0.15 + (h % 71) * 0.01), rect.position.y + rect.size.y * (0.15 + (h / 71 % 71) * 0.01))
		var s := 1.2 + (h % 14) * 0.1
		decal(parent, "grime_patch", Transform3D(Basis(Vector3.UP, (h % 628) * 0.01), Vector3(p.x, floor_y, p.y)), Vector2(s, s), 0.7)
