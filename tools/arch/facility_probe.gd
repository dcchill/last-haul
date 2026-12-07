extends Node
## Builds the production facility headlessly and prints what the engine thinks of it.
##   godot --headless --path . res://tools/arch/facility_probe.tscn

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	var f := ArchFacility.new()
	var asm := f.build(11)
	print("built in %d ms: %d placements, %d connections" % [Time.get_ticks_msec() - t0, asm.placements.size(), asm.connections.size()])
	for e in f.errors:
		print("BUILD ERROR ", e)
	var t1 := Time.get_ticks_msec()
	var issues := asm.validate()
	print("validated in %d ms" % (Time.get_ticks_msec() - t1))
	var counts := {}
	var shown := 0
	for i in issues:
		var k: String = i.severity + ":" + i.code
		counts[k] = counts.get(k, 0) + 1
		if i.severity == "error" and shown < 40:
			print("  ", i.msg)
			shown += 1
	print(counts)
	print("info ", f.info)
	var t2 := Time.get_ticks_msec()
	var root := ArchBuilder.build(asm)
	print("nodes built in %d ms, stats %s, top-level %d" % [Time.get_ticks_msec() - t2, root.get_meta("stats"), root.get_child_count()])
	var ids := {}
	for pl in asm.placements:
		ids[pl.part.def.id] = ids.get(pl.part.def.id, 0) + 1
	print("distinct components used: ", ids.size())
	get_tree().quit()
