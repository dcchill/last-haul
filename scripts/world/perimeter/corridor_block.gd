class_name CorridorBlock
extends RefCounted
## Parametric multi-storey building on a double-loaded corridor along X. Used for
## the office park and the city blocks. Two 3 m corridor walls split the footprint
## into a north and a south band of rooms; U-stair cores sit at one or both ends of
## one band and climb to roof bulkheads. Floor programs list the rooms per band
## (the last room in a band takes the remaining width). Ground-floor rooms can open
## onto the street ("street": [offset, width]); "open" rooms merge with the corridor.
## An optional podium leaves the ground floor as an open parking level.
##
## Room spec entry: [width, recipe, {tag, door, door_w, door_mat, open, street, street_kind, recipe}]

const METAL := ["server", "armory", "cells", "vault"]

var z: ZonePerimeter
var b: BuildingKit
var title := "Building"
var x0 := 0.0
var x1 := 10.0
var zn := 0.0
var zs := 10.0
var c0 := 0.0
var c1 := 0.0
var floors := 2
var H := 3.6
var ext := "concrete_panel"
var trim := "concrete_dark"
var inn := "plaster"
var corr := "plaster"
var floor_mat := "carpet"
var ground_mat := "tile"
var podium := false
var front := "s"
var core_side := "n"
var core_ends: Array = ["w", "e"]
var end_doors: Array = ["w", "e"]
var programs: Array = []
## Ground-floor facade openings beyond the street doors: [side, world_along, width, kind, door_mat].
var entrances: Array = []
var seed_ := 0
var lit_every := 4
var boarded_every := 0
var win_spacing := 3.6
var win_w := 1.8
var light_color := Color(0.95, 0.92, 0.85)
var roof_props := true
var tagged: Dictionary = {}
var cores: Array = []
var rooms_by_floor: Array = []

func _init(zone: ZonePerimeter, title_: String, rect: Rect2, floors_: int, seed__: int, opts := {}) -> void:
	z = zone
	title = title_
	x0 = rect.position.x
	x1 = rect.end.x
	zn = rect.position.y
	zs = rect.end.y
	floors = floors_
	seed_ = seed__
	for k in opts:
		set(k, opts[k])
	var mid := (zn + zs) * 0.5
	c0 = mid - 1.5
	c1 = mid + 1.5
	for e in core_ends:
		var cx := x0 + 0.25 if e == "w" else x1 - 4.55
		var cz := c0 - Arch.CORE_D if core_side == "n" else c1
		cores.append(Vector2(cx, cz))

func rect() -> Rect2:
	return Rect2(x0, zn, x1 - x0, zs - zn)

func roof_y() -> float:
	return floors * H

func core_rects() -> Array:
	return cores.map(func(c): return Arch.core_rect(c.x, c.y))

func build() -> CorridorBlock:
	b = BuildingKit.new(z, title.replace(" ", "").replace("—", ""), Vector3.ZERO)
	z.bld(title, rect())
	z.keep_clear(rect().grow(2.0))
	_pocket_walls()
	for f in floors:
		if f == 0 and podium:
			_podium()
		else:
			_floor(f)
	b.interior(true)
	for c in cores:
		Arch.u_core(b, c.x, c.y, H, 0, floors, core_side == "n", true, "concrete_panel")
	b.interior(false)
	_pockets()
	_roof()
	return self

func finish() -> void:
	b.finish()

# ------------------------------------------------------------------ floors

func _program(f: int) -> Array:
	return programs[mini(f, programs.size() - 1)]

func _band(spec: Array, side: String, sd: int) -> Array:
	var has_core := side == core_side
	var out := []
	var a := x0
	var end := x1
	if has_core and "w" in core_ends:
		out.append({"x0": x0, "x1": x0 + 4.65, "kind": "core"})
		a = x0 + 4.65
	if has_core and "e" in core_ends:
		end = x1 - 4.55
	var r := RandomNumberGenerator.new()
	r.seed = sd
	var x := a
	for i in spec.size():
		var en: Array = spec[i]
		var slot: float = end - x if i == spec.size() - 1 else float(en[0])
		for part in Arch.split_room(slot, String(en[1]), en[2] if en.size() > 2 else {}):
			var wd: float = part[0]
			var kind: String = part[1]
			var room := {"x0": x, "x1": x + wd, "kind": kind}
			room.merge(part[2], true)
			if kind.begins_with("unit_"):
				# The entry hall is at the unit's west end.
				room.door = 0.35
				room.door_w = 1.15
				room.partitions = _unit_partitions(x, wd, kind)
			if not room.has("door"):
				room.door = 0.6 if wd < 4.5 else clampf(1.0 + r.randf() * wd * 0.35, 0.6, wd - 2.0)
			if not room.has("open"):
				room.open = r.randf() < 0.35 and not kind in METAL
			if kind in METAL and not room.has("door_mat"):
				room.door_mat = "metal"
			if room.has("street"):
				var st: Array = room.street
				var ex: Array = room.get("extra_doors", []).duplicate()
				ex.append([side, float(st[0]), float(st[1])])
				room.extra_doors = ex
			out.append(room)
			x += wd
	if has_core and "e" in core_ends:
		out.append({"x0": end, "x1": x1, "kind": "core"})
	# Rooms beside a core get a door into the closet behind it.
	if has_core and pocket_depth() >= 2.8:
		var band_z0 := zn if side == "n" else c1
		var p0 := zn if core_side == "n" else c1 + Arch.CORE_D
		var off := (p0 - band_z0) + (pocket_depth() - 1.25) * 0.5
		if "w" in core_ends and out.size() > 1:
			_add_extra(out[1], ["w", off, 1.25])
		if "e" in core_ends and out.size() > 1:
			_add_extra(out[out.size() - 2], ["e", off, 1.25])
	return out

func _add_extra(room: Dictionary, d: Array) -> void:
	if String(room.kind) in ["core", "void"]:
		return
	var ex: Array = room.get("extra_doors", []).duplicate()
	ex.append(d)
	room.extra_doors = ex

## Depth of the dead space between a stair core and the long facade behind it.
func pocket_depth() -> float:
	return (c0 - Arch.CORE_D - zn) if core_side == "n" else (zs - c1 - Arch.CORE_D)

func _floor(f: int) -> void:
	var y := f * H
	var prog := _program(f)
	var north := _band(prog[0], "n", seed_ + f * 17 + 1)
	var south := _band(prog[1], "s", seed_ + f * 17 + 2)
	if f == 0:
		b.slab(x0, zn, x1, zs, 0.03, 0.06, ground_mat)
	else:
		Arch.slab_holes(b, rect(), core_rects(), y, 0.25, floor_mat, "plaster")
	var recs := Arch.corridor_floor(b, y, H, x0, x1, zn, c0, c1, zs, north, south, inn, corr)
	rooms_by_floor.append(recs)
	# Facades: north and south long walls, then the two ends.
	for side in ["n", "s"]:
		var band: Array = north if side == "n" else south
		var avoid := band.map(func(r): return r.x0)
		for room in band:
			avoid.append_array(room.get("partitions", []))
		var extra := []
		if f == 0:
			for room in band:
				if room.has("street"):
					extra.append_array(_storefront(room))
			for e in entrances:
				if e[0] == side:
					extra.append({"at": float(e[1]) - x0, "w": float(e[2]), "h": 2.6 if e[3] == "gap" else 2.1, "kind": e[3], "door": e[4] if e.size() > 4 else "metal"})
		Arch.facade_x(b, zn if side == "n" else zs, x0, x1, y, H, ext, inn, side == "n", extra, avoid, win_spacing, boarded_every, win_w)
	for side in ["w", "e"]:
		var extra := []
		if side in core_ends:
			var c: Vector2 = cores[core_ends.find(side)]
			extra.append({"at": c.y - zn - 0.3, "w": Arch.CORE_D + 0.6, "kind": "skip"})
		if f == 0 and side in end_doors:
			extra.append({"at": c0 + 0.85 - zn, "w": 1.3, "h": 2.1, "kind": "door", "door": "metal"})
		Arch.facade_z(b, x0 if side == "w" else x1, zn, zs, y, H, ext, inn, side == "w", extra, [c0, c1], win_spacing, boarded_every, win_w)
	if f > 0:
		b.band(x0, zn, x1, zs, y, 0.3, 0.12, trim)
	# Rooms
	b.interior(true)
	for i in recs.size():
		var rec: Dictionary = recs[i]
		var room: Dictionary = rec.get("room", {})
		var tag: String = rec.get("tag", "")
		var fl: Interiors
		var sd := hash("%s-%d-%d" % [title, f, i])
		if rec.kind == "open":
			var rr: Rect2 = rec.rect
			var cside := "s" if rr.get_center().y < (c0 + c1) * 0.5 else "n"
			fl = Interiors.make(z, b, {"rect": rr, "door_wall": cside, "door_at": 0.0, "door_w": rr.size.x - 0.1, "extra_doors": rec.get("extra_doors", [])}, y, sd)
			fl.fill(String(room.get("recipe", "empty")))
		elif String(rec.kind).begins_with("unit_"):
			fl = _unit(rec, y, sd)
		else:
			rec["wall_h"] = H
			fl = Interiors.make(z, b, rec, y, sd)
			fl.fill(String(rec.kind))
		if tag != "":
			tagged[tag] = fl
		var lit: bool = absi(sd) % lit_every == 0 or String(rec.kind) in ["server", "armory"]
		fl.ceiling_light(H, light_color, 0.6, lit)
	b.interior(false)
	_corridor(f, north + south)

# ------------------------------------------------------------------ apartments

const UNIT_SERVICE := 3.8
const UNIT_HALL := 1.4
const UNIT_BEDROOM := 3.4

static func _unit_beds(kind: String) -> int:
	match kind:
		"unit_2bed": return 2
		"unit_1bed": return 1
	return 0

## Partition lines that reach the facade, so windows stay clear of them.
func _unit_partitions(x: float, wd: float, kind: String) -> Array:
	var beds := _unit_beds(kind)
	var out := []
	if beds > 0:
		var l := wd - beds * UNIT_BEDROOM
		for k in beds:
			out.append(x + l + k * UNIT_BEDROOM)
	return out

## One self-contained apartment. Entry, kitchen and bath sit on the windowless
## corridor side; living room and bedrooms get the facade. Bedrooms and the bath open
## off a private hall. Returns the living room.
func _unit(rec: Dictionary, y: float, sd: int) -> Interiors:
	var room: Dictionary = rec.room
	var kind: String = rec.kind
	var ux: float = room.x0
	var wd: float = float(room.x1) - ux
	var north: bool = rec.door_wall == "s"
	var zw: float = c0 if north else c1
	var zf: float = zn if north else zs
	var sgn := -1.0 if north else 1.0
	var dv := absf(zf - zw)
	var beds := _unit_beds(kind)
	var S := UNIT_SERVICE
	var along_u := func(v: float, u0: float, u1: float, ops: Array) -> void:
		b.wall_x(zw + sgn * v, ux + u0, ux + u1, y, H, 0.12, inn, inn, ops, true)
	var along_v := func(u: float, v0: float, v1: float, ops: Array) -> void:
		var out := []
		for o in ops:
			var c: Dictionary = o.duplicate()
			if north:
				c.at = (v1 - v0) - float(o.at) - float(o.w)
			out.append(c)
		b.wall_z(ux + u, minf(zw + sgn * v0, zw + sgn * v1), maxf(zw + sgn * v0, zw + sgn * v1), y, H, 0.12, inn, inn, out, true)
	var sub := func(u0: float, v0: float, u1: float, v1: float, recipe: String, salt: int) -> Interiors:
		var za := zw + sgn * v0
		var zb := zw + sgn * v1
		var r := Rect2(ux + u0 + 0.1, minf(za, zb) + 0.1, u1 - u0 - 0.2, absf(zb - za) - 0.2)
		var fl := Interiors.make(z, b, {"rect": r, "auto": true, "kind": recipe}, y, sd + salt)
		fl.fill(recipe)
		return fl
	var living: Interiors
	if beds == 0:
		var ub := minf(4.3, wd - 2.1)
		along_v.call(1.9, 0.0, S, [Zone.door(1.2, 1.1, "wood", true)])
		along_v.call(ub, 0.0, S, [])
		along_u.call(S, 0.0, wd, [Zone.gap(0.25, 1.4, 2.3), Zone.gap(ub + 0.2, wd - ub - 0.4, 2.3)])
		sub.call(0.0, 0.0, 1.9, S, "hall", 1)
		sub.call(1.9, 0.0, ub, S, "bath", 2)
		sub.call(ub, 0.0, wd, S, "kitchenette", 3)
		living = sub.call(0.0, S, wd, dv, "studio", 4)
		return living
	var l := wd - beds * UNIT_BEDROOM
	var r_w := wd - l
	var bath_w := minf(2.6, r_w)
	var hv := S + UNIT_HALL
	along_v.call(1.9, 0.0, S, [])
	along_u.call(S, 0.0, l, [Zone.gap(0.25, 1.4, 2.3), Zone.gap(2.2, maxf(l - 2.5, 1.2), 2.3)])
	along_v.call(l, 0.0, dv, [Zone.gap(S + 0.05, UNIT_HALL - 0.1, 2.3)])
	var service_ops := [Zone.door(0.7, 1.1, "wood", true)]
	var has_store := r_w - bath_w >= 1.2
	if has_store:
		along_v.call(l + bath_w, 0.0, S, [])
		service_ops.append(Zone.door(bath_w + 0.15, minf(0.95, r_w - bath_w - 0.3), "wood", false))
	along_u.call(S, l, wd, service_ops)
	var bed_ops := []
	for k in beds:
		bed_ops.append(Zone.door(k * UNIT_BEDROOM + 0.6, 1.1, "wood", k == 0))
	along_u.call(hv, l, wd, bed_ops)
	if beds == 2:
		along_v.call(l + UNIT_BEDROOM, hv, dv, [])
	sub.call(0.0, 0.0, 1.9, S, "hall", 1)
	sub.call(1.9, 0.0, l, S, "kitchen", 2)
	sub.call(l, 0.0, l + bath_w, S, "bath", 3)
	if has_store:
		sub.call(l + bath_w, 0.0, wd, S, "laundry" if r_w - bath_w >= 2.6 else "closet", 4)
	sub.call(l, S, wd, hv, "hall", 5)
	living = sub.call(0.0, S, l, dv, "living", 6)
	sub.call(l, hv, l + UNIT_BEDROOM, dv, "bedroom", 7)
	if beds == 2:
		sub.call(l + UNIT_BEDROOM, hv, wd, dv, "kids", 8)
	return living

## Storefront: a smashed entrance with big glass panes either side.
func _storefront(room: Dictionary) -> Array:
	var st: Array = room.street
	var da: float = float(room.x0) + float(st[0])
	var dw: float = st[1]
	if room.get("street_kind", "gap") == "door":
		return [{"at": da - x0, "w": dw, "h": 2.1, "kind": "door", "door": "metal"}]
	var out := [{"at": da - x0, "w": dw, "h": 2.5, "kind": "gap"}]
	var left := Vector2(float(room.x0) + 0.6, da - 0.5)
	var right := Vector2(da + dw + 0.5, float(room.x1) - 0.6)
	for span in [left, right]:
		var w: float = minf(span.y - span.x, 4.0)
		if w >= 1.4:
			var at: float = span.x if span == right else span.y - w
			out.append({"at": at - x0, "w": w, "h": 1.9, "sill": 0.5, "kind": "window", "glass": true})
	return out

func _corridor(f: int, rooms: Array) -> void:
	var y := f * H
	var zc := (c0 + c1) * 0.5
	var x := x0 + 8.0
	var k := 0
	while x < x1 - 5.0:
		if k % 2 == 0:
			b.light(Vector3(x, y + H - 0.05, zc), Color(1.0, 0.3, 0.18), 0.8, 8.0, false, "light_emergency")
		else:
			b.furnish("light_ceiling_off", Vector3(x, y + H - 0.05, zc), 0.0, false)
		x += 12.0
		k += 1
	var r := RandomNumberGenerator.new()
	r.seed = seed_ + 400 + f
	var door_xs := []
	for room in rooms:
		if not String(room.kind) in ["core", "open", "void"]:
			door_xs.append(float(room.x0) + float(room.door) + 0.6)
	var n := int((x1 - x0) / 18.0) + 1
	var items := ["chair", "boxes", "trash_bags", "plant_pot", "water_cooler", "chair", "boxes"]
	for i in n:
		var cx := r.randf_range(x0 + 7, x1 - 7)
		var ok := false
		for tries in 12:
			ok = true
			for dx in door_xs:
				if absf(cx - float(dx)) < 2.6:
					ok = false
					break
			if ok:
				break
			cx = r.randf_range(x0 + 7, x1 - 7)
		if not ok:
			continue
		var item: String = items[i % items.size()]
		b.furnish(item, Vector3(cx, y, zc + (0.45 if i % 2 == 0 else -0.45)), r.randf_range(-15, 15), item != "trash_bags")
	z.ground_mark(Vector3(r.randf_range(x0 + 6, x1 - 6), y, zc + r.randf_range(-1.0, 1.0)), ["blood", "drag", "stain"][f % 3], 1.0)
	z.loose(b.root, Vector3(r.randf_range(x0 + 8, x1 - 8), y + 0.03, zc + 0.8), "loose_tech" if f % 2 == 0 else "loose_ammo", 0.35)

## Walls of the closets behind the stair cores. Built first, so the rooms beside
## them know where the closet doors are.
func _pocket_walls() -> void:
	var depth := pocket_depth()
	if depth < 1.0:
		return
	for i in cores.size():
		var c: Vector2 = cores[i]
		var west: bool = core_ends[i] == "w"
		var p0 := zn if core_side == "n" else c.y + Arch.CORE_D
		var p1 := c.y if core_side == "n" else zs
		var wx := x0 + 4.65 if west else x1 - 4.55
		for f in floors:
			if f == 0 and podium:
				continue
			var ops := []
			if depth >= 2.8:
				ops.append({"at": (depth - 1.25) * 0.5, "w": 1.25, "h": 2.1, "kind": "door", "door": "wood", "open": f % 2 == 0})
			b.interior(true)
			b.wall_z(wx, p0, p1, f * H, H, 0.15, inn, inn, ops, true)
			b.interior(false)

## Closets in the dead space behind each stair core, opening into the next room.
func _pockets() -> void:
	for i in cores.size():
		var c: Vector2 = cores[i]
		var west: bool = core_ends[i] == "w"
		var p0 := zn if core_side == "n" else c.y + Arch.CORE_D
		var depth := pocket_depth()
		if depth < 1.0:
			continue
		var wx := x0 + 4.65 if west else x1 - 4.55
		for f in floors:
			if f == 0 and podium:
				continue
			var y := f * H
			b.interior(true)
			if depth >= 3.4:
				var rr := Rect2(minf(wx, c.x) + (0.1 if west else 0.25), p0 + 0.2, 4.2, depth - 0.4)
				if not west:
					rr.position.x = wx + 0.1
				var fl := Interiors.make(z, b, {"rect": rr, "door_wall": "e" if west else "w", "door_at": (depth - 1.25) * 0.5 - 0.2, "door_w": 1.25}, y, seed_ + 70 + f * 3 + i)
				fl.fill("supply" if (f + i) % 2 == 0 else "storage")
			b.interior(false)

# ------------------------------------------------------------------ podium and roof

## Open parking level: columns on a 9 m grid, vehicle openings in both end walls.
func _podium() -> void:
	b.slab(x0, zn, x1, zs, 0.03, 0.06, "concrete")
	var crs := core_rects()
	var x := x0 + 0.4
	while x <= x1 - 0.3:
		for zc in [zn + 0.4, (zn + zs) * 0.5, zs - 0.4]:
			var hit := false
			for cr in crs:
				if (cr as Rect2).grow(0.6).has_point(Vector2(x, zc)):
					hit = true
			if not hit:
				b.column(x, zc, 0.0, H, 0.6, "concrete_panel")
		x += 9.0
	for side in ["w", "e"]:
		var extra := []
		if side in core_ends:
			var c: Vector2 = cores[core_ends.find(side)]
			extra.append({"at": c.y - zn - 0.3, "w": Arch.CORE_D + 0.6, "kind": "skip"})
		extra.append({"at": c0 + 1.5 - zn, "w": 6.0, "h": 2.8, "kind": "gap"})
		b.wall_z(x0 if side == "w" else x1, zn, zs, 0.0, H, 0.3, ext if side == "w" else "concrete", "concrete" if side == "w" else ext, extra.filter(func(o): return o.kind != "skip"))
	# Bays along both long sides, an aisle down the middle.
	var mk := b.mk
	var bx := x0 + 6.0
	while bx < x1 - 6.0:
		for zl in [zn + 5.4, zs - 5.4]:
			mk.box("paint_white", Vector3(bx, 0.035, zl), Vector3(0.12, 0.01, 5.0))
		bx += 2.8
	mk.box("paint_white", Vector3((x0 + x1) * 0.5, 0.035, c0 - 0.2), Vector3(x1 - x0 - 12.0, 0.01, 0.15))
	mk.box("paint_white", Vector3((x0 + x1) * 0.5, 0.035, c1 + 0.2), Vector3(x1 - x0 - 12.0, 0.01, 0.15))
	for i in 5:
		var lp := Vector3(x0 + 12.0 + i * (x1 - x0 - 24.0) / 4.0, H - 0.1, (zn + zs) * 0.5)
		if i % 2 == 0:
			b.light(lp, Color(1.0, 0.78, 0.45), 0.9, 12.0, false, "light_ceiling")
		else:
			b.furnish("light_ceiling_off", lp, 0.0, false)

func _roof() -> void:
	var y := roof_y()
	Arch.slab_holes(b, rect(), core_rects(), y, 0.3, "roof_felt", "plaster")
	b.parapet(x0, zn, x1, zs, y, 1.0, 0.25, trim)
	if not roof_props:
		return
	var r := RandomNumberGenerator.new()
	r.seed = seed_ + 900
	var n := maxi(2, int((x1 - x0) / 22.0))
	for i in n:
		var px := lerpf(x0 + 8.0, x1 - 8.0, (i + 0.5) / n)
		var pz := lerpf(zn + 4.0, zs - 4.0, 0.25 if i % 2 == 0 else 0.75)
		if _on_core(Vector2(px, pz), 3.0):
			continue
		z.prop(b.root, "hvac", Vector3(px, y, pz), 90.0 if i % 3 == 0 else 0.0)
	var wt := Vector3(lerpf(x0, x1, 0.62), y, lerpf(zn, zs, 0.5))
	if not _on_core(Vector2(wt.x, wt.z), 4.0):
		z.prop(b.root, "water_tank", wt, 0)

func _on_core(p: Vector2, m: float) -> bool:
	for cr in core_rects():
		if (cr as Rect2).grow(m).has_point(p):
			return true
	return false

# ------------------------------------------------------------------ helpers for builders

## Kit-space point at the middle of the corridor on floor f.
func corridor_point(f: int, t := 0.5) -> Vector3:
	return Vector3(lerpf(x0 + 6.0, x1 - 6.0, t), f * H, (c0 + c1) * 0.5)

## Centre of the stair-core landing on floor f (inside the core, by its door).
func core_point(i: int, f: int) -> Vector3:
	var c: Vector2 = cores[i]
	var zl := c.y + Arch.CORE_D - 0.9 if core_side == "n" else c.y + 0.9
	return Vector3(c.x + 1.2, f * H, zl)

func room_center(tag: String) -> Vector3:
	if not tagged.has(tag):
		return Vector3.INF
	return (tagged[tag] as Interiors).center()
