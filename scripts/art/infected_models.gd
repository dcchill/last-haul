class_name InfectedModels
extends RefCounted
## Part-rig infected models. Each archetype has its own proportions and anatomy:
## visible mutations explain how the creature moves, senses or threatens.
## Returns a root Node3D with meta "j" (joint name -> Node3D) and "meshes".
## Limbs hang along -Y from their joint so rotating a joint about X swings it.

## Faceted low-poly skinned models from the cmodel pipeline (see assets/infected/README.md),
## rigged in T-pose.
## "splay": fold the arms to hang at this angle from vertical; omitted keeps the modelled angle.
## "roughness": the model has its own texture (tools/meshy/adapt.py) and is not matted.
const SKINNED := {
	"drifter": {"path": "res://assets/infected/drifter/cohort.glb", "splay": 8.0, "wardrobe": true},
	"runner": {"path": "res://assets/infected/runner/runner.glb", "splay": 8.0, "roughness": 0.55},
	"brute": {"path": "res://assets/infected/brute/brute.glb", "splay": 14.0, "roughness": 0.6},
	"stalker": {"path": "res://assets/infected/stalker/stalker.glb", "splay": 7.0, "roughness": 0.5},
}

static var _roughened := {}

static func build(kind: String, procedural := false) -> Node3D:
	var root := Node3D.new()
	root.name = "Rig_" + kind
	var ctx := {"root": root, "j": {}, "meshes": []}
	if procedural or not (SKINNED.has(kind) and _skinned(ctx, SKINNED[kind])):
		match kind:
			"stalker": _stalker(ctx)
			"drifter", "runner": _runner(ctx)
			"brute": _brute(ctx)
			"survivor": _survivor(ctx)
	root.set_meta("j", ctx.j)
	root.set_meta("meshes", ctx.meshes)
	return root

static func _skinned(ctx: Dictionary, cfg: Dictionary) -> bool:
	var path: String = cfg.path
	if not ResourceLoader.exists(path):
		return false
	var ps := load(path) as PackedScene
	if ps == null:
		return false
	var model := ps.instantiate() as Node3D
	var skels := model.find_children("*", "Skeleton3D", true, false)
	if skels.is_empty():
		model.free()
		return false
	if cfg.has("wardrobe"):
		preload("res://scripts/ai/drifters/wardrobe.gd").prepare(model)
	model.name = "Model"
	ctx.root.add_child(model)
	var driver := InfectedSkin.new()
	driver.name = "SkinDriver"
	if not driver.bind(ctx.root, model, skels[0], ctx.j, cfg.get("splay", -1.0)):
		driver.free()
		model.free()
		ctx.j.clear()
		for c in ctx.root.get_children():
			c.free()
		return false
	ctx.root.add_child(driver)
	ctx.root.set_meta("arm_splay", driver.arm_splay)
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mi.extra_cull_margin = 1.0  # limbs leave the rest-pose AABB when crouching/lunging
		ctx.meshes.append(mi)
		if cfg.has("wardrobe"):
			continue
		if cfg.has("roughness"):
			for s in mi.mesh.get_surface_count():
				TexturedModels.dress(mi.mesh.surface_get_material(s) as StandardMaterial3D, cfg.roughness)
		else:
			_matte(mi)
	return true

## Adapts the imported cmodel models to the Art Direction Bible in engine (glTF materials
## import with Blender's default 0.5 roughness, which reads as wet plastic). Each face samples
## the centre of a 16 px swatch in a small palette texture, so linear filtering (no mipmaps)
## does not bleed between swatches. The palette is aged toward the restrained palette and a
## grime multiply pass (Mats.grime_pass) adds dirt; infected also get damp, sickly mottling
## and a slight wet sheen. Untextured models are vertex-painted. kind: "infected" or "survivor".
static func _matte(mi: MeshInstance3D, kind := "infected") -> void:
	if mi.mesh == null:
		return
	var infected := kind == "infected"
	for s in mi.mesh.get_surface_count():
		var m := mi.mesh.surface_get_material(s) as StandardMaterial3D
		if m != null and not _roughened.has(m):
			_roughened[m] = true
			if m.albedo_texture == null:
				m.vertex_color_use_as_albedo = true
				m.vertex_color_is_srgb = false
				m.albedo_color = Color.WHITE
			elif m.resource_name.begins_with("Tex_"):
				# A texture painted for one model, already aged: kept as imported, with its mipmaps.
				m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			else:
				m.albedo_texture = Mats.weathered_palette(m.albedo_texture, 0.5 if infected else 0.3)
				m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
			m.normal_enabled = false
			m.roughness_texture = null
			m.roughness = 0.45 if infected else 0.88
			m.metallic = 0.0
			m.metallic_specular = 0.45 if infected else 0.25
			m.next_pass = Mats.grime_pass(kind)
			mi.mesh.surface_set_material(s, Mats.psx_model(m))

static func _joint(ctx: Dictionary, jname: String, parent: Node3D, pos: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = jname
	n.position = pos
	parent.add_child(n)
	ctx.j[jname] = n
	return n

static func _attach(ctx: Dictionary, joint: Node3D, mk: MeshKit) -> void:
	if mk.is_empty():
		return
	var mi := mk.build_instance()
	joint.add_child(mi)
	ctx.meshes.append(mi)

## Builds a standard humanoid skeleton from proportions and returns the joints.
static func _skeleton(ctx: Dictionary, p: Dictionary) -> Dictionary:
	var root: Node3D = ctx.root
	var hip_y: float = p.thigh + p.shin + p.foot_h
	var hips := _joint(ctx, "hips", root, Vector3(0, hip_y, 0))
	var spine := _joint(ctx, "spine", hips, Vector3(0, 0.05, 0))
	var chest := _joint(ctx, "chest", spine, Vector3(0, p.torso * 0.55, 0))
	var neck := _joint(ctx, "neck", chest, Vector3(0, p.torso * 0.45, p.neck_fwd))
	_joint(ctx, "head", neck, Vector3(0, p.neck, 0))
	for side in [-1, 1]:
		var s := "l" if side < 0 else "r"
		var sh := _joint(ctx, "shoulder_" + s, chest, Vector3(side * p.shoulder_w * 0.5, p.torso * 0.38, 0))
		var el := _joint(ctx, "elbow_" + s, sh, Vector3(0, -p.arm_u, 0))
		_joint(ctx, "wrist_" + s, el, Vector3(0, -p.arm_l, 0))
		var hp := _joint(ctx, "hip_" + s, hips, Vector3(side * p.hip_w * 0.5, -0.04, 0))
		var kn := _joint(ctx, "knee_" + s, hp, Vector3(0, -p.thigh, 0))
		_joint(ctx, "ankle_" + s, kn, Vector3(0, -p.shin, 0))
	return ctx.j

# ------------------------------------------------------------------ Stalker
# Gaunt, elongated, eyeless. Huge auditory membranes and a ridged cranium: it hunts
# by sound. Long forelimbs end in hooked digits for climbing and the ambush lunge.

static func _stalker(ctx: Dictionary) -> void:
	var p := {"thigh": 0.5, "shin": 0.52, "foot_h": 0.06, "torso": 0.62, "neck": 0.16, "neck_fwd": 0.06,
		"shoulder_w": 0.42, "hip_w": 0.22, "arm_u": 0.44, "arm_l": 0.48}
	var j := _skeleton(ctx, p)
	var skin := "skin_pale"
	var mk := MeshKit.new()
	# Pelvis
	mk.box(skin, Vector3(0, -0.02, 0), Vector3(0.24, 0.14, 0.15), 0.04)
	mk.box("fabric_grey", Vector3(0, -0.06, 0), Vector3(0.27, 0.12, 0.17), 0.03)
	_attach(ctx, j.hips, mk)
	mk = MeshKit.new()
	# Narrow abdomen with visible vertebral ridge
	mk.tube(skin, Vector3(0, 0, 0), Vector3(0, p.torso * 0.55, 0), 0.085, 0.11, 7)
	for i in 4:
		mk.box("bone", Vector3(0, 0.06 + i * 0.08, -0.1), Vector3(0.035, 0.03, 0.04), 0.01)
	_attach(ctx, j.spine, mk)
	mk = MeshKit.new()
	# Ribcage: exposed ribs over sinew
	mk.tube("sinew", Vector3(0, 0, 0), Vector3(0, p.torso * 0.45, 0), 0.13, 0.15, 8)
	for i in 4:
		var y := 0.04 + i * 0.055
		mk.box("bone", Vector3(0.0, y, 0.11), Vector3(0.2 - i * 0.01, 0.018, 0.04), 0.006)
	mk.box(skin, Vector3(0, p.torso * 0.42, 0), Vector3(0.40, 0.07, 0.15), 0.03)
	for i in 3:
		mk.box("bone", Vector3(0, 0.05 + i * 0.08, -0.15), Vector3(0.04, 0.035, 0.05), 0.012)
	_attach(ctx, j.chest, mk)
	mk = MeshKit.new()
	mk.tube(skin, Vector3.ZERO, Vector3(0, p.neck, 0.02), 0.045, 0.04, 6)
	_attach(ctx, j.neck, mk)
	mk = MeshKit.new()
	# Elongated eyeless head, ridged cranium, auditory membranes, split jaw
	mk.sphere(skin, Vector3(0, 0.08, 0.03), Vector3(0.09, 0.11, 0.16))
	for i in 4:
		mk.box("keratin", Vector3(0, 0.17 - i * 0.005, -0.06 + i * 0.05), Vector3(0.03, 0.025, 0.04), 0.008)
	for side in [-1, 1]:
		mk.push_at(Vector3(side * 0.09, 0.1, -0.02), Vector3(10, side * 35, side * 30))
		mk.extrude("sinew", MeshKitShapes.ear(), 0.012)
		mk.pop()
	mk.box("flesh", Vector3(0, 0.0, 0.14), Vector3(0.09, 0.04, 0.08), 0.015)
	for side in [-1, 1]:
		mk.box("bone", Vector3(side * 0.025, -0.03, 0.17), Vector3(0.012, 0.04, 0.012))
	_attach(ctx, j.head, mk)
	for s in ["l", "r"]:
		mk = MeshKit.new()
		mk.tube(skin, Vector3.ZERO, Vector3(0, -p.arm_u, 0), 0.05, 0.04, 6)
		mk.sphere("sinew", Vector3(0, -0.02, 0), Vector3(0.065, 0.06, 0.06), 0)
		_attach(ctx, j["shoulder_" + s], mk)
		mk = MeshKit.new()
		mk.tube(skin, Vector3.ZERO, Vector3(0, -p.arm_l, 0), 0.04, 0.03, 6)
		_attach(ctx, j["elbow_" + s], mk)
		mk = MeshKit.new()
		# Hooked digits
		mk.box(skin, Vector3(0, -0.04, 0), Vector3(0.07, 0.08, 0.03), 0.01)
		for f in 3:
			var fx := -0.025 + f * 0.025
			mk.tube("keratin", Vector3(fx, -0.07, 0), Vector3(fx, -0.2, 0.05), 0.011, 0.002, 5)
		_attach(ctx, j["wrist_" + s], mk)
		mk = MeshKit.new()
		mk.tube(skin, Vector3.ZERO, Vector3(0, -p.thigh, 0), 0.07, 0.05, 7)
		_attach(ctx, j["hip_" + s], mk)
		mk = MeshKit.new()
		mk.tube(skin, Vector3.ZERO, Vector3(0, -p.shin, 0), 0.05, 0.035, 6)
		_attach(ctx, j["knee_" + s], mk)
		mk = MeshKit.new()
		mk.box(skin, Vector3(0, -0.03, 0.06), Vector3(0.07, 0.05, 0.2), 0.015)
		_attach(ctx, j["ankle_" + s], mk)

# ------------------------------------------------------------------ Runner
# A recently turned human. Lean, still in civilian clothing, with swollen adrenal
# growths at the neck and back that fuel short sprints. Distended jaw.

static func _runner(ctx: Dictionary) -> void:
	var p := {"thigh": 0.44, "shin": 0.44, "foot_h": 0.07, "torso": 0.56, "neck": 0.1, "neck_fwd": 0.04,
		"shoulder_w": 0.4, "hip_w": 0.2, "arm_u": 0.3, "arm_l": 0.28}
	var j := _skeleton(ctx, p)
	var skin := "skin_infected"
	var mk := MeshKit.new()
	mk.box("fabric_blue", Vector3(0, -0.03, 0), Vector3(0.34, 0.18, 0.2), 0.04)
	_attach(ctx, j.hips, mk)
	mk = MeshKit.new()
	mk.box("fabric_tan", Vector3(0, p.torso * 0.27, 0), Vector3(0.32, p.torso * 0.6, 0.19), 0.04)
	_attach(ctx, j.spine, mk)
	mk = MeshKit.new()
	# Torn shirt over the upper chest; exposed swollen adrenal sacs on the upper back
	mk.box("fabric_tan", Vector3(0, 0.1, 0), Vector3(0.38, 0.22, 0.21), 0.05)
	mk.box(skin, Vector3(0.06, 0.04, 0.1), Vector3(0.18, 0.12, 0.03), 0.02)
	mk.sphere("growth", Vector3(0.07, 0.2, -0.11), Vector3(0.08, 0.07, 0.06), 1)
	mk.sphere("flesh", Vector3(-0.08, 0.17, -0.1), Vector3(0.06, 0.06, 0.05), 1)
	mk.sphere("growth", Vector3(-0.03, 0.08, -0.11), Vector3(0.05, 0.05, 0.04), 0)
	_attach(ctx, j.chest, mk)
	mk = MeshKit.new()
	mk.tube(skin, Vector3.ZERO, Vector3(0, p.neck, 0.02), 0.055, 0.05, 6)
	mk.sphere("growth", Vector3(0.04, 0.05, -0.03), Vector3(0.04, 0.045, 0.04), 0)
	_attach(ctx, j.neck, mk)
	mk = MeshKit.new()
	mk.sphere(skin, Vector3(0, 0.1, 0.0), Vector3(0.095, 0.11, 0.11))
	mk.box("flesh", Vector3(0, 0.02, 0.08), Vector3(0.08, 0.09, 0.06), 0.02)
	mk.box("bone", Vector3(0, 0.055, 0.105), Vector3(0.06, 0.012, 0.012))
	mk.box("bone", Vector3(0, -0.02, 0.1), Vector3(0.055, 0.012, 0.012))
	mk.box("fabric_grey", Vector3(0, 0.17, -0.01), Vector3(0.17, 0.05, 0.18), 0.02) # matted hair
	for side in [-1, 1]:
		mk.box("light_amber", Vector3(side * 0.035, 0.11, 0.095), Vector3(0.02, 0.012, 0.01))
	_attach(ctx, j.head, mk)
	for s in ["l", "r"]:
		mk = MeshKit.new()
		mk.tube("fabric_tan" if s == "l" else skin, Vector3.ZERO, Vector3(0, -p.arm_u, 0), 0.05, 0.045, 6)
		_attach(ctx, j["shoulder_" + s], mk)
		mk = MeshKit.new()
		mk.tube(skin, Vector3.ZERO, Vector3(0, -p.arm_l, 0), 0.042, 0.035, 6)
		_attach(ctx, j["elbow_" + s], mk)
		mk = MeshKit.new()
		mk.box(skin, Vector3(0, -0.05, 0), Vector3(0.07, 0.1, 0.035), 0.012)
		for f in 3:
			mk.tube("keratin", Vector3(-0.022 + f * 0.022, -0.1, 0), Vector3(-0.022 + f * 0.022, -0.14, 0.02), 0.008, 0.002, 4)
		_attach(ctx, j["wrist_" + s], mk)
		mk = MeshKit.new()
		mk.tube("fabric_blue", Vector3.ZERO, Vector3(0, -p.thigh, 0), 0.08, 0.06, 7)
		_attach(ctx, j["hip_" + s], mk)
		mk = MeshKit.new()
		mk.tube("fabric_blue", Vector3.ZERO, Vector3(0, -p.shin, 0), 0.06, 0.045, 7)
		_attach(ctx, j["knee_" + s], mk)
		mk = MeshKit.new()
		mk.box("rubber", Vector3(0, -0.035, 0.05), Vector3(0.09, 0.07, 0.22), 0.02)
		_attach(ctx, j["ankle_" + s], mk)

# ------------------------------------------------------------------ Brute
# Massive, hunched and territorial. Keratinized dermal plates armor the head, chest
# and forearms; the plating stops at the back where an exposed growth pulses.

static func _brute(ctx: Dictionary) -> void:
	var p := {"thigh": 0.55, "shin": 0.55, "foot_h": 0.1, "torso": 0.9, "neck": 0.08, "neck_fwd": 0.16,
		"shoulder_w": 0.95, "hip_w": 0.42, "arm_u": 0.55, "arm_l": 0.6}
	var j := _skeleton(ctx, p)
	var skin := "skin_dark"
	var mk := MeshKit.new()
	mk.box(skin, Vector3(0, -0.04, 0), Vector3(0.52, 0.28, 0.36), 0.08)
	mk.box("fabric_olive", Vector3(0, -0.08, 0), Vector3(0.56, 0.2, 0.4), 0.05)
	_attach(ctx, j.hips, mk)
	mk = MeshKit.new()
	mk.tube(skin, Vector3.ZERO, Vector3(0, p.torso * 0.55, 0), 0.24, 0.32, 8)
	for i in 3:
		mk.box("keratin", Vector3(0, 0.08 + i * 0.13, 0.25 + i * 0.02), Vector3(0.34 - i * 0.02, 0.11, 0.06), 0.02)
	_attach(ctx, j.spine, mk)
	mk = MeshKit.new()
	# Barrel chest, massive trapezius hump, front plates, dorsal weak point
	mk.box(skin, Vector3(0, 0.18, 0), Vector3(0.82, 0.46, 0.56), 0.12)
	mk.sphere(skin, Vector3(0, 0.42, -0.08), Vector3(0.34, 0.16, 0.26), 1)
	for i in 3:
		for side in [-1, 1]:
			mk.box("keratin", Vector3(side * 0.18, 0.08 + i * 0.13, 0.28), Vector3(0.3, 0.12, 0.08), 0.025, Vector3(-8, side * 10, 0))
	mk.box("keratin", Vector3(0, 0.45, 0.2), Vector3(0.5, 0.12, 0.12), 0.03)
	mk.sphere("growth", Vector3(0.0, 0.2, -0.3), Vector3(0.2, 0.18, 0.1), 1)
	mk.sphere("bio_glow", Vector3(0.03, 0.22, -0.36), Vector3(0.11, 0.1, 0.05), 1)
	mk.sphere("flesh", Vector3(-0.1, 0.12, -0.33), Vector3(0.08, 0.08, 0.05), 0)
	_attach(ctx, j.chest, mk)
	mk = MeshKit.new()
	mk.tube(skin, Vector3.ZERO, Vector3(0, p.neck + 0.06, 0.04), 0.14, 0.12, 7)
	_attach(ctx, j.neck, mk)
	mk = MeshKit.new()
	# Small head sunk between shoulders, armored brow and skull plate
	mk.sphere(skin, Vector3(0, 0.07, 0.03), Vector3(0.12, 0.12, 0.13))
	mk.box("keratin", Vector3(0, 0.15, 0.06), Vector3(0.22, 0.08, 0.2), 0.03)
	mk.box("keratin", Vector3(0, 0.1, 0.14), Vector3(0.2, 0.05, 0.06), 0.015)
	mk.box("flesh", Vector3(0, -0.01, 0.13), Vector3(0.12, 0.05, 0.05), 0.015)
	for side in [-1, 1]:
		mk.box("light_amber", Vector3(side * 0.045, 0.075, 0.15), Vector3(0.018, 0.01, 0.01))
	_attach(ctx, j.head, mk)
	for s in ["l", "r"]:
		mk = MeshKit.new()
		mk.sphere(skin, Vector3(0, -0.02, 0), Vector3(0.2, 0.18, 0.2), 1)
		mk.tube(skin, Vector3.ZERO, Vector3(0, -p.arm_u, 0), 0.15, 0.12, 8)
		mk.box("keratin", Vector3(0, 0.02, 0.0), Vector3(0.26, 0.1, 0.26), 0.03)
		_attach(ctx, j["shoulder_" + s], mk)
		mk = MeshKit.new()
		mk.tube(skin, Vector3.ZERO, Vector3(0, -p.arm_l, 0), 0.13, 0.15, 8)
		for i in 3:
			mk.box("keratin", Vector3(0, -0.12 - i * 0.15, 0.08), Vector3(0.22, 0.13, 0.12), 0.025)
		_attach(ctx, j["elbow_" + s], mk)
		mk = MeshKit.new()
		mk.box(skin, Vector3(0, -0.1, 0), Vector3(0.22, 0.2, 0.17), 0.05)
		for f in 4:
			mk.box("keratin", Vector3(-0.075 + f * 0.05, -0.21, 0.04), Vector3(0.04, 0.06, 0.06), 0.01)
		_attach(ctx, j["wrist_" + s], mk)
		mk = MeshKit.new()
		mk.tube(skin, Vector3.ZERO, Vector3(0, -p.thigh, 0), 0.17, 0.13, 8)
		_attach(ctx, j["hip_" + s], mk)
		mk = MeshKit.new()
		mk.tube(skin, Vector3.ZERO, Vector3(0, -p.shin, 0), 0.13, 0.11, 8)
		mk.box("keratin", Vector3(0, -0.2, 0.1), Vector3(0.16, 0.25, 0.06), 0.02)
		_attach(ctx, j["knee_" + s], mk)
		mk = MeshKit.new()
		mk.box(skin, Vector3(0, -0.05, 0.06), Vector3(0.2, 0.1, 0.3), 0.04)
		_attach(ctx, j["ankle_" + s], mk)

# ------------------------------------------------------------------ Survivor corpse/settler (props)

static func _survivor(ctx: Dictionary) -> void:
	var p := {"thigh": 0.44, "shin": 0.44, "foot_h": 0.07, "torso": 0.56, "neck": 0.1, "neck_fwd": 0.0,
		"shoulder_w": 0.42, "hip_w": 0.2, "arm_u": 0.3, "arm_l": 0.28}
	var j := _skeleton(ctx, p)
	var mk := MeshKit.new()
	mk.box("fabric_olive", Vector3(0, -0.03, 0), Vector3(0.34, 0.18, 0.2), 0.04)
	_attach(ctx, j.hips, mk)
	mk = MeshKit.new()
	mk.box("fabric_olive", Vector3(0, 0.3, 0), Vector3(0.4, 0.6, 0.24), 0.05)
	mk.box("fabric_tan", Vector3(0, 0.34, -0.17), Vector3(0.3, 0.4, 0.12), 0.03)
	_attach(ctx, j.spine, mk)
	mk = MeshKit.new()
	mk.sphere("skin_pale", Vector3(0, 0.1, 0), Vector3(0.09, 0.11, 0.1))
	mk.box("fabric_grey", Vector3(0, 0.17, 0), Vector3(0.2, 0.08, 0.21), 0.03)
	_attach(ctx, j.head, mk)
	for s in ["l", "r"]:
		mk = MeshKit.new()
		mk.tube("fabric_olive", Vector3.ZERO, Vector3(0, -p.arm_u - p.arm_l, 0), 0.05, 0.04, 6)
		_attach(ctx, j["shoulder_" + s], mk)
		mk = MeshKit.new()
		mk.tube("fabric_blue", Vector3.ZERO, Vector3(0, -p.thigh - p.shin, 0), 0.07, 0.05, 6)
		mk.box("rubber", Vector3(0, -p.thigh - p.shin - 0.03, 0.05), Vector3(0.09, 0.07, 0.22), 0.02)
		_attach(ctx, j["hip_" + s], mk)
