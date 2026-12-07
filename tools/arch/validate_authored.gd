extends Node
## Checks every component in the catalog, drop-in files included: the catalog's own rules,
## then each component built with its defaults (and at the ends of each numeric range) with
## its sockets and geometry inspected. Prints problems and exits non-zero on any.
## Run: godot --headless --path . res://tools/arch/validate_authored.tscn [-- <component id>]

func _ready() -> void:
	var only := ""
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		only = args[0]
	var bad := 0
	for e in ArchCatalog.check():
		print("catalog: ", e)
		bad += 1
	for id: String in ArchCatalog.ids():
		if only != "" and id != only:
			continue
		bad += _check(id)
	print("%d problems" % bad)
	get_tree().quit(1 if bad > 0 else 0)

func _check(id: String) -> int:
	var bad := 0
	var def := ArchCatalog.get_def(id)
	var variants: Array = [{}]
	for k: String in def.ranges:
		var r: Array = def.ranges[k]
		if r.size() == 2 and (def.params.get(k) is float or def.params.get(k) is int):
			variants.append({k: r[0]})
			variants.append({k: r[1]})
	for ov in variants:
		var part := ArchCatalog.make_part(id, ov, 3)
		if not part.is_valid():
			# A range end that another parameter makes impossible is the author's to see, not hidden.
			print("%s %s: %s" % [id, ov, "; ".join(part.errors)])
			bad += 1
			continue
		if part.sockets.is_empty():
			print("note: %s has no sockets and can only be placed freely" % id)
		for sid: String in part.sockets:
			var s := part.socket(sid)
			if not ArchRules.has_kind(s.kind):
				print("%s: socket %s has unknown kind %s" % [id, sid, s.kind])
				bad += 1
		if def.generator != "kit" and part.mesh().triangle_count() == 0:
			print("%s %s: no geometry" % [id, ov])
			bad += 1
	return bad
