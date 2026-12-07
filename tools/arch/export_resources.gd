extends Node
## Writes one ArchComponent .tres per catalog entry to res://data/arch/components/, so the
## definitions can be opened and edited in the Godot inspector.
##   godot --headless --path . res://tools/arch/export_resources.tscn
## tests/test_arch.gd fails when these drift from data/arch/catalog.json.

const OUT := "res://data/arch/components/"

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var n := 0
	for id: String in ArchCatalog.ids():
		if ArchCatalog.authored_ids().has(id):
			continue
		var err := ResourceSaver.save(ArchCatalog.get_def(id), OUT + id + ".tres")
		if err != OK:
			printerr("cannot save ", id, " (", err, ")")
		n += 1
	print("exported %d components to %s" % [n, OUT])
	get_tree().quit()
