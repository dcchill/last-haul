extends Node
## Redraws the outside of the camp buildings without touching anything else on the map:
##   godot --headless --path . res://tools/maps/everglades/exterior_build.tscn -- [--only=a,b] [--check]
##
## For each building with an entry in exterior_specs.gd it computes the shell from specs.gd,
## compares every collision box with the saved building scene and stops if one differs, then
## writes meshes/<name>_mesh.res in place and exteriors/<name>.tscn, and adds that scene to
## the building as its "Exterior" child. --check compares and writes nothing.
##
## The full build.tscn is not safe to run for this: it overwrites the grown terrain, the
## markers and the map scene.

const Gen := preload("res://tools/maps/everglades/gen.gd")
const Specs := preload("res://tools/maps/everglades/specs.gd")
const Exteriors := preload("res://tools/maps/everglades/exterior_specs.gd")
const Shells := preload("res://tools/maps/everglades/camp.gd")
const OUT := Gen.ROOT + "exteriors/"

func _ready() -> void:
	var only := PackedStringArray()
	var check := false
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=").split(",")
		check = check or arg == "--check"
	DirAccess.make_dir_recursive_absolute(OUT + "meshes")
	var bad := 0
	for key: String in Exteriors.EXTERIORS:
		if not only.is_empty() and not key in only:
			continue
		if not _build(key, check):
			bad += 1
	print("EXTERIORS done, %d stopped" % bad)
	get_tree().quit(1 if bad > 0 else 0)

func _build(key: String, check: bool) -> bool:
	var spec: Dictionary = Specs.BUILDINGS[key].duplicate(true)
	spec["exterior"] = Exteriors.EXTERIORS[key]
	var b := Shells.new()
	b.outline(key, spec)
	var scene_path := Gen.ROOT + "buildings/%s.tscn" % key
	var saved := (load(scene_path) as PackedScene).instantiate(PackedScene.GEN_EDIT_STATE_DISABLED)
	var problems := _compare(b.shell.boxes, saved)
	saved.free()
	b.root.free()
	for w: String in b.warnings:
		print("  ", w)
	if not problems.is_empty():
		push_error("%s: the saved collision differs from the generator's, nothing written" % key)
		for p: String in problems.slice(0, 12):
			print("  ", p)
		b.kit = null
		return false
	if check:
		b.kit = null
		print("%s: collision matches" % key)
		return true
	b.shell.bake(Gen.ROOT + "meshes/%s_mesh.res" % key, b.rename())
	b.kit.save(OUT + key + ".tscn", OUT + "meshes/")
	_attach(scene_path, OUT + key + ".tscn")
	print("%s: shell %d triangles, %d near parts" % [key, _triangles(b.shell), b.kit.near.size()])
	b.kit = null
	return true

func _triangles(shell: RefCounted) -> int:
	var n: int = shell.mk.vertex_count()
	for s: RefCounted in shell.skins:
		for key: String in s.surfaces:
			n += s.surfaces[key].i.size()
	return n / 3

## Every box the generator would block with against the ones in the scene.
func _compare(boxes: Dictionary, scene: Node) -> Array:
	var out := []
	for preset: String in boxes:
		var body := scene.get_node_or_null("Body_" + preset)
		if body == null:
			out.append("no Body_%s in the scene" % preset)
			continue
		var want: Array = boxes[preset]
		if body.get_child_count() != want.size():
			out.append("Body_%s: %d saved, %d computed" % [preset, body.get_child_count(), want.size()])
			continue
		for i in want.size():
			var cs := body.get_child(i) as CollisionShape3D
			var t: Transform3D = want[i][0]
			var size: Vector3 = want[i][1]
			if cs.transform.origin.distance_to(t.origin) > 0.002 or ((cs.shape as BoxShape3D).size - size).length() > 0.002 or (cs.transform.basis.x - t.basis.x).length() + (cs.transform.basis.y - t.basis.y).length() > 0.002:
				out.append("Body_%s/Box%d: saved %s %s, computed %s %s" % [preset, i, cs.transform.origin, (cs.shape as BoxShape3D).size, t.origin, size])
	for body in scene.find_children("Body_*", "StaticBody3D", false, false):
		if not boxes.has(String(body.name).trim_prefix("Body_")):
			out.append("%s is in the scene but not computed" % body.name)
	return out

## Adds the Exterior scene to a building scene as text, so nothing else in the file moves.
## The old flat sign lettering goes, since the new board carries cut letters.
func _attach(scene_path: String, exterior: String) -> void:
	var text := FileAccess.get_file_as_string(scene_path).replace("\r\n", "\n")
	var before := text
	if not exterior in text:
		var at := text.rfind("\n[ext_resource ")
		var eol := text.find("\n", at + 1)
		text = text.insert(eol, "\n[ext_resource type=\"PackedScene\" path=\"%s\" id=\"exterior\"]" % exterior)
		text = text.rstrip("\n") + "\n\n[node name=\"Exterior\" parent=\".\" instance=ExtResource(\"exterior\")]\n"
	var sign_at := text.find("[node name=\"RoofSign\"")
	if sign_at >= 0:
		text = text.erase(sign_at, text.find("\n[", sign_at) + 1 - sign_at)
	# The Exterior scene casts the building's shadow from plain blocks.
	var mesh_at := text.find("[node name=\"Mesh\" type=\"MeshInstance3D\" parent=\".\"")
	var mesh_end := text.find("\n\n", mesh_at)
	if mesh_at >= 0 and not "cast_shadow" in text.substr(mesh_at, mesh_end - mesh_at):
		text = text.insert(text.find("\n", mesh_at) + 1, "cast_shadow = 0\n")
	if text != before:
		var f := FileAccess.open(scene_path, FileAccess.WRITE)
		f.store_string(text)
