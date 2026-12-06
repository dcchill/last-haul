class_name RealismValidation
extends RefCounted
## Scenes for the Phase 2 visual validation tests V1-V5 and the post-processing prototype
## (Documentation/ART_DIRECTION_MIGRATION_PLAN.md). Driven by tools/realism/review.gd.
## Everything here changes settings and materials in memory only.

const FAMILY_PAGE := 5
## Lighting states of V5. Interiors use the office kit room, exteriors a yard slice.
const STATES := ["day", "dusk", "fog", "practicals", "flashlight"]
## Reflection probe presets (PROPOSED), for Phase 4 to hook into the Graphics presets.
const PROBE_PRESETS := {"low": {"size": 128, "count": 16}, "high": {"size": 256, "count": 16}}
## Screen settings today and as proposed (LIGHTING_STANDARDS.md section 7).
const POST := {
	"today": {"post_fx": true, "render_scale": 0.5, "psx": true, "dither": 0.8, "grain": 0.65, "sharpen": 0.6,
		"scanlines": 0.0, "blocky_upscale": false, "contrast": 0.35, "crush": 0.015},
	"proposed": {"post_fx": true, "render_scale": 1.0, "psx": false, "dither": 0.0, "grain": 0.15, "sharpen": 0.0,
		"scanlines": 0.0, "blocky_upscale": false, "contrast": 0.2, "crush": 0.006},
	"off": {"post_fx": false},
}
## sRGB value of the grey card used to check exposure.
const CARD := 118

static func apply_post(name: String) -> void:
	var values: Dictionary = POST[name]
	for k: String in values:
		if not k in ["contrast", "crush"]:
			Game.settings[k] = values[k]
	ScreenFx.apply()
	for k: String in ["contrast", "crush"]:
		if values.has(k):
			ScreenFx._mat.set_shader_parameter(k, values[k])

# ------------------------------------------------------------------ V1 material forms

## One page of families against every variant, each on a flat wall, a faceted barrel and a
## chamfered box.
static func forms(page: int) -> Node3D:
	var root := Node3D.new()
	var families := PbrLib.families().slice(page * FAMILY_PAGE, (page + 1) * FAMILY_PAGE)
	var variants := PbrLib.variants()
	for r in families.size():
		var y := (families.size() - 1 - r) * 1.45
		root.add_child(RealismStudio._label(families[r], Vector3(-1.25, y + 0.6, 0.2)))
		for c in variants.size():
			var key := PbrLib.key_of(families[r], "", variants[c])
			var x := c * 1.5
			var mk := MeshKit.new()
			mk.box(key, Vector3(x, y + 0.65, -0.1), Vector3(1.36, 1.3, 0.08))
			mk.tube(key, Vector3(x - 0.3, y + 0.02, 0.35), Vector3(x - 0.3, y + 0.74, 0.35), 0.24, 0.24, 12)
			mk.box(key, Vector3(x + 0.3, y + 0.25, 0.4), Vector3(0.42, 0.42, 0.42), 0.025, Vector3(0, 32, 0))
			var mi := mk.build_instance()
			mi.set_instance_shader_parameter("floor_y", y)
			root.add_child(mi)
			if r == 0:
				root.add_child(RealismStudio._label(variants[c], Vector3(x, y + 1.42, 0.2)))
	return root

## The families that were hard to tell apart, clean and aged, close enough to judge.
static func lineup() -> Node3D:
	var root := Node3D.new()
	var families := ["drywall", "plastic", "fabric", "steel", "stainless", "biological"]
	var variants := ["clean", "aged"]
	for c in families.size():
		for r in variants.size():
			var at := Vector3(c * 1.0, (1 - r) * 1.0, 0)
			var key := PbrLib.key_of(families[c], "", variants[r])
			var mk := MeshKit.new()
			mk.box(key, at + Vector3(0, 0.45, -0.1), Vector3(0.92, 0.9, 0.08))
			mk.tube(key, at + Vector3(-0.2, 0.01, 0.22), at + Vector3(-0.2, 0.5, 0.22), 0.16, 0.16, 12)
			mk.box(key, at + Vector3(0.2, 0.17, 0.25), Vector3(0.28, 0.28, 0.28), 0.02, Vector3(0, 32, 0))
			var mi := mk.build_instance()
			mi.set_instance_shader_parameter("floor_y", at.y)
			root.add_child(mi)
		root.add_child(RealismStudio._label(families[c], Vector3(c * 1.0, 1.98, 0.2), 30))
	return root

# ------------------------------------------------------------------ V1 shimmer

## Variants whose detail is busiest.
const SHIMMER_VARIANTS := ["clean", "damaged", "contaminated"]

## A flat panel of every family in each busy variant, all facing a camera 5 m away.
## Returns [root, panel centres].
static func panels() -> Array:
	var root := Node3D.new()
	var centres: Array = []
	var families := PbrLib.families()
	for r in SHIMMER_VARIANTS.size():
		for c in families.size():
			var at := Vector3((c % 8 - 3.5) * 0.62, 1.7 - r * 1.2 - (c / 8) * 0.55, 0)
			var mk := MeshKit.new()
			mk.box(PbrLib.key_of(families[c], "", SHIMMER_VARIANTS[r]), at, Vector3(0.58, 0.5, 0.06))
			var mi := mk.build_instance()
			mi.set_instance_shader_parameter("floor_y", at.y - 0.25)
			root.add_child(mi)
			centres.append([families[c], SHIMMER_VARIANTS[r], at + Vector3(0, 0, 0.031)])
	return [root, centres]

# ------------------------------------------------------------------ V2 detail frequency

## A worn wall with a rematerialed cabinet and a library prop, viewed from `distance`.
static func detail() -> Node3D:
	var root := Node3D.new()
	var mk := MeshKit.new()
	mk.box("pbr_drywall_cream@dirty", Vector3(0, 1.5, -0.15), Vector3(4.8, 3.0, 0.2))
	mk.box("pbr_concrete@damaged", Vector3(0, 0.1, 0.0), Vector3(4.8, 0.2, 0.1))
	mk.box("pbr_concrete_dark@aged", Vector3(0, -0.06, 4.0), Vector3(30.0, 0.1, 40.0))
	root.add_child(mk.build_instance())
	var cabinets := RealismSamples.pair("prop")
	(cabinets[0] as Node).free()
	cabinets[1].position = Vector3(-0.55, 0, 0.4)
	root.add_child(cabinets[1])
	var prop := KitLib.instance("filing_cabinet", {"variant": "aged"})
	prop.position = Vector3(0.65, 0, 0.45)
	root.add_child(prop)
	return root

# ------------------------------------------------------------------ V3 facets

## A pipe, a barrel and a wheel at the segment guide (flat and smooth shaded) and doubled.
static func facets() -> Node3D:
	var root := Node3D.new()
	var rows := [["flat, guide (8/12)", 1, false], ["smooth, guide (8/12)", 1, true], ["smooth, doubled (16/24)", 2, true]]
	for r in rows.size():
		var x := (r - 1) * 1.45
		var times: int = rows[r][1]
		var smooth: bool = rows[r][2]
		root.add_child(RealismStudio._label(rows[r][0], Vector3(x, 1.5, 0), 26))
		var pipe := _cylinder(0.045, 1.3, 8 * times, smooth, "pbr_metal_painted_yellow@aged")
		pipe.position = Vector3(x - 0.5, 0.65, 0.1)
		root.add_child(pipe)
		var barrel := _cylinder(0.29, 0.9, 12 * times, smooth, "pbr_metal_painted_grey@damaged")
		barrel.position = Vector3(x - 0.08, 0.45, -0.1)
		root.add_child(barrel)
		var wheel := _cylinder(0.31, 0.22, 12 * times, smooth, "pbr_rubber_grey@aged")
		wheel.rotation_degrees = Vector3(0, 25, 90)
		wheel.position = Vector3(x + 0.38, 0.31, 0.4)
		root.add_child(wheel)
	var mk := MeshKit.new()
	mk.box("pbr_concrete_grey@aged", Vector3(0, -0.06, 0), Vector3(12, 0.1, 8))
	root.add_child(mk.build_instance())
	return root

## Sides either flat or smooth; the rims are always sharp.
static func _cylinder(radius: float, height: float, segments: int, smooth: bool, key: String) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := height / 2.0
	for i in segments:
		var a0 := TAU * i / segments
		var a1 := TAU * (i + 1) / segments
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var mid := (d0 + d1).normalized()
		var n0 := d0 if smooth else mid
		var n1 := d1 if smooth else mid
		var quad := [[d0, h, n0], [d1, -h, n1], [d1, h, n1], [d0, h, n0], [d0, -h, n0], [d1, -h, n1]]
		for v in quad:
			st.set_normal(v[2])
			st.add_vertex((v[0] as Vector3) * radius + Vector3(0, v[1], 0))
		for cap in [[h, d0, d1], [-h, d1, d0]]:
			for p: Vector3 in [Vector3(0, cap[0], 0), (cap[1 if cap[0] > 0.0 else 2] as Vector3) * radius + Vector3(0, cap[0], 0), (cap[2 if cap[0] > 0.0 else 1] as Vector3) * radius + Vector3(0, cap[0], 0)]:
				st.set_normal(Vector3(0, signf(cap[0]), 0))
				st.add_vertex(p)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = PbrLib.get_mat(key, PbrLib.Mapping.OBJECT)
	mi.set_instance_shader_parameter("floor_y", 0.0)
	return mi

# ------------------------------------------------------------------ V4 rematerial

## Today's model on the left, the rematerialed one on the right. Returns the camera pose
## [from, at, fov].
static func rematerial(root: Node3D, kind: String) -> Array:
	var pair := RealismSamples.pair(kind)
	var gap: float = {"prop": 0.55, "weapon": 0.0, "human": 0.75, "infected": 0.75}[kind]
	for i in 2:
		var holder := Node3D.new()
		holder.position = Vector3((i * 2 - 1) * gap, 0, 0)
		holder.add_child(pair[i])
		root.add_child(holder)
		if kind == "weapon":
			# Side on, one above the other: today's on top.
			holder.position = Vector3(0, 1.2 - i * 0.36, 0)
			holder.rotation_degrees.y = 90
		elif kind == "infected":
			holder.rotation_degrees.y = 18 if i == 0 else -18
		elif kind == "human":
			holder.rotation_degrees.y = 180 + (18 if i == 0 else -18)
	var mk := MeshKit.new()
	mk.box("pbr_concrete_grey@aged", Vector3(0, -0.06, 0), Vector3(14, 0.1, 10))
	mk.box("pbr_concrete_light", Vector3(0, 1.5, -1.6), Vector3(14, 3.2, 0.2))
	root.add_child(mk.build_instance())
	match kind:
		"prop":
			return [Vector3(0.0, 1.45, 2.5), Vector3(0, 0.65, 0), 45.0]
		"weapon":
			return [Vector3(0.0, 1.05, 1.25), Vector3(0, 1.02, 0), 40.0]
	return [Vector3(0.0, 1.35, 3.9), Vector3(0, 1.02, 0), 42.0]

## V4, rig in motion: three poses of today's model (left) and of the rematerialed one
## (right). A human walks, runs and crouches through its own animate(); an infected has its
## joints turned, which its skin driver carries to the bones. The caller waits some frames.
static func motion(root: Node3D, kind: String) -> Array:
	var poses := 3
	for pose in poses:
		var pair := RealismSamples.pair(kind)
		for i in 2:
			var model: Node3D = pair[i]
			var holder := Node3D.new()
			holder.position = Vector3((i * 2 - 1) * 2.6 + (pose - 1) * 1.45, 0, 0)
			holder.rotation_degrees.y = 180.0 + (35.0 if kind == "human" else 215.0)
			root.add_child(holder)
			holder.add_child(model)
			if kind == "human":
				var scav := model as ScavModel
				if pose == 2:
					scav.set_crouch(1.0)
				for step in 24 + pose * 11:
					scav.animate(1.0 / 30.0, [1.6, 4.5, 0.8][pose], Vector3.ZERO)
			else:
				var j: Dictionary = model.get_meta("j")
				var swing: float = [0.75, -0.6, 0.35][pose]
				for side in ["l", "r"]:
					var sign := 1.0 if side == "l" else -1.0
					(j["hip_" + side] as Node3D).rotation.x += swing * sign
					(j["knee_" + side] as Node3D).rotation.x += absf(swing) * (1.2 if sign > 0 else 0.4)
					(j["shoulder_" + side] as Node3D).rotation.x += -swing * sign * 1.3 + (1.4 if pose == 2 else 0.0)
					(j["elbow_" + side] as Node3D).rotation.x -= 0.7 + (0.5 if pose == 1 else 0.0)
				(j["spine"] as Node3D).rotation.x += [0.2, 0.45, -0.15][pose]
	var mk := MeshKit.new()
	mk.box("pbr_concrete_grey@aged", Vector3(0, -0.06, 0), Vector3(22, 0.1, 10))
	mk.box("pbr_concrete_light", Vector3(0, 1.5, -1.6), Vector3(22, 3.2, 0.2))
	root.add_child(mk.build_instance())
	return [Vector3(0.0, 1.35, 9.0), Vector3(0, 0.95, 0), 38.0]

# ------------------------------------------------------------------ V5 lighting

## Pass bands, set before tuning. The card, placed where the state's light falls, reads
## near its own albedo; a threat shows over this share of its silhouette, by at least
## THREAT_STEP and on average; and the frame isn't mostly black (the flashlight state,
## which is meant to be black outside the beam, is exempt from that one).
const CARD_BAND := [100, 140]
const THREAT_SHARE := 0.4
const THREAT_STEP := 8.0 / 255.0
const THREAT_MEAN := 10.0 / 255.0
const CRUSH_LEVEL := 12.0 / 255.0
const CRUSH_LIMIT := 0.4
## Ceiling panels per state: [energy, range]. A short range at night makes pools of light.
const OFFICE_PANELS := {"day": [1.6, 6.0], "dusk": [2.0, 5.0], "fog": [1.55, 6.0], "practicals": [2.8, 3.8], "flashlight": [0.0, 1.0]}
## Indoor ambient energy per state, standing in for bounce light.
const INDOOR_AMBIENT := {"day": 0.72, "dusk": 0.36, "fog": 0.64, "practicals": 0.12, "flashlight": 0.03}
const _GLOWING := ["light_panel", "light_warm", "light_amber"]

## Cuts or restores the power: lamps, and the surfaces that glow with them.
static func set_power(root: Node, on: bool) -> void:
	for light: Light3D in root.find_children("*", "OmniLight3D", true, false):
		light.visible = on
	if on:
		return
	var lit: Array = _GLOWING.map(func(k): return Mats.still(k))
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			if mi.get_active_material(i) in lit:
				mi.set_surface_override_material(i, Mats.get_mat("pbr_plastic_grey@aged"))

## A rematerialed runner for the detection check.
static func threat(at: Vector3) -> Node3D:
	var pair := RealismSamples.pair("infected")
	(pair[0] as Node).free()
	pair[1].name = "Threat"
	pair[1].position = at
	pair[1].rotation_degrees.y = 180
	return pair[1]

## The zone look for a lighting state, built from ZoneOutdoor's sky table.
static func environment(state: String, indoor: bool) -> Array:
	var conditions := {"time": "dusk" if state in ["dusk", "practicals", "flashlight"] else "day",
		"weather": "fog" if state == "fog" else "clear"}
	var look := ZoneOutdoor.sky_look(conditions)
	var late: bool = conditions.time == "dusk"
	var fog: Color = ZoneOutdoor.MOOD_FOG_DUSK if late else ZoneOutdoor.MOOD_FOG_DAY
	var dark := state == "practicals" or state == "flashlight"
	# ZoneGrade drives this global in a raid; the sky's horizon must match the fog.
	RenderingServer.global_shader_parameter_set(&"lh_sky_horizon", fog * 0.15 if state in ["practicals", "flashlight"] and not indoor else fog)
	var zone := ZoneOutdoor.new()
	var sky := Sky.new()
	sky.sky_material = zone._sky_material(look, fog)
	zone.free()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = look.ambient
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = 1.05
	e.ssao_enabled = true
	e.ssao_radius = 1.0
	e.ssao_intensity = 1.8
	e.glow_enabled = true
	e.glow_intensity = 0.3
	e.fog_enabled = true
	e.fog_light_color = fog
	e.fog_density = (0.028 if state == "fog" else 0.008) * (1.2 if late else 1.0)
	e.fog_sky_affect = 0.0
	if indoor:
		e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		e.ambient_light_color = fog
		e.ambient_light_energy = INDOOR_AMBIENT[state]
		e.fog_density *= 0.35
	elif dark:
		# A night floor: enough sky to separate ground, walls and skyline.
		e.background_energy_multiplier = 0.2
		e.ambient_light_energy = look.ambient * 0.3
		e.fog_light_color = fog * 0.15
	elif late:
		e.ambient_light_energy = look.ambient * 2.3
	var we := WorldEnvironment.new()
	we.environment = e
	var sun := DirectionalLight3D.new()
	# Low enough at dusk to rake. Indoors it comes through the office windows; outdoors
	# from behind the camera's shoulder.
	sun.rotation_degrees = Vector3(-10 if late else -36, 215 if indoor else 32, 0)
	sun.light_color = look.sun_color
	sun.light_energy = 0.0 if dark else look.sun_energy * (2.4 if indoor else (1.8 if late else 1.0))
	sun.shadow_enabled = true
	sun.shadow_blur = look.shadow_blur
	sun.directional_shadow_max_distance = 60.0
	return [we, sun]

static func grey_card(at: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "GreyCard"
	var quad := QuadMesh.new()
	quad.size = Vector2(0.24, 0.32)
	mi.mesh = quad
	var m := StandardMaterial3D.new()
	m.albedo_color = Color8(CARD, CARD, CARD)
	m.roughness = 1.0
	m.metallic_specular = 0.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.position = at
	return mi

## A yard: ground families, a kit facade, props, a rematerialed cabinet and a runner 10 m
## from the camera. Returns the camera pose.
static func yard(root: Node3D, lamps: bool) -> Array:
	var mk := MeshKit.new()
	mk.box("pbr_asphalt_dark@dirty", Vector3(0, -0.06, -6), Vector3(9, 0.1, 30))
	mk.box("pbr_gravel_grey", Vector3(-7.5, -0.07, -6), Vector3(6, 0.1, 30))
	mk.box("pbr_soil_brown", Vector3(7.5, -0.07, -6), Vector3(6, 0.1, 30))
	mk.box("pbr_concrete@weathered", Vector3(-5.2, 1.8, -8), Vector3(0.3, 3.6, 16))
	mk.box("pbr_metal_painted_green@rusted", Vector3(4.9, 1.3, -9), Vector3(2.4, 2.6, 6.0), 0.04)
	mk.box("pbr_wood_grey@weathered", Vector3(2.6, 0.45, -4.5), Vector3(0.9, 0.9, 0.9), 0.02, Vector3(0, 24, 0))
	mk.tube("pbr_metal_painted_red@rusted", Vector3(-3.6, 0.0, -5.5), Vector3(-3.6, 0.9, -5.5), 0.3, 0.3, 12)
	mk.box("pbr_concrete_dark@contaminated", Vector3(0, 1.2, -19), Vector3(12, 2.4, 0.4))
	root.add_child(mk.build_instance())
	var cabinet: Array = RealismSamples.pair("prop")
	(cabinet[0] as Node).free()
	cabinet[1].position = Vector3(-4.6, 0, -4.0)
	cabinet[1].rotation_degrees.y = 90
	root.add_child(cabinet[1])
	# 10 m from the camera.
	root.add_child(threat(Vector3(0.5, 0, -7.0)))
	# Lamps along the route: the wall, a post by the start, the container beside the threat
	# and the end wall, which the threat stands out against.
	var posts := MeshKit.new()
	posts.box("pbr_metal_painted_grey@weathered", Vector3(2.45, 1.4, 0.2), Vector3(0.12, 2.8, 0.12), 0.01)
	root.add_child(posts.build_instance())
	for at: Array in [[Vector3(-5.04, 2.5, 0.5), 90.0], [Vector3(-5.04, 2.5, -5.0), 90.0], [Vector3(-5.04, 2.5, -11.0), 90.0],
			[Vector3(2.38, 2.6, 0.2), -90.0], [Vector3(3.69, 2.3, -8.2), -90.0], [Vector3(-2.2, 2.3, -18.79), 0.0],
			[Vector3(2.2, 2.3, -18.79), 0.0]]:
		var lamp := KitLib.instance("industrial_wall_lamp", {"lights": true, "shadows": true})
		lamp.position = at[0]
		lamp.rotation_degrees.y = at[1]
		for light: OmniLight3D in lamp.find_children("*", "OmniLight3D", true, false):
			light.omni_range = 11.0
			light.light_energy = 6.0
		root.add_child(lamp)
	set_power(root, lamps)
	root.add_child(grey_card(Vector3(0.55, 1.35, 0.6)))
	return [Vector3(0, 1.62, 3.0), Vector3(0, 1.1, -7.0), 70.0]
