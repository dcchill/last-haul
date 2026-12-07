@tool
class_name ArchBuilding
extends Node3D
## A saved block assembly (data/arch/buildings/*.json, written by the block editor) as a node
## you can drop into a scene. In the editor it rebuilds when `file` or an option changes, so
## the scene shows the same geometry the runtime will; at run time it builds once on ready.
## It goes through ArchAssembly and ArchBuilder, the same as everything else.

@export_file("*.json") var file := "":
	set(v):
		file = v
		_rebuild()
@export var chunk := 16.0:
	set(v):
		chunk = v
		_rebuild()
@export var detail_range := 40.0:
	set(v):
		detail_range = v
		_rebuild()
@export var collision := true:
	set(v):
		collision = v
		_rebuild()
## Issues from the last build ("" when it validated).
var report := ""
var _built: Node3D

func _ready() -> void:
	_rebuild()

func _rebuild() -> void:
	if not is_inside_tree():
		return
	if _built != null:
		remove_child(_built)
		_built.queue_free()
		_built = null
	report = ""
	if file == "" or not FileAccess.file_exists(file):
		return
	var asm := ArchAssembly.from_json(FileAccess.get_file_as_string(file))
	if asm == null:
		report = "not an assembly file"
		return
	var errs := asm.errors_only(asm.validate(false))
	if not errs.is_empty():
		report = "%d validation errors, first: %s" % [errs.size(), errs[0].msg]
	_built = ArchBuilder.build(asm, {"chunk": chunk, "detail_range": detail_range, "collision": collision})
	_built.name = "Built"
	add_child(_built)
