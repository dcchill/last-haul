extends RefCounted
## Phase 5 of the campus: furniture and fittings. Each "@kind" entry of the plan's furniture
## lists is drawn here inside the footprint its grey-box block had, and collides as that
## block did, so cover, doorways and routes are the ones approved. Everything is drawn
## facing +z of its own frame, `w` wide and `d` deep, and becomes its own MapFitting node,
## so it can be moved by hand; wear and which things are missing or knocked over come from a
## hash of the planned position, so every build is the same.

const Gen := preload("res://tools/maps/everglades/gen.gd")
const Finish := preload("res://tools/maps/eden/finish.gd")
const ROOT := "res://scenes/maps/everglades/eden/"

const WEAR := "abandoned"
const METAL := "pbr_metal_painted_grey@aged"
const WHITE := "pbr_metal_painted_white@dirty"
const BLACK := "pbr_metal_painted_black@weathered"
const STEEL := "pbr_stainless@dirty"
const WOOD := "pbr_wood_pine@aged"
const OAK := "pbr_wood_oak@aged"
const DARKWOOD := "pbr_wood_dark@aged"
const PLASTIC := "pbr_plastic_black@aged"
const BEIGE := "pbr_plastic_beige@dirty"
const GLASS := "pbr_glass_smoked@dirty"
const POT := "pbr_brick_red@weathered"
const SOIL := "pbr_soil_dark"
const CARD := "cardboard"
# Not the flat "paper" key: that is drawn pulled toward the camera, over anything printed on it.
const PAPER := "pbr_drywall_white@aged"

## Collision preset of each kind; anything not listed is "plank".
const PRESETS := {"steelbench": "metal", "shelves": "metal", "cabinets": "metal", "fridges": "metal", "lockers": "metal",
		"racks": "metal", "switchgear": "metal", "machine": "metal", "videowall": "metal", "cart": "metal", "counter_wc": "masonry",
		"stall": "metal", "tank": "metal", "diorama": "plank", "maptable": "masonry", "model": "masonry", "plaque": "metal",
		"scope": "metal", "kiosk": "metal", "copier": "metal", "screen": "metal", "divider": "plank", "notice": "plank"}

var fit: Gen.Shell           # the drawing and collision of the thing being built
var root: Node3D
var _node: MapFitting
var _label := ""
var _seed := 0

func _init(building_root: Node3D) -> void:
	root = building_root

## One furniture entry: [level, x, z, sx, sz, h, "@kind", yaw?].
func place(f: Array, base: float) -> void:
	var kind: String = String(f[6]).substr(1)
	var x: float = f[1]
	var z: float = f[2]
	var h: float = f[5]
	var yaw: float = f[7] if f.size() > 7 else (0.0 if f[3] >= f[4] else 90.0)
	var turned := absi(roundi(yaw / 90.0)) % 2 == 1
	var w: float = f[4] if turned else f[3]
	var d: float = f[3] if turned else f[4]
	_begin(Vector3(x, base, z), yaw, kind)
	fit.collide(PRESETS.get(kind, "plank"), Vector3(0, h * 0.5, 0), Vector3(w, h, d))
	call("_" + kind, w, d, h)
	_end()

func _begin(at: Vector3, yaw: float, label: String) -> void:
	_seed = hash("fit|%.1f|%.1f|%.1f" % [at.x, at.y, at.z])
	_label = label
	fit = Gen.Shell.new()
	_node = MapFitting.new()
	_node.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at)
	# Clicking any part of it in the editor selects the whole fitting.
	_node.set_meta("_edit_group_", true)

## Saves the fitting's mesh and adds its node under "Furnishings".
func _end() -> void:
	var at := _node.position
	var id := "%s_%d_%d_%d" % [_label, roundi(at.x * 100.0), roundi(at.y * 100.0), roundi(at.z * 100.0)]
	var group := Gen.group(root, "Furnishings")
	var n := 1
	while group.get_children().any(func(c): return c.get_meta("gen_id") == "%s#%d" % [id, n]):
		n += 1
	_node.set_meta("gen_id", "%s#%d" % [id, n])
	var path := "%smeshes/props/%s_%s_%d.res" % [ROOT, String(root.name).to_snake_case(), id.replace("-", "m"), n]
	fit.finish(_node, path, "Mesh", false, Finish.RENAME)
	group.add_child(_node, true)
	_node.name = _label.to_pascal_case()
	var same := 2
	while group.get_children().any(func(c): return c != _node and c.name == _node.name):
		_node.name = "%s%d" % [_label.to_pascal_case(), same]
		same += 1

## A stable roll in 0..n-1 for the thing being drawn.
func _roll(i: int, n: int) -> int:
	return posmod(hash("%d|%d" % [_seed, i]), n)

func _box(mat: String, x: float, y: float, z: float, sx: float, sy: float, sz: float, yaw := 0.0, chamfer := 0.0) -> void:
	fit.box(mat, Vector3(x, y, z), Vector3(sx, sy, sz), Vector3(0, yaw, 0), chamfer)

func _cyl(mat: String, x: float, y: float, z: float, r: float, h: float, sides := 8) -> void:
	fit.mk.cyl(mat, Vector3(x, y, z), r, h, sides)

## Rematerialed library furniture, without collision of its own.
func _furn(kind: String, pos: Vector3, yaw := 0.0) -> void:
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), pos)
	Gen.piece(_node, "map_furniture", kind.to_pascal_case(), xf, {"kind": kind, "solid": false, "remat": WEAR})

func _kit(module: String, pos: Vector3, yaw := 0.0, scale := Vector3.ONE) -> void:
	var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)).scaled_local(scale), pos)
	_node.kit.append([module, xf, {"solid": false, "lights": false, "wear": WEAR}])

# ------------------------------------------------------------------ small things

func _monitor(x: float, y: float, z: float, yaw: float, lit := false) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	_box(PLASTIC, x, y + 0.01, z, 0.22, 0.02, 0.18, yaw)
	_box(PLASTIC, x, y + 0.09, z, 0.04, 0.16, 0.04, yaw)
	_box(PLASTIC, x, y + 0.3, z, 0.52, 0.32, 0.035, yaw, 0.008)
	var face := Vector3(x, y + 0.3, z) + b * Vector3(0, 0, 0.022)
	_box("screen" if lit else "screen_off", face.x, face.y, face.z, 0.48, 0.28, 0.004, yaw)
	var keys := Vector3(x, y + 0.012, z) + b * Vector3(0, 0, 0.3)
	_box(BEIGE, keys.x, keys.y, keys.z, 0.4, 0.022, 0.15, yaw + _roll(int(x * 10.0), 13) - 6)

func _papers(x: float, y: float, z: float, n: int, spread := 0.3) -> void:
	for i in n:
		var k := _roll(i + int(x * 7.0), 1000)
		_box(PAPER, x + (k % 11 - 5) * spread * 0.2, y + 0.004 + i * 0.0025, z + (k / 11 % 7 - 3) * spread * 0.2, 0.21, 0.002, 0.29, k % 70 - 35)

func _mug(x: float, y: float, z: float, mat := "pbr_plastic_white@dirty") -> void:
	_cyl(mat, x, y + 0.05, z, 0.04, 0.1)

func _jar(x: float, y: float, z: float, size := 1.0) -> void:
	_cyl("pbr_glass_green@dirty", x, y + 0.09 * size, z, 0.06 * size, 0.18 * size)
	_cyl(PLASTIC, x, y + 0.19 * size, z, 0.045 * size, 0.02)

## A terracotta pot of whatever survived: green blades, brown blades or bare soil.
func _pot(x: float, y: float, z: float, r := 0.14) -> void:
	_cyl(POT, x, y + r * 0.8, z, r, r * 1.6)
	_cyl(SOIL, x, y + r * 1.62, z, r * 0.82, 0.02)
	var fate := _roll(int(x * 31.0 + z * 17.0), 5)
	if fate == 0:
		return
	var mat := "sawgrass_dry" if fate == 1 else ("sawgrass" if fate < 4 else "needles_palm")
	for i in 7:
		var a := TAU * i / 7.0 + fate
		var base := Vector3(x, y + r * 1.6, z)
		var tip := base + Vector3(cos(a) * r * 1.5, r * (1.2 + (i % 3) * 0.7), sin(a) * r * 1.5)
		var side := Vector3(-sin(a), 0, cos(a)) * r * 0.28
		fit.mk.poly(mat, [base - side, base + side, tip], Vector3.UP)
		fit.mk.poly(mat, [base + side, base - side, tip], Vector3.DOWN)

func _crate_box(x: float, y: float, z: float, sx: float, sy: float, sz: float, i: int) -> void:
	_box(CARD, x, y + sy * 0.5, z, sx, sy, sz, _roll(i, 15) - 7)
	_box(PAPER, x, y + sy * 0.55, z + sz * 0.5 + 0.004, sx * 0.4, sy * 0.25, 0.004)

## A suitcase left where its owner put it down.
func _suitcase(x: float, y: float, z: float, yaw: float, i: int) -> void:
	var mat: String = ["pbr_fabric_red@dirty", "pbr_fabric_blue@dirty", "pbr_fabric_green@dirty", "pbr_fabric_tan@dirty", "pbr_fabric_grey@dirty"][posmod(i, 5)]
	var flat := posmod(i, 3) == 0
	var size := Vector3(0.62, 0.24, 0.42) if flat else Vector3(0.46, 0.6, 0.24)
	_box(mat, x, y + size.y * 0.5, z, size.x, size.y, size.z, yaw, 0.04)
	_box(PLASTIC, x, y + size.y + 0.025, z, 0.18, 0.05, 0.04, yaw)

# ------------------------------------------------------------------ benches and desks

func _frame_legs(mat: String, w: float, d: float, top: float) -> void:
	var nx := maxi(1, ceili(w / 1.8))
	for i in nx + 1:
		var x := -w * 0.5 + 0.06 + (w - 0.12) * i / nx
		for z: float in [-d * 0.5 + 0.06, d * 0.5 - 0.06]:
			_box(mat, x, top * 0.5, z, 0.06, top, 0.06)

## Cupboard bench with a worktop, as a laboratory island or wall run.
func _cupboards(w: float, d: float, h: float, carcass: String, top: String) -> void:
	_box(BLACK, 0, 0.05, 0, w - 0.1, 0.1, d - 0.14)
	_box(carcass, 0, (h - 0.04) * 0.5 + 0.05, 0, w - 0.04, h - 0.14, d - 0.06)
	_box(top, 0, h - 0.02, 0, w, 0.04, d, 0.0, 0.008)
	var n := maxi(1, roundi(w / 0.62))
	for i in n:
		var x := -w * 0.5 + w * (i + 0.5) / n
		for face: float in [1.0, -1.0]:
			var z := face * (d * 0.5 - 0.024)
			var open := _roll(i * 3 + int(face), 9) == 0
			if open:
				_box(PLASTIC, x, h * 0.45, z, w / n - 0.06, h - 0.24, 0.006)
				_box(carcass, x + w / n * 0.3, h * 0.45, z + face * 0.16, 0.02, h - 0.24, 0.32, face * 14.0)
			else:
				_box(carcass, x, h * 0.45, z + face * 0.004, w / n - 0.03, h - 0.2, 0.012)
				_box(STEEL, x, h - 0.2, z + face * 0.018, 0.14, 0.018, 0.012)

func _labbench(w: float, d: float, h: float) -> void:
	_cupboards(w, d, h, WHITE, "pbr_stainless@aged")
	var n := maxi(1, int(w / 0.8))
	for i in n:
		var x := -w * 0.5 + w * (i + 0.5) / n
		var z := (_roll(i, 5) - 2) * d * 0.12
		match _roll(i + 11, 6):
			0:
				_kit("microscope", Vector3(x, h, z), _roll(i, 360))
			1:
				for k in 4:
					_jar(x - 0.2 + k * 0.13, h, z, 0.7 + (k % 2) * 0.35)
			2:
				_box(BEIGE, x, h + 0.14, z, 0.42, 0.28, 0.34, 0.0, 0.02)
				_box("screen_off", x - 0.06, h + 0.17, z + 0.172, 0.2, 0.12, 0.004)
			3:
				_box(METAL, x, h + 0.02, z, 0.34, 0.03, 0.26)
				for k in 6:
					_cyl("pbr_glass_clear@dirty", x - 0.12 + (k % 3) * 0.12, h + 0.09, z - 0.06 + (k / 3) * 0.12, 0.016, 0.11, 6)
			4:
				_papers(x, h, z, 3)
			_:
				pass

func _steelbench(w: float, d: float, h: float) -> void:
	_box(STEEL, 0, h - 0.025, 0, w, 0.05, d, 0.0, 0.008)
	_box(STEEL, 0, 0.22, 0, w - 0.1, 0.03, d - 0.12)
	_frame_legs(STEEL, w, d, h - 0.05)
	_box(STEEL, 0, h + 0.09, -d * 0.5 + 0.015, w, 0.18, 0.02)
	var n := maxi(1, int(w / 0.7))
	for i in n:
		var x := -w * 0.5 + w * (i + 0.5) / n
		if _roll(i, 3) == 0:
			_box("pbr_plastic_blue@dirty", x, h + 0.06, 0, 0.36, 0.12, 0.26, _roll(i, 40) - 20)
		elif _roll(i, 3) == 1:
			for k in 3:
				_jar(x - 0.12 + k * 0.12, h, -0.05)
		_crate_box(x, 0.235, 0, 0.4, 0.28, minf(0.36, d - 0.2), i)

func _potbench(w: float, d: float, h: float) -> void:
	_box(WOOD, 0, h - 0.025, 0, w, 0.05, d, 0.0, 0.008)
	for i in int(w / 0.24):
		_box(DARKWOOD, -w * 0.5 + 0.12 + i * 0.24, 0.24, 0, 0.2, 0.025, d - 0.1)
	_frame_legs(DARKWOOD, w, d, h - 0.05)
	var n := maxi(1, int(w / 0.42))
	for i in n:
		var x := -w * 0.5 + w * (i + 0.5) / n
		var z := (_roll(i, 5) - 2) * d * 0.13
		match _roll(i + 3, 7):
			0:
				_box(PLASTIC, x, h + 0.04, z, 0.36, 0.08, 0.26)
				_box(SOIL, x, h + 0.083, z, 0.32, 0.01, 0.22)
			1:
				_cyl(POT, x, h + 0.06, z, 0.13, 0.12)
				_box(SOIL, x + 0.16, h + 0.012, z + 0.05, 0.24, 0.02, 0.2, 25.0)
			2:
				pass
			_:
				_pot(x, h, z, 0.09 + _roll(i, 3) * 0.025)
	for i in 3:
		_pot(-w * 0.35 + i * w * 0.3, 0.255, 0, 0.1)

func _workbench(w: float, d: float, h: float) -> void:
	_box(DARKWOOD, 0, h - 0.04, 0, w, 0.08, d, 0.0, 0.01)
	_box(METAL, 0, 0.2, 0, w - 0.12, 0.03, d - 0.14)
	_frame_legs(METAL, w, d, h - 0.08)
	_box(METAL, w * 0.32, h * 0.6, 0.02, w * 0.28, h * 0.45, d - 0.1)
	for i in 3:
		_box(STEEL, w * 0.32, h * 0.44 + i * h * 0.14, d * 0.5 - 0.02, w * 0.16, 0.02, 0.014)
	# A vice, hand tools and a part nobody finished.
	_box(BLACK, -w * 0.4, h + 0.07, d * 0.28, 0.16, 0.14, 0.14, 0.0, 0.02)
	_cyl(STEEL, -w * 0.4, h + 0.09, d * 0.5, 0.014, 0.16, 6)
	for i in 6:
		_box(STEEL, -w * 0.18 + i * 0.14, h + 0.012, (_roll(i, 5) - 2) * 0.07, 0.035, 0.022, 0.24, _roll(i, 60) - 30)
	_cyl("pbr_steel_dark@rusted", w * 0.12, h + 0.1, -d * 0.1, 0.13, 0.2, 10)
	_box("pbr_plastic_red@dirty", w * 0.34, h + 0.09, -d * 0.12, 0.42, 0.18, 0.2, 8.0, 0.015)

func _office_chair(x: float, z: float, yaw: float, i: int) -> void:
	if _roll(i + 29, 6) == 0:
		return
	var pushed := _roll(i + 5, 3) == 0
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	var pos := Vector3(x, 0, z) + (b * Vector3(_roll(i, 5) * 0.08 - 0.16, 0, -0.22) if pushed else Vector3.ZERO)
	_furn("chair", pos, yaw + (_roll(i, 90) - 45 if pushed else 0))

## A desk with a screen, whose user sits on the +z side.
func _desk_top(x: float, y: float, z: float, yaw: float, i: int) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	var at := Vector3(x, y, z)
	var mon := at + b * Vector3((_roll(i, 3) - 1) * 0.15, 0, -0.18)
	if _roll(i + 2, 5) != 0:
		_monitor(mon.x, y, mon.z, yaw, _roll(i + 9, 6) == 0)
	var paper := at + b * Vector3(0.52, 0, 0.02)
	_papers(paper.x, y, paper.z, 1 + _roll(i, 4), 0.2)
	if _roll(i + 4, 2) == 0:
		var mug := at + b * Vector3(-0.48, 0, 0.1)
		_mug(mug.x, y, mug.z)

func _desk(w: float, d: float, h: float) -> void:
	_box(OAK, 0, h - 0.02, 0, w, 0.04, d, 0.0, 0.008)
	_box(METAL, 0, h * 0.52, -d * 0.5 + 0.05, w - 0.12, h * 0.6, 0.02)
	_box(METAL, -w * 0.5 + 0.03, (h - 0.04) * 0.5, 0, 0.04, h - 0.04, d - 0.08)
	_box(METAL, w * 0.5 - 0.22, (h - 0.04) * 0.5, 0, 0.4, h - 0.04, d - 0.08)
	for i in 3:
		_box(STEEL, w * 0.5 - 0.22, h - 0.16 - i * 0.2, d * 0.5 - 0.03, 0.14, 0.02, 0.012)
	_desk_top(-0.1, h, 0, 0.0, 1)
	_office_chair(-0.2, d * 0.5 + 0.12, 180.0, 2)

## Four desks back to back and side by side.
func _deskcluster(w: float, d: float, h: float) -> void:
	_box(METAL, 0, h * 0.5, 0, w - 0.06, h - 0.06, 0.04)
	var i := 0
	for x: float in [-w * 0.25, w * 0.25]:
		for face: float in [1.0, -1.0]:
			i += 1
			var z := face * d * 0.25
			_box(OAK, x, h - 0.02, z, w * 0.5 - 0.02, 0.04, d * 0.5 - 0.01, 0.0, 0.006)
			for lx: float in [-w * 0.25 + 0.05, w * 0.25 - 0.05]:
				_box(METAL, x + lx, (h - 0.04) * 0.5, z + face * (d * 0.25 - 0.06), 0.05, h - 0.04, 0.05)
			_desk_top(x, h, z, 0.0 if face > 0.0 else 180.0, i)
			_office_chair(x, face * (d * 0.5 + 0.12), 180.0 if face > 0.0 else 0.0, i)

func _director_desk(w: float, d: float, h: float) -> void:
	_box(DARKWOOD, 0, h - 0.035, 0, w, 0.07, d, 0.0, 0.012)
	_box(DARKWOOD, 0, h * 0.46, d * 0.5 - 0.1, w - 0.4, h * 0.82, 0.05)
	for x: float in [-w * 0.5 + 0.3, w * 0.5 - 0.3]:
		_box(DARKWOOD, x, (h - 0.07) * 0.5, 0, 0.52, h - 0.07, d - 0.12)
	# The director sits on the -z side, with the room in front of the desk.
	_monitor(-0.7, h, 0.12, 180.0)
	_papers(0.1, h, -0.15, 7, 0.35)
	_box("pbr_fabric_green@aged", 0.15, h + 0.002, -0.15, 0.8, 0.004, 0.45)
	_box(DARKWOOD, 0.95, h + 0.09, 0.1, 0.24, 0.18, 0.03, -20.0)
	_mug(0.7, h, -0.2)
	_furn("armchair", Vector3(0.2, 0, -d * 0.5 - 0.42), 24.0)

func _reception(w: float, d: float, h: float) -> void:
	_box(DARKWOOD, 0, (h - 0.06) * 0.5, d * 0.5 - 0.06, w - 0.02, h - 0.06, 0.08)
	_box("pbr_concrete_light@aged", 0, h - 0.025, d * 0.5 - 0.16, w, 0.05, 0.34, 0.0, 0.01)
	_box(OAK, 0, 0.76, -0.1, w - 0.08, 0.04, d - 0.34)
	for x: float in [-w * 0.5 + 0.04, w * 0.5 - 0.04]:
		_box(DARKWOOD, x, (h - 0.06) * 0.5, -0.06, 0.06, h - 0.06, d - 0.14)
	for i in maxi(1, int(w / 0.5)):
		_box(STEEL, -w * 0.5 + 0.25 + i * 0.5, h * 0.45, d * 0.5 - 0.015, 0.02, h * 0.7, 0.012)
	if w > 2.0:
		_monitor(-w * 0.18, 0.78, -0.1, 180.0)
		_papers(w * 0.2, 0.78, -0.12, 6, 0.4)
		_papers(w * 0.3, h, d * 0.5 - 0.16, 2, 0.1)
		_box(BLACK, -w * 0.36, h + 0.03, d * 0.5 - 0.16, 0.1, 0.06, 0.1)
		_office_chair(-0.3, -d * 0.5 - 0.1, 0.0, 3)

func _table(w: float, d: float, h: float) -> void:
	_box(OAK, 0, h - 0.025, 0, w, 0.05, d, 0.0, 0.012)
	for x: float in [-w * 0.5 + 0.1, w * 0.5 - 0.1]:
		for z: float in [-d * 0.5 + 0.1, d * 0.5 - 0.1]:
			_box(METAL, x, (h - 0.05) * 0.5, z, 0.06, h - 0.05, 0.06)
	var n := maxi(1, int(w / 0.75))
	var i := 0
	for k in n:
		var x := -w * 0.5 + w * (k + 0.5) / n
		for face: float in [1.0, -1.0]:
			i += 1
			_office_chair(x, face * (d * 0.5 + 0.14), 180.0 if face > 0.0 else 0.0, i)
			match _roll(i, 5):
				0:
					_mug(x, h, face * d * 0.28)
				1:
					_papers(x, h, face * d * 0.25, 2, 0.15)
				2:
					_cyl(WHITE, x, h + 0.008, face * d * 0.25, 0.11, 0.014)
					_mug(x + 0.17, h, face * d * 0.22)

# ------------------------------------------------------------------ storage

## Open shelving, stocked on both faces if it is deep enough to be an aisle rack.
func _rack_frame(w: float, d: float, h: float, mat: String) -> void:
	var n := maxi(1, ceili(w / 1.2))
	for i in n + 1:
		var x := -w * 0.5 + 0.02 + (w - 0.04) * i / n
		for z: float in [-d * 0.5 + 0.02, d * 0.5 - 0.02]:
			_box(mat, x, h * 0.5, z, 0.04, h, 0.04)
	var levels := maxi(2, int(h / 0.45))
	for k in levels + 1:
		_box(mat, 0, 0.08 + (h - 0.1) * k / levels, 0, w - 0.02, 0.025, d - 0.02)

func _stock(w: float, d: float, h: float, what: String) -> void:
	var levels := maxi(2, int(h / 0.45))
	var step := (h - 0.1) / levels
	var n := maxi(1, int(w / 0.42))
	for k in levels:
		var y := 0.0925 + step * k
		for i in n:
			var x := -w * 0.5 + w * (i + 0.5) / n
			var r := _roll(k * 100 + i, 10)
			if r < 3:
				continue
			var tall := minf(step - 0.07, 0.3)
			match what:
				"files":
					if r < 7:
						_crate_box(x, y, 0, 0.36, tall, d - 0.12, k * 100 + i)
					else:
						for j in 5:
							var mat: String = ["pbr_plastic_blue@dirty", "pbr_plastic_green@dirty", "pbr_plastic_beige@dirty"][_roll(i + j, 3)]
							_box(mat, x - 0.15 + j * 0.065, y + tall * 0.5, 0, 0.055, tall, d - 0.18)
				"jars":
					for j in 3:
						_jar(x - 0.11 + j * 0.11, y, (_roll(i + j + k, 3) - 1) * 0.08, 0.8 + (_roll(j + i, 3)) * 0.2)
				"pots":
					if r < 7:
						_pot(x, y, 0, 0.1)
					else:
						_box("pbr_fabric_tan@dirty", x, y + tall * 0.4, 0, 0.34, tall * 0.8, d - 0.16, r * 4.0, 0.06)
				"goods":
					var mat: String = ["pbr_fabric_green@aged", "pbr_fabric_blue@aged", "pbr_fabric_tan@aged", "pbr_fabric_white@dirty"][_roll(i + k, 4)]
					if r < 6:
						_box(mat, x, y + 0.05, 0, 0.3, 0.1, d - 0.18, 0.0, 0.02)
					elif r < 8:
						for j in 3:
							_mug(x - 0.1 + j * 0.1, y, d * 0.2, "pbr_plastic_green@dirty")
					else:
						_crate_box(x, y, 0, 0.28, tall * 0.8, d - 0.2, i + k)
				_:
					if r < 5:
						_crate_box(x, y, 0, 0.36, tall, d - 0.14, k * 100 + i)
					elif r < 7:
						_box("pbr_plastic_blue@dirty", x, y + tall * 0.45, 0, 0.38, tall * 0.9, d - 0.14, 0.0, 0.02)
					elif r < 8:
						_cyl("pbr_steel_dark@rusted", x, y + tall * 0.5, 0, 0.1, tall)
					else:
						_box(STEEL, x, y + 0.04, 0, 0.34, 0.08, d - 0.16, r * 5.0)

func _shelves(w: float, d: float, h: float) -> void:
	_rack_frame(w, d, h, METAL)
	_stock(w, d, h, "stores")

func _archive(w: float, d: float, h: float) -> void:
	_rack_frame(w, d, h, METAL)
	_stock(w, d, h, "files")
	for x: float in [-w * 0.5 - 0.005, w * 0.5 + 0.005]:
		_box(WHITE, x, h * 0.72, 0, 0.01, 0.2, d * 0.5)

func _jarshelf(w: float, d: float, h: float) -> void:
	_rack_frame(w, d, h, STEEL)
	_stock(w, d, h, "jars")

func _potshelf(w: float, d: float, h: float) -> void:
	_rack_frame(w, d, h, "pbr_steel_dark@rusted")
	_stock(w, d, h, "pots")

func _giftrack(w: float, d: float, h: float) -> void:
	_rack_frame(w, d, h, OAK)
	_stock(w, d, h, "goods")

func _bookshelf(w: float, d: float, h: float) -> void:
	_box(DARKWOOD, 0, h * 0.5, -d * 0.5 + 0.02, w, h, 0.04)
	var n := maxi(1, ceili(w / 1.0))
	for i in n + 1:
		_box(DARKWOOD, -w * 0.5 + 0.025 + (w - 0.05) * i / n, h * 0.5, 0, 0.05, h, d)
	for k in 6:
		var y := 0.06 + (h - 0.09) * k / 5.0
		_box(DARKWOOD, 0, y, 0.001, w - 0.02, 0.035, d - 0.02)
		if k == 5:
			continue
		var x := -w * 0.5 + 0.12
		var i := 0
		while x < w * 0.5 - 0.1:
			i += 1
			var r := _roll(k * 100 + i, 12)
			if r < 2:
				x += 0.18
				continue
			var tall := 0.2 + (r % 4) * 0.03
			var mat: String = ["pbr_fabric_red@aged", "pbr_fabric_blue@aged", "pbr_fabric_green@aged", "pbr_fabric_tan@aged"][r % 4]
			_box(mat, x, y + 0.02 + tall * 0.5, 0.04, 0.045, tall, d * 0.6)
			x += 0.055

func _cabinets(w: float, d: float, h: float) -> void:
	var n := maxi(1, roundi(w / 0.62))
	var cw := w / n
	for i in n:
		var x := -w * 0.5 + cw * (i + 0.5)
		_box(METAL, x, h * 0.5, 0, cw - 0.012, h, d, 0.0, 0.008)
		var rows := maxi(2, int(h / 0.34))
		for k in rows:
			var y := h * (k + 0.5) / rows
			var out := 0.22 if _roll(i * 20 + k, 14) == 0 else 0.0
			_box(WHITE, x, y, d * 0.5 + 0.006 + out, cw - 0.07, h / rows - 0.04, 0.014)
			_box(STEEL, x, y + 0.04, d * 0.5 + 0.02 + out, cw * 0.3, 0.018, 0.016)
			_box(PAPER, x, y - 0.04, d * 0.5 + 0.015 + out, cw * 0.28, 0.045, 0.003)
			if out > 0.0:
				_box(METAL, x, y - 0.02, d * 0.5 + out * 0.5, cw - 0.1, h / rows - 0.1, out)
				_papers(x, y + h / rows * 0.2, d * 0.5 + out * 0.6, 2, 0.08)

func _fridges(w: float, d: float, h: float) -> void:
	var n := maxi(1, roundi(w / 0.8))
	var fw := w / n
	for i in n:
		var x := -w * 0.5 + fw * (i + 0.5)
		_box(WHITE, x, h * 0.5, -0.03, fw - 0.02, h, d - 0.06, 0.0, 0.015)
		_box(PLASTIC, x, h * 0.54, d * 0.5 - 0.058, fw - 0.14, h * 0.72, 0.004)
		for k in 4:
			_box(STEEL, x, h * 0.24 + k * h * 0.16, d * 0.5 - 0.05, fw - 0.16, 0.012, 0.012)
			for j in 3:
				if _roll(i * 40 + k * 4 + j, 3) > 0:
					_jar(x - (fw - 0.3) * 0.5 + j * (fw - 0.3) * 0.5, h * 0.24 + k * h * 0.16 + 0.006, d * 0.5 - 0.05, 0.55)
		if _roll(i, 5) == 0:
			# A door left standing open.
			_box(WHITE, x - fw * 0.5 + 0.03, h * 0.54, d * 0.5 + (fw - 0.1) * 0.46, 0.04, h * 0.76, fw - 0.08, 8.0)
		else:
			_box(GLASS, x, h * 0.54, d * 0.5 - 0.02, fw - 0.12, h * 0.74, 0.012)
			_box(STEEL, x + fw * 0.5 - 0.09, h * 0.54, d * 0.5 - 0.004, 0.024, h * 0.3, 0.008)
		_box("light_green" if _roll(i + 7, 5) == 0 else "screen_off", x, h - 0.08, d * 0.5 - 0.05, 0.16, 0.05, 0.012)

func _lockers(w: float, d: float, h: float) -> void:
	# Two rows back to back.
	var n := maxi(1, roundi(w / 0.9))
	var lw := w / n
	for face: float in [1.0, -1.0]:
		for i in n:
			var x := -w * 0.5 + lw * (i + 0.5)
			var module := "steel_locker_damaged" if _roll(i * 2 + int(face), 4) == 0 else "steel_locker"
			_kit(module, Vector3(x, 0, face * d * 0.25), 0.0 if face > 0.0 else 180.0, Vector3(lw / 0.9, h / 1.95, d / 1.1))
	for i in 2:
		_crate_box(-w * 0.3 + i * w * 0.5, h, 0, 0.4, 0.24, d * 0.6, i)

# ------------------------------------------------------------------ equipment

func _racks(w: float, d: float, h: float) -> void:
	var n := maxi(1, roundi(w / 0.65))
	var rw := w / n
	for i in n:
		var x := -w * 0.5 + rw * (i + 0.5)
		_box(BLACK, x, h * 0.5, 0, rw - 0.02, h, d - 0.02, 0.0, 0.012)
		for face: float in [1.0, -1.0]:
			var z := face * (d * 0.5 - 0.004)
			for k in int(h / 0.13) - 2:
				var y := 0.18 + k * 0.13
				if _roll(i * 50 + k + int(face), 7) == 0:
					continue
				_box(PLASTIC, x, y, z, rw - 0.12, 0.1, 0.008)
				if face > 0.0 and _roll(i * 50 + k, 9) == 0:
					_box("light_green" if k % 2 == 0 else "light_amber", x - rw * 0.28, y, z + 0.007, 0.018, 0.018, 0.004)
		_box(STEEL, x, h - 0.06, d * 0.5 + 0.002, rw * 0.4, 0.04, 0.004)

func _switchgear(w: float, d: float, h: float) -> void:
	var n := maxi(1, roundi(w / 0.8))
	var cw := w / n
	_box("pbr_concrete_dark@aged", 0, 0.05, 0, w, 0.1, d)
	for i in n:
		var x := -w * 0.5 + cw * (i + 0.5)
		_box(METAL, x, 0.1 + (h - 0.1) * 0.5, -0.01, cw - 0.015, h - 0.1, d - 0.04, 0.0, 0.008)
		var open := _roll(i, 6) == 0
		var z := d * 0.5 - 0.02
		if open:
			_box(PLASTIC, x, h * 0.55, z, cw - 0.12, h * 0.6, 0.006)
			for k in 12:
				_box(["pbr_plastic_red@aged", "pbr_plastic_blue@aged", BEIGE][k % 3], x - cw * 0.25 + (k % 3) * cw * 0.25, h * 0.32 + (k / 3) * h * 0.14, z + 0.012, 0.09, 0.08, 0.02)
		else:
			for k in 3:
				_cyl(BEIGE, x - cw * 0.2 + k * cw * 0.2, h - 0.28, z + 0.006, 0.045, 0.014, 10)
			_box(BLACK, x, h * 0.5, z + 0.01, 0.06, 0.2, 0.03)
			_box("pbr_plastic_yellow@dirty", x, h * 0.72, z + 0.003, 0.2, 0.12, 0.004)
			if _roll(i + 8, 4) == 0:
				_box("light_amber", x + cw * 0.3, h - 0.28, z + 0.012, 0.03, 0.03, 0.008)

## Pumps and a pressure vessel on a skid.
func _machine(w: float, d: float, h: float) -> void:
	_box("pbr_concrete_dark@aged", 0, 0.08, 0, w, 0.16, d)
	_box("pbr_metal_painted_green@dirty", -w * 0.18, h * 0.45, -d * 0.12, w * 0.56, h * 0.62, d * 0.6, 0.0, 0.05)
	var r := minf(w, d) * 0.2
	var cx := w * 0.5 - r - 0.04
	var cz := d * 0.5 - r - 0.04
	_cyl(STEEL, cx, 0.16 + (h - 0.3) * 0.5, -cz, r, h - 0.3, 12)
	fit.mk.sphere(STEEL, Vector3(cx, h - 0.14, -cz), Vector3(r, 0.14, r))
	for i in 2:
		var x := -w * 0.3 + i * w * 0.36
		_cyl("pbr_metal_painted_blue@dirty", x, 0.34, cz, 0.17, 0.36, 10)
		_box(METAL, x, 0.6, cz, 0.24, 0.16, 0.24, 0.0, 0.02)
		fit.mk.tube("pbr_steel_dark@rusted", Vector3(x, 0.62, cz), Vector3(x, h * 0.62, d * 0.1), 0.055, 0.055, 8)
	fit.mk.tube("pbr_steel_dark@rusted", Vector3(-w * 0.18, h * 0.82, -d * 0.12), Vector3(cx, h * 0.82, -cz), 0.08, 0.08, 8)
	fit.mk.tube("pbr_steel_dark@rusted", Vector3(-w * 0.18, h * 0.74, -d * 0.12), Vector3(-w * 0.18, h * 0.96, -d * 0.12), 0.08, 0.08, 8)
	_cyl("pbr_metal_painted_red@aged", -w * 0.18, h * 0.98, -d * 0.12, 0.12, 0.03, 10)
	_box(BEIGE, -w * 0.18, h * 0.52, d * 0.19, 0.3, 0.2, 0.02)

func _videowall(w: float, d: float, h: float) -> void:
	_box(BLACK, 0, h * 0.5, -d * 0.3, w, h, d * 0.4)
	_box(METAL, 0, 0.36, 0.02, w - 0.04, 0.72, d * 0.6)
	var cols := 8
	var sw := (w - 0.2) / cols
	for i in cols:
		for k in 3:
			var x := -w * 0.5 + 0.1 + sw * (i + 0.5)
			var y := 1.12 + k * 0.66
			var r := _roll(i * 5 + k, 14)
			if r == 0:
				continue
			_box(PLASTIC, x, y, -d * 0.06, sw - 0.06, 0.6, 0.04)
			_box("screen" if r == 1 else "screen_off", x, y, -d * 0.06 + 0.024, sw - 0.14, 0.52, 0.004)

func _console(w: float, d: float, h: float) -> void:
	_box(METAL, 0, 0.37, -d * 0.18, w, 0.74, d * 0.45)
	_box(OAK, 0, 0.76, 0.04, w, 0.04, d - 0.08, 0.0, 0.01)
	_box(METAL, 0, h - 0.13, -d * 0.4, w, 0.26, d * 0.16, 0.0, 0.01)
	for i in 3:
		var x := -w * 0.33 + i * w * 0.33
		if _roll(i, 8) != 0:
			_monitor(x, 0.78, -d * 0.14, 0.0, _roll(i + 3, 4) == 0)
		for k in 4:
			_box("light_amber" if _roll(i * 4 + k, 11) == 0 else BEIGE, x - 0.15 + k * 0.1, h + 0.006, -d * 0.4, 0.05, 0.012, 0.05)
	_papers(w * 0.2, 0.78, d * 0.24, 3, 0.2)
	_mug(-w * 0.3, 0.78, d * 0.25)
	_office_chair(-w * 0.24, d * 0.5 + 0.2, 180.0, 1)
	_office_chair(w * 0.22, d * 0.5 + 0.2, 180.0, 2)

## A relief of the restoration area under the operators' hands.
func _relief(w: float, d: float, y: float) -> void:
	_box("water", 0, y, 0, w, 0.012, d)
	for i in 16:
		var r := _roll(i, 1000)
		var x := -w * 0.5 + 0.3 + (r % 100) * 0.01 * (w - 0.6)
		var z := -d * 0.5 + 0.3 + (r / 100 % 10) * 0.1 * (d - 0.6)
		var s := 0.18 + (r % 7) * 0.05
		_box("pbr_fabric_green@aged", x, y + 0.02, z, s * 1.6, 0.028 + (i % 3) * 0.006, s, r % 180, 0.01)
		for k in 3:
			var px := x + (k - 1) * s * 0.4
			_cyl(DARKWOOD, px, y + 0.07, z, 0.006, 0.08, 5)
			fit.mk.sphere("needles_palm", Vector3(px, y + 0.115, z), Vector3(0.03, 0.016, 0.03), 0)

func _maptable(w: float, d: float, h: float) -> void:
	_box("pbr_concrete_light@aged", 0, (h - 0.1) * 0.5, 0, w - 0.5, h - 0.1, d - 0.5, 0.0, 0.03)
	_box("pbr_concrete_light@aged", 0, h - 0.06, 0, w, 0.08, d, 0.0, 0.02)
	_relief(w - 0.24, d - 0.24, h - 0.014)
	for x: float in [-w * 0.3, w * 0.28]:
		_papers(x, h + 0.002, d * 0.5 - 0.2, 2, 0.1)
		_box("pbr_plastic_red@dirty", x * 0.7, h + 0.05, -d * 0.12, 0.05, 0.07, 0.05)

func _diorama(w: float, d: float, h: float) -> void:
	_box(DARKWOOD, 0, (h - 0.12) * 0.5, 0, w - 0.2, h - 0.12, d - 0.2, 0.0, 0.02)
	_box(OAK, 0, h - 0.09, 0, w, 0.08, d, 0.0, 0.02)
	_relief(w - 0.16, d - 0.16, h - 0.044)
	# The boardwalk and a field station, as visitors were shown them.
	_box(WOOD, 0.3, h - 0.005, 0.2, w * 0.6, 0.012, 0.09, 8.0)
	_box(WHITE, -w * 0.24, h + 0.04, -d * 0.18, 0.34, 0.1, 0.22, 20.0)
	_box(POT, -w * 0.24, h + 0.11, -d * 0.18, 0.4, 0.04, 0.28, 20.0)
	for x: float in [-w * 0.5 + 0.03, w * 0.5 - 0.03]:
		for z: float in [-d * 0.5 + 0.03, d * 0.5 - 0.03]:
			_box(BLACK, x, h + 0.08, z, 0.03, 0.24, 0.03)

func _tank(w: float, d: float, h: float) -> void:
	_box(METAL, 0, 0.32, 0, w, 0.06, d)
	_frame_legs(METAL, w, d, 0.32)
	_box("water", 0, 0.62, 0, w - 0.12, 0.5, d - 0.12)
	for x: float in [-w * 0.5 + 0.025, w * 0.5 - 0.025]:
		for z: float in [-d * 0.5 + 0.025, d * 0.5 - 0.025]:
			_box(STEEL, x, (h + 0.35) * 0.5, z, 0.05, h - 0.35, 0.05)
	for z: float in [-d * 0.5 + 0.02, d * 0.5 - 0.02]:
		_box("pbr_glass_clear@dirty", 0, (h + 0.35) * 0.5, z, w - 0.1, h - 0.37, 0.012)
		_box(STEEL, 0, h - 0.02, z, w, 0.04, 0.045)
	_box(SOIL, 0, 0.4, 0, w - 0.14, 0.08, d - 0.14)
	for i in 6:
		var x := -w * 0.4 + i * w * 0.16
		for k in 3:
			_box("sawgrass_dry" if i % 3 == 0 else "sawgrass", x + k * 0.05, 0.44 + 0.14 + k * 0.05, (k - 1) * 0.12, 0.016, 0.28 + k * 0.1, 0.004, k * 50.0)
	fit.mk.tube("pbr_plastic_grey@dirty", Vector3(-w * 0.5 + 0.1, h - 0.02, 0), Vector3(-w * 0.5 + 0.1, h + 0.45, 0), 0.04, 0.04, 8)
	fit.mk.tube("pbr_plastic_grey@dirty", Vector3(-w * 0.5 + 0.1, h + 0.45, 0), Vector3(w * 0.1, h + 0.45, 0), 0.04, 0.04, 8)

func _cart(w: float, d: float, h: float) -> void:
	for y: float in [0.24, h * 0.62, h - 0.02]:
		_box(STEEL, 0, y, 0, w, 0.03, d - 0.04)
	for x: float in [-w * 0.5 + 0.03, w * 0.5 - 0.03]:
		for z: float in [-d * 0.5 + 0.05, d * 0.5 - 0.05]:
			_box(STEEL, x, h * 0.5 + 0.05, z, 0.035, h - 0.12, 0.035)
			_cyl(PLASTIC, x, 0.065, z, 0.065, 0.04, 8)
	for i in 3:
		var x := -w * 0.3 + i * w * 0.3
		_box("pbr_plastic_blue@dirty" if i != 1 else WHITE, x, h + 0.09, 0, w * 0.24, 0.18, d * 0.6, _roll(i, 30) - 15, 0.02)
		_jar(x, h * 0.62 + 0.015, 0.05)

# ------------------------------------------------------------------ rooms people lived in

func _bed(w: float, d: float, _h: float) -> void:
	_furn("hospital_bed", Vector3.ZERO)
	if _roll(1, 3) != 0:
		_box("pbr_fabric_white@dirty", w * 0.1, 0.72, d * 0.14, w * 0.8, 0.05, d * 0.45, _roll(2, 16) - 8, 0.02)
	else:
		_box("pbr_fabric_blue@dirty", -w * 0.5 + 0.1, 0.42, d * 0.2, 0.1, 0.5, d * 0.4, 6.0, 0.03)
	_box("pbr_fabric_white@dirty", 0, 0.73, -d * 0.36, w * 0.6, 0.1, 0.34, _roll(3, 24) - 12, 0.05)

func _curtain(w: float, _d: float, h: float) -> void:
	_box(STEEL, 0, h + 0.05, 0, w, 0.035, 0.035)
	for x: float in [-w * 0.5 + 0.02, w * 0.5 - 0.02]:
		_box(STEEL, x, (h + 0.05) * 0.5, 0, 0.035, h + 0.05, 0.035)
		_box(STEEL, x, 0.02, 0, 0.3, 0.035, 0.05, 90.0)
	var n := int(w / 0.14)
	var torn := _roll(1, 3)
	for i in n:
		if torn == 0 and i > n - 5:
			continue
		var x := -w * 0.5 + 0.07 + i * (w - 0.14) / (n - 1)
		var drop := h - 0.2 - (0.06 if i % 5 == 0 else 0.0)
		_box("pbr_fabric_white@dirty", x, h - drop * 0.5, 0.025 if i % 2 == 0 else -0.025, 0.15, drop, 0.012, 22.0 if i % 2 == 0 else -22.0)

func _sofa(w: float, d: float, h: float) -> void:
	var cloth := "pbr_fabric_blue@aged"
	_box(cloth, 0, h * 0.28, 0, w, h * 0.36, d, 0.0, 0.05)
	_box(cloth, 0, h * 0.78, -d * 0.36, w, h * 0.66, d * 0.28, 0.0, 0.07)
	for x: float in [-w * 0.5 + 0.1, w * 0.5 - 0.1]:
		_box(cloth, x, h * 0.62, 0.02, 0.2, h * 0.34, d - 0.04, 0.0, 0.06)
		_box(PLASTIC, x, h * 0.05, 0, 0.08, h * 0.1, d - 0.2)
	var n := maxi(1, int((w - 0.4) / 0.6))
	for i in n:
		var x := -(w - 0.4) * 0.5 + (w - 0.4) * (i + 0.5) / n
		_box(cloth, x, h * 0.54, d * 0.12, (w - 0.4) / n - 0.02, 0.14, d * 0.72, _roll(i, 5) - 2, 0.05)
	_box("pbr_fabric_tan@dirty", -w * 0.18, h * 0.64, d * 0.08, 0.7, 0.05, 0.5, 18.0, 0.02)

## A slatted bench; a bag or a coat left on some.
func _seat(w: float, d: float, h: float) -> void:
	for i in 3:
		_box(OAK, 0, h - 0.025, -d * 0.5 + d * (i + 0.5) / 3.0, w, 0.05, d / 3.0 - 0.025, 0.0, 0.008)
	for x: float in [-w * 0.5 + 0.14, w * 0.5 - 0.14]:
		_box(BLACK, x, (h - 0.05) * 0.5, 0, 0.07, h - 0.05, d - 0.1)
	if _roll(1, 2) == 0:
		_box("pbr_fabric_green@dirty", w * 0.24, h + 0.12, 0, 0.4, 0.24, minf(d - 0.1, 0.3), _roll(2, 30) - 15, 0.08)
	elif _roll(1, 4) == 1:
		_suitcase(-w * 0.2, h, 0, 8.0, 3)

func _stall(w: float, d: float, h: float) -> void:
	# A row of cubicle doors with pans behind them (+z is the open side of the room).
	_box("pbr_metal_painted_blue@dirty", 0, h * 0.5 + 0.08, 0, w, h - 0.16, d * 0.4)
	var n := maxi(1, int(w / 1.2))
	for i in n + 1:
		var x := -w * 0.5 + 0.015 + (w - 0.03) * i / n
		_box(METAL, x, h * 0.5, -0.55, 0.03, h - 0.1, 1.0)
	for i in n:
		var x := -w * 0.5 + w * (i + 0.5) / n
		_furn("toilet", Vector3(x, 0, -0.65))
		_box(STEEL, x + w / n * 0.3, 1.0, d * 0.22, 0.06, 0.03, 0.02)

func _counter_wc(w: float, d: float, h: float) -> void:
	_box("pbr_concrete_light@aged", 0, h - 0.06, 0, w, 0.12, d, 0.0, 0.015)
	for x: float in [-w * 0.5 + 0.1, 0.0, w * 0.5 - 0.1]:
		_box("pbr_concrete_light@aged", x, (h - 0.12) * 0.5, -0.1, 0.14, h - 0.12, d - 0.24)
	var n := maxi(1, int(w / 0.9))
	for i in n:
		var x := -w * 0.5 + w * (i + 0.5) / n
		_box("pbr_tile_white@dirty", x, h + 0.004, 0.04, 0.44, 0.008, d * 0.6, 0.0, 0.004)
		_cyl("pbr_steel@aged", x, h + 0.09, -d * 0.3, 0.018, 0.18, 6)
		_box("pbr_steel@aged", x, h + 0.17, -d * 0.22, 0.03, 0.025, 0.16)
		# Mirrors above, one or two smashed out of their frames.
		_box(METAL, x, h + 0.7, -d * 0.5 + 0.012, w / n - 0.12, 0.72, 0.016)
		if _roll(i, 3) != 0:
			_box("pbr_glass_smoked@aged", x, h + 0.7, -d * 0.5 + 0.024, w / n - 0.18, 0.66, 0.006)

func _kitchenette(w: float, d: float, h: float) -> void:
	_cupboards(w, d, h, "pbr_wood_oak@aged", "pbr_concrete_light@aged")
	_furn("fridge", Vector3(w * 0.5 + 0.42, 0, 0))
	_box(BEIGE, -w * 0.28, h + 0.16, -0.08, 0.5, 0.32, 0.4, 0.0, 0.02)
	_box("screen_off", -w * 0.32, h + 0.16, 0.122, 0.3, 0.2, 0.004)
	fit.collide("metal", Vector3(w * 0.5 + 0.42, 0.9, 0), Vector3(0.7, 1.8, 0.7))
	_box("pbr_steel_dark", 0.1, h + 0.006, 0.05, 0.5, 0.012, 0.4)
	_cyl("pbr_steel@aged", 0.1, h + 0.13, -0.16, 0.018, 0.26, 6)
	_cyl(BLACK, w * 0.24, h + 0.19, -0.1, 0.11, 0.38, 10)
	for i in 6:
		_mug(w * 0.28 + (i % 3) * 0.12, h, -0.1 + (i / 3) * 0.16, "pbr_plastic_green@dirty" if i % 2 == 0 else "pbr_plastic_white@dirty")
	for i in 5:
		_cyl(WHITE, -0.55, h + 0.012 + i * 0.014, 0.08, 0.12, 0.012, 10)

func _boxes(w: float, d: float, h: float) -> void:
	var nx := maxi(1, int(w / 0.55))
	var nz := maxi(1, int(d / 0.55))
	for i in nx:
		for j in nz:
			var y := 0.0
			var k := 0
			while y < h - 0.2 and (k == 0 or _roll(i * 30 + j * 5 + k, 4) > 0):
				var sy := minf(0.36 + _roll(i + j + k, 3) * 0.06, h - y)
				_crate_box(-w * 0.5 + w * (i + 0.5) / nx, y, -d * 0.5 + d * (j + 0.5) / nz, w / nx - 0.06, sy, d / nz - 0.06, i * 30 + j * 5 + k)
				y += sy
				k += 1

# ------------------------------------------------------------------ exhibits and displays

## A free-standing exhibit screen: panels of photographs and text on both faces.
func _exhibit(w: float, d: float, h: float) -> void:
	_box("pbr_drywall_grey@aged", 0, h * 0.5 + 0.08, 0, w, h - 0.16, d * 0.5, 0.0, 0.01)
	_box("pbr_metal_painted_green@dirty", 0, h - 0.14, 0, w + 0.02, 0.24, d * 0.5 + 0.02)
	for x: float in [-w * 0.5 + 0.12, w * 0.5 - 0.12]:
		_box(BLACK, x, 0.05, 0, 0.08, 0.1, d + 0.2)
	var n := maxi(1, int(w / 1.3))
	for face: float in [1.0, -1.0]:
		var z := face * (d * 0.25 + 0.006)
		for i in n:
			var x := -w * 0.5 + w * (i + 0.5) / n
			var gone := _roll(i * 2 + int(face), 7) == 0
			if gone:
				_box(PAPER, x - 0.2, 0.05, z + face * 0.3, 0.5, 0.004, 0.36, 30.0)
				continue
			_box(PAPER, x, 1.45, z, w / n - 0.18, 0.86, 0.008)
			var sky: String = ["pbr_fabric_blue@clean", "pbr_fabric_white@aged", "pbr_fabric_tan@clean"][_roll(i, 3)]
			_box(sky, x, 1.66, z + face * 0.006, w / n - 0.28, 0.2, 0.004)
			_box("pbr_fabric_green@clean", x, 1.46, z + face * 0.0065, w / n - 0.28, 0.2, 0.0045)
			for k in 3:
				_box(PLASTIC, x - 0.06, 1.28 - k * 0.07, z + face * 0.006, w / n - 0.42, 0.018, 0.004)

## A glazed wildlife case.
func _case(w: float, d: float, h: float) -> void:
	var base := minf(0.8, h * 0.5)
	_box(DARKWOOD, 0, base * 0.5, 0, w, base, d, 0.0, 0.02)
	_box(SOIL, 0, base + 0.03, 0, w - 0.12, 0.05, d - 0.12)
	for x: float in [-w * 0.5 + 0.02, w * 0.5 - 0.02]:
		for z: float in [-d * 0.5 + 0.02, d * 0.5 - 0.02]:
			_box(BLACK, x, (base + h) * 0.5, z, 0.04, h - base, 0.04)
	_box(BLACK, 0, h - 0.02, 0, w, 0.04, d)
	var broken := _roll(1, 3) == 0
	for z: float in [-d * 0.5 + 0.012, d * 0.5 - 0.012]:
		if not (broken and z > 0.0):
			_box("pbr_glass_clear@dirty", 0, (base + h) * 0.5, z, w - 0.08, h - base - 0.08, 0.008)
	var n := maxi(1, int(w / 0.8))
	for i in n:
		var x := -w * 0.5 + w * (i + 0.5) / n
		var y := base + 0.05
		# A wading bird on a stump, or a nest of reeds.
		if _roll(i + 4, 2) == 0:
			_cyl(DARKWOOD, x, y + 0.05, 0, 0.1, 0.1, 7)
			for lz: float in [-0.03, 0.03]:
				_cyl(PLASTIC, x, y + 0.22, lz, 0.006, 0.26, 4)
			fit.mk.sphere("pbr_fabric_white@dirty", Vector3(x, y + 0.4, 0), Vector3(0.14, 0.08, 0.08), 1)
			fit.mk.tube("pbr_fabric_white@dirty", Vector3(x + 0.08, y + 0.42, 0), Vector3(x + 0.18, y + 0.58, 0), 0.025, 0.018, 5)
			fit.mk.tube("pbr_plastic_yellow@aged", Vector3(x + 0.18, y + 0.58, 0), Vector3(x + 0.3, y + 0.55, 0), 0.014, 0.004, 4)
		else:
			for k in 9:
				var a := TAU * k / 9.0
				_box("sawgrass_dry", x + cos(a) * 0.12, y + 0.12, sin(a) * 0.08, 0.016, 0.24 + (k % 3) * 0.08, 0.004, k * 40.0)
		_box(PAPER, x, base - 0.1, d * 0.5 + 0.004, 0.22, 0.08, 0.004)

func _kiosk(w: float, d: float, h: float) -> void:
	_box(METAL, 0, (h - 0.12) * 0.5, 0, w * 0.45, h - 0.12, d * 0.45, 0.0, 0.03)
	_box(BLACK, 0, 0.03, 0, w, 0.06, d)
	fit.box(BLACK, Vector3(0, h - 0.07, 0), Vector3(w, 0.06, d * 0.8), Vector3(18, 0, 0))
	fit.box("screen" if _roll(1, 3) == 0 else "screen_off", Vector3(0, h - 0.033, 0.01), Vector3(w - 0.16, 0.008, d * 0.6), Vector3(18, 0, 0))

## A brass interpretation plate on a post, leaning back to be read.
func _plaque(w: float, d: float, h: float) -> void:
	for x: float in [-w * 0.3, w * 0.3]:
		_box(BLACK, x, (h - 0.1) * 0.5, 0, 0.05, h - 0.1, 0.05)
	fit.box("pbr_steel_brass@weathered", Vector3(0, h - 0.07, 0), Vector3(w, 0.03, maxf(d, 0.36)), Vector3(28, 0, 0))
	for k in 4:
		fit.box(PLASTIC, Vector3(-0.04, h - 0.117 + k * 0.033, 0.095 - k * 0.062), Vector3(w * 0.7, 0.004, 0.02), Vector3(28, 0, 0))

func _scope(_w: float, _d: float, h: float) -> void:
	_cyl(BLACK, 0, (h - 0.2) * 0.5, 0, 0.06, h - 0.2, 8)
	_box(METAL, 0, h - 0.12, 0, 0.32, 0.24, 0.26, 0.0, 0.07)
	for x: float in [-0.08, 0.08]:
		fit.mk.tube(PLASTIC, Vector3(x, h - 0.1, 0.1), Vector3(x, h - 0.08, 0.2), 0.04, 0.045, 8)
		fit.mk.tube(PLASTIC, Vector3(x, h - 0.1, -0.1), Vector3(x, h - 0.12, -0.18), 0.055, 0.065, 8)

## The campus in miniature on the director's plinth.
func _model(w: float, d: float, h: float) -> void:
	_box("pbr_concrete_light@aged", 0, (h - 0.06) * 0.5, 0, w - 0.3, h - 0.06, d - 0.3, 0.0, 0.02)
	_box(DARKWOOD, 0, h - 0.04, 0, w, 0.06, d, 0.0, 0.01)
	_box("pbr_fabric_green@aged", 0, h - 0.004, 0, w - 0.12, 0.012, d - 0.12)
	_box("water", 0, h + 0.004, -d * 0.34, w - 0.14, 0.008, d * 0.18)
	for def: Array in [[-0.45, 0.0, 0.72, 0.34, 0.12], [0.34, 0.12, 0.3, 0.34, 0.09], [-0.8, 0.45, 0.26, 0.26, 0.07]]:
		_box(WHITE, def[0], h + def[4] * 0.5, def[1], def[2], def[4], def[3])
	for i in 18:
		var r := _roll(i, 1000)
		fit.mk.sphere("needles_palm", Vector3(-w * 0.4 + (r % 100) * 0.008 * w, h + 0.04, d * 0.08 + (r / 100 % 10) * 0.032 * d), Vector3(0.03, 0.03, 0.03), 0)
	for x: float in [-w * 0.5 + 0.02, w * 0.5 - 0.02]:
		for z: float in [-d * 0.5 + 0.02, d * 0.5 - 0.02]:
			_box(BLACK, x, h + 0.12, z, 0.025, 0.26, 0.025)

## A fabric office divider with what its owners pinned to it.
func _divider(w: float, d: float, h: float) -> void:
	_box("pbr_fabric_grey@aged", 0, h * 0.5 + 0.04, 0, w - 0.04, h - 0.08, d - 0.04)
	_box(METAL, 0, h - 0.015, 0, w, 0.03, d)
	for x: float in [-w * 0.5 + 0.015, w * 0.5 - 0.015]:
		_box(METAL, x, h * 0.5, 0, 0.03, h, d)
	for face: float in [1.0, -1.0]:
		for i in 5:
			var r := _roll(i * 3 + int(face), 100)
			if r < 35:
				continue
			_box(PAPER, -w * 0.4 + i * w * 0.2, h - 0.34 - (r % 4) * 0.05, face * (d * 0.5 - 0.016), 0.2, 0.27 - (r % 3) * 0.05, 0.004)

func _copier(_w: float, _d: float, _h: float) -> void:
	_furn("copier", Vector3.ZERO)
	_papers(0.45, 0.0, 0.3, 9, 0.5)

## The conference room's wall display.
func _screen(w: float, d: float, h: float) -> void:
	_box(OAK, 0, 0.35, 0, w, 0.7, d)
	_box(PLASTIC, 0, h - 0.7, -d * 0.2, w - 0.8, 1.36, 0.08)
	_box("screen_off", 0, h - 0.7, -d * 0.2 + 0.045, w - 0.94, 1.24, 0.006)
	_papers(-w * 0.3, 0.7, 0, 5, 0.2)
	_box(BEIGE, w * 0.28, 0.75, 0, 0.34, 0.1, 0.28, 12.0, 0.02)

func _kidstable(w: float, d: float, h: float) -> void:
	_box("pbr_plastic_yellow@dirty", 0, h - 0.025, 0, w, 0.05, d, 0.0, 0.02)
	_frame_legs("pbr_plastic_blue@dirty", w, d, h - 0.05)
	for i in 5:
		var x := -w * 0.36 + i * w * 0.18
		_box(PAPER, x, h + 0.004, (_roll(i, 5) - 2) * d * 0.14, 0.3, 0.003, 0.21, _roll(i, 60) - 30)
		for k in 3:
			var mat: String = ["pbr_plastic_red@aged", "pbr_plastic_green@aged", "pbr_plastic_blue@aged"][k]
			_box(mat, x + 0.1 + k * 0.025, h + 0.012, (k - 1) * 0.12, 0.012, 0.012, 0.1, _roll(i + k, 90))
	for i in 4:
		var x := -w * 0.3 + (i % 2) * w * 0.6
		var z := (d * 0.5 + 0.14) * (1.0 if i < 2 else -1.0)
		var mat: String = ["pbr_plastic_red@dirty", "pbr_plastic_green@dirty"][i % 2]
		if _roll(i, 4) == 0:
			_box(mat, x + 0.2, 0.09, z * 1.3, 0.28, 0.18, 0.28, 30.0, 0.03)
		else:
			_cyl(mat, x, 0.16, z, 0.14, 0.32, 10)

## A notice stand: a board on two posts with sheets taped over one another.
func _notice(w: float, d: float, h: float) -> void:
	for x: float in [-w * 0.5 + 0.04, w * 0.5 - 0.04]:
		_box(BLACK, x, h * 0.5, 0, 0.06, h, 0.06)
		_box(BLACK, x, 0.03, 0, 0.08, 0.06, d)
	_box(DARKWOOD, 0, h - 0.5, 0, w - 0.1, 0.96, 0.05)
	for i in 6:
		var r := _roll(i, 100)
		_box(PAPER, -w * 0.28 + (i % 3) * w * 0.28, h - 0.3 - (i / 3) * 0.4, 0.03 + i * 0.001, 0.24, 0.3 - (r % 3) * 0.04, 0.003, 0.0)

# ------------------------------------------------------------------ walls and growth

## Something fixed to a wall. `at` is on the wall face, `yaw` faces out of it.
func wall(item: String, at: Vector3, yaw: float, w: float) -> void:
	_begin(at, yaw, item)
	match item:
		"board":
			_box(DARKWOOD, 0, 0, 0.02, w, 0.9, 0.036)
			_box("pbr_fabric_tan@aged", 0, 0, 0.04, w - 0.08, 0.82, 0.006)
			for i in int(w / 0.18):
				var r := _roll(i, 1000)
				if r % 6 == 0:
					continue
				_box(PAPER, -w * 0.5 + 0.14 + i * 0.17, (r % 9 - 4) * 0.055, 0.045 + (i % 3) * 0.0015, 0.15, 0.2 + (r % 3) * 0.05, 0.003, 0.0)
		"whiteboard":
			_box(METAL, 0, 0, 0.018, w + 0.06, 1.22, 0.03)
			_box("pbr_plastic_white@aged", 0, 0, 0.032, w, 1.16, 0.004)
			_box(METAL, 0, -0.62, 0.06, w * 0.7, 0.025, 0.09)
			_box("pbr_plastic_red@aged", -w * 0.2, -0.595, 0.07, 0.12, 0.022, 0.022)
		"poster":
			_box(BLACK, 0, 0, 0.016, w, 1.05, 0.026)
			_box(PAPER, 0, 0, 0.031, w - 0.07, 0.98, 0.004)
			_box("pbr_fabric_blue@clean", 0, 0.24, 0.035, w - 0.19, 0.3, 0.003)
			_box("pbr_fabric_green@clean", 0, -0.04, 0.035, w - 0.19, 0.28, 0.003)
			_box("pbr_fabric_tan@clean", w * 0.12, -0.04, 0.038, w * 0.2, 0.12, 0.003)
		"chart":
			var h := w * 0.56
			_box(METAL, 0, 0, 0.018, w + 0.07, h + 0.07, 0.03)
			_box("pbr_fabric_green@aged", 0, 0, 0.034, w, h, 0.004)
			for i in 14:
				var r := _roll(i, 1000)
				var x := (r % 21 - 10) * w * 0.04
				var y := (r / 21 % 11 - 5) * h * 0.065
				_box("pbr_fabric_blue@clean", x, y, 0.0375 + i * 0.0002, w * (0.06 + (r % 5) * 0.025), h * 0.05, 0.002, 0.0)
			for i in 8:
				var r := _roll(i + 40, 1000)
				var mat := "pbr_plastic_red@aged" if i < 3 else "pbr_plastic_yellow@aged"
				_box(mat, (r % 17 - 8) * w * 0.05, (r / 17 % 9 - 4) * h * 0.08, 0.047, 0.035, 0.035, 0.012)
		"tools":
			_box(WOOD, 0, 0, 0.018, w, 1.0, 0.03)
			var n := int(w / 0.16)
			for i in n:
				if _roll(i, 4) == 0:
					continue
				var x := -w * 0.5 + 0.12 + i * (w - 0.24) / maxi(1, n - 1)
				var long := 0.24 + _roll(i + 3, 5) * 0.08
				_box("pbr_steel_dark@aged", x, 0.28 - long * 0.5, 0.045, 0.035, long, 0.016)
				_box("pbr_steel@aged" if i % 2 else "pbr_plastic_red@aged", x, 0.3, 0.05, 0.09, 0.07, 0.03)
		"extinguisher":
			_box(BLACK, 0, 0.05, 0.015, 0.12, 0.3, 0.024)
			_cyl("pbr_metal_painted_red@aged", 0, 0, 0.11, 0.085, 0.5, 10)
			_box(BLACK, 0, 0.3, 0.11, 0.06, 0.09, 0.06)
		"clock":
			fit.mk.tube(BLACK, Vector3(0, 0, 0.004), Vector3(0, 0, 0.05), w * 0.5, w * 0.5, 16)
			fit.mk.tube(WHITE, Vector3(0, 0, 0.05), Vector3(0, 0, 0.055), w * 0.44, w * 0.44, 16)
			_box(BLACK, 0, 0.06, 0.06, 0.018, 0.14, 0.004)
			_box(BLACK, 0.045, 0, 0.065, 0.1, 0.022, 0.004)
	_end()

## A climbing strand from a to b, with leaves browning here and there.
func vine(a: Vector3, b: Vector3) -> void:
	_begin(a, 0.0, "vine")
	var run := b - a
	var side := run.cross(Vector3.UP if absf(run.normalized().y) < 0.9 else Vector3.RIGHT).normalized()
	var other := run.normalized().cross(side)
	var steps := maxi(3, int(run.length() / 0.35))
	var prev := Vector3.ZERO
	for i in range(1, steps + 1):
		var t := float(i) / steps
		var p := run * t + side * sin(i * 1.9 + _roll(0, 7)) * 0.09
		fit.mk.tube(DARKWOOD, prev, p, 0.016 * (1.4 - t), 0.016 * (1.4 - t), 4, false)
		for k in 5:
			var r := _roll(i * 10 + k, 1000)
			var c := prev.lerp(p, k / 5.0) + side * (r % 11 - 5) * 0.05 + other * (r / 11 % 9 - 4) * 0.025
			var u := Vector3(cos(r), sin(r * 0.7), sin(r)).normalized() * (0.07 + (r % 4) * 0.015)
			var v := u.cross(run).normalized() * u.length() * 0.7
			var mat := "sawgrass_dry" if r % 7 == 0 else ("sawgrass" if r % 3 else "needles_palm")
			fit.mk.poly(mat, [c - u, c + v, c + u], Vector3.UP)
			fit.mk.poly(mat, [c + u, c - v, c - u], Vector3.UP)
		prev = p
	_end()

## Loose pots: [x, z, radius].
func pots(list: Array, floor_y: float) -> void:
	for p: Array in list:
		_begin(Vector3(p[0], floor_y, p[1]), 0.0, "pot")
		_pot(0, 0, 0, p[2])
		_end()

# ------------------------------------------------------------------ loose storytelling

## Small things with no collision, placed by a story: [kind, x, y offset, z, yaw].
func scatter(list: Array, floor_y: float) -> void:
	for i in list.size():
		var s: Array = list[i]
		_begin(Vector3(s[1], floor_y + s[2], s[3]), s[4], s[0])
		match String(s[0]):
			"suitcase":
				_suitcase(0, 0, 0, 0.0, i)
			"luggage":
				for k in 4:
					_suitcase((k % 2) * 0.62 - 0.3, 0, (k / 2) * 0.5 - 0.2, _roll(k, 60) - 30, i + k)
				_box("pbr_fabric_tan@dirty", 0.1, 0.16, 0.5, 0.5, 0.32, 0.34, 25.0, 0.12)
			"papers":
				for k in 12:
					var r := _roll(k, 1000)
					_box(PAPER, (r % 40 - 20) * 0.045, 0.003 + k * 0.0004, (r / 40 % 25 - 12) * 0.055, 0.21, 0.002, 0.29, r % 180)
			"files":
				_crate_box(0, 0, 0, 0.42, 0.28, 0.34, i)
				_crate_box(0.5, 0, 0.1, 0.42, 0.28, 0.34, i + 1)
				_crate_box(0.06, 0.28, 0.02, 0.4, 0.26, 0.32, i + 2)
				_papers(-0.45, 0, 0.2, 8, 0.5)
			"blanket":
				_box("pbr_fabric_grey@dirty", 0, 0.035, 0, 0.9, 0.07, 1.9, 0.0, 0.03)
				_box("pbr_fabric_tan@dirty", 0.05, 0.1, 0.35, 0.82, 0.06, 1.0, 7.0, 0.025)
				_box("pbr_fabric_white@dirty", 0, 0.12, -0.72, 0.45, 0.1, 0.3, -9.0, 0.05)
			"tins":
				for k in 7:
					var r := _roll(k, 1000)
					_cyl(STEEL if k % 3 else "pbr_metal_painted_red@aged", (r % 20 - 10) * 0.04, 0.055, (r / 20 % 20 - 10) * 0.035, 0.037, 0.11)
				_crate_box(0.4, 0, 0, 0.36, 0.22, 0.3, i)
			"toys":
				for k in 14:
					var r := _roll(k, 1000)
					var mat: String = ["pbr_plastic_red@aged", "pbr_plastic_blue@aged", "pbr_plastic_yellow@aged", "pbr_plastic_green@aged"][k % 4]
					_box(mat, (r % 30 - 15) * 0.06, 0.04, (r / 30 % 30 - 15) * 0.05, 0.08, 0.08, 0.08, r % 90, 0.008)
				fit.mk.sphere("pbr_fabric_tan@dirty", Vector3(0.3, 0.11, 0.2), Vector3(0.11, 0.12, 0.1), 1)
				fit.mk.sphere("pbr_fabric_tan@dirty", Vector3(0.3, 0.28, 0.2), Vector3(0.08, 0.08, 0.08), 1)
			"samples":
				for k in 6:
					_box("pbr_plastic_blue@dirty" if k % 2 else WHITE, (k % 3) * 0.46 - 0.46, 0.15 + (k / 3) * 0.3, 0, 0.44, 0.28, 0.36, _roll(k, 10) - 5, 0.03)
					_box("pbr_plastic_yellow@aged", (k % 3) * 0.46 - 0.46, 0.15 + (k / 3) * 0.3, 0.19, 0.16, 0.1, 0.004)
			"waders":
				for x: float in [-0.14, 0.14]:
					_box("pbr_rubber_black", x, 0.06, 0.06, 0.13, 0.12, 0.3, x * 40.0, 0.03)
					_cyl("pbr_rubber_black", x, 0.3, -0.04, 0.065, 0.42)
		_end()
