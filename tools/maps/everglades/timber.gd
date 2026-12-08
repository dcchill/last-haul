extends RefCounted
## The run-down looks of a building: PBR materials, a corrugated roof with patches, wall
## detail to suit the construction, and the optional "roof_sign", "lamps" and "hang"
## details. Drawing only: walls, roof sheets and posts keep the collision the plain
## building would have.
##
## Spec "look": "timber" (board and batten, shutters, pile heads; `"timber": true` means
## the same), "metal" (ribbed sheet), "masonry" (painted block with sills and a damp
## course) or "concrete" (panel joints).
##
## Spec keys:
##   batten:    material of the battens (default: the wall's)
##   rename:    {legacy key: pbr key} added to RENAME for this building
##   roof_sign: {"text", "at": Vector2 on plan, "yaw": degrees, "width"}
##   lamps:     [[x, y, z, out_x, out_z]] lanterns on a wall, out_* pointing off it
##   hang:      [[x, y, z, "buoys" | "net"]] gear hung from a porch beam, y its top

const Gen := preload("res://tools/maps/everglades/gen.gd")

const RENAME := {
	"wood": "pbr_wood_oak@weathered", "wood_dark": "pbr_wood_dark@weathered", "plywood": "pbr_planks_bare@abandoned",
	"wood_floor": "pbr_wood_oak@abandoned", "lino": "pbr_plastic_beige@abandoned", "concrete": "pbr_concrete@abandoned",
	"metal_galv": "pbr_steel_galvanised@rusted", "rust": "pbr_steel_dark@rusted", "metal_olive": "pbr_metal_painted_olive@rusted",
}
## Legacy keys only the looks other than the first timber building use, by look.
const EXTRA := {
	"timber": {"siding_blue": "pbr_planks_blue@weathered", "siding_green": "pbr_planks_green@weathered",
		"siding_grey": "pbr_planks_grey@weathered", "siding_yellow": "pbr_planks_yellow@weathered",
		"plaster": "pbr_drywall_cream@abandoned", "tile": "pbr_tile_cream@dirty", "carpet": "pbr_fabric_olive@abandoned",
		"carpet_red": "pbr_fabric_red@abandoned", "concrete_dark": "pbr_concrete_dark@abandoned"},
	"metal": {"concrete_dark": "pbr_concrete_dark@abandoned"},
	"masonry": {"brick_pale": "pbr_brick_painted@weathered", "plaster": "pbr_drywall_cream@abandoned",
		"plaster_green": "pbr_drywall_green@abandoned", "tile": "pbr_tile_cream@dirty", "carpet": "pbr_fabric_olive@abandoned",
		"concrete_dark": "pbr_concrete_dark@abandoned"},
	"concrete": {"concrete_panel": "pbr_concrete_light@weathered", "concrete_white": "pbr_concrete_light@aged",
		"concrete_dark": "pbr_concrete_dark@abandoned", "carpet": "pbr_fabric_olive@abandoned",
		"carpet_red": "pbr_fabric_red@abandoned"},
}
const BATTEN_GAP := 0.44
const RIDGE_GAP := 0.3

## "" for a building in the old look.
static func look(spec: Dictionary) -> String:
	return "timber" if spec.get("timber", false) else String(spec.get("look", ""))

static func is_timber(spec: Dictionary) -> bool:
	return look(spec) == "timber"

static func rename(spec: Dictionary) -> Dictionary:
	var out := RENAME.duplicate()
	# The first timber building keeps exactly the table it was built with.
	if not spec.get("timber", false):
		out.merge(EXTRA.get(look(spec), {}), true)
	out.merge(spec.get("rename", {}), true)
	return out

## Its own stream, so the detail never shifts what the plain building rolls.
static func _rng(b: RefCounted, salt: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(b.name_ + salt)
	return rng

## The construction's relief on one stretch of outside wall.
static func wall_detail(b: RefCounted, e: Dictionary, u0: float, u1: float, y0: float, y1: float, thick: float) -> void:
	var out := -1.0 if e.low == "" else 1.0
	match look(b.spec):
		"timber":
			battens(b, e, u0, u1, y0, y1, thick)
		"metal":
			# Standing seams of the sheet.
			var n := int((u1 - u0) / 0.34)
			for i in n:
				var u := u0 + (u1 - u0) * (i + 0.5) / n
				var low := maxf(y0, 0.31)
				if y1 - low > 0.2:
					var rib: Array = b._edge_box(e, u - 0.03, u + 0.03, low, y1 - 0.03, 0.03, out * (thick * 0.5 + 0.011))
					b.shell.box(b.spec.wall, rib[0], rib[1])
		"masonry":
			if y0 < 0.4 and y1 > 1.0:
				var band: Array = b._edge_box(e, u0, u1, 0.31, 0.78, 0.02, out * (thick * 0.5 + 0.008))
				b.shell.box("concrete_dark", band[0], band[1])
		"concrete":
			for y: float in [2.35, 4.45]:
				if y0 < y - 0.1 and y1 > y + 0.1:
					var joint: Array = b._edge_box(e, u0 + 0.02, u1 - 0.02, y, y + 0.05, 0.024, out * (thick * 0.5 + 0.009))
					b.shell.box("concrete_dark", joint[0], joint[1])

## Battens down one stretch of outside wall, a few gone or loose.
static func battens(b: RefCounted, e: Dictionary, u0: float, u1: float, y0: float, y1: float, thick: float) -> void:
	var lo := u0 + 0.16
	var hi := u1 - 0.16
	var low := maxf(y0, 0.31)
	var high := y1 - 0.03
	if hi < lo or high - low < 0.25:
		return
	var rng := _rng(b, "%s%.2f/%.2f/%.2f" % [e.axis, e.at, u0, y0])
	var out := -1.0 if e.low == "" else 1.0
	var mat: String = b.spec.get("batten", b.spec.wall)
	var n := int((hi - lo) / BATTEN_GAP) + 1
	for i in n:
		var u: float = lo + (hi - lo) * (i + 0.5) / n
		var roll := rng.randf()
		if roll < 0.07:
			continue
		var tilt := 0.0
		var from := low
		var to := high
		if roll < 0.16:
			# A board broken short or swung off its top nail.
			if high - low > 1.2:
				from = low + rng.randf_range(0.2, 0.9)
			tilt = rng.randf_range(-7.0, 7.0)
		var box: Array = b._edge_box(e, u - 0.035, u + 0.035, from, to, 0.026, out * (thick * 0.5 + 0.0095))
		b.shell.box(mat, box[0], box[1], Vector3(0, 0, tilt) if e.axis == "x" else Vector3(tilt, 0, 0))

## Shutters hanging off a window.
static func window(b: RefCounted, e: Dictionary, lo: float, hi: float, thick: float, sill: float, head: float) -> void:
	var rng := _rng(b, "w%s%.2f/%.2f" % [e.axis, e.at, lo])
	var out := -1.0 if e.low == "" else 1.0
	if not is_timber(b.spec):
		# A projecting sill and a lintel.
		for part: Array in [[sill - 0.09, sill - 0.01, 0.09], [head + 0.01, head + 0.14, 0.04]]:
			var ledge: Array = b._edge_box(e, lo - 0.12, hi + 0.12, part[0], part[1], part[2], out * (thick * 0.5 + float(part[2]) * 0.5 - 0.004))
			b.shell.box("concrete_dark", ledge[0], ledge[1])
		return
	for side: float in [-1.0, 1.0]:
		if rng.randf() < 0.45:
			continue
		var u := lo - 0.2 if side < 0.0 else hi + 0.2
		var sag := rng.randf_range(4.0, 16.0) * side if rng.randf() < 0.35 else rng.randf_range(-2.0, 2.0)
		var box: Array = b._edge_box(e, u - 0.19, u + 0.19, sill, head, 0.035, out * (thick * 0.5 + 0.05))
		var rot := Vector3(0, 0, sag) if e.axis == "x" else Vector3(sag, 0, 0)
		b.shell.box("wood_dark", box[0], box[1], rot)
		for y: float in [sill + 0.22, head - 0.22]:
			var bar: Array = b._edge_box(e, u - 0.17, u + 0.17, y - 0.04, y + 0.04, 0.02, out * (thick * 0.5 + 0.075))
			b.shell.box("plywood", bar[0], bar[1], rot)

## Pile heads along the foot of the walls, as if the house sat on them.
static func piles(b: RefCounted, e: Dictionary, u0: float, u1: float, thick: float) -> void:
	var out := -1.0 if e.low == "" else 1.0
	var n := int((u1 - u0) / 2.4)
	for i in n + 1:
		var u: float = lerpf(u0 + 0.18, u1 - 0.18, i / maxf(1.0, n))
		if u1 - u0 < 0.5:
			return
		var box: Array = b._edge_box(e, u - 0.13, u + 0.13, -0.05, 0.42, 0.1, out * (thick * 0.5 + 0.06))
		b.shell.box("wood_dark", box[0], box[1])

## Gable roofs in corrugated sheet. The sheets block exactly as the plain roof's do.
static func roofs(b: RefCounted) -> void:
	var ruin: bool = b.spec.get("ruin", false)
	var index := 0
	for rr: Array in b.spec.roofs:
		index += 1
		var rng := _rng(b, "roof%d" % index)
		var r := Rect2(rr[0], rr[1], rr[2] - rr[0], rr[3] - rr[1])
		var along_x := r.size.x >= r.size.y
		var length := (r.size.x if along_x else r.size.y) + 0.7
		var span := r.size.y if along_x else r.size.x
		var rise := clampf(span * 0.19, 0.8, 2.8)
		var eave: float = b.spec.h + 0.13
		var c := r.get_center()
		b.shell.push(Transform3D(Basis.IDENTITY if along_x else Basis(Vector3.UP, PI * 0.5), Vector3(c.x, 0, c.y)))
		var half := span * 0.5 + 0.55
		var slope := Vector2(half, rise).length()
		var angle := rad_to_deg(atan2(rise, half))
		var panels := maxi(2, int(length / 2.4))
		var w := length / panels
		var base: String = b.spec.roof
		for side: float in [-1.0, 1.0]:
			for i in panels:
				if ruin and rng.randf() < 0.45:
					continue
				var x := -length * 0.5 + w * (i + 0.5)
				var mid := Vector3(x, eave + rise * 0.5 + 0.008 * (i % 2), side * half * 0.5)
				var rot := Vector3(side * angle, 0, 0)
				var roll := rng.randf()
				var mat := base
				if roll < 0.18:
					mat = "pbr_steel_galvanised@rusted"
				elif roll < 0.3:
					mat = "pbr_metal_painted_red@rusted"
				b.shell.solid(mat, mid, Vector3(w + 0.02, 0.05, slope), "sheet", rot)
				b.shell.push(Transform3D(Basis.from_euler(rot * (PI / 180.0)), mid))
				# Corrugations, down the fall of the roof. Some sheets have slipped short.
				var short := rng.randf_range(0.0, 0.25) if rng.randf() < 0.35 else 0.0
				var ridges := int(w / RIDGE_GAP)
				for k in ridges:
					var rx := -w * 0.5 + w * (k + 0.5) / ridges
					b.shell.box(mat, Vector3(rx, 0.038, side * short * 0.5), Vector3(0.09, 0.028, slope - short - 0.03))
				if rng.randf() < 0.14:
					# A tarp weighted down over a leak.
					var tw := w * rng.randf_range(0.5, 0.85)
					var tz := rng.randf_range(-0.2, 0.2) * slope
					b.shell.box("pbr_fabric_blue@abandoned" if rng.randf() < 0.5 else "pbr_fabric_tan@abandoned", Vector3(0, 0.068, tz), Vector3(tw, 0.022, slope * 0.42), Vector3(0, rng.randf_range(-9.0, 9.0), 0))
					for end: float in [-1.0, 1.0]:
						b.shell.box("wood_dark", Vector3(0, 0.11, tz + end * slope * 0.17), Vector3(tw + 0.25, 0.06, 0.09), Vector3(0, rng.randf_range(-6.0, 6.0), 0))
				b.shell.pop()
			# Rafter tails under the eave.
			var tails := int(length / 0.9)
			for k in tails:
				var x := -length * 0.5 + length * (k + 0.5) / tails
				b.shell.box("wood_dark", Vector3(x, eave - 0.06, side * (half - 0.14)), Vector3(0.08, 0.12, 0.34), Vector3(side * angle, 0, 0))
			b.shell.box("wood_dark", Vector3(0, eave - 0.012, side * (half + 0.012)), Vector3(length - 0.04, 0.1, 0.03))
		b.shell.box("rust", Vector3(0, eave + rise + 0.06, 0), Vector3(length, 0.09, 0.3))
		b._eave_walls(length, span, rise, half, eave)
		for end: float in [-1.0, 1.0]:
			if not ruin or rng.randf() < 0.5:
				b._gable(end, length, span, rise, half, eave)
			# Barge boards up the gable, tight under the sheets.
			for side: float in [-1.0, 1.0]:
				b.shell.box("wood_dark", Vector3(end * (length * 0.5 - 0.02), eave + rise * 0.5 - 0.05, side * half * 0.5), Vector3(0.06, 0.16, slope - 0.05), Vector3(side * angle, 0, 0))
		if ruin:
			for i in int(length / 1.1):
				var x := -length * 0.5 + 0.6 + i * 1.1
				for side: float in [-1.0, 1.0]:
					b.shell.box("wood_dark", Vector3(x, eave + rise * 0.5 - 0.07, side * half * 0.5), Vector3(0.09, 0.11, slope - 0.1), Vector3(side * angle, 0, 0))
		b.shell.pop()

## The sign on the roof, the lanterns by the doors and the gear hung from the porch.
static func details(b: RefCounted) -> void:
	_joists(b)
	_fascia(b)
	_roof_sign(b)
	_lamps(b)
	_hung(b)

## Exposed joists under each room's ceiling, wall to wall and clear of its lamps.
static func _joists(b: RefCounted) -> void:
	if b.spec.get("ruin", false) or look(b.spec) == "masonry":
		return
	var timber := is_timber(b.spec)
	for id: String in b.rooms:
		var room: Dictionary = b.rooms[id]
		var r: Rect2 = room.rect
		var clear: Rect2 = b._clear_rect(id).grow(0.03)
		var lamps: Array = b._light_offsets(room) if room.opts.get("light", "") != "" else []
		var along_x := r.size.x >= r.size.y
		var length := r.size.x if along_x else r.size.y
		var n := int(length / 2.1)
		for i in range(1, n):
			var u := -length * 0.5 + length * i / n
			# A fitting is 1.2 m along X and 0.25 m across.
			if lamps.any(func(o: Vector2): return absf(u - o.x) < 0.8 if along_x else absf(u - o.y) < 0.3):
				continue
			var c := Vector2(r.get_center().x + u, clear.get_center().y) if along_x else Vector2(clear.get_center().x, r.get_center().y + u)
			var size := Vector3(0.14, 0.18, clear.size.y) if along_x else Vector3(clear.size.x, 0.18, 0.14)
			b.shell.box("wood_dark" if timber else "metal_olive", Vector3(c.x, float(room.h) - 0.091, c.y), size)

## A fascia board along the front of each porch roof, so it reads from the ground.
static func _fascia(b: RefCounted) -> void:
	for def: Array in b.spec.get("porches", []):
		var along_x: bool = def[0] in ["N", "S"]
		var out := -1.0 if def[0] in ["N", "W"] else 1.0
		var across: float = float(def[1]) + out * (0.15 + float(def[4]) + 0.215)
		var mid: float = (float(def[2]) + float(def[3])) * 0.5
		var length: float = float(def[3]) - float(def[2]) + 0.16
		var y := minf(2.52, b.spec.h - 0.28) + 0.09
		b.shell.box("wood_dark", Vector3(mid, y, across) if along_x else Vector3(across, y, mid), Vector3(length, 0.17, 0.04) if along_x else Vector3(0.04, 0.17, length))

static func _roof_sign(b: RefCounted) -> void:
	if not b.spec.has("roof_sign"):
		return
	var s: Dictionary = b.spec.roof_sign
	var at: Vector2 = s.at
	var width: float = s.width
	var yaw: float = s.get("yaw", 0.0)
	var y: float = s.get("y", b.spec.h + 2.6)
	var frame := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), Vector3(at.x, 0, at.y))
	b.shell.push(frame)
	for side: float in [-1.0, 1.0]:
		b.shell.box("wood_dark", Vector3(side * width * 0.4, (b.spec.h + y) * 0.5, -0.06), Vector3(0.16, y - b.spec.h + 0.5, 0.16))
		b.shell.box("wood_dark", Vector3(side * width * 0.4, y - 0.5, -0.5), Vector3(0.09, 0.09, 1.1), Vector3(-34, 0, 0))
	var planks := int(width / 0.3)
	var rng := _rng(b, "sign")
	for i in planks:
		var x := -width * 0.5 + width * (i + 0.5) / planks
		b.shell.box("pbr_planks_dark@weathered", Vector3(x, y + 0.5 + rng.randf_range(-0.03, 0.03), 0.04), Vector3(width / planks - 0.015, 1.15 + rng.randf_range(-0.05, 0.05), 0.07))
	b.shell.pop()
	var label: Label3D = (load(Gen.MAP + "map_sign.gd") as GDScript).new()
	label.text = s.text
	label.font_size = 96
	label.pixel_size = minf(0.018, width * 0.9 / (String(s.text).length() * 52.0))
	label.modulate = Color(0.72, 0.66, 0.5)
	label.outline_size = 0
	label.visibility_range_end = 140.0
	label.transform = frame * Transform3D(Basis.IDENTITY, Vector3(0, y + 0.5, 0.085))
	Gen.node(b.root, label, "RoofSign")

static func _lamps(b: RefCounted) -> void:
	var i := 0
	for def: Array in b.spec.get("lamps", []):
		var p := Vector3(def[0], def[1], def[2])
		var out := Vector3(def[3], 0, def[4]).normalized()
		var head := p + out * 0.34
		b.shell.mk.tube("steel_dark", p + Vector3(0, 0.22, 0), head + Vector3(0, 0.22, 0), 0.014, 0.014, 4)
		b.shell.box("steel_dark", head + Vector3(0, 0.15, 0), Vector3(0.2, 0.05, 0.2))
		b.shell.box("light_warm", head + Vector3(0, 0.01, 0), Vector3(0.1, 0.2, 0.1))
		b.shell.box("steel_dark", head + Vector3(0, -0.12, 0), Vector3(0.14, 0.03, 0.14))
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.85, 0.65)
		l.light_energy = 0.9
		l.omni_range = 7.0
		l.omni_attenuation = 1.3
		l.distance_fade_enabled = true
		l.distance_fade_begin = 45.0
		l.distance_fade_length = 12.0
		l.distance_fade_shadow = 20.0
		l.position = head + out * 0.12
		Gen.node(Gen.group(b.root, "Lights"), l, "PorchLamp%d" % i)
		i += 1

static func _hung(b: RefCounted) -> void:
	var i := 0
	for def: Array in b.spec.get("hang", []):
		i += 1
		var rng := _rng(b, "hang%d" % i)
		var top := Vector3(def[0], def[1], def[2])
		if def[3] == "buoys":
			for k in 4:
				var x := (k - 1.5) * 0.26 + rng.randf_range(-0.04, 0.04)
				var drop := rng.randf_range(0.18, 0.55)
				var mid := top + Vector3(x, -drop, 0)
				b.shell.mk.tube("wood_dark", top + Vector3(x, 0, 0), mid, 0.008, 0.008, 4)
				b.shell.mk.sphere("paint_red" if k % 2 == 0 else "paint_white", mid + Vector3(0, -0.11, 0), Vector3(0.09, 0.13, 0.09), 1)
		else:
			# A drying net: a sagging diamond mesh.
			var width := 2.2
			var drop := 1.1
			for k in 11:
				var x := -width * 0.5 + width * k / 10.0
				for dir: float in [-1.0, 1.0]:
					var to_x := clampf(x + dir * drop * 0.6, -width * 0.5, width * 0.5)
					var down := drop * absf(to_x - x) / (drop * 0.6)
					if down > 0.05:
						b.shell.mk.tube("steel_dark", top + Vector3(x, 0, 0), top + Vector3(to_x, -down, 0.05), 0.006, 0.006, 3, false)
