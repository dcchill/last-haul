class_name ZonePerimeter
extends Zone
## Map 01: MedTac Outbreak Perimeter. A walled hospital campus, a quarantined
## neighborhood, an office park and a strip of city blocks around Central Avenue.
## Geography is fixed; raids vary the insertion, loot, infected and the storm drain.
## Coordinates: x = east, -z = north, meters. Ground at y = 0. 700 x 420 m.

const BOUNDS := Rect2(-350, -210, 700, 420)
const INSERTION_IDS := ["west_woods", "nw_treeline", "county_road", "south_fence", "east_ring"]
## Player insertion points. Yaw 0 faces north, -90 east, 90 west.
const INSERTIONS := [
	{"id": "west_woods", "name": "West Woods", "pos": Vector3(-340, 0, -100), "yaw": -90.0},
	{"id": "nw_treeline", "name": "Northwest Treeline", "pos": Vector3(-270, 0, -200), "yaw": -135.0},
	{"id": "county_road", "name": "Old County Road", "pos": Vector3(-338, 0, -10), "yaw": -90.0},
	{"id": "south_fence", "name": "South Fence Line", "pos": Vector3(-60, 0, 203), "yaw": 0.0},
	{"id": "east_ring", "name": "East Ring Road", "pos": Vector3(341, 0, 60), "yaw": 90.0},
]

static func insertion_title(id: String) -> String:
	for ins in INSERTIONS:
		if ins.id == id:
			return ins.name
	return id.capitalize()

## Rects (x, z) that vegetation and scatter must avoid. Builders append to it.
var keepout: Array = []
## Lamps that light up once campus power is restored.
var power_lamps: Array = []
var streets: PerimeterStreets
## How the catalog-prop pass went: {placed, total, skipped, loot}.
var dressing_stats: Dictionary = {}
## District colour and atmosphere controller (see ZoneGrade).
var grade: ZoneGrade
## Every furnished room, so spawns and landmarks can be kept off the furniture.
var interior_rooms: Array = []

func build(rng_: RandomNumberGenerator, conditions_: Dictionary) -> void:
	super.build(rng_, conditions_)
	name = "ZonePerimeter"
	display_name = "MedTac Outbreak Perimeter"
	bounds = BOUNDS
	nav_height = 26.0
	discovery_notes = {
		"substation_manual": "Campus power: a Relay Fuse in the utility-yard switchgear (SE corner of the campus) restores the helipad beacon.",
		"survivor_diary": "Survivor diary: the west storm drain past the neighborhood fence leads out under the wire.",
	}
	batch = PropBatch.new(self)
	_environment()
	_ground()
	_containment()
	streets = PerimeterStreets.new(self)
	streets.build()
	MedtacCampus.new(self).build()
	Neighborhood.new(self).build()
	OfficePark.new(self).build()
	CityBlocks.new(self).build()
	_insertions()
	_extracts()
	_vegetation()
	_wild_spawns()
	_areas()
	_settle_points()
	var grunge := GrungeDecals.new(self)
	grunge.build()
	dressing_stats["decals"] = grunge.count
	choose_insertion(String(conditions.get("insertion", INSERTION_IDS[0])))
	if switchgear:
		switchgear.unlocks = extractions.filter(func(e): return e.extract_id == "helipad")
		for l in power_lamps:
			switchgear.add_lamp(l)
	finish_build()

## Moves authored spawn, patrol and landmark points that ended up inside furniture
## to the nearest floor a person can stand on in the same room.
func _settle_points() -> void:
	for s in enemy_spawns:
		s.pos = _settled(s.pos)
		var path: Array = s.patrol
		for i in path.size():
			path[i] = _settled(path[i])
	for k in landmarks:
		landmarks[k] = _settled(landmarks[k])

func _settled(p: Vector3) -> Vector3:
	# Suites nest inside their parent room, so the smallest room holding the point wins.
	var best: Interiors = null
	var best_local := Vector3.ZERO
	for room in interior_rooms:
		var f: Interiors = room
		var local: Vector3 = f.b.root.transform.affine_inverse() * p
		if absf(local.y - f.y) > 0.6 or not f.rect.has_point(Vector2(local.x, local.z)):
			continue
		if best == null or f.rect.get_area() < best.rect.get_area():
			best = f
			best_local = local
	if best == null or best.is_walkable(best_local):
		return p
	return best.b.root.transform * best.free_spot(best_local)

var _street_lamps := 0

## Every third streetlight still burns on a backup circuit: a sodium practical that
## makes warm pools against the cold fog (Art Direction Bible, practical lights).
func prop(parent: Node3D, kind: String, pos: Vector3, rot := 0.0, solid := true, scl := 1.0) -> void:
	if kind == "streetlight":
		_street_lamps += 1
		if _street_lamps % 3 == 0:
			kind = "streetlight_lit"
			var at := _rel_xform(parent) * Transform3D(Basis.from_euler(Vector3(0, deg_to_rad(rot), 0)), pos)
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.62, 0.3)
			l.light_energy = 1.1 if conditions.get("time", "day") != "dusk" else 1.8
			l.omni_range = 13.0
			l.omni_attenuation = 1.4
			l.shadow_enabled = false
			l.distance_fade_enabled = true
			l.distance_fade_begin = 70.0
			l.distance_fade_length = 20.0
			l.position = at * Vector3(0, 6.9, 1.8)
			add_child(l)
	super.prop(parent, kind, pos, rot, solid, scl)

## Keeps vegetation and scatter off a rect (x, z).
func keep_clear(r: Rect2) -> void:
	keepout.append(r)

func is_clear(p: Vector2, margin := 0.0) -> bool:
	for k in keepout:
		if (k as Rect2).grow(margin).has_point(p):
			return false
	return true

# ================================================================== environment

func _environment() -> void:
	# Art Direction Bible, Lighting and atmosphere: dense classic depth fog in the
	# zone's colour, weak sky light, a soft wide bloom. ZoneGrade shifts fog, ambient
	# and the screen grade per district and indoors.
	var we := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	var late: bool = conditions.get("time", "day") == "dusk"
	var fog_col := Color(0.55, 0.58, 0.55) if not late else Color(0.23, 0.21, 0.2)
	sm.sky_top_color = Color(0.44, 0.46, 0.47) if not late else Color(0.07, 0.07, 0.09)
	sm.sky_horizon_color = fog_col
	sm.ground_bottom_color = Color(0.12, 0.12, 0.11)
	sm.ground_horizon_color = fog_col
	sm.sun_angle_max = 20.0
	sm.sky_curve = 0.12
	sm.sun_curve = 0.6
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.34 if not late else 0.24
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.05
	env.ssao_enabled = true
	env.ssao_radius = 1.4
	env.ssao_intensity = 1.8
	# Soft, wide, low-threshold bloom on practicals and bright fog.
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 0.9
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	for i in 7:
		env.set_glow_level(i, 1.0 if i >= 2 and i <= 5 else 0.0)
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = fog_col
	env.fog_density = 0.008 if conditions.get("weather", "clear") != "fog" else 0.028
	if late:
		env.fog_density *= 1.2
	# Falling rain and snow cut visibility on top of any fog.
	var weather_now: Dictionary = conditions.get("climate", {})
	if String(weather_now.get("precip", "")) != "":
		var heavy := float(weather_now.get("precip_rate", 0.0))
		env.fog_density = maxf(env.fog_density, (0.03 if weather_now.precip == "snow" else 0.02) * heavy)
	env.fog_sky_affect = 1.0
	# Thin volumetric haze so light beams read; ZoneGrade sets its density
	# (thicker indoors). Player setting "haze" turns it off.
	env.volumetric_fog_enabled = bool(Game.settings.get("haze", true))
	env.volumetric_fog_density = 0.0
	env.volumetric_fog_albedo = Color(0.85, 0.84, 0.8)
	env.volumetric_fog_length = 40.0
	env.volumetric_fog_detail_spread = 2.0
	env.volumetric_fog_ambient_inject = 0.0
	env.volumetric_fog_sky_affect = 0.0
	env.volumetric_fog_gi_inject = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 0.85
	env.adjustment_contrast = 1.08
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-38, -128, 0) if not late else Vector3(-10, -100, 0)
	sun.light_color = Color(0.94, 0.93, 0.88) if not late else Color(0.85, 0.6, 0.46)
	sun.light_energy = 0.9 if not late else 0.5
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 140.0
	sun.directional_shadow_split_1 = 0.08
	sun.directional_shadow_split_2 = 0.22
	sun.directional_shadow_split_3 = 0.5
	sun.shadow_blur = 1.5
	add_child(sun)
	Graphics.register(we, sun)
	grade = ZoneGrade.new()
	grade.name = "ZoneGrade"
	grade.setup(self, env, late)
	add_child(grade)
	add_child(Sfx.make_loop("wind_loop", -14.0))
	add_child(Sfx.make_loop("drone_loop", -24.0))

# ================================================================== ground and edges

func _ground() -> void:
	# One collision slab for the whole map; flat patches break up the grass.
	static_box(Vector3(0, -0.5, 0), Vector3(800, 1.0, 520), "grass", "grass")
	var mk := MeshKit.new()
	var r := RandomNumberGenerator.new()
	r.seed = 9101
	for i in 320:
		var p := Vector3(r.randf_range(-390, 390), 0.002 + (i % 40) * 0.0001, r.randf_range(-250, 250))
		var m := "dirt" if i % 3 == 0 else ("grass_dry" if i % 3 == 1 else "gravel")
		mk.box(m, p, Vector3(r.randf_range(8, 30), 0.004, r.randf_range(8, 30)), 0.0, Vector3(0, r.randf_range(0, 90), 0))
	var gi := mk.build_instance(false)
	gi.name = "GroundPatches"
	# Millimetre-thick overlays would replace the road and grass in SDFGI's voxels.
	gi.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(gi)

func _containment() -> void:
	# Invisible walls just inside the map bounds.
	var b := BOUNDS
	var h := 14.0
	var walls := [
		[Vector3(b.position.x - 0.5, h * 0.5 - 1.0, b.get_center().y), Vector3(1, h, b.size.y + 4)],
		[Vector3(b.end.x + 0.5, h * 0.5 - 1.0, b.get_center().y), Vector3(1, h, b.size.y + 4)],
		[Vector3(b.get_center().x, h * 0.5 - 1.0, b.position.y - 0.5), Vector3(b.size.x + 4, h, 1)],
		[Vector3(b.get_center().x, h * 0.5 - 1.0, b.end.y + 0.5), Vector3(b.size.x + 4, h, 1)],
	]
	for w in walls:
		static_box(w[0], w[1], "concrete", "concrete", 9999.0, Vector3.ZERO, false)
	# Outer treeline beyond the bounds (visual only).
	var r := RandomNumberGenerator.new()
	r.seed = 4471
	for i in 420:
		var side := i % 4
		var p := Vector2.ZERO
		match side:
			0: p = Vector2(r.randf_range(-380, 380), r.randf_range(-232, -212))
			1: p = Vector2(r.randf_range(-380, 380), r.randf_range(212, 232))
			2: p = Vector2(r.randf_range(-380, -352), r.randf_range(-230, 230))
			3: p = Vector2(r.randf_range(352, 380), r.randf_range(-230, 230))
		var kind := "tree_spruce" if r.randf() < 0.65 else "tree_fir"
		prop(self, kind, Vector3(p.x, 0, p.y), r.randf_range(0, 360), false, r.randf_range(1.0, 1.6))

# ================================================================== insertions

func _insertions() -> void:
	insertions = INSERTIONS.duplicate(true)
	for ins in insertions:
		var p: Vector3 = ins.pos
		keep_clear(Rect2(p.x - 5, p.z - 5, 10, 10))
		landmarks["ins_" + String(ins.id)] = p
	# A little dressing marks each insertion: a dropped supply case and debris.
	var root := Node3D.new()
	root.name = "Insertions"
	add_child(root)
	container(root, "crate_mil", Vector3(-343, 0, -96), 90, "Dropped Supply Case", "survivor_stash")
	prop(root, "tarp_shelter", Vector3(-344, 0, -106), 90)
	container(root, "crate", Vector3(-266, 0, -204), 30, "Hunter's Cache", "crate")
	prop(root, "campfire", Vector3(-273, 0, -205), 0, false)
	add_machine_site(root, "campfire", Vector3(-273, 0, -205))
	prop(root, "car_rust", Vector3(-343, 0, -16), 10)
	container(root, "crate", Vector3(-55, 0, 205), 0, "Smuggler's Crate", "crate")
	prop(root, "fence_cut", Vector3(-60, 0, 196), 0, false)
	container(root, "crate_mil", Vector3(344, 0, 66), -90, "Contractor's Box", "tool_cabinet")
	prop(root, "debris", Vector3(343, 0, 52), 0, false)

# ================================================================== extracts

func _extracts() -> void:
	var n := extraction("north", "North Avenue Checkpoint", Vector3(157, 0, -200), Vector3(-9, 0, 0), "", 7.0)
	n.countdown = 12.0
	n.noise_radius = 45.0
	landmarks["ex_north"] = Vector3(148, 0, -200)
	var s := extraction("south", "South Avenue Barricade", Vector3(157, 0, 201), Vector3(-9, 0, 0), "", 7.0)
	s.countdown = 12.0
	s.noise_radius = 45.0
	landmarks["ex_south"] = Vector3(148, 0, 201)
	if conditions.get("drain", false):
		var d := extraction("drain", "West Storm Drain", Vector3(-341, 0, 182), Vector3(0, 0, 3), "", 4.0)
		d.countdown = 7.0
		d.noise_radius = 15.0
	landmarks["ex_drain"] = Vector3(-341, 0, 185)

# ================================================================== vegetation

func _vegetation() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 2611
	# [rect, trees per 100 m2, bushes per 100 m2]
	var stands := [
		[Rect2(-348, -208, 696, 27), 1.4, 0.6],    # north woods
		[Rect2(-348, -160, 138, 182), 0.5, 0.4],   # west rural strip
		[Rect2(-348, 44, 16, 150), 1.0, 0.8],      # drain corridor
		[Rect2(-348, 198, 696, 10), 1.1, 0.7],     # south treeline
		[Rect2(337, -160, 11, 356), 1.0, 0.6],     # east strip
		[Rect2(113, -160, 22, 178), 0.35, 0.5],    # campus to avenue verge
		[Rect2(162, -160, 32, 330), 0.15, 0.3],    # avenue east verge
	]
	for st in stands:
		var rect: Rect2 = st[0]
		var area := rect.size.x * rect.size.y
		for i in int(area * float(st[1]) / 100.0):
			var p := Vector2(r.randf_range(rect.position.x, rect.end.x), r.randf_range(rect.position.y, rect.end.y))
			if not is_clear(p, 1.5):
				continue
			var roll := r.randf()
			var kind := "tree_spruce" if roll < 0.55 else ("tree_fir" if roll < 0.93 else "tree_dead")
			prop(self, kind, Vector3(p.x, 0, p.y), r.randf_range(0, 360), true, r.randf_range(0.85, 1.35))
		for i in int(area * float(st[2]) / 100.0):
			var p := Vector2(r.randf_range(rect.position.x, rect.end.x), r.randf_range(rect.position.y, rect.end.y))
			if not is_clear(p, 0.5):
				continue
			prop(self, "bush" if r.randf() < 0.8 else "rock", Vector3(p.x, 0, p.y), r.randf_range(0, 360), false, r.randf_range(0.8, 1.3))
	# Grass tufts everywhere that is not paved or built.
	for i in 2600:
		var p := Vector2(r.randf_range(-346, 346), r.randf_range(-206, 206))
		if is_clear(p):
			prop(self, "grass_tuft", Vector3(p.x, 0, p.y), r.randf_range(0, 360), false, r.randf_range(0.8, 1.4))

## Stragglers in the woods and packs drifting along the main roads.
func _wild_spawns() -> void:
	spawn(Vector3(-120, 0, -195), ["runner"], "north woods", [Vector3(-120, 0, -195), Vector3(-40, 0, -194)], false, 0.0, 0.5)
	spawn(Vector3(80, 0, -196), ["stalker"], "north woods", [], false, 0.0, 0.4)
	spawn(Vector3(-340, 0, 120), ["runner"], "drain woods", [], true, 0.0, 0.45)
	spawn(Vector3(342, 0, -110), ["runner"], "east woods", [Vector3(342, 0, -110), Vector3(342, 0, -40)], false, 0.0, 0.45)
	spawn(Vector3(60, 0, 203), ["runner"], "south treeline", [Vector3(60, 0, 203), Vector3(20, 0, 203)], false, 0.0, 0.4)
	spawn(Vector3(143, 0, -100), ["runner", "runner"], "central avenue", [Vector3(143, 0, -140), Vector3(143, 0, -60)], false, 0.0, 0.55)
	spawn(Vector3(143, 0, 110), ["runner"], "central avenue", [Vector3(143, 0, 80), Vector3(143, 0, 150)], false, 0.0, 0.5)
	spawn(Vector3(327, 0, -20), ["runner"], "east ring road", [Vector3(327, 0, -60), Vector3(327, 0, 20)], false, 0.0, 0.45)
	spawn(Vector3(-40, 0, -172), ["runner"], "north road", [Vector3(-100, 0, -172), Vector3(20, 0, -172)], false, 0.0, 0.5)
	spawn(Vector3(0, 0, 31), ["runner", "runner"], "boulevard", [Vector3(-60, 0, 31), Vector3(80, 0, 31)], false, 0.0, 0.5)

# ================================================================== map

func _areas() -> void:
	area("MedTac Campus", Rect2(-205, -146, 315, 156), Color(0.35, 0.6, 0.9, 0.16))
	area("Quarantined Neighborhood", Rect2(-331, 47, 449, 149), Color(0.95, 0.78, 0.3, 0.14))
	area("Larger Offices", Rect2(200, -156, 100, 138), Color(0.65, 0.45, 0.85, 0.16))
	area("Larger City Buildings", Rect2(196, 56, 112, 142), Color(0.95, 0.5, 0.3, 0.16))
	area("West Rural Strip", Rect2(-350, -165, 145, 188), Color(0.4, 0.7, 0.35, 0.12))
