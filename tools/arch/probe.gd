extends Node
## Builds the demonstration building headlessly and prints what the engine thinks of it.
##   godot --headless --path . res://tools/arch/probe.tscn

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	var demo := ArchDemo.new()
	var asm := demo.build(7)
	print("built in %d ms, %d placements, %d connections" % [Time.get_ticks_msec() - t0, asm.placements.size(), asm.connections.size()])
	for e in demo.errors:
		print("BUILD ERROR ", e)
	var t1 := Time.get_ticks_msec()
	var issues := asm.validate()
	print("validated in %d ms" % (Time.get_ticks_msec() - t1))
	var counts := {}
	for i in issues:
		counts[i.severity + ":" + i.code] = counts.get(i.severity + ":" + i.code, 0) + 1
		if i.severity == "error":
			print("  ", i.msg)
	print(counts)
	var root := ArchBuilder.build(asm)
	print("stats ", root.get_meta("stats"), " top-level nodes ", root.get_child_count())
	var lengths := {}
	for pl in asm.placements:
		if pl.part.def.generator == "wall":
			lengths[snappedf(pl.part.params.length, 0.1)] = true
	print("distinct wall lengths ", lengths.size(), " creation ", asm.count_by_creation())
	get_tree().quit()
