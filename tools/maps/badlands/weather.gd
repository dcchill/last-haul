extends Node3D
## Offline PEDS job for just the replaceable finish on surveyed buildings.
## Build and validate locally by default. Pass -- --publish to ship the pair
## or -- --verify to check the published version against current geometry.
const Cladding := preload("res://scripts/world/badlands/cladding.gd")
const Compiler := preload("res://addons/peds/compiler.gd")
const Bundle := preload("res://addons/peds/bundle.gd")
const Runtime := preload("res://addons/peds/runtime.gd")
const PLAN := "res://data/terrain/badlands_plan.json"
const OUTPUT := "res://addons/peds/published/badlands.res"
const PREVIEW := "res://temp/peds/badlands_cladding.res"
const HEALTH := ["Clinic","Field hospital","Triage","Evacuation ward","Dispensary","Ambulance bay"]
var originals := {}
var problems := []

func _ready() -> void:
	call_deferred("_run")

func _profile(unit: Array) -> Dictionary:
	var site := int(unit[0])
	var role := str(unit[1])
	var opt := {"usage":"commercial","condition":"neglected","faction":"neutral","exclude":[]}
	if role in HEALTH:
		opt.usage = "medical"
	elif Cladding.industrial(role):
		opt.usage = "industrial"
	elif role in Cladding.HOMES:
		opt.usage = "residential"
	elif site in [0,10,12]:
		opt.usage = "military"
	elif site==9 or role=="Testing lab":
		opt.usage = "research"
	match site:
		0:
			opt.faction = "jcc"
			opt.condition = "maintained"
		1,2,3,7,11,13:
			opt.condition = "abandoned"
		4,8:
			opt.condition = "derelict"
		9:
			opt.faction = "eidolon"
			opt.condition = "abandoned"
	# Even a decal must clear the entry reader, jamb plates and moving leaves.
	if unit[9]:
		var bay := role in ["Hangar","Maintenance"]
		var width := Cladding.gap(unit)+(5.64 if bay else 1.9)
		var height: float = unit[7]*.76+.46 if bay else (4.85 if unit[7]>=8 else 3.23)
		for side: float in [-1,1]:
			opt.exclude.append([-width*.5,-.12,side*unit[6]*.5-.6,width,height,1.2])
	return opt

func _doorways_clear(mesh: ArrayMesh, unit: Array) -> bool:
	if not unit[9]:
		return true
	var half := Cladding.gap(unit)*.5
	var wall := float(unit[6])*.5
	var high := 4.5 if unit[7]>=8 else 2.95
	if unit[1] in Cladding.HOMES:
		high = 2.16
	elif unit[1] in ["Hangar","Maintenance"]:
		high = unit[7]*.76
	for surface in mesh.get_surface_count():
		var points: PackedVector3Array = mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]
		for j in range(0,points.size(),3):
			var bounds := AABB(points[j],Vector3.ZERO).expand(points[j+1]).expand(points[j+2])
			if bounds.position.y>=high or bounds.position.x>=half or bounds.end.x<=-half:
				continue
			if bounds.position.z<=-wall or bounds.end.z>=wall:
				return false
	return true

func _model(units: Array, rooms: Array) -> Dictionary:
	var architecture := Node3D.new()
	architecture.name = "Architecture"
	add_child(architecture)
	var overrides := {}
	for i in units.size():
		var unit: Array = units[i]
		if not rooms[i].has("approach"):
			problems.append("The active plan omits facade "+str(i))
			continue
		var host := Node3D.new()
		host.name = "%03d %s" % [i,unit[1]]
		host.transform = Transform3D(Basis(Vector3.UP,-deg_to_rad(unit[8])),Vector3(unit[2],unit[3],unit[4]))
		architecture.add_child(host)
		Cladding.place(host,unit,i)
		if unit[1] in ["Control tower","Screening tent"]:
			continue
		var skin := host.get_node_or_null("Cladding/Skin") as MeshInstance3D
		if not skin or not skin.mesh:
			problems.append("Missing finish on "+str(host.name))
			continue
		var path := str(get_path_to(skin.get_parent()))
		if not _doorways_clear(skin.mesh,unit):
			problems.append("Finish intersects an entry at "+path)
		overrides[path] = _profile(unit)
		originals[skin] = skin.mesh
	return {"map":"badlands","select":"Architecture/*/Cladding","seed":2035,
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
	if not plan is Dictionary or not plan.get("units") is Array or plan.units.is_empty() \
			or not plan.get("rooms") is Array or plan.units.size()!=plan.rooms.size():
		printerr("Missing Badlands unit survey")
		get_tree().quit(1)
		return
	var recipe := _model(plan.units,plan.rooms)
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
