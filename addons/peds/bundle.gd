@tool
extends RefCounted
## Both the editor and CLI write the same self-contained resources and manifests.
const Placement = preload("placement.gd")
const Profiles = preload("profiles.gd")

static func validate(bundle: Resource) -> Array:
	var errors := []
	if not bundle or not bundle.has_meta("items") or bundle.get_meta("version",0)!=2:
		return ["Missing or incompatible PEDS bundle"]
	if not bundle.get_meta("items") is Dictionary or not bundle.has_meta("config") or not bundle.has_meta("dependencies"):
		return ["Incomplete metadata"]
	var items: Dictionary = bundle.get_meta("items")
	if items.is_empty():
		return ["Empty batch"]
	for path in items:
		if not path is String or not items[path] is Dictionary or not items[path].has_all(["surfaces","details","masks","weights","summary","salt","climate"]):
			return ["Invalid building record"]
		var item: Dictionary = items[path]
		if item.masks and (not bundle.has_meta("atlas") or item.get("offset",-1)<0 or item.offset+item.masks.size()>bundle.get_meta("atlas").get_height()):
			errors.append(path+" missing mask table")
		if item.surfaces.is_empty():
			errors.append(path+" empty shell")
		for surface in item.surfaces:
			var mesh: ArrayMesh = surface.mesh
			if not mesh or mesh.resource_path.begins_with("res://.godot/") or mesh.get_surface_count()!=surface.families.size():
				errors.append(path+" incomplete or cache-dependent mesh")
				continue
			for i in mesh.get_surface_count():
				var a := mesh.surface_get_arrays(i)
				var num: int = a[Mesh.ARRAY_VERTEX].size()
				if num<3 or num%3 or a[Mesh.ARRAY_NORMAL].size()!=num:
					errors.append(path+" invalid triangles")
				for k in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL]:
					for v in a[k]:
						if not v.is_finite():
							errors.append(path+" nonfinite vertex or normal")
							break
				for c in range(Mesh.ARRAY_CUSTOM0,Mesh.ARRAY_CUSTOM3+1):
					if a[c]==null or a[c].size()!=num*4:
						errors.append(path+" invalid packed channels")
						continue
					for f in a[c]:
						if not is_finite(f):
							errors.append(path+" nonfinite surface attribute")
							break
		for entry in item.details:
			if not entry.kind in Placement.SIZES or not entry.point.is_finite() or not entry.normal.is_normalized() or entry.variant<0 or entry.variant>2:
				errors.append(path+" invalid detail")
				continue
			var radius: float = Placement.SIZES[entry.kind][0]
			for m in item.masks:
				if m.kind==1 and m.box.grow(radius).has_point(entry.point):
					errors.append(path+" detail enters protection mask")
		for layer in Profiles.LAYERS:
			if not item.weights.has(layer) or not is_finite(item.weights[layer]) or item.weights[layer]<0 or item.weights[layer]>1:
				errors.append(path+" invalid layer "+layer)
	return errors

static func allowed(path: String) -> bool:
	return path.ends_with(".res") and path==path.simplify_path() and not "\\" in path and (path.begins_with("res://temp/peds/") or path.begins_with("res://addons/peds/published/") or path.begins_with("res://addons/peds/examples/"))

static func read(path: String) -> Resource:
	if not allowed(path) or not FileAccess.file_exists(path):
		return null
	return ResourceLoader.load(path,"",ResourceLoader.CACHE_MODE_IGNORE)

static func matches_manifest(path: String) -> bool:
	if not allowed(path) or not FileAccess.file_exists(path+".json") or not FileAccess.file_exists(path):
		return false
	var record = JSON.parse_string(FileAccess.get_file_as_string(path+".json"))
	return record is Dictionary and record.get("digest")==FileAccess.get_sha256(path)

static func disabled(path: String) -> String:
	return path.trim_suffix(".res")+".disabled.res"

static func toggle(path: String, enable: bool) -> bool:
	if not allowed(path):
		return false
	var src := disabled(path) if enable else path
	var dest := path if enable else disabled(path)
	var saved := read(src)
	if not saved or not saved.has_meta("items") or FileAccess.file_exists(dest) or not matches_manifest(src):
		return false
	if not FileAccess.file_exists(src+".json") or FileAccess.file_exists(dest+".json"):
		return false
	if DirAccess.rename_absolute(src,dest)!=OK:
		return false
	if DirAccess.rename_absolute(src+".json",dest+".json")!=OK:
		DirAccess.rename_absolute(dest,src)
		return false
	return true

static func save(path: String, bundle: Resource, report: Dictionary) -> bool:
	if not allowed(path):
		return false
	var old := read(path)
	if FileAccess.file_exists(path) and (not old or not old.has_meta("items")):
		return false
	if not old and (FileAccess.file_exists(path+".json") or FileAccess.file_exists(disabled(path))):
		return false
	if DirAccess.make_dir_recursive_absolute(path.get_base_dir())!=OK:
		return false
	var tmp := path.get_basename()+"."+str(Time.get_ticks_usec())+".writing.res"
	# Never serialize a link into the disposable analysis cache or a prior batch.
	for item in bundle.get_meta("items").values():
		for surface in item.surfaces:
			if not surface.mesh.resource_path.is_empty():
				surface.mesh = surface.mesh.duplicate()
	if bundle.has_meta("atlas") and not bundle.get_meta("atlas").resource_path.is_empty():
		bundle.set_meta("atlas",ImageTexture.create_from_image(bundle.get_meta("atlas").get_image()))
	if ResourceSaver.save(bundle,tmp,ResourceSaver.FLAG_COMPRESS)!=OK:
		return false
	var loaded := read(tmp)
	var errors := validate(loaded)
	if errors:
		printerr("PEDS validation ",errors)
		return false
	report.errors = []
	report.buildings = {}
	for key in loaded.get_meta("items"):
		report.buildings[key] = loaded.get_meta("items")[key].summary
	report.config = loaded.get_meta("config")
	report.dependencies = loaded.get_meta("dependencies")
	report.version = loaded.get_meta("version")
	report.digest = FileAccess.get_sha256(tmp)
	var file := FileAccess.open(tmp+".json",FileAccess.WRITE)
	if not file:
		return false
	file.store_string(JSON.stringify(report,"  ")+"\n")
	file.flush()
	if file.get_error()!=OK:
		return false
	file.close()
	# Publish the validated pair together. Restore the previous pair on I/O
	# failure, including when the editor has the old manifest open.
	var backup := tmp+".previous"
	if old:
		if not matches_manifest(path) or DirAccess.rename_absolute(path,backup)!=OK:
			return false
		if DirAccess.rename_absolute(path+".json",backup+".json")!=OK:
			DirAccess.rename_absolute(backup,path)
			return false
	var installed := DirAccess.rename_absolute(tmp,path)==OK
	if not installed or DirAccess.rename_absolute(tmp+".json",path+".json")!=OK:
		if installed:
			DirAccess.rename_absolute(path,tmp)
		if old:
			DirAccess.rename_absolute(backup,path)
			DirAccess.rename_absolute(backup+".json",path+".json")
		return false
	if old:
		DirAccess.remove_absolute(backup)
		DirAccess.remove_absolute(backup+".json")
	return true
