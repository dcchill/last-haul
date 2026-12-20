extends Node3D
## Offline PEDS job for just the replaceable finish on surveyed buildings.
## Build and validate locally by default. Pass -- --publish to ship the pair
## or -- --verify to check the published version against current geometry.
const Compiler := preload("res://addons/peds/compiler.gd")
const Bundle := preload("res://addons/peds/bundle.gd")
const Runtime := preload("res://addons/peds/runtime.gd")
const PLAN := "res://data/terrain/river_bend.json"
const OUTPUT := "res://addons/peds/published/badlands.res"
const PREVIEW := "res://temp/peds/badlands_cladding.res"
var originals := {}
var problems := []

func _ready() -> void:
	call_deferred("_run")

func _model(plans: Dictionary) -> Dictionary:
	var districts := Node3D.new()
	districts.name = "Districts"
	add_child(districts)
	var overrides := {}
	for key: String in plans:
		var p: Dictionary = plans[key]
		var room: MapBuilding = preload("res://scripts/world/badlands/river_raid.gd").BUILD[key].new()
		room.name = key
		room.position = Vector3(p.anchor[0],p.floor_y,p.anchor[1])
		room.rotation_degrees.y = p.yaw
		districts.add_child(room)
		if "preview" in room:
			room.preview = false
		room.build(p)
		if key in ["shade","cottage","hangar"]:
			continue
		var skin := room.get_node_or_null("Cladding/Skin") as MeshInstance3D
		if not skin or not skin.mesh:
			problems.append("Missing finish on "+key)
			continue
		var path := str(get_path_to(skin.get_parent()))
		var opt := {"usage":"commercial","condition":"abandoned","faction":"neutral","exclude":[],
			"materials":{"pbr_concrete_light@weathered":"concrete"}}
		match int(p.site):
			0:
				opt.faction = "jcc"
				opt.condition = "maintained"
				opt.usage = "military"
			1: opt.usage = "residential"
			6: opt.usage = "industrial"
			9:
				opt.faction = "eidolon"
				opt.usage = "research"
			13: opt.usage = "medical"
		for wall: Array in p.walls:
			for opening: Array in wall[6]:
				if opening[2]>.52:
					continue
				var lo: float = opening[0]-.5*opening[1]-.23
				var span: float = opening[1]+.46
				var face: float = wall[1]-.62
				opt.exclude.append([lo,-.18,face,span,2.84,1.24] if wall[0]=="x" else [face,-.18,lo,1.24,2.84,span])
		overrides[path] = opt
		originals[skin] = skin.mesh
	return {"map":"badlands","select":"Districts/*/Cladding","seed":2035,
		"climate":"western_airbase","grade":0.0,"wind":.24,"condition":"neglected",
		"overrides":overrides,"layers":{"vine":0.0,"root":0.0,"moss":.12,"algae":.1,"rebar":0.0}}

func _check(bundle: Resource, recipe: Dictionary) -> void:
	if not bundle:
		problems.append("Missing resource")
		return
	problems.append_array(Bundle.validate(bundle))
	if problems:
		return
	var items: Dictionary = bundle.get_meta("items")
	var details := 0
	var triangles := 0
	if items.size()!=originals.size() or items.is_empty():
		problems.append("Incomplete coverage")
	for path: String in items:
		var item: Dictionary = items[path]
		var expected: Dictionary = recipe.overrides.get(path,{})
		if expected.is_empty() or item.summary.usage!=expected.usage or item.summary.condition!=expected.condition \
				or item.summary.climate!=recipe.climate or item.surfaces.size()!=1 or item.surfaces[0].path!="Skin":
			problems.append("Incorrect target or condition "+path)
			continue
		var surface: Dictionary = item.surfaces[0]
		if surface.families.has(-1):
			problems.append("Unknown finish "+path)
		for i in surface.families.size():
			triangles += int(surface.mesh.surface_get_array_len(i)/3.0)
		details += item.details.size()
	print("PEDS Badlands ",items.size()," skins / ",triangles," triangles / ",details," details")
	for tier in [1,2]:
		var binder := Runtime.new()
		add_child(binder)
		if not binder.install(self,bundle,tier) or binder.changes.size()!=originals.size():
			problems.append("Incomplete runtime install for tier "+str(tier))
		for target: MeshInstance3D in originals:
			if target.mesh==originals[target]:
				problems.append("Missing binding "+str(target.get_path()))
		problems.append_array(binder.warnings)
		print("Tier ",tier," bound ",binder.changes.size()," objects / ",binder.extras.size()," batches and decals")
		binder.rollback()
		for target: MeshInstance3D in originals:
			if target.mesh!=originals[target] or target.get_parent().get_child_count()!=1:
				problems.append("Rollback failed "+str(target.get_path()))
		binder.free()

func _run() -> void:
	var plan = JSON.parse_string(FileAccess.get_file_as_string(PLAN))
	if not plan is Dictionary or not plan.get("buildings") is Dictionary or plan.buildings.is_empty():
		printerr("Missing River Bend plan")
		get_tree().quit(1)
		return
	var recipe := _model(plan.buildings)
	var args := OS.get_cmdline_user_args()
	var verify := "--verify" in args
	var publish := "--publish" in args
	var dest := OUTPUT if verify else PREVIEW
	var compiler := Compiler.new()
	if problems.is_empty():
		var result := compiler.bake(self,recipe)
		problems.append_array(compiler.report.errors)
		problems.append_array(compiler.report.skipped)
		if not verify and problems.is_empty() and not Bundle.save(PREVIEW,result,compiler.report):
			problems.append("Failed to save preview")
	if problems.is_empty():
		if not Bundle.matches_manifest(dest):
			problems.append("Manifest mismatch for "+dest)
		else:
			var loaded := Bundle.read(dest)
			_check(loaded,recipe)
			if verify and problems.is_empty():
				if loaded.get_meta("dependencies")!=compiler.report.dependencies or loaded.get_meta("config")!=recipe:
					problems.append("Stale finish recipe or PEDS library")
				for path: String in loaded.get_meta("items"):
					if loaded.get_meta("items")[path].hash!=compiler.report.buildings[path].hash:
						problems.append("Geometry or placement changed at "+path)
			if problems.is_empty() and publish and not verify:
				if not Bundle.save(OUTPUT,loaded,compiler.report) or not Bundle.matches_manifest(OUTPUT):
					problems.append("Failed to publish")
				else:
					dest = OUTPUT
	if problems:
		printerr("Badlands PEDS errors ",problems)
	else:
		print("Validated ",dest," including both runtime tiers and rollback")
	get_tree().quit(0 if problems.is_empty() else 1)
