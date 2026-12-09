class_name BuildDev
extends RefCounted
## Developer commands for the bunker construction system. Reached only through the dev console,
## which exists in debug builds only; nothing here is called by gameplay. Every command goes
## through BuildService, so the same rules and saves apply.

const MATERIALS := ["mat_lumber", "mat_scrap_metal", "mat_hardware", "mat_fabric", "mat_paint", "mat_cement", "mat_panel"]
const USAGE := "bunker materials [n] | recipes | furniture <id> [n] | room <id> | complete | inspect | storage | validate | reset confirm"

## The live service of the open bunker, or a fresh one on the profile when none is open.
static func service() -> BuildService:
	var cur: Node = Game.main.current if Game.main != null else null
	if cur != null and cur.get("build_service") is BuildService:
		return cur.get("build_service")
	return BuildService.new(Profile)

static func run(args: PackedStringArray) -> String:
	if args.is_empty():
		return USAGE
	var svc := service()
	var rest := args.slice(1)
	match args[0]:
		"materials": return _materials(svc, rest)
		"recipes": return _recipes(svc)
		"furniture": return _furniture(svc, rest)
		"room": return _room(svc, rest)
		"complete": return complete_all(svc)
		"inspect": return inspect(svc)
		"storage": return storage(svc)
		"validate": return validate(svc)
		"reset": return _reset(svc, rest)
	return USAGE

static func _materials(svc: BuildService, args: PackedStringArray) -> String:
	var n := int(args[0]) if not args.is_empty() and args[0].is_valid_int() else 20
	n = clampi(n, 1, 999)
	for id in MATERIALS:
		var left := n
		while left > 0:
			var s := ItemStack.create(id, left)
			left -= s.count
			if not Profile.stash.add_auto(s):
				return "The stash is full."
	svc._commit("dev")
	return "Added %d of each construction material to the stash." % n

static func _recipes(svc: BuildService) -> String:
	var n := 0
	for id in BuildDefs.buildable_ids():
		var lock := BuildDefs.recipe_lock(BuildDefs.buildable(id))
		if lock != "" and not svc.st().recipe_unlocked(lock):
			svc.unlock_recipe(lock, "dev")
			n += 1
	return "Unlocked %d recipe(s)." % n

static func _furniture(svc: BuildService, args: PackedStringArray) -> String:
	if args.is_empty() or not BuildDefs.has_buildable(args[0]):
		return "furniture <id> [n]. Ids: " + ", ".join(PackedStringArray(BuildDefs.buildable_ids()))
	var n := clampi(int(args[1]) if args.size() > 1 and args[1].is_valid_int() else 1, 1, 50)
	var r := svc.grant_owned(args[0], n)
	return "Granted %d packed %s." % [n, args[0]] if r.ok else String(r.reason)

static func _room(svc: BuildService, args: PackedStringArray) -> String:
	if args.is_empty():
		return "room <id>. Ids: " + ", ".join(PackedStringArray(BuildDefs.room_ids()))
	var r := svc.unlock_room(args[0], true)
	return "Unlocked %s." % args[0] if r.ok else String(r.reason)

## Finishes every running timer now. Jobs still need to be finalized by hand.
static func complete_all(svc: BuildService) -> String:
	var n := 0
	var t := svc.now() - 1.0
	for iid in svc.st().instances:
		var inst: Dictionary = svc.st().instances[iid]
		if inst.phase == "under_construction":
			inst.done = t
			n += 1
		if not (inst.upgrade as Dictionary).is_empty():
			inst.upgrade.done = t
			n += 1
	for jid in svc.st().surface_jobs:
		svc.st().surface_jobs[jid].done = t
		n += 1
	svc.tick()
	return "Completed %d timer(s). Finalize them in the bunker." % n

static func inspect(svc: BuildService) -> String:
	var lines: Array = ["%d piece(s), %d container(s), %d recipe(s), rooms: %s" % [svc.st().instances.size(), svc.st().containers.size(),
		svc.st().recipes.size(), ", ".join(PackedStringArray(svc.st().rooms.keys()))]]
	for iid in svc.st().instances:
		var i: Dictionary = svc.st().instances[iid]
		lines.append("%s  %s/%s  %s  at %s  parent=%s  container=%s  upgrade=%s" % [iid, i.def, i.variant, i.phase,
			str(i.pos), i.parent if i.parent != "" else "-", i.container if i.container != "" else "-", "yes" if not (i.upgrade as Dictionary).is_empty() else "no"])
	for sid in svc.st().finishes:
		lines.append("surface %s: %s" % [sid, str(svc.st().finishes[sid])])
	return "\n".join(PackedStringArray(lines))

static func storage(svc: BuildService) -> String:
	var lines: Array = []
	for s in svc.inv.sources():
		lines.append("%s: %d stack(s)" % [s.label, (s.grid as InvGrid).entries.size()])
	var totals := svc.inv.totals()
	for id in totals:
		lines.append("  %s x%d" % [id, int(totals[id])])
	return "\n".join(PackedStringArray(lines))

static func validate(svc: BuildService) -> String:
	var errors := BuildDefs.validate()
	errors.append_array(svc.audit())
	return "All definitions and saved state are consistent." if errors.is_empty() else "\n".join(PackedStringArray(errors))

static func _reset(svc: BuildService, args: PackedStringArray) -> String:
	if args.is_empty() or args[0] != "confirm":
		return "This deletes every piece, container (with its contents), recipe and finish. Run 'bunker reset confirm' to proceed."
	Profile.bunker = BuildState.new()
	svc._commit("reset")
	if Game.main != null and Game.main.current != null and Game.main.current.get("build_world") is BuildWorld:
		(Game.main.current.get("build_world") as BuildWorld).sync()
	return "Bunker construction state cleared."
