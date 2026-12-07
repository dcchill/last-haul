extends RefCounted
## The realism pass of the Eidolon generator (art transition, Phase 4 pilot): rooms whose
## spec carries a "kit" option are finished in the PBR library and the architecture kit
## instead of the legacy look. Floor plans, cover, loot, doors and spawns are not moved;
## only surfaces, fixtures and dressing change. Called by tools/maps/eidolon/shells.gd.
##
## Room option:  "kit": {"finish": "lab" | "hall" | "office" | "utility",
##                       "dress": a KitDresser kind (defaults to the finish's),
##                       "leaf": door leaf style for its doors (defaults to the finish's)}
## Building option: "wear": wear level of every kit room (default "abandoned").
## Building option: "realism": "auto" finishes every room whose recipe is in AUTO (below) without
## it having to opt in; a room opts out with "kit": false, and a room's own "kit" always wins.
##
## What a finish gives a room (FINISHES):
##   - a 12 mm lining on every wall face inside it, cut round openings, in two materials
##     split at a dado height, so a shared wall can differ on its two sides;
##   - its floor and ceiling slab in PBR families;
##   - a suspended ceiling grid (with fallen tiles at "abandoned") or exposed services:
##     pipes on hangers, a cable tray, a duct in utility rooms;
##   - kit light fittings where the room's lights are (lamps stay where the light grid put
##     them, dead fittings stay dead);
##   - trims along the walls: skirting, crash or chair rail;
##   - switches, sockets and an emergency light by its doors;
##   - kit props from KitDresser in the free floor and wall space;
##   - its code-built furniture rematerialed (PbrRemat), and KitGrunge grime.

const Base := preload("res://tools/maps/everglades/shells.gd")
const Gen := preload("res://tools/maps/everglades/gen.gd")

## Lining: this far in front of the wall face (clear of the legacy inner skin), this thick.
const LINE_OFF := 0.016
const LINE_T := 0.012
## Share of suspended-ceiling cells that have dropped at full wear.
const BROKEN := 0.14
## Share of the placed-grime level that rooms finished by recipe (not opted in) get.
const AUTO_GRIME := 0.5

const FINISHES := {
	"lab": {"floor": "pbr_tile_white", "lower": "pbr_tile_white", "upper": "pbr_drywall_white", "dado": 1.3,
		"rail": "kit_med_trim_crashrail_240", "skirting": "", "ceiling": "grid", "ceiling_h": 3.0, "fitting": "panel",
		"dress": "lab", "leaf": "glazed"},
	"hall": {"floor": "pbr_concrete", "lower": "pbr_drywall_green", "upper": "pbr_drywall_white", "dado": 1.15,
		"rail": "kit_med_trim_crashrail_240", "skirting": "kit_inst_trim_skirting_240", "ceiling": "services", "fitting": "batten",
		"dress": "hall", "leaf": "solid"},
	"office": {"floor": "pbr_plastic_beige", "lower": "", "upper": "pbr_drywall_cream", "dado": 0.0,
		"rail": "kit_inst_trim_chairrail_240", "rail_y": 0.86, "skirting": "kit_inst_trim_skirting_240", "ceiling": "grid", "ceiling_h": 3.0,
		"fitting": "panel", "dress": "office", "leaf": "solid"},
	"utility": {"floor": "pbr_concrete_dark", "lower": "pbr_concrete_green", "upper": "pbr_concrete_light", "dado": 1.2,
		"rail": "", "skirting": "", "ceiling": "services", "duct": true, "fitting": "batten",
		"dress": "utility", "leaf": "security"},
	"contaminated": {"floor": "pbr_concrete_dark", "lower": "pbr_concrete_dark", "upper": "pbr_concrete", "dado": 1.4,
		"rail": "", "skirting": "", "ceiling": "services", "duct": true, "fitting": "batten",
		"dress": "utility", "leaf": "security", "wear": "contaminated"},
	"core": {"floor": "pbr_concrete_dark", "lower": "pbr_concrete_dark", "upper": "pbr_concrete_grey", "dado": 1.4,
		"rail": "", "skirting": "", "ceiling": "none", "fitting": "batten",
		"dress": "none", "leaf": "security"},
	"crawl": {"floor": "pbr_concrete_dark", "lower": "pbr_concrete_dark", "upper": "pbr_concrete_dark", "dado": 0.0,
		"rail": "", "skirting": "", "ceiling": "none", "fitting": "batten",
		"dress": "none", "leaf": "security", "wear": "contaminated"},
}

## Recipe -> finish for buildings with "realism": "auto".
const AUTO := {
	"office": "office", "meeting": "office", "cubicles": "office", "living": "office", "break": "office",
	"hall": "hall", "stairwell": "hall",
	"lab": "lab", "er": "lab", "kitchen": "lab",
	"workshop": "utility", "warehouse": "utility", "supply": "utility", "storage": "utility", "service": "utility",
	"dock": "utility", "armory": "utility", "airlock": "utility", "cooling": "utility", "server": "utility",
	"flooded": "contaminated", "nest": "contaminated", "crawlway": "crawl", "core": "core",
}

## Gives every room of an auto building its finish option. Idempotent; the spec isn't edited.
static func assign(b) -> void:
	if b.bspec.get("realism", "") != "auto":
		return
	for id: String in b.rooms:
		var room: Dictionary = b.rooms[id]
		var opts: Dictionary = (room.opts as Dictionary).duplicate()
		var own = opts.get("kit", null)
		if own is bool:
			opts.erase("kit")
		elif own == null and AUTO.has(room.recipe):
			opts["kit"] = {"finish": AUTO[room.recipe], "auto": true}
		room.opts = opts

# ------------------------------------------------------------------ lighting identity

## What each finish's light is like (LIGHTING_STANDARDS.md section 4). The room's own light
## style ("light" in its spec: fluor, dim, warm...) still sets how bright it is and how many
## fittings are dead; the identity sets the colour, the pool shape and the fixtures' glow.
##   color:  lamp colour (fluor and dim styles; "warm" keeps its own, service/core/red are story colours)
##   energy / range / atten: scale on the style's lamp and its falloff (a higher atten is a harder pool)
##   jitter: share by which fittings differ in strength (uneven offices, tired corridors)
##   panel:  the emissive material of a live fitting, so the glow and the lamp agree
##   probe:  smallest room floor (m2) that gets a reflection probe; metal and gloss show it
##   mood:   ZoneGrade mood while inside ("" keeps the one the recipe gives)
const LIGHTING := {
	"lab": {"color": Color(0.86, 0.97, 0.92), "energy": 1.0, "range": 1.15, "atten": 0.9, "jitter": 0.0,
		"panel": "light_cool", "probe": 600.0, "mood": "clinical"},
	"office": {"color": Color(1.0, 0.93, 0.82), "energy": 1.0, "range": 1.0, "atten": 1.2, "jitter": 0.3,
		"panel": "light_office", "probe": 900.0, "mood": ""},
	"hall": {"color": Color(0.96, 0.95, 0.88), "energy": 0.9, "range": 0.9, "atten": 1.4, "jitter": 0.15,
		"panel": "light_panel", "probe": 580.0, "mood": "", "emergency": true},
	"utility": {"color": Color(1.0, 0.87, 0.68), "energy": 1.3, "range": 0.75, "atten": 1.9, "jitter": 0.1,
		"panel": "light_warm", "probe": 700.0, "mood": ""},
	"contaminated": {"color": Color(0.76, 0.86, 0.62), "energy": 0.75, "range": 0.85, "atten": 1.8, "jitter": 0.2,
		"panel": "light_cool", "probe": 1600.0, "mood": ""},
	"core": {"color": Color(0.6, 1.0, 0.8), "energy": 1.0, "range": 1.0, "atten": 1.1, "jitter": 0.05,
		"panel": "light_cool", "probe": 3000.0, "mood": ""},
	"crawl": {"color": Color(0.76, 0.86, 0.62), "energy": 0.7, "range": 0.7, "atten": 1.8, "jitter": 0.0,
		"panel": "light_cool", "probe": 99999.0, "mood": ""},
}
## Light styles whose colour the finish's identity replaces.
const IDENTITY_STYLES := ["fluor", "dim"]
## Emergency lamp at a door (amber, about 2,200 K) and the pool of a caged wall lamp.
const EMERGENCY := {"color": Color(1.0, 0.66, 0.30), "energy": 0.5, "range": 3.5}
const CAGED := {"color": Color(1.0, 0.80, 0.55), "energy": 0.7, "range": 4.5}

static func lighting(b, id: String) -> Dictionary:
	return LIGHTING[b.rooms[id].opts.kit.get("finish", "lab")]

## The lamp of ceiling fitting `k` of a room: [colour, energy, range, attenuation].
static func lamp(b, id: String, style: String, def_color: Color, energy: float, grid: float, k: int) -> Array:
	var l := lighting(b, id)
	var color := def_color
	if style in IDENTITY_STYLES:
		color = l.color
	var strength: float = float(l.energy) * (1.0 + (float(posmod(hash("%s|%s|%d" % [b.name_, id, k]), 1000)) / 1000.0 - 0.5) * 2.0 * float(l.jitter))
	return [color, energy * strength, clampf(grid * 0.95 * float(l.range), 5.0, 13.0), float(l.atten)]

## Emissive material of a live fitting in a room of this style, "" to leave the glow as built.
static func panel(b, id: String) -> String:
	var style: String = b.rooms[id].opts.get("light", "")
	if style == "warm":
		return "light_warm"
	return String(lighting(b, id).panel) if style in IDENTITY_STYLES else ""

## ZoneGrade mood the room overrides its recipe's with, "" for none.
static func mood(b, id: String) -> String:
	if not is_kit(b, id):
		return ""
	return String(b.rooms[id].opts.kit.get("mood", lighting(b, id).mood))

## Lights that belong to the dressing, not the ceiling grid, and the room's reflection probe,
## under `group_` (plain nodes: map pieces are gone once the zone is built).
static func practicals(b, id: String, group_: Node3D) -> void:
	var room: Dictionary = b.rooms[id]
	var l := lighting(b, id)
	var n := 0
	var lamps: Array = []
	if l.get("emergency", false):
		for p: Vector3 in b.kit_emergency.get(id, []):
			lamps.append([p, EMERGENCY, 22.0])
	for p: Vector3 in b.kit_caged.get(id, []):
		lamps.append([p, CAGED, 28.0])
	for entry: Array in lamps:
		var o := OmniLight3D.new()
		o.light_color = entry[1].color
		o.light_energy = entry[1].energy
		o.omni_range = entry[1].range
		o.omni_attenuation = 1.6
		o.light_indirect_energy = 4.0
		o.distance_fade_enabled = true
		o.distance_fade_begin = entry[2]
		o.distance_fade_length = 8.0
		o.shadow_enabled = false
		o.position = entry[0]
		Gen.node(group_, o, "L%d%sPractical%d" % [b.level_i, id.to_pascal_case(), n])
		n += 1
	var inner := inner_rect(b, id)
	if inner.get_area() < float(l.probe):
		return
	var h := ceiling_h(b, id)
	var probe := ReflectionProbe.new()
	probe.size = Vector3(inner.size.x, h, inner.size.y)
	probe.position = Vector3(inner.get_center().x, Base.FLOOR + h * 0.5, inner.get_center().y)
	probe.interior = true
	probe.max_distance = 28.0
	probe.box_projection = true
	probe.update_mode = ReflectionProbe.UPDATE_ONCE
	probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
	Gen.node(group_, probe, "L%d%sProbe" % [b.level_i, id.to_pascal_case()])

static func is_kit(b, id: String) -> bool:
	return id != "" and b.rooms.has(id) and (b.rooms[id].opts as Dictionary).has("kit")

static func finish(b, id: String) -> Dictionary:
	return FINISHES[b.rooms[id].opts.kit.get("finish", "lab")]

static func wear(b) -> String:
	return b.bspec.get("wear", "abandoned")

static func room_wear(b, id: String) -> String:
	if is_kit(b, id):
		var f := finish(b, id)
		var own: String = b.rooms[id].opts.kit.get("wear", f.get("wear", ""))
		if own != "":
			return own
	return wear(b)

## A legacy key as a kit room shows it: remapped onto the library at the room's wear.
static func mat(b, id: String, key: String) -> String:
	return PbrRemat.key(key, room_wear(b, id)) if is_kit(b, id) else key

static func floor_key(b, id: String, fallback: String) -> String:
	if not is_kit(b, id):
		return fallback
	return KitLib.worn(finish(b, id).floor, room_wear(b, id))

static func slab_key(b, id: String, fallback: String) -> String:
	return KitLib.worn("pbr_concrete", room_wear(b, id)) if is_kit(b, id) else fallback

## Height above the floor of what a lamp hangs under: the grid or the slab.
static func ceiling_h(b, id: String) -> float:
	var f := finish(b, id)
	return minf(float(f.get("ceiling_h", 99.0)), float(b.rooms[id].h)) if f.ceiling == "grid" else float(b.rooms[id].h)

static func light_y(b, id: String) -> float:
	return ceiling_h(b, id) - (0.3 if finish(b, id).ceiling == "grid" else 0.45)

# ------------------------------------------------------------------ geometry helpers

## Thickness of the wall along each side of a room ("N", "S", "W", "E").
static func _side_thickness(b, id: String) -> Dictionary:
	var out := {"N": Base.INT_T, "S": Base.INT_T, "W": Base.INT_T, "E": Base.INT_T}
	for e: Dictionary in b.edges:
		if (e.low == id or e.high == id) and b._exterior(e):
			out[b._side_of(e, id)] = Base.EXT_T
	return out

## The room's floor inside the faces of its linings.
static func inner_rect(b, id: String) -> Rect2:
	var r: Rect2 = b.rooms[id].rect
	var t := _side_thickness(b, id)
	var face := func(side: String) -> float: return float(t[side]) * 0.5 + LINE_OFF + LINE_T
	return Rect2(r.position.x + face.call("W"), r.position.y + face.call("N"),
		r.size.x - face.call("W") - face.call("E"), r.size.y - face.call("N") - face.call("S"))

## Top of an opening (its head), or -1 when nothing is above it to line.
static func _head(b, e: Dictionary, o: Dictionary, top: float) -> float:
	match o.kind:
		"merge", "gap":
			return -1.0
		"door", "open":
			return Base.DOOR_H
		"arch":
			return minf(2.5, top - 0.2)
		"dock":
			return minf(Base.DOCK_H, top - 0.35)
		"wide":
			var low: float = b.spec.h if b._exterior(e) else minf(b.rooms[e.low].h, b.rooms[e.high].h)
			return minf(4.2, minf(low, top) - 0.3) + 0.16
		"observe":
			return minf(b.spec.h - 0.2, 2.7)
		"window":
			return minf(b.spec.h - 0.2, float(b.spec.win[2]))
	return Base.DOOR_H

static func _sill(b, o: Dictionary) -> float:
	if o.kind == "observe":
		return 0.9
	if o.kind == "window":
		return float(b.spec.win[1])
	return -1.0

## Solid stretches of wall inside a room: [edge, u0, u1, y0, y1, full] where `full` runs
## from floor to ceiling (trims follow those). u is clipped to the room's inner faces.
static func wall_runs(b, id: String) -> Array:
	var out: Array = []
	var room: Dictionary = b.rooms[id]
	var r: Rect2 = room.rect
	var t := _side_thickness(b, id)
	var y0 := Base.FLOOR + 0.002
	var top: float = float(room.h) - 0.004
	for e: Dictionary in b.edges:
		if e.low != id and e.high != id:
			continue
		var lo: float
		var hi: float
		if e.axis == "x":
			lo = maxf(e.lo, r.position.x + float(t.W) * 0.5 + LINE_OFF + LINE_T)
			hi = minf(e.hi, r.end.x - float(t.E) * 0.5 - LINE_OFF - LINE_T)
		else:
			lo = maxf(e.lo, r.position.y + float(t.N) * 0.5 + LINE_OFF + LINE_T)
			hi = minf(e.hi, r.end.y - float(t.S) * 0.5 - LINE_OFF - LINE_T)
		if hi - lo < 0.05:
			continue
		var cuts: Array = b.openings.filter(func(o): return o.edge == e)
		cuts.sort_custom(func(p, q): return p.lo < q.lo)
		var wall_top: float = b._wall_height(e) + 0.05
		var from := lo
		for o: Dictionary in cuts:
			var olo := maxf(float(o.lo), lo)
			var ohi := minf(float(o.hi), hi)
			if olo - from > 0.02:
				out.append([e, from, olo, y0, top, true])
			if ohi > olo:
				var sill := _sill(b, o)
				if sill > 0.0:
					out.append([e, olo, ohi, y0, sill - 0.002, false])
				var head := _head(b, e, o, wall_top)
				if head > 0.0 and top - head > 0.02:
					out.append([e, olo, ohi, head + 0.002, top, false])
			from = maxf(from, ohi)
		if hi - from > 0.02:
			out.append([e, from, hi, y0, top, true])
	return out

## Which way is into the room from edge `e`: +1 towards larger coordinates.
static func _inward(e: Dictionary, id: String) -> float:
	return 1.0 if e.high == id else -1.0

static func _thick(b, e: Dictionary) -> float:
	return Base.EXT_T if b._exterior(e) else Base.INT_T

# ------------------------------------------------------------------ shell: linings

## Lines every kit room of the current level. Runs inside the level's shell transform.
static func linings(b) -> void:
	for id: String in b.rooms:
		if not is_kit(b, id) or b.rooms[id].recipe == "void":
			continue
		var f := finish(b, id)
		var w := room_wear(b, id)
		var upper := KitLib.worn(f.upper, w)
		var lower := KitLib.worn(f.lower, w) if f.lower != "" else upper
		var dado: float = f.dado if f.lower != "" else 0.0
		for run: Array in wall_runs(b, id):
			var e: Dictionary = run[0]
			var off: float = _inward(e, id) * (_thick(b, e) * 0.5 + LINE_OFF + LINE_T * 0.5)
			var spans: Array = [[run[3], run[4], upper]]
			if dado > run[3] and dado < run[4]:
				spans = [[run[3], dado, lower], [dado, run[4], upper]]
			elif dado >= run[4]:
				spans = [[run[3], run[4], lower]]
			for s: Array in spans:
				var box: Array = b._edge_box(e, run[1], run[2], s[0], s[1], LINE_T, off)
				b.shell.box(s[2], box[0], box[1])

# ------------------------------------------------------------------ the room's kit piece

## Kit modules and props for one room, as a MapKit piece under the room node `n`. Adds the
## footprints of floor props to `placed`, so spawns keep clear of them.
static func dress(b, id: String, placed: Array, n: Node3D) -> void:
	var room: Dictionary = b.rooms[id]
	var f := finish(b, id)
	var w := room_wear(b, id)
	var items: Array = []
	var arch := {"wear": w, "solid": false, "lights": false}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("realism|" + str(b.name_) + "|" + id)
	var inner := inner_rect(b, id)
	var holes: Array = b._holes(b.level_i + 1)
	var over_hole := func(p: Rect2) -> bool: return holes.any(func(q): return (q as Rect2).grow(0.3).intersects(p))
	var fixtures: Array = b.kit_fixtures.get(id, [])
	var glow := panel(b, id)
	var emergency: Array = []
	# ceiling
	var broken: Array = []
	if room.opts.get("open_top", false):
		pass    # no ceiling to hang a grid, services or fittings from
	elif f.ceiling == "grid":
		var y := ceiling_h(b, id)
		var nx := maxi(1, ceili(inner.size.x / 2.4 - 0.01))
		var nz := maxi(1, ceili(inner.size.y / 2.4 - 0.01))
		var sx := inner.size.x / (nx * 2.4)
		var sz := inner.size.y / (nz * 2.4)
		for i in nx:
			for j in nz:
				var cell := Rect2(inner.position + Vector2(i * 2.4 * sx, j * 2.4 * sz), Vector2(2.4 * sx, 2.4 * sz))
				if over_hole.call(cell):
					continue
				var lamp := fixtures.any(func(fx): return cell.has_point(fx[0]))
				var module := "kit_inst_ceiling_grid_240"
				if not lamp and w in ["abandoned", "contaminated"] and rng.randf() < BROKEN:
					module = "kit_inst_ceiling_broken_240"
					broken.append(cell)
				items.append([module, Transform3D(Basis.from_scale(Vector3(sx, 1, sz)), Vector3(cell.position.x, y, cell.position.y)), arch])
		for fx: Array in fixtures:
			var opts := arch.duplicate()
			if not fx[1]:
				opts["swap"] = {"light_panel": "pbr_plastic_white"}
			elif glow != "":
				opts["swap"] = {"light_panel": glow}
			items.append(["kit_inst_light_panel_060", Transform3D(Basis.IDENTITY, Vector3(fx[0].x, y, fx[0].y)), opts])
	else:
		if f.ceiling == "services":
			_services(b, id, f, inner, items, arch, over_hole)
		var y: float = float(room.h) - 0.34
		for fx: Array in fixtures:
			var opts := arch.duplicate()
			if not fx[1]:
				opts["swap"] = {"light_panel": "pbr_plastic_white"}
			elif glow != "":
				opts["swap"] = {"light_panel": glow}
			var along_x: bool = inner.size.x >= inner.size.y
			items.append(["kit_ind_light_batten_120", Transform3D(Basis.IDENTITY if along_x else Basis(Vector3.UP, PI * 0.5), Vector3(fx[0].x, y, fx[0].y)), opts])
	b.kit_broken[id] = broken
	# trims on full-height runs
	for run: Array in wall_runs(b, id):
		if not run[5]:
			continue
		if f.skirting != "":
			_line(b, id, run, f.skirting, 0.0, 0.0, items, arch)
		if f.rail != "":
			_line(b, id, run, f.rail, float(f.get("rail_y", 0.0)), 0.0, items, arch)
	# switches, sockets and an emergency light by the doors
	var doors: Array = []
	var open_edges: Array = []
	var side_idx := {"N": 0, "W": 1, "S": 2, "E": 3}
	for o: Dictionary in b.openings:
		var e: Dictionary = o.edge
		if (e.low != id and e.high != id) or o.kind in ["window", "observe"]:
			continue
		var mid: float = (o.lo + o.hi) * 0.5
		var at := Vector2(mid, e.at) if e.axis == "x" else Vector2(e.at, mid)
		doors.append(at)
		if o.kind == "merge":
			var side_name: String = b._side_of(e, id)
			var side_len: float = room.rect.size.x if e.axis == "x" else room.rect.size.y
			if float(o.hi) - float(o.lo) >= side_len * 0.5 and side_idx.has(side_name):
				var idx: int = side_idx[side_name]
				if not (idx in open_edges):
					open_edges.append(idx)
			continue
		var inward := _inward(e, id)
		var face: float = _thick(b, e) * 0.5 + LINE_OFF + LINE_T
		var n2 := Vector2(0, inward) if e.axis == "x" else Vector2(inward, 0)
		var along := Vector2(1, 0) if e.axis == "x" else Vector2(0, 1)
		var wall_at := func(u: float) -> Vector2: return (Vector2(u, e.at) if e.axis == "x" else Vector2(e.at, u)) + n2 * face
		var side: float = float(o.hi) + 0.25
		if side < float(e.hi) - 0.3:
			items.append(["kit_inst_switch_009", _on_wall(wall_at.call(side), n2, Base.FLOOR + 1.15), arch])
			items.append(["kit_inst_socket_009", _on_wall(wall_at.call(side + 0.12), n2, Base.FLOOR + 0.35), arch])
		if o.kind in ["door", "open"] and rng.randf() < 0.6:
			items.append(["kit_inst_light_emergency_030", _on_wall(wall_at.call(mid), n2, Base.FLOOR + Base.DOOR_H + 0.22), arch])
			var lp: Vector2 = wall_at.call(mid) + n2 * 0.2
			emergency.append(Vector3(lp.x, Base.FLOOR + Base.DOOR_H + 0.28, lp.y))
	# kit props in the free space
	var dress_kind: String = room.opts.kit.get("dress", f.dress)
	var caged: Array = []
	if dress_kind != "none":
		var keep: Array = b._keep_clear(true)
		var occupied: Array = placed.duplicate()
		occupied.append_array(keep)
		var dressed := KitDresser.dress({"rect": inner, "kind": dress_kind, "y": Base.FLOOR,
			"doors": doors, "open_edges": open_edges, "occupied": occupied, "seed": "%s|%s" % [b.name_, id], "options": {"wear": w, "lights": false}})
		for item: Array in dressed.items:
			items.append(item)
			if item[0] == "industrial_wall_lamp":
				var xf: Transform3D = item[1]
				caged.append(xf.origin + xf.basis.z * 0.3 + Vector3(0, 0.1, 0))
		for pair: Array in dressed.rects:
			if pair[0] != "electrical_panel" and pair[0] != "industrial_wall_lamp":
				placed.append(pair[1])
	b.kit_emergency[id] = emergency
	b.kit_caged[id] = caged
	var c: Vector2 = room.rect.get_center()
	var piece := Gen.piece(n, "map_kit", "Kit", Gen.at(Vector3(-c.x, -Base.FLOOR, -c.y)), {"items": items, "floor_y": float(b.level_y)})
	piece.set_meta("modules", items.size())

## A module standing on a wall face at `p`, facing into the room along `n2`.
static func _on_wall(p: Vector2, n2: Vector2, y: float) -> Transform3D:
	var z := Vector3(n2.x, 0, n2.y)
	var x := Vector3.UP.cross(z)
	return Transform3D(Basis(x, Vector3.UP, z), Vector3(p.x, y, p.y))

## Linear modules (+X along, +Z out of the wall) tiled along a run, the last one stretched.
static func _line(b, id: String, run: Array, module: String, y: float, out: float, items: Array, opts: Dictionary) -> void:
	var e: Dictionary = run[0]
	var inward := _inward(e, id)
	var face: float = _thick(b, e) * 0.5 + LINE_OFF + LINE_T + out
	var n3 := Vector3(0, 0, inward) if e.axis == "x" else Vector3(inward, 0, 0)
	var a3 := Vector3(1, 0, 0) if e.axis == "x" else Vector3(0, 0, 1)
	var u0: float = run[1]
	var u1: float = run[2]
	# The basis must be right-handed: x cross up = z. If not, run the other way.
	if a3.cross(Vector3.UP).dot(n3) < 0.0:
		a3 = -a3
		var swap := u0
		u0 = u1
		u1 = swap
	var length := absf(u1 - u0)
	var size := KitLib.size_of(module).x
	var count := maxi(1, ceili(length / size - 0.01))
	var stretch := length / (count * size)
	for i in count:
		var u := u0 + (a3.x + a3.z) * i * size * stretch
		var p := Vector3(u, Base.FLOOR + y, e.at) if e.axis == "x" else Vector3(e.at, Base.FLOOR + y, u)
		p += n3 * face
		items.append([module, Transform3D(Basis(a3 * stretch, Vector3.UP, n3), p), opts])

## Exposed services: two pipes along one long wall, a cable tray along the other, a duct
## down the middle of utility rooms. Pieces over stair wells are left out.
static func _services(b, id: String, f: Dictionary, inner: Rect2, items: Array, opts: Dictionary, over_hole: Callable) -> void:
	var h: float = b.rooms[id].h
	var along_x := inner.size.x >= inner.size.y
	var length := inner.size.x if along_x else inner.size.y
	var start := inner.position.x if along_x else inner.position.y
	var count := maxi(1, ceili(length / 2.4 - 0.01))
	var stretch := length / (count * 2.4)
	var basis := Basis.IDENTITY if along_x else Basis(Vector3.UP, -PI * 0.5)
	var lane := func(across: float, y: float, module: String, every_hanger: bool, o: Dictionary) -> void:
		for i in count:
			var u := start + i * 2.4 * stretch
			var p := Vector3(u, y, across) if along_x else Vector3(across, y, u)
			var cell := Rect2(Vector2(u, across - 0.3), Vector2(2.4 * stretch, 0.6)) if along_x else Rect2(Vector2(across - 0.3, u), Vector2(0.6, 2.4 * stretch))
			if over_hole.call(cell):
				continue
			items.append([module, Transform3D(basis * Basis.from_scale(Vector3(stretch, 1, 1)), p), o])
			if every_hanger:
				var mid := u + 1.2 * stretch
				var hp := Vector3(mid, y, across) if along_x else Vector3(across, y, mid)
				items.append(["kit_ind_pipe_hanger_015", Transform3D(basis, hp), o])
	var near := (inner.position.y if along_x else inner.position.x)
	var far := (inner.end.y if along_x else inner.end.x)
	var rusted := opts.duplicate()
	rusted["wear"] = ""
	rusted["variant"] = "rusted"
	lane.call(near + 0.21, h - 0.22, "kit_ind_pipe_straight_240", true, opts)
	lane.call(near + 0.21, h - 0.5, "kit_ind_pipe_straight_240", true, rusted)
	lane.call(far - 0.2, h - 0.75, "kit_inst_cabletray_240", false, opts)
	if f.get("duct", false):
		var mid := (near + far) * 0.5
		lane.call(mid, h - 0.6, "kit_ind_duct_straight_240", false, opts)

# ------------------------------------------------------------------ grime and debris

## KitGrunge decals for every kit room of the level, under `group_`.
static func grime(b, group_: Node3D) -> void:
	for id: String in b.rooms:
		if not is_kit(b, id) or b.rooms[id].recipe == "void":
			continue
		var doors: Array = []
		for o: Dictionary in b.openings:
			var e: Dictionary = o.edge
			if e.low == id or e.high == id:
				var mid: float = (o.lo + o.hi) * 0.5
				doors.append(Vector2(mid, e.at) if e.axis == "x" else Vector2(e.at, mid))
		var level := 1.0 if room_wear(b, id) in ["abandoned", "contaminated"] else 0.5
		# Rooms finished by recipe keep less placed grime than the hand-picked pilot rooms:
		# a building of 40 rooms at the pilot's density doubled its decals.
		if b.rooms[id].opts.kit.get("auto", false):
			level *= AUTO_GRIME
		for d: Decal in KitGrunge.dress({"rect": inner_rect(b, id), "y": Base.FLOOR, "h": ceiling_h(b, id), "doors": doors, "level": level, "seed": "%s|%s" % [b.name_, id]}):
			Gen.node(group_, d, "L%d%s%s" % [b.level_i, id.to_pascal_case(), d.name])

## Fallen ceiling tiles and their grit under each broken cell. Baked into the mess mesh.
static func debris(b, id: String) -> void:
	var cells: Array = b.kit_broken.get(id, [])
	var w := room_wear(b, id)
	var tile := KitLib.worn("pbr_drywall_white", w)
	var y: float = float(b.level_y) + Base.FLOOR
	for cell: Rect2 in cells:
		for i in 2 + b.rng.randi() % 3:
			var p: Vector2 = cell.get_center() + Vector2(b.rng.randfn(0.0, 0.5), b.rng.randfn(0.0, 0.5))
			var tilt := Vector3(b.rng.randf_range(-6, 6), b.rng.randf_range(0, 360), b.rng.randf_range(-6, 6))
			b.mess.box(tile, Vector3(p.x, y + 0.03 + i * 0.016, p.y), Vector3(b.rng.randf_range(0.3, 0.6), 0.014, b.rng.randf_range(0.3, 0.6)), 0.0, tilt)
		for i in 18:
			var p: Vector2 = cell.get_center() + Vector2(b.rng.randfn(0.0, 0.7), b.rng.randfn(0.0, 0.7))
			var s: float = b.rng.randf_range(0.03, 0.12)
			b.mess.box(tile, Vector3(p.x, y + 0.012, p.y), Vector3(s, 0.012, s * b.rng.randf_range(0.5, 1.4)), 0.0, Vector3(0, b.rng.randf_range(0, 360), 0))
