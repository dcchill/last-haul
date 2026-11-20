class_name ZoneHalden
extends Node3D
## Halden Annex — a compact MedTac quarantine sector. Stable handcrafted geography;
## raids vary loot, infected placement/population and the west breach.
## Coordinates: x = east, -z = north, meters. Ground at y = 0.

var rng: RandomNumberGenerator
var conditions: Dictionary
var player_spawn := Transform3D(Basis.from_euler(Vector3(0, 0, 0)), Vector3(2, 0.1, 80))
var extractions: Array = []
var enemy_spawns: Array = []   # {pos, kinds, area, patrol, rest, territory}
var containers: Array = []
var switchgear: Switchgear
var map_data := {"buildings": [], "roads": [], "pois": [], "extracts": [], "areas": []}
var _lamps_power: Array = []

const BOUNDS := Rect2(-104, -86, 204, 174)

func build(rng_: RandomNumberGenerator, conditions_: Dictionary) -> void:
	rng = rng_
	conditions = conditions_
	name = "ZoneHalden"
	_environment()
	_ground_and_roads()
	_perimeter()
	_checkpoint_north()
	_clinic()
	_warehouse()
	_freight_lift()
	_substation()
	_parking()
	_triage_camp()
	_shed()
	_survivor_camp()
	_insertion()
	_vegetation()
	_scatter_loose_loot()
	switchgear.unlocks = extractions.filter(func(e): return e.extract_id == "freight")
	for l in _lamps_power:
		switchgear.add_lamp(l)

# ================================================================== environment

func _environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	var late: bool = conditions.get("time", "day") == "dusk"
	sm.sky_top_color = Color(0.36, 0.42, 0.48) if not late else Color(0.22, 0.24, 0.32)
	sm.sky_horizon_color = Color(0.66, 0.66, 0.62) if not late else Color(0.62, 0.44, 0.34)
	sm.ground_bottom_color = Color(0.16, 0.16, 0.14)
	sm.ground_horizon_color = Color(0.5, 0.5, 0.46)
	sm.sun_angle_max = 20.0
	sm.sky_curve = 0.12
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.55 if not late else 0.4
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.0
	env.ssao_enabled = true
	env.ssao_radius = 1.4
	env.ssao_intensity = 1.6
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.04
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color(0.58, 0.6, 0.58) if not late else Color(0.46, 0.4, 0.38)
	env.fog_density = 0.0045 if conditions.get("weather", "clear") != "fog" else 0.016
	env.fog_sky_affect = 0.6
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.88
	env.adjustment_contrast = 1.06
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-38, -128, 0) if not late else Vector3(-14, -100, 0)
	sun.light_color = Color(1.0, 0.94, 0.84) if not late else Color(1.0, 0.7, 0.5)
	sun.light_energy = 1.25 if not late else 0.85
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 120.0
	sun.shadow_blur = 1.5
	add_child(sun)
	var wind := Sfx.make_loop("wind_loop", -14.0)
	add_child(wind)
	var drone := Sfx.make_loop("drone_loop", -24.0)
	add_child(drone)

# ================================================================== ground

func _static_box(center: Vector3, size: Vector3, mat: String, surface: String, pen := 9999.0, rot := Vector3.ZERO, mesh := true) -> void:
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.set_meta("surface", surface)
	sb.set_meta("pen_resist", pen)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	sb.add_child(cs)
	sb.position = center
	sb.rotation_degrees = rot
	add_child(sb)
	if mesh:
		var mk := MeshKit.new()
		mk.box(mat, Vector3.ZERO, size)
		var mi := mk.build_instance()
		sb.add_child(mi)

var _layer := 0.0

func _road(x0: float, z0: float, x1: float, z1: float, lines := true) -> void:
	_layer += 0.003
	var c := Vector3((x0 + x1) * 0.5, _layer, (z0 + z1) * 0.5)
	var s := Vector3(absf(x1 - x0), 0.04, absf(z1 - z0))
	_static_box(c, s, "asphalt", "concrete")
	map_data.roads.append(Rect2(minf(x0, x1), minf(z0, z1), s.x, s.z))
	if lines:
		var mk := MeshKit.new()
		var along_x := s.x > s.z
		var n := int((s.x if along_x else s.z) / 6.0)
		for i in n:
			var t := (i + 0.5) / n
			var p := Vector3(lerpf(x0, x1, t), 0.021 + _layer, c.z) if along_x else Vector3(c.x, 0.021 + _layer, lerpf(z0, z1, t))
			mk.box("road_line", p, Vector3(2.4, 0.004, 0.14) if along_x else Vector3(0.14, 0.004, 2.4))
		add_child(mk.build_instance(false))

func _ground_and_roads() -> void:
	# Ground collision is one big slab; visual ground patches add variation.
	_static_box(Vector3(0, -0.5, 0), Vector3(320, 1.0, 300), "grass", "grass")
	var mk := MeshKit.new()
	var r := RandomNumberGenerator.new()
	r.seed = 9001
	for i in 70:
		var p := Vector3(r.randf_range(-110, 110), 0.003 + i * 0.0001, r.randf_range(-95, 95))
		mk.box("dirt" if i % 3 == 0 else ("grass_dry" if i % 3 == 1 else "gravel"), p, Vector3(r.randf_range(6, 22), 0.006, r.randf_range(6, 22)), 0.0, Vector3(0, r.randf_range(0, 90), 0))
	add_child(mk.build_instance(false))
	# Road network
	_road(-4, 92, 4, -92)            # main north-south
	_road(-100, 4, 100, 12)          # east-west crossroad
	_road(4, -24, 62, -18)           # depot service road
	_road(-20, -55, -4, -49, false)  # clinic drive
	_road(56, -18, 60, 8, false)     # depot to substation gate
	# Concrete aprons
	_static_box(Vector3(37, -0.004, 34), Vector3(40, 0.04, 34), "concrete_dark", "concrete")   # parking lot
	_static_box(Vector3(42, -0.004, -29), Vector3(40, 0.04, 10), "concrete", "concrete")       # dock apron
	_static_box(Vector3(72, -0.004, -60), Vector3(24, 0.04, 26), "concrete_dark", "concrete")  # freight yard
	_static_box(Vector3(73, -0.004, 7), Vector3(22, 0.04, 22), "gravel", "concrete")           # substation pad
	_static_box(Vector3(0, -0.004, -78), Vector3(60, 0.04, 14), "concrete", "concrete")        # checkpoint plaza
	# Invisible containment beyond the fence line.
	for w in [[Vector3(-106.5, 5, 0), Vector3(1, 12, 200)], [Vector3(102.5, 5, 0), Vector3(1, 12, 200)], [Vector3(0, 5, -89.5), Vector3(220, 12, 1)], [Vector3(0, 5, 90.5), Vector3(220, 12, 1)]]:
		_static_box(w[0], w[1], "concrete", "concrete", 9999.0, Vector3.ZERO, false)
	var lines := MeshKit.new()
	for row in [24.0, 40.0]:
		for i in 12:
			lines.box("road_line", Vector3(20 + i * 3.0, 0.022, row), Vector3(0.12, 0.004, 5.0))
	add_child(lines.build_instance(false))

func _perimeter() -> void:
	# North: quarantine T-walls (checkpoint gate gap at x -6..6)
	var x := -100.0
	while x <= 100.0:
		if absf(x) > 6.0:
			Props.place(self, "twall", Vector3(x, 0, -87), 90)
		x += 1.5
	_fence_line(Vector2(100, -87), Vector2(100, 88))
	_fence_line(Vector2(-104, 88), Vector2(-6, 88))
	_fence_line(Vector2(6, 88), Vector2(100, 88))
	var breach_open: bool = conditions.get("breach", false)
	_fence_line(Vector2(-104, -87), Vector2(-104, 55))
	if breach_open:
		Props.place(self, "fence_cut", Vector3(-104, 0, 56.5), 90, false)
		_fence_line(Vector2(-104, 58), Vector2(-104, 88))
		var e := _extraction("breach", "West Fence Breach", Vector3(-102.5, 0, 56.5), Vector3(0, 0, 0), "", 4.0)
		e.countdown = 7.0
		e.noise_radius = 15.0
	else:
		_fence_line(Vector2(-104, 55), Vector2(-104, 88))
	# Outer treeline (visual only, beyond the fence)
	var r := RandomNumberGenerator.new()
	r.seed = 77
	for i in 120:
		var side := i % 4
		var p := Vector3.ZERO
		match side:
			0: p = Vector3(r.randf_range(-120, 120), 0, r.randf_range(-100, -92))
			1: p = Vector3(r.randf_range(-120, 120), 0, r.randf_range(93, 104))
			2: p = Vector3(r.randf_range(-122, -110), 0, r.randf_range(-100, 100))
			3: p = Vector3(r.randf_range(105, 118), 0, r.randf_range(-100, 100))
		var t := Props.place(self, "tree_pine" if r.randf() < 0.7 else "tree_oak", p, r.randf_range(0, 360), false)
		t.scale = Vector3.ONE * r.randf_range(0.9, 1.5)

func _fence_line(a: Vector2, b: Vector2) -> void:
	var mk := MeshKit.new()
	var len := a.distance_to(b)
	var n := maxi(1, int(len / 3.0))
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		mk.tube("metal_galv", Vector3(p.x, 0, p.y), Vector3(p.x, 2.5, p.y), 0.035, 0.035, 6)
	var a3 := Vector3(a.x, 0, a.y)
	var b3 := Vector3(b.x, 0, b.y)
	mk.tube("metal_galv", a3 + Vector3.UP * 2.35, b3 + Vector3.UP * 2.35, 0.022, 0.022, 5)
	for k in 3:
		mk.tube("steel", a3 + Vector3.UP * (2.55 + k * 0.1), b3 + Vector3.UP * (2.55 + k * 0.1), 0.006, 0.006, 3)
	var c := (a3 + b3) * 0.5
	var along_x := absf(b.x - a.x) > absf(b.y - a.y)
	mk.box("chainlink", c + Vector3.UP * 1.2, Vector3(len, 2.3, 0.01) if along_x else Vector3(0.01, 2.3, len))
	var mi := mk.build_instance()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var sb := StaticBody3D.new()
	sb.set_meta("surface", "metal")
	sb.set_meta("pen_resist", 0.0)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(len, 4.0, 0.2) if along_x else Vector3(0.2, 4.0, len)
	cs.shape = bs
	cs.position = c + Vector3.UP * 2.0
	sb.add_child(cs)
	add_child(sb)

# ================================================================== helpers

func _container(parent: Node3D, kind: String, pos: Vector3, rot: float, label: String, table: String) -> LootContainer:
	var p := Props.place(parent, kind, pos, rot)
	var lc := LootContainer.new()
	lc.setup(label, table, rng)
	p.add_child(lc)
	var aabb: AABB = (p.get_child(0) as MeshInstance3D).mesh.get_aabb()
	Interactables.add_trigger_box(lc, aabb.size + Vector3(0.1, 0.1, 0.1), aabb.get_center())
	containers.append(lc)
	return lc

func _loose(parent: Node3D, pos: Vector3, what: String, chance := 1.0) -> void:
	if rng.randf() > chance:
		return
	var s: ItemStack = null
	if ItemDB.has(what):
		s = ItemStack.create(what)
	else:
		var rolled := ItemDB.roll_table(what, rng)
		if rolled.is_empty():
			return
		s = rolled[0]
	s.found_in_raid = true
	if s.def().has("weapon"):
		s.rounds = rng.randi_range(0, int(s.def().weapon.mag))
	var li := LooseItem.new()
	parent.add_child(li)
	li.position = pos
	li.rotation.y = rng.randf_range(0, TAU)
	li.setup(s)

func _record(parent: Node3D, pos: Vector3, rot: float, id: String, model := "paper") -> void:
	var rn := RecordNote.new()
	rn.record_id = id
	parent.add_child(rn)
	rn.position = pos
	rn.rotation.y = deg_to_rad(rot)
	var mk := MeshKit.new()
	match model:
		"terminal":
			var t := Props.place(rn, "terminal", Vector3.ZERO, 0.0, false)
			t.position = Vector3.ZERO
		"board":
			mk.box("cardboard", Vector3(0, 0, 0), Vector3(1.2, 0.8, 0.03), 0.01)
			for i in 6:
				mk.box("paper", Vector3(-0.4 + (i % 3) * 0.4, 0.15 - (i / 3) * 0.32, 0.02), Vector3(0.26, 0.24, 0.005))
		_:
			mk.box("paper", Vector3(0, 0.003, 0), Vector3(0.22, 0.005, 0.3), 0.0, Vector3(0, 8, 0))
			mk.box("paper", Vector3(0.03, 0.007, 0.02), Vector3(0.22, 0.005, 0.3), 0.0, Vector3(0, -6, 0))
	if not mk.is_empty():
		rn.add_child(mk.build_instance())
	var size := Vector3(0.6, 0.5, 0.5) if model != "board" else Vector3(1.3, 0.9, 0.2)
	Interactables.add_trigger_box(rn, size, Vector3(0, 0.2 if model == "terminal" else 0.0, 0))
	if model == "terminal":
		var l := OmniLight3D.new()
		l.light_color = Color(0.4, 0.85, 0.75)
		l.light_energy = 0.4
		l.omni_range = 2.0
		l.position = Vector3(0, 0.35, 0.3)
		rn.add_child(l)

func _extraction(id: String, title: String, pos: Vector3, zone_off: Vector3, locked := "", radius := 6.0) -> ExtractionPoint:
	var e := ExtractionPoint.new()
	add_child(e)
	e.position = pos
	e.setup(id, title, zone_off, locked)
	e.radius = radius
	Interactables.add_trigger_box(e, Vector3(0.9, 1.4, 0.9), Vector3(0, 0.7, 0))
	# Beacon prop: field radio case on a stand with antenna
	var mk := MeshKit.new()
	mk.box("metal_olive", Vector3(0, 0.4, 0), Vector3(0.6, 0.8, 0.45), 0.03)
	mk.box("polymer", Vector3(0, 0.82, 0), Vector3(0.5, 0.05, 0.38))
	mk.box("screen", Vector3(0, 0.6, 0.226), Vector3(0.3, 0.12, 0.004))
	mk.tube("rubber", Vector3(0.2, 0.85, 0), Vector3(0.2, 2.2, 0), 0.01, 0.005, 5)
	e.add_child(mk.build_instance())
	# Ground marking for the extraction zone
	var ring := MeshKit.new()
	var zc := zone_off
	for i in 24:
		var a := TAU * i / 24.0
		ring.box("warning_yellow", zc + Vector3(cos(a) * radius, 0.03, sin(a) * radius), Vector3(0.9, 0.01, 0.18), 0.0, Vector3(0, -rad_to_deg(a), 0))
	e.add_child(ring.build_instance(false))
	extractions.append(e)
	map_data.extracts.append({"id": id, "name": title, "pos": Vector2(pos.x + zone_off.x, pos.z + zone_off.z), "locked": locked})
	return e

func _spawn(pos: Vector3, kinds: Array, area: String, patrol: Array = [], rest := false, territory := 0.0, chance := 1.0) -> void:
	enemy_spawns.append({"pos": pos, "kinds": kinds, "area": area, "patrol": patrol, "rest": rest, "territory": territory, "chance": chance})

func _win(at: float, w := 1.4, kind := "window") -> Dictionary:
	return {"at": at, "w": w, "h": 1.3, "sill": 1.0, "kind": kind}

func _poi(title: String, pos: Vector2) -> void:
	map_data.pois.append({"name": title, "pos": pos})

func _bld(title: String, rect: Rect2) -> void:
	map_data.buildings.append({"name": title, "rect": rect})

# ================================================================== North checkpoint (primary extraction)

func _checkpoint_north() -> void:
	var root := Node3D.new()
	root.name = "CheckpointNorth"
	add_child(root)
	_poi("North Checkpoint", Vector2(0, -78))
	Props.place(root, "boom_gate", Vector3(-5.5, 0, -85.5), 0)
	Props.place(root, "truck_box", Vector3(1.5, 0, -90), 8)
	Props.place(root, "booth", Vector3(9, 0, -80), 0)
	Props.place(root, "tent_mil", Vector3(-15, 0, -76), 90)
	Props.place(root, "tent_mil", Vector3(17, 0, -75), 90)
	for p in [Vector3(-6, 0, -73), Vector3(6, 0, -71), Vector3(-10, 0, -82), Vector3(12, 0, -84)]:
		Props.place(root, "sandbags", p, rng.randf_range(-15, 15) if p.x < 0 else 0)
	for p in [Vector3(-8, 0, -66), Vector3(8, 0, -66)]:
		Props.place(root, "jersey", p, 90)
	Props.place(root, "jersey", Vector3(-3, 0, -66), 75)
	Props.place(root, "floodlight", Vector3(-18, 0, -84), 30)
	Props.place(root, "floodlight", Vector3(20, 0, -84), -30)
	Props.place(root, "crate_mil", Vector3(-15, 0, -76.5), 0)
	Props.place(root, "cot", Vector3(-16.3, 0, -75), 0)
	Props.place(root, "body_bag", Vector3(14, 0, -70), 80)
	Props.place(root, "body_bag", Vector3(15.1, 0, -69.5), 95)
	_container(root, "crate_mil", Vector3(16.5, 0, -76), 90, "Military Crate", "weapon_crate")
	_container(root, "crate_mil", Vector3(-14, 0, -74), 0, "Supply Crate", "survivor_stash")
	var e := _extraction("north", "North Checkpoint", Vector3(6.5, 0, -80), Vector3(-6.5, 0, -1), "", 7.0)
	e.countdown = 12.0
	e.noise_radius = 45.0
	var s := BuildingKit.new(root, "CheckpointSigns", Vector3.ZERO)
	s.sign("QUARANTINE CHECKPOINT N-2", Vector3(0, 3.0, -86.8), 0, 0.5, Color(0.85, 0.8, 0.7), "metal_red", Vector2(7.0, 0.8))
	s.sign("EVACUEES: LINE A ONLY", Vector3(-8, 1.2, -65.6), 0, 0.22, Color(0.15, 0.15, 0.15), "warning_yellow", Vector2(2.4, 0.4))
	s.finish()
	_spawn(Vector3(-10, 0, -70), ["runner"], "checkpoint", [Vector3(-10, 0, -70), Vector3(10, 0, -72), Vector3(0, 0, -60)], false, 0.0, 0.6)
	_spawn(Vector3(18, 0, -76), ["runner", "stalker"], "checkpoint", [], true, 0.0, 0.4)

# ================================================================== MedTac Clinic (two floors + roof)

func _clinic() -> void:
	var o := Vector3(-48, 0, -62)
	var b := BuildingKit.new(self, "MedTacClinic", o)
	_bld("MedTac Clinic 4", Rect2(o.x, o.z, 28, 18))
	_poi("MedTac Clinic", Vector2(o.x + 14, o.z + 9))
	var ext := "concrete_panel"
	var inn := "plaster"
	var H := 3.6
	# --- Ground floor slabs
	b.slab(0, 0, 21, 18, 0.03, 0.06, "lino")
	b.slab(21, 0, 28, 18, 0.03, 0.06, "tile")
	# --- Ground floor exterior walls
	b.wall_x(0, 0, 28, 0, H, 0.3, ext, inn, [_win(2.0), _win(9.5), _win(16.5), _win(23.5, 2.0)])
	b.wall_x(18, 0, 28, 0, H, 0.3, inn, ext, [_win(2.0), _win(12.0, 1.4, "boarded"), {"at": 16.0, "w": 1.3, "h": 2.1, "kind": "door", "door": "metal"}, _win(23.5, 2.0)])
	b.wall_z(0, 0, 18, 0, H, 0.3, ext, inn, [_win(3.0), {"at": 8.6, "w": 1.3, "h": 2.1, "kind": "door", "door": "metal"}, _win(13.5)])
	b.wall_z(28, 0, 18, 0, H, 0.3, inn, ext, [_win(2.0, 2.0), {"at": 7.75, "w": 3.0, "h": 2.6, "kind": "gap"}, _win(13.5, 2.0)])
	# --- Ground floor interior partitions (plaster: penetrable)
	b.wall_x(8, 0, 21, 0, H, 0.15, inn, inn, [{"at": 4.0, "w": 1.25, "kind": "door"}, {"at": 9.5, "w": 1.25, "kind": "door", "open": true}, {"at": 16.5, "w": 1.25, "kind": "door"}], true)
	b.wall_x(10.5, 0, 21, 0, H, 0.15, inn, inn, [{"at": 2.0, "w": 1.25, "kind": "door"}, {"at": 6.3, "w": 1.7, "kind": "gap"}, {"at": 14.0, "w": 1.3, "kind": "door", "open": true}], true)
	b.wall_z(7, 0, 8, 0, H, 0.15, inn, inn, [], true)
	b.wall_z(14, 0, 8, 0, H, 0.15, inn, inn, [], true)
	b.wall_z(21, 0, 8, 0, H, 0.15, inn, inn, [], true)
	b.wall_z(6, 10.5, 18, 0, H, 0.15, inn, inn, [], true)
	b.wall_z(10, 10.5, 18, 0, H, 0.15, inn, inn, [], true)
	b.wall_z(21, 10.5, 18, 0, H, 0.15, inn, inn, [{"at": 2.5, "w": 1.3, "kind": "door"}], true)
	# --- U-shaped stair (stairwell x 6..10, z 10.5..18): flight A climbs south to a
	# half landing, flight B returns north to the upper landing by the corridor.
	b.stairs(7.0, 12.3, 0.0, Vector3(0, 0, 1), 1.7, H * 0.5, 3.0)
	b.slab(6.08, 15.3, 9.92, 17.85, H * 0.5, 0.2, "concrete_panel", "plaster")
	b.stairs(9.0, 15.3, H * 0.5, Vector3(0, 0, -1), 1.7, H * 0.5, 3.0)
	b.block("plaster", Vector3(8.0, H * 0.25, 13.8), Vector3(0.12, H * 0.5, 3.0))
	# --- Second floor slab with the stairwell open over z 12.3..18
	b.slab(0, 0, 28, 10.5, H, 0.25, "lino", "plaster")
	b.slab(0, 10.5, 6, 18, H, 0.25, "lino", "plaster")
	b.slab(10, 10.5, 28, 18, H, 0.25, "lino", "plaster")
	b.slab(6, 10.5, 10, 12.3, H, 0.25, "lino", "plaster")
	# --- Second floor exterior walls
	b.wall_x(0, 0, 28, H, H, 0.3, ext, inn, [_win(2.0), _win(9.0), _win(16.0, 2.0), _win(21.5, 2.0), _win(25.0, 2.0)])
	b.wall_x(18, 0, 28, H, H, 0.3, inn, ext, [_win(2.0, 1.4, "boarded"), _win(12.0), _win(17.5), _win(24.0, 1.4, "boarded")])
	b.wall_z(0, 0, 18, H, H, 0.3, ext, inn, [_win(3.0, 1.4, "boarded"), {"at": 8.6, "w": 1.25, "h": 2.1, "kind": "door", "door": "metal"}, _win(13.5)])
	b.wall_z(28, 0, 18, H, H, 0.3, inn, ext, [_win(2.0, 2.0), _win(8.25, 2.0), _win(13.5, 2.0)])
	# --- Second floor partitions
	b.wall_x(8, 0, 28, H, H, 0.15, inn, inn, [{"at": 2.5, "w": 1.25, "kind": "door", "open": true}, {"at": 9.0, "w": 1.25, "kind": "door"}, {"at": 17.0, "w": 1.4, "kind": "door", "door": "metal"}, {"at": 24.0, "w": 1.25, "kind": "door"}], true)
	b.wall_x(10.5, 0, 28, H, H, 0.15, inn, inn, [{"at": 2.0, "w": 1.25, "kind": "door"}, {"at": 6.3, "w": 1.7, "kind": "gap"}, {"at": 12.0, "w": 1.25, "kind": "door"}, {"at": 17.5, "w": 1.25, "kind": "door", "open": true}, {"at": 23.0, "w": 1.3, "kind": "door", "door": "metal"}], true)
	b.wall_z(6, 0, 8, H, H, 0.15, inn, inn, [], true)
	b.wall_z(14, 0, 8, H, H, 0.15, inn, inn, [], true)
	b.wall_z(6, 10.5, 18, H, H, 0.15, inn, inn, [], true)
	b.wall_z(10, 10.5, 18, H, H, 0.15, inn, inn, [], true)
	b.wall_z(15.5, 10.5, 18, H, H, 0.15, inn, inn, [], true)
	b.wall_z(21, 10.5, 18, H, H, 0.15, inn, inn, [], true)
	# Railing around the stairwell opening on the upper floor (gap where flight B arrives)
	b.block("steel", Vector3(7.05, H + 0.5, 12.3), Vector3(2.1, 1.0, 0.06))
	# --- Roof
	b.slab(0, 0, 28, 18, H * 2.0, 0.3, "roof_felt", "plaster")
	b.block("concrete_panel", Vector3(14.0 + 1.0, H * 2 + 0.5, 0.125), Vector3(26.0, 1.0, 0.25))      # north parapet (gap at west end for fire escape)
	b.block("concrete_panel", Vector3(14, H * 2 + 0.5, 17.875), Vector3(28, 1.0, 0.25))
	b.block("concrete_panel", Vector3(27.875, H * 2 + 0.5, 9), Vector3(0.25, 1.0, 17.5))
	b.block("concrete_panel", Vector3(0.125, H * 2 + 0.5, 10.0), Vector3(0.25, 1.0, 16.0))
	b.block("metal_grey", Vector3(18, H * 2 + 0.7, 5), Vector3(3.0, 1.4, 2.0), null, 0.05)    # HVAC units = rooftop cover
	b.block("metal_grey", Vector3(22, H * 2 + 0.6, 13), Vector3(2.0, 1.2, 2.0), null, 0.05)
	b.block("concrete_dark", Vector3(8, H * 2 + 1.1, 14.5), Vector3(4.2, 2.2, 3.4))          # stair bulkhead (sealed)
	# --- Facade layering: plinth, floor line, cornice, entrance canopy
	b.band(0, 0, 28, 18, 0.25, 0.5, 0.06, "concrete_dark")
	b.band(0, 0, 28, 18, H, 0.22, 0.08, "concrete")
	b.band(0, 0, 28, 18, H * 2 + 1.0, 0.12, 0.08, "metal_grey")
	b.block("concrete", Vector3(29.6, 3.0, 9.25), Vector3(3.2, 0.25, 5.0))
	for zc in [7.0, 11.5]:
		b.column(30.9, zc, 0, 2.9, 0.25)
	b.sign("MEDTAC", Vector3(28.2, 4.6, 9.25), 90, 0.9, Color(0.82, 0.84, 0.82), "metal_blue", Vector2(5.0, 1.0))
	b.sign("FIELD CLINIC 4", Vector3(29.25, 3.25, 9.25), 90, 0.32, Color(0.9, 0.9, 0.86))
	b.sign("THEY ALL WENT UPSTAIRS", Vector3(21.1, 1.7, 5.5), 90, 0.25, Color(0.55, 0.08, 0.06))
	# --- Fire escape (west): ground -> 2F landing -> roof
	b.stairs(-1.1, 17.5, 0.0, Vector3(0, 0, -1), 1.2, H, 6.5, "metal_grey")
	b.slab(-2.3, 7.6, 0, 11.0, H, 0.12, "metal_grey", "metal_grey")
	b.stairs(-1.1, 7.6, H, Vector3(0, 0, -1), 1.2, H, 6.0, "metal_grey")
	b.slab(-2.3, 0.0, 0, 1.6, H * 2, 0.12, "metal_grey", "metal_grey")
	b.slab(0, 0.0, 1.2, 1.6, H * 2, 0.12, "roof_felt", "metal_grey")
	b.block("steel", Vector3(-2.3, H + 0.5, 9.3), Vector3(0.05, 1.0, 3.4))
	b.block("steel", Vector3(-2.3, H * 2 + 0.5, 0.8), Vector3(0.05, 1.0, 1.6))
	b.block("steel", Vector3(-1.15, H * 2 + 0.5, 0.0), Vector3(2.3, 1.0, 0.05))
	for zc in [0.2, 7.7, 10.9, 17.4]:
		b.column(-2.2, zc, 0.0, H * 2 if zc < 2 else H, 0.12, "metal_grey")

	# --- Lighting (motivated: emergency circuits + lab backup power)
	b.light(Vector3(24.5, H - 0.05, 9), Color(1.0, 0.2, 0.12), 1.4, 9.0, false, "light_emergency")
	b.light(Vector3(10, H - 0.05, 9.25), Color(0.85, 0.9, 1.0), 0.6, 7.0, false, "light_ceiling")
	b.light(Vector3(21, H * 2 - 0.05, 4), Color(0.75, 0.9, 1.0), 1.6, 10.0, true, "light_ceiling")
	b.light(Vector3(3, H * 2 - 0.05, 4), Color(1.0, 0.75, 0.45), 0.8, 6.0, false, "")
	b.light(Vector3(15, H - 0.05, 14), Color(1.0, 0.2, 0.12), 0.8, 7.0, false, "light_emergency")
	for p in [Vector3(4, H - 0.05, 4), Vector3(17, H - 0.05, 4), Vector3(17, H * 2 - 0.05, 9.25), Vector3(3, H * 2 - 0.05, 14)]:
		Props.place(b.root, "light_ceiling_off", p, 0, false)

	# --- Ground floor dressing and loot
	var R := b.root
	# Lobby: reception counter, intake board, waiting chairs, overturned gurney
	b.block("wood", Vector3(24.5, 0.55, 4.0), Vector3(3.5, 1.1, 0.7), b.soft)
	b.block("plastic_grey", Vector3(24.5, 1.12, 4.0), Vector3(3.6, 0.05, 0.8))
	Props.place(R, "terminal", Vector3(24.0, 1.15, 4.0), 180, false)
	_record(R, Vector3(21.2, 1.6, 2.0), 90, "intake_log", "board")
	for i in 4:
		Props.place(R, "chair", Vector3(26.8, 0, 12 + i * 1.0), -90)
	Props.place(R, "gurney", Vector3(23.5, 0, 14.5), 30)
	Props.place(R, "debris", Vector3(26.5, 0, 9.0), 0)
	_container(R, "filing_cabinet", Vector3(27.4, 0, 1.0), -90, "Filing Cabinet", "office_desk")
	_loose(R, Vector3(24.0, 1.16, 3.8), "loose_tech", 0.6)
	# Pharmacy (x 0..7, z 0..8): shelves and a medical cabinet — prime early loot
	_container(R, "med_cabinet", Vector3(1.0, 0, 3.5), 90, "Pharmacy Cabinet", "medical_cabinet")
	_container(R, "med_cabinet", Vector3(3.5, 0, 0.6), 0, "Pharmacy Cabinet", "medical_cabinet")
	Props.place(R, "shelf_metal", Vector3(6.55, 0, 4.0), 90)
	Props.place(R, "desk", Vector3(3.6, 0, 4.6), 0)
	_record(R, Vector3(3.4, 0.77, 4.5), 0, "ex7_notes")
	_loose(R, Vector3(6.55, 0.75, 3.5), "loose_med", 0.8)
	# Exam rooms
	for xo in [7.0, 14.0]:
		Props.place(R, "gurney", Vector3(xo + 2.0, 0, 3.0), 90)
		_container(R, "med_cabinet", Vector3(xo + 5.8, 0, 1.0), -90, "Exam Cabinet", "medical_cabinet")
		Props.place(R, "chair", Vector3(xo + 4.5, 0, 5.5), 30)
	Props.place(R, "debris", Vector3(16.5, 0, 6.5), 40)
	# Office (x 0..6, z 10.5..18)
	Props.place(R, "chair", Vector3(3.0, 0, 14.3), 0)
	_container(R, "desk", Vector3(3.0, 0, 15.5), 180, "Office Desk", "office_desk")
	_container(R, "filing_cabinet", Vector3(0.6, 0, 12.0), 90, "Filing Cabinet", "office_desk")
	# Ward (x 10..21, z 10.5..18): beds, body bags, blood — where Line C was held
	for i in 4:
		Props.place(R, "hospital_bed", Vector3(11.8 + i * 2.6, 0, 16.4), 0)
	Props.place(R, "body_bag", Vector3(13.0, 0, 12.6), 90)
	Props.place(R, "body_bag", Vector3(17.5, 0, 12.4), 80)
	_container(R, "med_cabinet", Vector3(20.4, 0, 12.0), -90, "Ward Cabinet", "medical_cabinet")
	Effects.blood_splat(R, Vector3(15.0, 0, 13.0))
	_spawn(o + Vector3(15, 0, 14), ["runner"], "clinic", [o + Vector3(15, 0, 14), o + Vector3(12, 0, 9.2), o + Vector3(25, 0, 9)], true, 0.0, 0.7)
	_spawn(o + Vector3(25, 0, 7), ["runner"], "clinic", [o + Vector3(25, 0, 7), o + Vector3(24, 0, 14)], false, 0.0, 0.5)

	# --- Second floor
	var Y := H
	# Survivor shelter (x 0..6, z 0..8): mattresses, barricaded windows, stash
	Props.place(R, "mattress", Vector3(1.5, Y, 2.0), 0)
	Props.place(R, "mattress", Vector3(4.5, Y, 2.0), 0)
	Props.place(R, "barricade", Vector3(0.6, Y, 3.7), 90)
	Props.place(R, "boxes", Vector3(5.0, Y, 5.5), 30)
	Props.place(R, "campfire", Vector3(3.0, Y, 4.5), 0, false)
	_container(R, "crate", Vector3(1.0, Y, 5.5), 90, "Survivor Stash", "survivor_stash")
	_loose(R, Vector3(4.6, Y + 0.25, 2.2), "loose_ammo", 0.8)
	# Ward 2 (x 6..14, z 0..8)
	for i in 3:
		Props.place(R, "hospital_bed", Vector3(7.5 + i * 2.5, Y, 1.4), 180)
	_container(R, "med_cabinet", Vector3(13.4, Y, 6.5), -90, "Ward Cabinet", "medical_cabinet")
	# Laboratory (x 14..28, z 0..8): the stalker research terminal
	Props.place(R, "lab_bench", Vector3(18.0, Y, 2.0), 0)
	Props.place(R, "lab_bench", Vector3(18.0, Y, 5.5), 180)
	Props.place(R, "lab_bench", Vector3(25.0, Y, 2.0), 0)
	_container(R, "lab_bench", Vector3(25.0, Y, 5.5), 180, "Lab Bench", "lab_bench")
	_container(R, "filing_cabinet", Vector3(27.4, Y, 7.0), -90, "Records Cabinet", "office_desk")
	_record(R, Vector3(18.5, Y + 0.95, 2.0), 180, "stalker_research", "terminal")
	_loose(R, Vector3(24.6, Y + 0.97, 2.0), "loose_valuable", 0.6)
	b.sign("BIO-SENS COHORT S — RESTRICTED", Vector3(17.7, Y + 2.4, 0.18), 0, 0.22, Color(0.75, 0.1, 0.08), "metal_white", Vector2(3.8, 0.35))
	# Isolation rooms
	Props.place(R, "hospital_bed", Vector3(12.8, Y, 16.6), 0)
	Props.place(R, "hospital_bed", Vector3(18.2, Y, 16.6), 0)
	Effects.blood_splat(R, Vector3(18.2, Y, 13.5))
	# Cold store (x 21..28, z 10.5..18): bulky haul candidate
	Props.place(R, "shelf_metal", Vector3(24.5, Y, 17.3), 0)
	_container(R, "med_cabinet", Vector3(27.4, Y, 13.0), -90, "Cold Store", "lab_bench")
	_loose(R, Vector3(24.0, Y, 13.5), "val_centrifuge", 0.75)
	# Office 2
	Props.place(R, "desk", Vector3(3.0, Y, 15.8), 180)
	_container(R, "locker", Vector3(1.0, Y, 13.0), 90, "Staff Lockers", "locker")
	# Roof
	_container(R, "crate_mil", Vector3(25.5, Y * 2, 2.0), 0, "Sniper's Cache", "weapon_crate")
	Props.place(R, "sandbags", Vector3(25.5, Y * 2, 16.6), 0)
	_loose(R, Vector3(14, Y * 2, 10), "loose_ammo", 0.5)
	b.finish()
	_spawn(o + Vector3(10, Y, 3), ["stalker"], "clinic_upper", [o + Vector3(10, Y, 3), o + Vector3(20, Y, 9.2), o + Vector3(4, Y, 9.2)], false, 0.0, 0.9)
	_spawn(o + Vector3(24, Y, 14), ["stalker", "runner"], "clinic_upper", [], true, 0.0, 0.5)
	_spawn(o + Vector3(14, Y * 2, 12), ["stalker"], "clinic_roof", [o + Vector3(14, Y * 2, 12), o + Vector3(4, Y * 2, 4)], false, 0.0, 0.3)

# ================================================================== Logistics depot (warehouse + mezzanine)

func _warehouse() -> void:
	var o := Vector3(24, 0, -58)
	var b := BuildingKit.new(self, "LogisticsDepot", o)
	b.frame_mat = "metal_yellow"
	_bld("Freight Lift", Rect2(70, -68, 8, 8))
	_bld("Substation", Rect2(72, 8, 8, 6))
	_bld("Logistics Depot", Rect2(o.x, o.z, 36, 24))
	_poi("Logistics Depot", Vector2(o.x + 18, o.z + 12))
	var H := 8.0
	var ext := "metal_galv"
	var inn := "metal_grey"
	b.slab(0, 0, 36, 24, 0.03, 0.06, "concrete")
	b.wall_x(0, 0, 36, 0, H, 0.25, ext, inn, [{"at": 3, "w": 2.5, "h": 1.2, "sill": 5.5, "kind": "window", "glass": true}, {"at": 12, "w": 2.5, "h": 1.2, "sill": 5.5, "kind": "window"}, {"at": 21, "w": 2.5, "h": 1.2, "sill": 5.5, "kind": "window", "glass": true}, {"at": 30, "w": 2.5, "h": 1.2, "sill": 5.5, "kind": "window"}])
	b.wall_x(24, 0, 36, 0, H, 0.25, inn, ext, [{"at": 6, "w": 4.0, "h": 4.5, "kind": "gap"}, {"at": 26, "w": 4.0, "h": 4.5, "kind": "gap"}, {"at": 33, "w": 1.25, "h": 2.1, "kind": "door", "door": "metal"}])
	b.wall_z(0, 0, 24, 0, H, 0.25, ext, inn, [{"at": 17.5, "w": 1.3, "h": 2.1, "kind": "door", "door": "metal"}])
	b.wall_z(36, 0, 24, 0, H, 0.25, inn, ext, [{"at": 8.0, "w": 1.3, "h": 2.1, "kind": "door", "door": "metal", "open": true}, {"at": 16, "w": 2.5, "h": 1.2, "sill": 5.5, "kind": "window"}])
	# Corrugated metal is not bullet-proof: re-tag the exterior as penetrable metal
	b.hard.set_meta("surface", "metal")
	b.hard.set_meta("pen_resist", 30.0)
	b.hard.set_meta("thickness", 0.25)
	# Closed roller door (visual) and corrugation ribs
	b.mk.box("metal_white", Vector3(18, 2.25, 24.14), Vector3(4.0, 4.5, 0.05))
	for i in 18:
		b.mk.box("steel", Vector3(18, 0.15 + i * 0.25, 24.17), Vector3(4.0, 0.02, 0.02))
	var x := 0.3
	while x < 36.0:
		b.mk.box(ext, Vector3(x, H * 0.5, -0.14), Vector3(0.08, H, 0.04))
		x += 0.75
	b.band(0, 0, 36, 24, 0.6, 1.2, 0.04, "concrete_dark")
	b.slab(-0.3, -0.3, 36.3, 24.3, H + 0.2, 0.2, "metal_galv", "metal_grey")
	for xc in [12.0, 24.0]:
		for zc in [8.0, 16.0]:
			b.column(xc, zc, 0, H, 0.35, "metal_blue")
	b.sign("HALDEN LOGISTICS — DEPOT 2", Vector3(18, 6.4, 24.2), 0, 0.6, Color(0.9, 0.9, 0.85), "metal_blue", Vector2(9.0, 1.0))
	b.sign("DOCK 1", Vector3(8, 5.0, 24.2), 0, 0.4, Color(0.1, 0.1, 0.1), "warning_yellow", Vector2(2.0, 0.5))
	b.sign("DOCK 3", Vector3(28, 5.0, 24.2), 0, 0.4, Color(0.1, 0.1, 0.1), "warning_yellow", Vector2(2.0, 0.5))
	# --- Office block (NW corner, two storeys)
	var OH := 3.5
	b.wall_x(8, 0, 10, 0, OH, 0.15, inn, "plaster", [{"at": 8.0, "w": 1.25, "kind": "door"}, {"at": 2.0, "w": 2.0, "h": 1.1, "sill": 1.0, "kind": "window"}], true)
	b.wall_z(10, 0, 8, 0, OH, 0.15, "plaster", inn, [{"at": 1.5, "w": 2.4, "h": 1.1, "sill": 1.0, "kind": "window", "glass": true}, {"at": 5.0, "w": 1.25, "kind": "door"}], true)
	b.slab(0, 0, 10, 8, OH, 0.2, "lino", "plaster")
	b.wall_x(8, 0, 10, OH, 3.0, 0.15, inn, "plaster", [{"at": 7.0, "w": 1.25, "kind": "door"}, {"at": 2.0, "w": 2.0, "h": 1.1, "sill": 1.0, "kind": "window"}], true)
	b.wall_z(10, 0, 8, OH, 3.0, 0.15, "plaster", inn, [{"at": 0.6, "w": 1.25, "kind": "door"}, {"at": 3.5, "w": 3.0, "h": 1.1, "sill": 1.0, "kind": "window"}], true)
	b.slab(0, 0, 10, 8, OH + 3.0, 0.15, "metal_grey", "plaster")
	# Stairs to the office upper floor and mezzanine
	b.stairs(1.0, 9.0, 0.0, Vector3(1, 0, 0), 1.2, OH, 5.5, "metal_grey")
	b.slab(6.5, 8.0, 12.0, 9.8, OH, 0.15, "metal_grey", "metal_grey")
	b.slab(10.0, 2.5, 12.0, 8.0, OH, 0.15, "metal_grey", "metal_grey")
	b.slab(10.0, 0.25, 36.0 - 0.25, 2.5, OH, 0.15, "metal_grey", "metal_grey")
	# Catwalk rails (low collision so you can shoot over them but not walk off)
	b.block("metal_yellow", Vector3(24.0, OH + 0.5, 2.5), Vector3(24.0, 1.0, 0.05))
	b.block("metal_yellow", Vector3(12.0, OH + 0.5, 6.15), Vector3(0.05, 1.0, 7.3))
	b.block("metal_yellow", Vector3(9.25, OH + 0.5, 9.8), Vector3(5.5, 1.0, 0.05))
	for xc in [14.0, 20.0, 26.0, 32.0]:
		b.column(xc, 2.4, 0, OH, 0.18, "metal_yellow")
	b.column(11.9, 9.7, 0, OH, 0.18, "metal_yellow")
	b.light(Vector3(5, OH - 0.05, 4), Color(1.0, 0.95, 0.85), 0.9, 7.0, false, "light_ceiling")
	b.light(Vector3(18, H - 0.3, 12), Color(1.0, 0.85, 0.6), 1.2, 14.0, true, "")
	b.light(Vector3(34.0, 2.6, 8.6), Color(1.0, 0.2, 0.12), 1.0, 6.0, false, "light_emergency")
	var R := b.root
	# Office ground: maintenance cabinets (fuses), desk, depot notice
	_container(R, "locker", Vector3(0.6, 0, 3.0), 90, "Maintenance Lockers", "tool_cabinet")
	_container(R, "filing_cabinet", Vector3(9.4, 0, 0.6), -90, "Parts Cabinet", "tool_cabinet")
	Props.place(R, "desk", Vector3(5.0, 0, 3.0), 0)
	_record(R, Vector3(5.0, 0.77, 3.0), 30, "substation_manual")
	_loose(R, Vector3(4.6, 0.77, 3.2), "ind_fuse", 0.55)
	# Office upper: manager office with valuables
	_container(R, "desk", Vector3(4.0, OH, 3.0), 180, "Manager's Desk", "office_desk")
	_container(R, "filing_cabinet", Vector3(0.6, OH, 6.0), 90, "Filing Cabinet", "office_desk")
	_loose(R, Vector3(8.0, OH, 1.5), "val_antibiotics", 0.45)
	# Racking aisles and floor clutter
	for row in [12.0, 17.0]:
		for i in 6:
			Props.place(R, "rack_pallet", Vector3(14.5 + i * 3.0, 0, row), 0)
	_container(R, "crate", Vector3(15.0, 0, 21.0), 0, "Shipping Crate", "crate")
	_container(R, "crate", Vector3(30.0, 0, 6.0), 20, "Shipping Crate", "crate")
	_container(R, "shelf_metal", Vector3(34.8, 0, 14.0), -90, "Parts Shelf", "tool_cabinet")
	Props.place(R, "pallet_stack", Vector3(6.0, 0, 19.5), 10)
	Props.place(R, "pallet_stack", Vector3(9.0, 0, 21.0), -5)
	Props.place(R, "forklift", Vector3(28.0, 0, 20.0), 70)
	Props.place(R, "barrel", Vector3(34.5, 0, 22.5), 0)
	Props.place(R, "barrel", Vector3(33.8, 0, 23.1), 0)
	Props.place(R, "crate", Vector3(20.0, 0, 5.0), 0)
	_loose(R, Vector3(20.0, 1.2, 5.0), "loose_tech", 0.6)
	_loose(R, Vector3(26.0, 3.5 + 0.15, 1.2), "loose_ammo", 0.6)
	b.finish()
	# Loading dock exterior
	var dock := Node3D.new()
	dock.name = "Dock"
	add_child(dock)
	_static_box(o + Vector3(18, 0.6, 26.0), Vector3(8, 1.2, 4), "concrete", "concrete")
	Props.place(dock, "truck_box", o + Vector3(28, 0, 29.5), 0)
	Props.place(dock, "pallet_stack", o + Vector3(4, 0, 26.5), 30)
	Props.place(dock, "dumpster", o + Vector3(-1.8, 0, 20.0), 90)
	_container(dock, "crate", o + Vector3(10, 0, 27.0), 0, "Dock Crate", "crate")
	# Brute territory: the depot floor and dock
	_spawn(o + Vector3(18, 0, 14.5), ["brute"], "depot", [o + Vector3(8, 0, 14.5), o + Vector3(32, 0, 14.5), o + Vector3(28, 0, 22), o + Vector3(18, 0, 28)], false, 24.0, 0.85)
	_spawn(o + Vector3(30, 0, 4), ["runner"], "depot", [], true, 0.0, 0.6)
	_spawn(o + Vector3(6, 0, 28), ["runner"], "depot_dock", [o + Vector3(6, 0, 28), o + Vector3(30, 0, 34)], false, 0.0, 0.5)

# ================================================================== Freight lift (conditional extraction)

func _freight_lift() -> void:
	var c := Vector3(74, 0, -64)
	_poi("Freight Lift", Vector2(c.x, c.z))
	var b := BuildingKit.new(self, "FreightLift", c)
	# Concrete pit surround and steel cage frame over the shaft
	b.block("concrete_dark", Vector3(0, 0.1, -3.4), Vector3(7.6, 0.2, 0.8))
	b.block("concrete_dark", Vector3(-3.4, 0.1, 0), Vector3(0.8, 0.2, 6.0))
	b.block("concrete_dark", Vector3(3.4, 0.1, 0), Vector3(0.8, 0.2, 6.0))
	b.mk.box("steel_dark", Vector3(0, 0.03, 0), Vector3(6.0, 0.04, 6.0))
	for i in 9:
		b.mk.box("warning_yellow" if i % 2 == 0 else "warning_stripe", Vector3(-2.6 + i * 0.65, 0.06, 3.1), Vector3(0.6, 0.02, 0.2))
	for px in [-3.0, 3.0]:
		for pz in [-3.0, 3.0]:
			b.column(px, pz, 0.0, 7.0, 0.3, "metal_yellow")
	b.block("metal_yellow", Vector3(0, 7.1, -3.0), Vector3(6.3, 0.35, 0.35))
	b.block("metal_yellow", Vector3(0, 7.1, 3.0), Vector3(6.3, 0.35, 0.35))
	b.block("metal_yellow", Vector3(-3.0, 7.1, 0), Vector3(0.35, 0.35, 6.3))
	b.block("metal_yellow", Vector3(3.0, 7.1, 0), Vector3(0.35, 0.35, 6.3))
	b.block("metal_grey", Vector3(0, 7.8, 0), Vector3(2.6, 1.2, 2.0), null, 0.05)
	for side in [-1.0, 1.0]:
		b.mk.tube("steel", Vector3(-3.0 * side, 0.3, -3.0), Vector3(3.0 * side, 6.8, -3.0), 0.04, 0.04, 5)
	b.mk.box("chainlink", Vector3(0, 3.0, -3.0), Vector3(6.0, 5.6, 0.01))
	b.mk.box("chainlink", Vector3(-3.0, 3.0, 0), Vector3(0.01, 5.6, 6.0))
	b.mk.box("chainlink", Vector3(3.0, 3.0, 0), Vector3(0.01, 5.6, 6.0))
	b.col(b.metal_body, Vector3(0, 3.0, -3.0), Vector3(6.0, 6.0, 0.1))
	b.col(b.metal_body, Vector3(-3.0, 3.0, 0), Vector3(0.1, 6.0, 6.0))
	b.col(b.metal_body, Vector3(3.0, 3.0, 0), Vector3(0.1, 6.0, 6.0))
	b.sign("FREIGHT LIFT 2 — RAIL TUNNEL ACCESS", Vector3(0, 6.2, 3.2), 0, 0.3, Color(0.1, 0.1, 0.1), "warning_yellow", Vector2(6.0, 0.5))
	b.sign("NO POWER", Vector3(-4.2, 1.9, 3.6), 0, 0.2, Color(0.9, 0.2, 0.1))
	b.finish()
	var lamp := OmniLight3D.new()
	lamp.light_color = Color(1.0, 0.75, 0.3)
	lamp.light_energy = 2.0
	lamp.omni_range = 10.0
	lamp.position = c + Vector3(0, 6.5, 0)
	lamp.visible = false
	add_child(lamp)
	_lamps_power.append(lamp)
	var e := _extraction("freight", "Freight Lift", c + Vector3(-4.2, 0, 3.4), Vector3(4.2, 0, -3.4), "No power. Restore the east substation", 2.8)
	e.countdown = 8.0
	e.noise_radius = 35.0
	var yard := Node3D.new()
	add_child(yard)
	Props.place(yard, "crate", c + Vector3(-8, 0, 6), 15)
	Props.place(yard, "crate", c + Vector3(-9.3, 0, 7.5), -10)
	Props.place(yard, "barrel", c + Vector3(6, 0, 7), 0)
	Props.place(yard, "car_rust", c + Vector3(8, 0, 12), 75)
	_container(yard, "crate_mil", c + Vector3(7.0, 0, -6.0), 0, "Freight Crate", "crate")
	_spawn(c + Vector3(-6, 0, 10), ["runner", "stalker"], "freight", [c + Vector3(-6, 0, 10), c + Vector3(6, 0, 14)], false, 0.0, 0.5)

# ================================================================== Substation (power restoration)

func _substation() -> void:
	var o := Vector3(62, 0, -4)
	_poi("East Substation", Vector2(73, 7))
	var b := BuildingKit.new(self, "Substation", o)
	# Switchgear house: brick, 8 x 6
	var bx := 10.0
	var bz := 12.0
	b.slab(bx, bz, bx + 8, bz + 6, 0.03, 0.06, "concrete")
	b.wall_x(bz, bx, bx + 8, 0, 3.2, 0.3, "brick", "concrete_panel", [{"at": 5.5, "w": 1.4, "h": 0.8, "sill": 1.8, "kind": "window"}])
	b.wall_x(bz + 6, bx, bx + 8, 0, 3.2, 0.3, "concrete_panel", "brick", [])
	b.wall_z(bx, bz, bz + 6, 0, 3.2, 0.3, "brick", "concrete_panel", [{"at": 2.2, "w": 1.3, "h": 2.1, "kind": "door", "door": "metal"}])
	b.wall_z(bx + 8, bz, bz + 6, 0, 3.2, 0.3, "concrete_panel", "brick", [])
	b.slab(bx - 0.3, bz - 0.3, bx + 8.3, bz + 6.3, 3.4, 0.2, "roof_felt", "concrete")
	b.sign("DANGER — HIGH VOLTAGE", Vector3(bx - 0.17, 2.5, bz + 3.0), -90, 0.22, Color(0.1, 0.1, 0.1), "warning_yellow", Vector2(2.4, 0.4))
	var lamp := b.light(Vector3(bx + 4, 3.15, bz + 3), Color(1.0, 0.9, 0.7), 1.0, 7.0, false, "light_ceiling")
	lamp.visible = false
	_lamps_power.append(lamp)
	b.light(Vector3(bx + 4, 2.5, bz + 0.4), Color(1.0, 0.2, 0.12), 0.6, 4.0, false, "light_emergency")
	b.finish()
	var R := b.root
	Props.place(R, "switchgear_cab", Vector3(bx + 4.5, 0, bz + 5.4), 180)
	switchgear = Switchgear.new()
	R.add_child(switchgear)
	switchgear.position = Vector3(bx + 4.5, 0, bz + 5.0)
	Interactables.add_trigger_box(switchgear, Vector3(2.4, 2.0, 0.6), Vector3(0, 1.0, 0.1))
	_container(R, "locker", Vector3(bx + 0.6, 0, bz + 4.8), 90, "Electrician's Locker", "tool_cabinet")
	_loose(R, Vector3(bx + 7.0, 0, bz + 1.0), "ind_fuse", 0.35)
	# Transformer yard and fence
	for p in [Vector3(3, 0, 1), Vector3(7, 0, 1), Vector3(3, 0, 16)]:
		Props.place(R, "transformer", p, 0)
	Props.place(R, "generator", Vector3(15, 0, 4), 90)
	_fence_line(Vector2(o.x, o.z - 1), Vector2(o.x + 22, o.z - 1))
	_fence_line(Vector2(o.x + 22, o.z - 1), Vector2(o.x + 22, o.z + 21))
	_fence_line(Vector2(o.x, o.z + 21), Vector2(o.x + 22, o.z + 21))
	_fence_line(Vector2(o.x, o.z - 1), Vector2(o.x, o.z + 8))
	_fence_line(Vector2(o.x, o.z + 12), Vector2(o.x, o.z + 21))
	_spawn(o + Vector3(8, 0, 14), ["runner"], "substation", [o + Vector3(8, 0, 14), o + Vector3(16, 0, 2)], false, 0.0, 0.6)

# ================================================================== Parking lot / abandoned evacuation convoy

func _parking() -> void:
	var root := Node3D.new()
	root.name = "Parking"
	add_child(root)
	_poi("Evacuation Lot", Vector2(37, 34))
	var r := RandomNumberGenerator.new()
	r.seed = 404
	for i in 11:
		if i == 3 or i == 8:
			continue
		var kind := "car" if r.randf() < 0.6 else "car_rust"
		var p := Props.place(root, kind, Vector3(21.5 + i * 3.0, 0, 24.5 + r.randf_range(-0.3, 0.3)), r.randf_range(-6, 6))
		if i == 5:
			var lc := LootContainer.new()
			lc.setup("Car Trunk", "vehicle", rng)
			p.add_child(lc)
			Interactables.add_trigger_box(lc, Vector3(1.9, 1.2, 1.2), Vector3(0, 0.8, 2.0))
			containers.append(lc)
	for i in 6:
		var p2 := Props.place(root, "car_rust" if i % 2 else "car", Vector3(23 + i * 5.2, 0, 39.5), 180 + r.randf_range(-15, 15))
		if i == 2:
			var lc2 := LootContainer.new()
			lc2.setup("Car Trunk", "vehicle", rng)
			p2.add_child(lc2)
			Interactables.add_trigger_box(lc2, Vector3(1.9, 1.2, 1.2), Vector3(0, 0.8, 2.0))
			containers.append(lc2)
	var amb := Props.place(root, "ambulance", Vector3(48, 0, 46), 160)
	var alc := LootContainer.new()
	alc.setup("Ambulance", "ambulance", rng)
	amb.add_child(alc)
	Interactables.add_trigger_box(alc, Vector3(2.0, 2.0, 1.0), Vector3(0, 1.2, 2.6))
	containers.append(alc)
	Props.place(root, "dumpster", Vector3(54, 0, 20), 0)
	Props.place(root, "floodlight", Vector3(19, 0, 32), 90)
	Props.place(root, "jersey", Vector3(30, 0, 48.5), 0)
	Props.place(root, "body_bag", Vector3(45, 0, 43), 20)
	_loose(root, Vector3(40, 0.05, 32), "loose_ammo", 0.6)
	_spawn(Vector3(36, 0, 32), ["runner"], "parking", [Vector3(26, 0, 32), Vector3(50, 0, 32), Vector3(40, 0, 46)], false, 0.0, 0.7)
	_spawn(Vector3(46, 0, 30), ["runner"], "parking", [], true, 0.0, 0.5)

# ================================================================== Triage camp (failed screening)

func _triage_camp() -> void:
	var root := Node3D.new()
	root.name = "Triage"
	add_child(root)
	_poi("Triage Camp", Vector2(-17, 28))
	Props.place(root, "tent_mil", Vector3(-18, 0, 21), 90)
	Props.place(root, "tent_mil", Vector3(-18, 0, 31), 90)
	for i in 3:
		Props.place(root, "jersey", Vector3(-7.5, 0, 18 + i * 3.6), 0)
		Props.place(root, "jersey", Vector3(-11.5, 0, 18 + i * 3.6), 0)
	for i in 3:
		Props.place(root, "cot", Vector3(-19.5 + i * 1.3, 0, 21), 0)
		Props.place(root, "cot", Vector3(-19.5 + i * 1.3, 0, 31), 0)
	for i in 5:
		Props.place(root, "body_bag", Vector3(-25, 0, 18 + i * 0.9), 90)
	Props.place(root, "floodlight", Vector3(-10, 0, 36), 200)
	_container(root, "crate_mil", Vector3(-15.5, 0, 23.3), 90, "Medical Supply Crate", "ambulance")
	_container(root, "crate_mil", Vector3(-15.5, 0, 33.3), 90, "Medical Supply Crate", "medical_cabinet")
	_container(root, "desk", Vector3(-9.5, 0, 15.5), 0, "Screening Desk", "office_desk")
	var s := BuildingKit.new(root, "TriageSigns", Vector3.ZERO)
	s.sign("LINE A", Vector3(-7.5, 1.3, 16.0), 0, 0.3, Color(0.1, 0.1, 0.1), "warning_yellow", Vector2(1.4, 0.4))
	s.sign("LINE B", Vector3(-11.5, 1.3, 16.0), 0, 0.3, Color(0.1, 0.1, 0.1), "warning_yellow", Vector2(1.4, 0.4))
	s.sign("LINE C — HOLD", Vector3(-17.0, 2.5, 18.4), 0, 0.28, Color(0.9, 0.9, 0.85), "medical_red", Vector2(2.4, 0.4))
	s.finish()
	_spawn(Vector3(-18, 0, 31), ["runner"], "triage", [], true, 0.0, 0.7)
	_spawn(Vector3(-18, 0, 21), ["runner"], "triage", [Vector3(-18, 0, 21), Vector3(-10, 0, 26), Vector3(-22, 0, 38)], false, 0.0, 0.5)

# ================================================================== West maintenance shed

func _shed() -> void:
	var o := Vector3(-76, 0, -22)
	var b := BuildingKit.new(self, "MaintenanceShed", o)
	_bld("Maintenance Shed", Rect2(o.x, o.z, 12, 8))
	_poi("Maintenance Shed", Vector2(o.x + 6, o.z + 4))
	b.slab(0, 0, 12, 8, 0.03, 0.06, "concrete")
	b.wall_x(0, 0, 12, 0, 3.2, 0.3, "brick", "concrete_panel", [{"at": 2.0, "w": 1.4, "h": 1.0, "sill": 1.2, "kind": "window"}, {"at": 9.0, "w": 1.4, "h": 1.0, "sill": 1.2, "kind": "boarded"}])
	b.wall_x(8, 0, 12, 0, 3.2, 0.3, "concrete_panel", "brick", [{"at": 1.5, "w": 3.2, "h": 2.6, "kind": "gap"}, {"at": 9.2, "w": 1.25, "kind": "door", "door": "metal"}])
	b.wall_z(0, 0, 8, 0, 3.2, 0.3, "brick", "concrete_panel", [{"at": 3.0, "w": 1.4, "h": 1.0, "sill": 1.2, "kind": "window"}])
	b.wall_z(12, 0, 8, 0, 3.2, 0.3, "concrete_panel", "brick", [{"at": 3.5, "w": 1.25, "kind": "door", "door": "wood"}])
	b.wall_z(8, 0, 8, 0, 3.2, 0.15, "concrete_panel", "concrete_panel", [{"at": 4.5, "w": 1.25, "kind": "door"}], true)
	b.slab(-0.3, -0.3, 12.3, 8.3, 3.4, 0.2, "roof_felt", "concrete")
	b.band(0, 0, 12, 8, 3.25, 0.15, 0.06, "concrete_dark")
	b.light(Vector3(4, 3.15, 4), Color(1.0, 0.85, 0.6), 0.5, 6.0, false, "light_ceiling")
	b.finish()
	var R := b.root
	Props.place(R, "desk", Vector3(4.0, 0, 0.8), 180)
	_container(R, "locker", Vector3(0.6, 0, 5.5), 90, "Tool Lockers", "tool_cabinet")
	_container(R, "shelf_metal", Vector3(10.0, 0, 0.6), 0, "Storage Shelf", "tool_cabinet")
	_container(R, "crate", Vector3(10.0, 0, 6.5), 0, "Parts Crate", "crate")
	Props.place(R, "barrel", Vector3(6.5, 0, 6.8), 0)
	Props.place(R, "car_rust", Vector3(3.5, 0, -6.0), 90)
	_loose(R, Vector3(4.0, 0.77, 0.8), "ind_fuse", 0.4)
	_spawn(o + Vector3(6, 0, 12), ["runner", "stalker"], "shed", [o + Vector3(6, 0, 12), o + Vector3(-6, 0, 4), o + Vector3(18, 0, 2)], false, 0.0, 0.5)

# ================================================================== Survivor camp (SW woods)

func _survivor_camp() -> void:
	var c := Vector3(-64, 0, 50)
	var root := Node3D.new()
	root.name = "SurvivorCamp"
	add_child(root)
	_poi("Survivor Camp", Vector2(c.x, c.z))
	Props.place(root, "campfire", c, 0, false)
	var fire := OmniLight3D.new()
	fire.light_color = Color(1.0, 0.55, 0.25)
	fire.light_energy = 1.8
	fire.omni_range = 8.0
	fire.position = c + Vector3(0, 0.6, 0)
	fire.shadow_enabled = true
	add_child(fire)
	Props.place(root, "tarp_shelter", c + Vector3(-4, 0, -4), 20)
	Props.place(root, "tarp_shelter", c + Vector3(4.5, 0, -3), -30)
	Props.place(root, "tarp_shelter", c + Vector3(0, 0, 5), 180)
	Props.place(root, "cot", c + Vector3(-4, 0, -4.5), 20)
	Props.place(root, "cot", c + Vector3(4.5, 0, -3.5), -30)
	Props.place(root, "mattress", c + Vector3(0.5, 0, 5.5), 90)
	for i in 6:
		var a := TAU * i / 6.0 + 0.5
		Props.place(root, "barricade", c + Vector3(cos(a) * 10.0, 0, sin(a) * 10.0), -rad_to_deg(a) + 90)
	Props.place(root, "pallet_stack", c + Vector3(7, 0, 4), 40)
	_container(root, "crate", c + Vector3(-6, 0, 2), 30, "Survivor Stash", "survivor_stash")
	_container(root, "boxes", c + Vector3(3, 0, 7), 0, "Supply Boxes", "survivor_stash")
	_record(root, c + Vector3(-4, 0.46, -4.2), 20, "survivor_diary")
	var s := BuildingKit.new(root, "CampSigns", Vector3.ZERO)
	s.sign("THEY HEAR YOU.\nSTAY QUIET.", c + Vector3(cos(0.5) * 9.9, 1.3, sin(0.5) * 9.9), -rad_to_deg(0.5) - 90, 0.3, Color(0.6, 0.08, 0.06))
	s.finish()
	_spawn(c + Vector3(-14, 0, 12), ["stalker"], "camp", [c + Vector3(-14, 0, 12), c + Vector3(14, 0, 16), c + Vector3(0, 0, -16)], false, 0.0, 0.8)
	_spawn(c + Vector3(10, 0, -12), ["runner"], "camp", [], true, 0.0, 0.4)

# ================================================================== Insertion (south culvert road)

func _insertion() -> void:
	var root := Node3D.new()
	root.name = "Insertion"
	add_child(root)
	_poi("South Road (insertion)", Vector2(0, 80))
	Props.place(root, "truck_box", Vector3(0, 0, 90.5), 85)
	Props.place(root, "jersey", Vector3(-5, 0, 87), 90)
	Props.place(root, "jersey", Vector3(5, 0, 87), 90)
	Props.place(root, "car_rust", Vector3(-2.5, 0, 72), 12)
	Props.place(root, "car", Vector3(3.0, 0, 64), -20)
	Props.place(root, "car_rust", Vector3(-1.5, 0, 52), 190)
	Props.place(root, "debris", Vector3(6, 0, 76), 0)
	Props.place(root, "sandbags", Vector3(-7, 0, 80), 80)
	var s := BuildingKit.new(root, "InsertionSigns", Vector3.ZERO)
	s.sign("HALDEN ANNEX — QUARANTINE ZONE 7\nNO ENTRY WITHOUT MEDTAC CLEARANCE", Vector3(-6.5, 1.8, 82.0), 90, 0.22, Color(0.9, 0.88, 0.8), "medical_red", Vector2(3.6, 0.8))
	s.finish()
	_container(root, "crate_mil", Vector3(-6.5, 0, 77), 90, "Abandoned Supplies", "survivor_stash")

# ================================================================== vegetation and loose loot

func _vegetation() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 2024
	var keepout: Array = [Rect2(-52, -66, 38, 26), Rect2(20, -62, 70, 34), Rect2(16, 14, 44, 40), Rect2(-30, 12, 26, 30),
		Rect2(-80, -26, 20, 16), Rect2(58, -8, 30, 30), Rect2(-12, -92, 40, 32), Rect2(-6, -92, 12, 190), Rect2(-102, 2, 204, 12), Rect2(60, -76, 28, 32)]
	var clusters := [[Vector2(-70, 55), 26.0, 40], [Vector2(-80, 20), 18.0, 18], [Vector2(-75, -50), 20.0, 20], [Vector2(82, 50), 18.0, 18],
		[Vector2(-30, -20), 14.0, 10], [Vector2(15, -5), 10.0, 6], [Vector2(-45, 75), 14.0, 12], [Vector2(70, 75), 16.0, 14], [Vector2(85, -25), 10.0, 8]]
	for cl in clusters:
		for i in int(cl[2]):
			var p: Vector2 = cl[0] + Vector2(r.randf_range(-1, 1), r.randf_range(-1, 1)) * float(cl[1])
			var blocked := false
			for k in keepout:
				if k.has_point(p):
					blocked = true
			if Vector2(p.x, p.y).distance_to(Vector2(-64, 50)) < 11.0:
				blocked = true
			if blocked or not BOUNDS.grow(-2).has_point(p):
				continue
			var roll := r.randf()
			var kind := "tree_pine" if roll < 0.45 else ("tree_oak" if roll < 0.7 else ("bush" if roll < 0.92 else "rock"))
			if r.randf() < 0.05:
				kind = "tree_dead"
			var t := Props.place(self, kind, Vector3(p.x, 0, p.y), r.randf_range(0, 360), kind != "bush")
			t.scale = Vector3.ONE * r.randf_range(0.85, 1.3)
	for i in 160:
		var p := Vector3(r.randf_range(-100, 98), 0, r.randf_range(-80, 86))
		var ok := true
		for k in keepout:
			if k.has_point(Vector2(p.x, p.z)):
				ok = false
		if ok:
			Props.place(self, "grass_tuft", p, r.randf_range(0, 360), false)

func _scatter_loose_loot() -> void:
	# A few outdoor finds that reward walking the less obvious routes.
	_loose(self, Vector3(-88, 0.05, 30), "loose_ammo", 0.6)
	_loose(self, Vector3(-50, 0.05, -78), "loose_tech", 0.5)
	_loose(self, Vector3(88, 0.05, 60), "loose_valuable", 0.5)
	_loose(self, Vector3(-30, 0.05, 70), "loose_med", 0.6)
	_loose(self, Vector3(92, 0.05, -80), "ind_fuse", 0.3)
