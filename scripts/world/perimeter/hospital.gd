class_name Hospital
extends RefCounted
## MedTac Central. A three-storey north wing on a double-loaded corridor (x -110..20,
## z -128..-102) with a two-storey main block to the south (x -62..-18, z -102..-58)
## whose roof is the helipad. Stair cores at both wing ends and in the main block;
## an exterior fire escape climbs the west face of the main block to the helipad.
## Floor 0: lobby, ER, radiology, pharmacy + vault, security, records, cafeteria, dock.
## Floor 1: wards, nurse stations, ICU, clinical labs.
## Floor 2: BIO-DIV research (Cohort S), cold store, isolation, executive offices, servers.

const H := 4.0
const X0 := -110.0
const X1 := 20.0
const ZN := -128.0
const ZS := -102.0
const C0 := -117.0
const C1 := -113.0
const SX0 := -62.0
const SX1 := -18.0
const SZ := -58.0
const EXT := "concrete_white"
const INN := "plaster"
const CORR := "plaster_green"
const METAL_DOORS := ["vault", "server", "cold", "isolation", "security", "biolab", "dock"]

var z: ZonePerimeter
var w: BuildingKit
var s: BuildingKit
var west_core := Vector2(-109.75, -124.4)
var east_core := Vector2(15.45, -124.4)
var stem_core := Vector2(-40.4, -79.4)
var tagged: Dictionary = {}

func _init(zone: ZonePerimeter) -> void:
	z = zone

func build() -> void:
	w = BuildingKit.new(z, "HospitalWing", Vector3.ZERO)
	s = BuildingKit.new(z, "HospitalMain", Vector3.ZERO)
	z.bld("MedTac Central — North Wing", Rect2(X0, ZN, X1 - X0, ZS - ZN))
	z.bld("MedTac Central — Main Block", Rect2(SX0, ZS, SX1 - SX0, SZ - ZS))
	z.poi("MedTac Central Hospital", Vector2(-45, -115))
	z.keep_clear(Rect2(X0 - 3, ZN - 3, X1 - X0 + 6, ZS - ZN + 6))
	z.keep_clear(Rect2(SX0 - 5, ZS, SX1 - SX0 + 8, SZ - ZS + 5))
	_wing_floor(0)
	_wing_floor(1)
	_wing_floor(2)
	w.interior(true)
	Arch.u_core(w, west_core.x, west_core.y, H, 0, 3, true, true, "concrete_panel")
	Arch.u_core(w, east_core.x, east_core.y, H, 0, 3, true, true, "concrete_panel")
	w.interior(false)
	_wing_roof()
	_main_block()
	_fire_escape()
	_helipad()
	_specials()
	_spawns()
	w.finish()
	s.finish()

func _core_rects() -> Array:
	return [Arch.core_rect(west_core.x, west_core.y), Arch.core_rect(east_core.x, east_core.y)]

## Room list along a band. Each spec entry: [width, recipe, {opts}].
func _rooms(x: float, spec: Array, seed_: int) -> Array:
	var out := []
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	for e in spec:
		for part in Arch.split_room(float(e[0]), String(e[1]), e[2] if e.size() > 2 else {}):
			var wd: float = part[0]
			var kind: String = part[1]
			var room := {"x0": x, "x1": x + wd, "kind": kind}
			room.merge(part[2], true)
			if not room.has("door"):
				room.door = 0.6 if wd < 4.5 else clampf(1.0 + r.randf() * (wd * 0.35), 0.6, wd - 2.0)
			if not room.has("open"):
				room.open = r.randf() < 0.4 and not kind in METAL_DOORS
			if kind in METAL_DOORS and not room.has("door_mat"):
				room.door_mat = "metal"
			out.append(room)
			x += wd
	return out

func _floor_spec(f: int) -> Array:
	match f:
		0:
			return [
				_rooms(X0, [[4.65, "core"], [10, "security", {"tag": "security"}], [12, "records"], [9, "storage"], [6, "restroom"],
					[8.35, "break"], [20, "dock", {"tag": "dock", "door": 8.0, "door_w": 1.6, "extra_doors": [["n", 3.0, 6.0]]}], [10, "storage", {"tag": "maint"}],
					[24, "cafeteria", {"tag": "cafeteria", "door": 10.0}], [10.45, "office"], [11, "office"], [4.55, "core"]], 101),
				_rooms(X0, [[12, "office", {"tag": "admissions"}], [6, "restroom"], [10, "storage"], [20, "lab", {"tag": "clinlab0"}],
					[44, "open", {"tag": "atrium0"}], [10, "records"], [12, "office"], [16, "storage"]], 102),
			]
		1:
			return [
				_rooms(X0, [[4.65, "core"], [12, "ward", {"tag": "ward_a"}], [12, "ward"], [7, "nurse"], [6, "restroom"], [13, "ward", {"tag": "ward_b"}], [12, "ward"],
					[14, "icu", {"tag": "icu_n"}], [12, "ward"], [8, "storage"], [12, "ward"], [12.8, "ward", {"tag": "ward_c"}], [4.55, "core"]], 111),
				_rooms(X0, [[12, "ward"], [6, "restroom"], [8, "nurse"], [10, "storage"], [12, "ward"], [44, "open", {"tag": "atrium1"}],
					[14, "icu"], [12, "ward", {"tag": "ward_d"}], [12, "ward"]], 112),
			]
		_:
			return [
				_rooms(X0, [[4.65, "core"], [16, "biolab", {"tag": "biolab_main"}], [15, "biolab"], [6, "restroom"], [10, "cold", {"tag": "cold"}], [6, "isolation"],
					[6, "isolation", {"tag": "iso"}], [6, "isolation"], [10, "server", {"tag": "server"}], [12, "exec", {"tag": "exec"}], [12, "exec"],
					[10, "meeting"], [11.8, "office"], [4.55, "core"]], 121),
				_rooms(X0, [[12, "lab"], [6, "restroom"], [14, "lab", {"tag": "lab_f2"}], [8, "storage"], [8, "supply"], [14, "storage", {"tag": "roof_door", "door_mat": "metal", "extra_doors": [["s", 6.0, 1.3]]}],
					[14, "office"], [16, "records"], [14, "biolab", {"tag": "biolab_s"}], [12, "exec"], [12, "office"]], 122),
			]

func _wing_floor(f: int) -> void:
	var y := f * H
	var spec := _floor_spec(f)
	var north: Array = spec[0]
	var south: Array = spec[1]
	if f == 0:
		w.slab(X0, ZN, X1, ZS, 0.03, 0.06, "lino")
	else:
		Arch.slab_holes(w, Rect2(X0, ZN, X1 - X0, ZS - ZN), _core_rects(), y, 0.25, "lino", "plaster")
	var recs := Arch.corridor_floor(w, y, H, X0, X1, ZN, C0, C1, ZS, north, south, INN, CORR)
	# Facades
	var avoid_n := north.map(func(r): return r.x0)
	var avoid_s := south.map(func(r): return r.x0)
	var extra_n := []
	if f == 0:
		extra_n.append({"at": -57.0 - X0, "w": 6.0, "h": 3.6, "kind": "gap"})
	Arch.facade_x(w, ZN, X0, X1, y, H, EXT, INN, true, extra_n, avoid_n)
	if f < 2:
		Arch.facade_x(w, ZS, X0, SX0, y, H, EXT, INN, false, [], avoid_s)
		Arch.facade_x(w, ZS, SX1, X1, y, H, EXT, INN, false, [], avoid_s)
	else:
		Arch.facade_x(w, ZS, X0, X1, y, H, EXT, INN, false, [{"at": -56.0 - X0, "w": 1.3, "h": 2.1, "kind": "door", "door": "metal"}], avoid_s)
	var core_skip := {"at": west_core.y - ZN, "w": Arch.CORE_D, "kind": "skip"}
	var east_skip := {"at": east_core.y - ZN, "w": Arch.CORE_D, "kind": "skip"}
	var end_w := [core_skip]
	var end_e := [east_skip]
	if f == 0:
		end_w.append({"at": -115.65 - ZN, "w": 1.3, "h": 2.1, "kind": "door", "door": "metal"})
		end_e.append({"at": -115.65 - ZN, "w": 1.3, "h": 2.1, "kind": "door", "door": "metal"})
	Arch.facade_z(w, X0, ZN, ZS, y, H, EXT, INN, true, end_w, [C0, C1])
	Arch.facade_z(w, X1, ZN, ZS, y, H, EXT, INN, false, end_e, [C0, C1])
	# Floor line band (north, west, east faces).
	if f > 0:
		w.mk.box("concrete_panel", Vector3((X0 + X1) * 0.5, y, ZN - 0.2), Vector3(X1 - X0 + 0.5, 0.3, 0.12))
		w.mk.box("concrete_panel", Vector3(X0 - 0.2, y, (ZN + ZS) * 0.5), Vector3(0.12, 0.3, ZS - ZN))
		w.mk.box("concrete_panel", Vector3(X1 + 0.2, y, (ZN + ZS) * 0.5), Vector3(0.12, 0.3, ZS - ZN))
	# Rooms
	w.interior(true)
	for i in recs.size():
		var rec: Dictionary = recs[i]
		var kind: String = rec.kind
		var tag: String = rec.get("tag", "")
		if kind == "open":
			_atrium(rec, y, f)
			continue
		rec["wall_h"] = H
		var fl := Interiors.make(z, w, rec, y, hash("hosp-%d-%d" % [f, i]))
		fl.fill(kind)
		if tag != "":
			tagged[tag] = fl
		var lit := (i + f) % 3 == 0 or kind in ["icu", "biolab", "server", "cold"]
		var col := Color(0.75, 0.95, 0.85) if kind in ["biolab", "cold"] else Color(0.95, 0.92, 0.85)
		fl.ceiling_light(H, col, 0.7, lit)
	w.interior(false)
	# Corridor lights: emergency strips every 18 m, a few dead fixtures between.
	var x := X0 + 9.0
	var k := 0
	while x < X1 - 4.0:
		if k % 2 == 0:
			w.light(Vector3(x, y + H - 0.05, -115.0), Color(1.0, 0.25, 0.15) if f != 2 else Color(0.6, 1.0, 0.8), 0.9, 9.0, false, "light_emergency")
		else:
			w.furnish("light_ceiling_off", Vector3(x, y + H - 0.05, -115.0), 0.0, false)
		x += 9.0
		k += 1
	# Corridor clutter
	var r := RandomNumberGenerator.new()
	r.seed = 330 + f
	# Keep clutter on the corridor centre line and away from doorways.
	var door_xs := []
	for room in north + south:
		if not String(room.kind) in ["core", "open"]:
			door_xs.append(float(room.x0) + float(room.door) + 0.6)
	for i in 7:
		var cx := r.randf_range(X0 + 8, X1 - 8)
		for tries in 12:
			var bad := false
			for dx in door_xs:
				if absf(cx - float(dx)) < 2.6:
					bad = true
					break
			if not bad:
				break
			cx = r.randf_range(X0 + 8, X1 - 8)
		var item: String = ["gurney", "wheelchair", "iv_stand", "gurney_tipped", "chair", "boxes", "body_bag"][i]
		w.furnish(item, Vector3(cx, y, -115.0 + (0.45 if i % 2 == 0 else -0.45)), r.randf_range(-12, 12) + (90.0 if item in ["gurney", "gurney_tipped", "body_bag"] else 0.0), item != "body_bag")
	for i in 3:
		z.ground_mark(Vector3(r.randf_range(X0 + 6, X1 - 6), y, -115.0 + r.randf_range(-1.2, 1.2)), ["blood", "drag", "stain"][i], 1.0)
	z.loose(w.root, Vector3(r.randf_range(X0 + 10, X1 - 10), y + 0.03, -114.2), "loose_med", 0.4)
	z.loose(w.root, Vector3(r.randf_range(X0 + 10, X1 - 10), y + 0.03, -115.8), "loose_ammo", 0.3)
	z.landmarks["hosp_f%d_corridor_w" % f] = Vector3(-98, y, -115)
	z.landmarks["hosp_f%d_corridor_e" % f] = Vector3(8, y, -115)

## Open waiting area where the corridor meets the main block (floors 0 and 1).
func _atrium(rec: Dictionary, y: float, f: int) -> void:
	var rect: Rect2 = rec.rect
	var fl := Interiors.make(z, w, {"rect": rect, "door_wall": "n", "door_at": rect.size.x * 0.5 - 4.0, "door_w": 8.0}, y, 900 + f)
	fl.deco_at("nurse_station", 0.2, 0.45, 0.0)
	for i in 3:
		fl.deco_at("chair", 0.62 + i * 0.05, 0.25, 180.0)
		fl.deco_at("chair", 0.62 + i * 0.05, 0.75, 0.0)
	fl.deco_at("plant_pot", 0.95, 0.3)
	fl.deco_at("vending", 0.97, 0.75, -90.0)
	fl.loot_at("med_cabinet", 0.08, 0.2, 90.0, "Supply Cart", "medical_cabinet")
	fl.deco_at("gurney_tipped", 0.82, 0.55, 40.0)
	fl.mark("blood", 0.75, 0.5, 1.4)
	w.light(Vector3(rect.get_center().x, y + H - 0.05, rect.get_center().y), Color(1.0, 0.3, 0.18), 1.0, 12.0, false, "light_emergency")

func _wing_roof() -> void:
	Arch.slab_holes(w, Rect2(X0, ZN, X1 - X0, ZS - ZN), _core_rects(), 3 * H, 0.3, "roof_felt", "plaster")
	w.parapet(X0, ZN, X1, ZS, 3 * H, 1.0)
	w.mk.box("concrete_panel", Vector3((X0 + X1) * 0.5, 3 * H + 1.05, ZN + 0.12), Vector3(X1 - X0, 0.1, 0.4))
	for p in [Vector3(-90, 12, -122), Vector3(-70, 12, -108), Vector3(-30, 12, -123), Vector3(-5, 12, -108)]:
		z.prop(w.root, "hvac", p, 90 if int(p.x) % 20 == 0 else 0)
	z.prop(w.root, "water_tank", Vector3(-50, 12, -121), 0)
	z.prop(w.root, "crate", Vector3(4, 12, -106), 20)
	z.container(w.root, "crate_mil", Vector3(-58, 12, -107), 90, "Sniper's Nest Crate", "weapon_crate")
	z.prop(w.root, "sandbags", Vector3(-58, 12, -104.2), 0)
	z.prop(w.root, "body_bag", Vector3(-55, 12, -106), 70, false)
	z.landmarks["hosp_wing_roof"] = Vector3(-45, 12, -118)

# ------------------------------------------------------------------ main block (two floors + helipad roof)

func _main_block() -> void:
	var b := s
	var core := Arch.core_rect(stem_core.x, stem_core.y)
	b.interior(true)
	Arch.u_core(b, stem_core.x, stem_core.y, H, 0, 2, false, true, "concrete_panel")
	b.interior(false)
	# Slabs: ground, floor 1 (lobby is double height), roof.
	b.slab(SX0, ZS, SX1, SZ, 0.03, 0.06, "tile_white")
	Arch.slab_holes(b, Rect2(SX0, ZS, SX1 - SX0, -72.0 - ZS), [core], H, 0.25, "lino", "plaster")
	# Exterior walls
	for f in 2:
		var y := f * H
		var ew := []
		if f == 0:
			ew.append({"at": -82.0 - ZS, "w": 4.0, "h": 3.2, "kind": "gap"})
		Arch.facade_z(b, SX0, ZS, SZ, y, H, EXT, INN, true, ew, [-87.0, -72.0])
		Arch.facade_z(b, SX1, ZS, SZ, y, H, EXT, INN, false, [], [-87.0, -72.0, -80.0])
		var es := []
		if f == 0:
			es.append({"at": -43.0 - SX0, "w": 6.0, "h": 3.0, "kind": "gap"})
			Arch.facade_x(b, SZ, SX0, SX1, y, H, EXT, INN, false, es, [], 4.4, 0, 2.4)
		else:
			Arch.facade_x(b, SZ, SX0, SX1, y, H, EXT, INN, false, es, [], 4.4, 0, 3.0)
		b.mk.box("concrete_panel", Vector3((SX0 + SX1) * 0.5, y + H, SZ + 0.2), Vector3(SX1 - SX0 + 0.5, 0.3, 0.12))
	# --- Floor 0 partitions
	var y0 := 0.0
	b.interior(true)
	b.wall_z(-44, ZS, -72, y0, H, 0.15, INN, CORR, [Zone.door(6.0), Zone.door(22.0, 1.3, "wood", true)], true)
	b.wall_z(-36, ZS, stem_core.y, y0, H, 0.15, CORR, INN, [Zone.door(6.0, 1.3, "metal"), Zone.door(17.0)], true)
	b.wall_x(-87, SX0, -44, y0, H, 0.15, INN, INN, [], true)
	b.wall_x(-87, -36, SX1, y0, H, 0.15, INN, INN, [], true)
	b.wall_x(ZS, SX0, -44, y0, H, 0.15, CORR, INN, [], true)
	b.wall_x(ZS, -36, SX1, y0, H, 0.15, CORR, INN, [], true)
	b.wall_x(-72, SX0, -44, y0, H, 0.15, INN, INN, [Zone.door(8.0, 1.6, "wood", true)], true)
	b.wall_x(-72, -36, SX1, y0, H, 0.15, INN, INN, [{"at": 6.0, "w": 5.0, "h": 1.1, "sill": 1.05, "kind": "window"}], true)
	# Pharmacy vault (hard walls)
	b.wall_z(-24, -87, -80, y0, H, 0.3, INN, "concrete_panel", [{"at": 4.6, "w": 1.3, "h": 2.1, "kind": "door", "door": "metal"}])
	b.wall_x(-80, -24, SX1, y0, H, 0.3, "concrete_panel", INN, [])
	# --- Floor 1 partitions
	var y1 := H
	b.wall_z(-44, ZS, -72, y1, H, 0.15, INN, CORR, [Zone.door(6.0, 1.25, "wood", true), Zone.door(20.0)], true)
	b.wall_z(-36, ZS, stem_core.y, y1, H, 0.15, CORR, INN, [Zone.door(6.0), Zone.door(17.0, 1.25, "wood", true)], true)
	b.wall_x(-87, SX0, -44, y1, H, 0.15, INN, INN, [], true)
	b.wall_x(-87, -36, SX1, y1, H, 0.15, INN, INN, [], true)
	b.wall_x(ZS, SX0, -44, y1, H, 0.15, CORR, INN, [], true)
	b.wall_x(ZS, -36, SX1, y1, H, 0.15, CORR, INN, [], true)
	# Gallery walls over the double-height lobby
	b.wall_x(-72, SX0, -44, y1, H, 0.15, INN, INN, [{"at": 2.0, "w": 4.0, "h": 1.4, "sill": 1.0, "kind": "window", "glass": true}, {"at": 11.0, "w": 4.0, "h": 1.4, "sill": 1.0, "kind": "window", "glass": true}], true)
	b.wall_x(-72, -36, SX1, y1, H, 0.15, INN, INN, [{"at": 3.0, "w": 4.0, "h": 1.4, "sill": 1.0, "kind": "window", "glass": true}, {"at": 11.0, "w": 4.0, "h": 1.4, "sill": 1.0, "kind": "window", "glass": true}], true)
	b.block("steel", Vector3(-42.2, y1 + 0.5, -72.0), Vector3(3.6, 1.0, 0.06))
	b.block("steel", Vector3(-42.2, y1 + 1.0, -72.0), Vector3(3.6, 0.05, 0.12))
	b.interior(false)
	# --- Rooms, floor 0
	# [rect (walls on its edges), recipe, door wall, door offset (from the clear rect), door width, tag, extra doors]
	var rooms0 := [
		[Rect2(SX0, -72, SX1 - SX0, 14), "lobby", "s", 18.8, 6.0, "lobby", [["n", 7.8, 1.6], ["n", 17.8, 3.6], ["n", 31.8, 5.0]]],
		[Rect2(SX0, -87, 18, 15), "er", "e", 6.8, 1.3, "er", [["w", 4.8, 4.0], ["s", 7.8, 1.6]]],
		[Rect2(SX0, ZS, 18, 15), "radiology", "e", 5.8, 1.25, "radiology", []],
		[Rect2(-36, ZS, 18, 15), "security", "w", 5.8, 1.3, "security_main", []],
		# ["e", 4.4] keeps the pharmacy shelving out of the vault doorway.
		[Rect2(-36, -87, 12, 15), "pharmacy", "w", 1.8, 1.25, "pharmacy", [["s", 5.8, 5.0], ["e", 6.4, 1.3], ["e", 4.4, 1.3]]],
		[Rect2(-24, -87, 6, 7), "vault", "w", 4.4, 1.3, "vault", []],
	]
	b.interior(true)
	for i in rooms0.size():
		_main_room(rooms0[i], 0.0, 700 + i)
	# --- Rooms, floor 1
	var rooms1 := [
		[Rect2(SX0, ZS, 18, 15), "icu", "e", 5.8, 1.25, "icu_main", []],
		[Rect2(SX0, -87, 18, 15), "lab", "e", 4.8, 1.25, "clinlab1", []],
		[Rect2(-36, ZS, 18, 15), "lab", "w", 5.8, 1.25, "clinlab2", []],
		[Rect2(-36, -87, 18, 15), "nurse", "w", 1.8, 1.25, "", []],
	]
	for i in rooms1.size():
		_main_room(rooms1[i], H, 760 + i)
	b.interior(false)
	# Lights
	b.light(Vector3(-40, 7.8, -65), Color(0.95, 0.92, 0.85), 1.4, 14.0, true, "light_ceiling")
	b.light(Vector3(-42, H - 0.05, -92), Color(1.0, 0.25, 0.15), 1.0, 10.0, false, "light_emergency")
	b.light(Vector3(-42, 2 * H - 0.05, -92), Color(1.0, 0.25, 0.15), 1.0, 10.0, false, "light_emergency")
	b.light(Vector3(-53, H - 0.05, -80), Color(1.0, 0.3, 0.2), 1.2, 10.0, false, "light_emergency")
	b.light(Vector3(-27, H - 0.05, -78), Color(0.85, 0.95, 1.0), 0.8, 9.0, false, "light_ceiling")
	# Facade: entrance canopy, signs, red cross.
	b.block("concrete_panel", Vector3(-40, 3.3, SZ + 2.2), Vector3(10.0, 0.25, 4.4))
	for xc in [-44.5, -35.5]:
		b.column(xc, SZ + 4.0, 0, 3.2, 0.3, "concrete_panel")
	b.sign("MEDTAC CENTRAL", Vector3(-40, 5.6, SZ + 0.2), 0, 1.0, Color(0.2, 0.35, 0.6), "metal_white", Vector2(9.0, 1.4))
	b.sign("MAIN ENTRANCE", Vector3(-40, 3.6, SZ + 4.42), 0, 0.3, Color(0.9, 0.9, 0.86))
	b.block("medical_red", Vector3(-25, 6.2, SZ + 0.18), Vector3(1.6, 0.5, 0.06))
	b.block("medical_red", Vector3(-25, 6.2, SZ + 0.18), Vector3(0.5, 1.6, 0.06))
	b.sign("EMERGENCY", Vector3(SX0 - 0.2, 3.7, -80), -90, 0.5, Color(0.9, 0.15, 0.1), "metal_white", Vector2(4.2, 0.8))
	b.block("concrete_panel", Vector3(SX0 - 2.5, 3.4, -80), Vector3(5.0, 0.25, 6.0))
	b.sign("QUARANTINE IN EFFECT — ALL STAFF REPORT TO DECON", Vector3(-40, 1.6, -71.9), 180, 0.22, Color(0.7, 0.1, 0.08))
	z.landmarks["hosp_lobby"] = Vector3(-40, 0, -64)
	z.landmarks["hosp_f1_hall"] = Vector3(-42, H, -92)

func _main_room(e: Array, y: float, seed_: int) -> void:
	var r: Rect2 = e[0]
	var rect := Rect2(r.position.x + 0.2, r.position.y + 0.2, r.size.x - 0.4, r.size.y - 0.4)
	var fl := Interiors.make(z, s, {"rect": rect, "door_wall": e[2], "door_at": e[3], "door_w": e[4], "extra_doors": e[6], "wall_h": H}, y, seed_)
	fl.fill(e[1])
	var tag: String = e[5]
	if tag != "":
		tagged[tag] = fl
	if e[1] != "lobby":
		fl.ceiling_light(H, Color(0.95, 0.92, 0.85), 0.6, seed_ % 2 == 0)

# ------------------------------------------------------------------ fire escape and helipad

func _fire_escape() -> void:
	var b := s
	var x := SX0 - 1.6
	b.stairs(x, -60.0, 0.0, Vector3(0, 0, -1), 1.2, H, 6.5, "metal_grey")
	b.slab(x - 0.7, -70.0, SX0 - 0.15, -66.5, H, 0.12, "metal_grey", "metal_grey")
	b.stairs(x, -70.0, H, Vector3(0, 0, -1), 1.2, H, 6.5, "metal_grey")
	b.slab(x - 0.7, -78.6, SX0 + 0.1, -76.5, 2 * H, 0.12, "metal_grey", "metal_grey")
	b.block("steel", Vector3(x - 0.7, H + 0.5, -68.25), Vector3(0.05, 1.0, 3.5))
	b.block("steel", Vector3(x - 0.7, 2 * H + 0.5, -77.55), Vector3(0.05, 1.0, 2.1))
	b.block("steel", Vector3(x, 2 * H + 0.5, -78.6), Vector3(1.4, 1.0, 0.05))
	for zc in [-60.2, -66.6, -69.9, -76.6, -78.5]:
		b.column(x - 0.62, zc, 0.0, 2 * H if zc < -76 else H, 0.12, "metal_grey")
	z.landmarks["fire_escape_top"] = Vector3(x, 2 * H, -77.5)

func _helipad() -> void:
	var b := s
	var core := Arch.core_rect(stem_core.x, stem_core.y)
	var top := 2 * H
	Arch.slab_holes(b, Rect2(SX0, ZS, SX1 - SX0, SZ - ZS), [core], top, 0.3, "roof_felt", "plaster")
	# Parapets on the west (gap for the fire escape), east and south edges.
	b.block("concrete_panel", Vector3(SX0 + 0.125, top + 0.5, (ZS + -78.6) * 0.5), Vector3(0.25, 1.0, -78.6 - ZS))
	b.block("concrete_panel", Vector3(SX0 + 0.125, top + 0.5, (-76.5 + SZ) * 0.5), Vector3(0.25, 1.0, SZ - -76.5))
	b.block("concrete_panel", Vector3(SX1 - 0.125, top + 0.5, (ZS + SZ) * 0.5), Vector3(0.25, 1.0, SZ - ZS))
	b.block("concrete_panel", Vector3((SX0 + SX1) * 0.5, top + 0.5, SZ - 0.125), Vector3(SX1 - SX0, 1.0, 0.25))
	# Pad markings
	var c := Vector3(-46, top, -91)
	var segs := 40
	for i in segs:
		var a := TAU * i / float(segs)
		b.mk.box("warning_yellow", c + Vector3(cos(a) * 8.5, 0.012, sin(a) * 8.5), Vector3(1.4, 0.006, 0.35), 0.0, Vector3(0, -rad_to_deg(a), 0))
	b.mk.box("paint_white", c + Vector3(-1.6, 0.014, 0), Vector3(0.6, 0.006, 4.6))
	b.mk.box("paint_white", c + Vector3(1.6, 0.014, 0), Vector3(0.6, 0.006, 4.6))
	b.mk.box("paint_white", c + Vector3(0, 0.014, 0), Vector3(2.6, 0.006, 0.6))
	# Pad edge lights come on with campus power.
	for i in 8:
		var a := TAU * i / 8.0
		var p := c + Vector3(cos(a) * 9.4, 0.1, sin(a) * 9.4)
		b.mk.box("light_amber", p, Vector3(0.25, 0.12, 0.25))
		if i % 2 == 0:
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.75, 0.3)
			l.light_energy = 1.6
			l.omni_range = 7.0
			l.position = p + Vector3(0, 0.4, 0)
			l.visible = false
			b.root.add_child(l)
			z.power_lamps.append(l)
	z.prop(b.root, "helicopter_wreck", Vector3(-28, top, -66), 145)
	z.ground_mark(Vector3(-28, top, -66), "scorch", 4.0)
	z.prop(b.root, "debris", Vector3(-31, top, -71), 30, false)
	z.prop(b.root, "hvac", Vector3(-24, top, -96), 0)
	z.prop(b.root, "hvac", Vector3(-58, top, -64), 90)
	z.container(b.root, "crate_mil", Vector3(-57, top, -98), 0, "Evac Supply Drop", "survivor_stash")
	z.prop(b.root, "sandbags", Vector3(-55, top, -96.5), 0)
	b.sign("HELIPAD — MEDTAC AIR", Vector3(-40.2, top + 2.4, stem_core.y - 0.12), 180, 0.3, Color(0.9, 0.88, 0.8), "metal_red", Vector2(3.6, 0.5))
	var e := z.extraction("helipad", "MedTac Helipad", Vector3(-36.5, top, -91), Vector3(-9.5, 0, 0), "No power. Restore campus power at the utility-yard switchgear.", 7.0)
	e.countdown = 20.0
	e.noise_radius = 90.0
	z.landmarks["helipad"] = c
	z.poi("Helipad (roof)", Vector2(c.x, c.z))

# ------------------------------------------------------------------ records, set loot, spawns

func _specials() -> void:
	var r: Interiors
	if tagged.has("er"):
		r = tagged.er
		z.record(s.root, Vector3(r.rect.position.x + r.wall_free("n", 1.4), 1.5, r.rect.position.y + 0.05), 0, "intake_log", "board")
		z.landmarks["hosp_er"] = r.center()
	if tagged.has("pharmacy"):
		r = tagged.pharmacy
		z.record(s.root, r.surface(["desk"], Vector3(0.25, 0, 0.05)), 0, "ex7_notes", "paper")
		z.landmarks["hosp_pharmacy"] = Vector3(-30.5, 0, -76.0)
	if tagged.has("vault"):
		r = tagged.vault
		z.loose(s.root, r.spot(Vector3(0, 0.03, 0)), "val_antibiotics", 0.6)
		z.landmarks["hosp_vault"] = Vector3(-21.0, 0, -82.5)
	if tagged.has("biolab_main"):
		r = tagged.biolab_main
		z.record(w.root, r.surface(["lab_bench"], Vector3(0.0, 0, -0.15)), r.surface_rot(["lab_bench"]), "stalker_research", "terminal")
		z.loose(w.root, r.surface(["lab_bench"], Vector3(0.75, 0, 0.1)), "val_centrifuge", 0.5)
		z.landmarks["hosp_biolab"] = Vector3(r.rect.get_center().x - 2.0, 2 * H, r.rect.get_center().y + 1.0)
		w.sign("BIO-DIV  ·  COHORT S", Vector3(r.rect.get_center().x, 2 * H + 2.6, C0 + 0.1), 0, 0.3, Color(0.5, 0.9, 0.75), "metal_grey", Vector2(3.4, 0.5))
	if tagged.has("cold"):
		r = tagged.cold
		z.loose(w.root, r.spot(Vector3(0, 0.03, 0)), "val_centrifuge", 0.35)
	if tagged.has("exec"):
		r = tagged.exec
		z.record(w.root, r.surface(["desk"], Vector3(0.25, 0, 0.05)), 30, "helix_dossier", "paper")
	if tagged.has("dock"):
		r = tagged.dock
		z.loose(w.root, r.spot(Vector3(3.0, 0.03, 1.0)), "ind_fuse", 0.3)
	if tagged.has("maint"):
		r = tagged.maint
		z.loose(w.root, r.spot(Vector3(0, 0.03, 0)), "ind_fuse", 0.3)
	if tagged.has("cafeteria"):
		z.landmarks["hosp_cafeteria"] = Vector3((tagged.cafeteria as Interiors).rect.get_center().x, 0, (tagged.cafeteria as Interiors).rect.end.y - 1.0)
	if tagged.has("ward_a"):
		z.landmarks["hosp_f1_ward"] = Vector3((tagged.ward_a as Interiors).rect.get_center().x, H, (tagged.ward_a as Interiors).rect.end.y - 1.2)
	if tagged.has("server"):
		z.landmarks["hosp_server"] = Vector3((tagged.server as Interiors).rect.get_center().x, 2 * H, (tagged.server as Interiors).rect.end.y - 1.0)
	w.sign("THEY MOVED COHORT S UPSTAIRS", Vector3(-70, 1.7, C1 - 0.08), 180, 0.25, Color(0.55, 0.08, 0.06))
	w.sign("ISOLATION — DO NOT OPEN", Vector3(-35, 2 * H + 2.2, C0 + 0.08), 0, 0.25, Color(0.85, 0.15, 0.1))

func _spawns() -> void:
	# Floor 0
	z.spawn(Vector3(-90, 0, -115), ["runner"], "hospital", [Vector3(-90, 0, -115), Vector3(-65, 0, -115)], false, 0.0, 0.6)
	z.spawn(Vector3(0, 0, -115), ["runner"], "hospital", [Vector3(0, 0, -115), Vector3(-25, 0, -115)], false, 0.0, 0.6)
	z.spawn(Vector3(-18, 0, -122), ["runner"], "hospital", [], true, 0.0, 0.55)
	z.spawn(Vector3(-14, 0, -120), ["runner"], "hospital", [], true, 0.0, 0.45)
	z.spawn(Vector3(-50, 0, -63), ["runner"], "hospital", [], true, 0.0, 0.6)
	z.spawn(Vector3(-30, 0, -64), ["runner", "stalker"], "hospital", [], true, 0.0, 0.5)
	z.spawn(Vector3(-52, 0, -80), ["runner"], "hospital", [], true, 0.0, 0.55)
	z.spawn(Vector3(-40, 0, -108), ["runner"], "hospital", [Vector3(-40, 0, -108), Vector3(-40, 0, -84)], false, 0.0, 0.5)
	z.spawn(Vector3(-44, 0, -120), ["stalker"], "hospital", [], false, 0.0, 0.4)
	# Floor 1
	z.spawn(Vector3(-80, H, -115), ["runner"], "hospital", [Vector3(-100, H, -115), Vector3(-55, H, -115)], false, 0.0, 0.55)
	z.spawn(Vector3(-5, H, -115), ["runner"], "hospital", [Vector3(10, H, -115), Vector3(-30, H, -115)], false, 0.0, 0.55)
	z.spawn(Vector3(-98, H, -122), ["runner"], "hospital", [], true, 0.0, 0.5)
	z.spawn(Vector3(-67, H, -121), ["runner"], "hospital", [], true, 0.0, 0.5)
	z.spawn(Vector3(2, H, -107), ["runner"], "hospital", [], true, 0.0, 0.5)
	z.spawn(Vector3(-53, H, -94), ["runner", "stalker"], "hospital", [], true, 0.0, 0.5)
	z.spawn(Vector3(-27, H, -94), ["runner"], "hospital", [], true, 0.0, 0.45)
	# Floor 2: the research floor belongs to the stalkers.
	z.spawn(Vector3(-60, 2 * H, -115), ["stalker"], "hospital", [Vector3(-100, 2 * H, -115), Vector3(-20, 2 * H, -115)], false, 0.0, 0.6)
	z.spawn(Vector3(-96, 2 * H, -122), ["stalker"], "hospital", [], false, 0.0, 0.55)
	z.spawn(Vector3(-80, 2 * H, -122), ["stalker", "runner"], "hospital", [], true, 0.0, 0.5)
	z.spawn(Vector3(-60.4, 2 * H, -121), ["runner"], "hospital", [], true, 0.0, 0.45)
	z.spawn(Vector3(-36, 2 * H, -122), ["stalker"], "hospital", [], true, 0.0, 0.45)
	# Roofs
	z.spawn(Vector3(-50, 2 * H, -80), ["runner"], "helipad", [Vector3(-55, 2 * H, -80), Vector3(-30, 2 * H, -95)], false, 0.0, 0.5)
	z.spawn(Vector3(-20, 3 * H, -115), ["stalker"], "hospital roof", [], false, 0.0, 0.35)
