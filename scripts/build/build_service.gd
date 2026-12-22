class_name BuildService
extends RefCounted
## Every change to the bunker's furniture goes through here: placing, finishing, cancelling,
## relocating, dismantling, upgrading, interior finishes, recipes and rooms. Each operation
## validates, plans its item movements, applies them and saves once, so a refused operation
## changes nothing and the save never holds half of one. Operations return
## {"ok": bool, "reason": String, ...}. Time comes from now_fn so tests can move it.
##
## Construction progress is a pair of timestamps on the instance, not a Timer, so it keeps
## running while the bunker scene is unloaded, during raids and while the game is closed.

signal changed(kind: String, id: String)
signal job_ready(id: String)

const KEEP := "\u0001keep"
const RECENT_LIMIT := 32

var profile: Object
var inv: BuildInventory
## Callable(obb, y0, y1, shrink) -> String. Set by the bunker scene so placement also respects its architecture.
var arch_check: Callable
var now_fn: Callable
var autosave := true
var _recent: Array = []

func _init(p: Object) -> void:
	profile = p
	inv = BuildInventory.new(p)

func st() -> BuildState:
	return profile.bunker

func now() -> float:
	return now_fn.call() if now_fn.is_valid() else Time.get_unix_time_from_system()

static func fail(reason: String, code := "") -> Dictionary:
	return {"ok": false, "reason": reason, "code": code}

static func ok(extra := {}) -> Dictionary:
	var r := {"ok": true, "reason": ""}
	r.merge(extra)
	return r

func _commit(kind: String, id := "") -> void:
	if autosave:
		profile.save()
	changed.emit(kind, id)

func evaluate(req: Dictionary) -> Dictionary:
	return BuildValidator.evaluate(req, {"state": st(), "arch_check": arch_check})

# ------------------------------------------------------------------ recipes and catalog

func recipe_unlocked(def: Dictionary) -> bool:
	var lock := BuildDefs.recipe_lock(def)
	return lock == "" or st().recipe_unlocked(lock)

func unlock_recipe(recipe_id: String, source := "unknown") -> Dictionary:
	if recipe_id == "":
		return fail("No recipe given.")
	if st().recipe_unlocked(recipe_id):
		return ok({"already": true})
	st().recipes[recipe_id] = {"source": source, "at": now()}
	_commit("recipe", recipe_id)
	return ok()

## Reads a blueprint from accessible storage: the paper is consumed and the recipe is kept for good.
func study_blueprint(item_id: String) -> Dictionary:
	var d := ItemDB.get_def(item_id)
	if not d.has("blueprint"):
		return fail("That is not a blueprint.")
	var recipe: String = d.blueprint.recipe
	var lock := String(BuildDefs.buildable(recipe).get("recipe", {}).get("blueprint", ""))
	if lock != item_id:
		return fail("That blueprint matches nothing you can build.")
	if st().recipe_unlocked(item_id):
		return fail("You already know this recipe.")
	var plan := inv.plan_take({item_id: 1})
	if not plan.ok:
		return fail("You do not have that blueprint.")
	inv.apply_take(plan)
	st().recipes[item_id] = {"source": "blueprint", "at": now()}
	_commit("recipe", item_id)
	return ok()

## "" when the progression requirement is met, otherwise what is missing.
func progress_lock(def: Dictionary) -> String:
	var req: Dictionary = def.get("requires", {})
	if req.has("extracts") and int(profile.stats.get("extracts", 0)) < int(req.extracts):
		return "Complete %d successful extraction%s first." % [int(req.extracts), "" if int(req.extracts) == 1 else "s"]
	if req.has("discovery") and not profile.has_discovery(String(req.discovery)):
		return "Needs a discovery you have not made yet."
	return ""

## What the catalog shows for one buildable: status, costs, what you have and what is missing.
func catalog_status(def_id: String, variant := "") -> Dictionary:
	var def := BuildDefs.buildable(def_id)
	if def.is_empty():
		return {"status": "missing", "message": "Not defined."}
	var v := variant if variant != "" else BuildDefs.default_variant(def)
	var cost := BuildDefs.cost(def, v)
	var owned := int(st().owned.get(def_id, 0))
	var r := {"status": "ready", "message": "", "cost": cost, "have": inv.counts(cost.keys()), "missing": {}, "owned": owned,
		"duration": float(def.get("duration", 0.0)), "method": def.method}
	if def.method == "upgrade_only":
		r.status = "upgrade_only"
		r.message = "Built by improving another piece of furniture."
		return r
	if owned > 0:
		r.status = "owned"
		r.message = "%d packed and ready to place." % owned
		return r
	if def.method == "purchase_only":
		r.status = "purchase_only"
		r.message = "Sold by %s." % Trading.SHOPS.get(String(def.trader.shop), "a trader")
		return r
	var lock := BuildDefs.recipe_lock(def)
	if lock != "" and not st().recipe_unlocked(lock):
		r.status = "locked_blueprint"
		r.message = "Needs a blueprint: %s." % ItemDB.display_name(lock)
		return r
	var why := progress_lock(def)
	if why != "":
		r.status = "locked_progress"
		r.message = why
		return r
	var plan := inv.plan_take(cost)
	if not plan.ok:
		r.status = "missing_materials"
		r.missing = plan.missing
		var bits := []
		for id in plan.missing:
			bits.append("%d more %s" % [int(plan.missing[id]), ItemDB.display_name(id)])
		r.message = "Needs " + ", ".join(PackedStringArray(bits)) + "."
	return r

# ------------------------------------------------------------------ placing

## Confirms a placement. req: {def, variant, room, pos: Vector3, yaw, parent, from_owned, request_id}.
func place(req: Dictionary) -> Dictionary:
	var def_id := String(req.get("def", ""))
	var def := BuildDefs.buildable(def_id)
	if def.is_empty():
		return fail("That furniture is not defined.", "no_definition")
	var rid := String(req.get("request_id", ""))
	if rid != "" and rid in _recent:
		return fail("That was already confirmed.", "duplicate_request")
	var from_owned := bool(req.get("from_owned", false))
	var variant := String(req.get("variant", ""))
	if variant == "":
		variant = BuildDefs.default_variant(def)
	if not BuildDefs.variants(def).has(variant):
		return fail("That finish does not exist for this piece.", "bad_variant")
	if def.method == "upgrade_only":
		return fail("This is built by improving another piece of furniture.", "upgrade_only")
	if from_owned:
		if int(st().owned.get(def_id, 0)) <= 0:
			return fail("You have none of those to place.", "not_owned")
	else:
		if def.method == "purchase_only":
			return fail("Buy this from the trader.", "purchase_only")
		if not recipe_unlocked(def):
			return fail("You have not learned this recipe.", "locked_recipe")
		var why := progress_lock(def)
		if why != "":
			return fail(why, "locked_progress")
	var pos: Vector3 = req.pos
	var yaw := float(req.get("yaw", 0.0))
	var parent := String(req.get("parent", ""))
	var ev := evaluate({"def": def_id, "room": req.room, "pos": pos, "yaw": yaw, "parent": parent})
	if not ev.ok:
		return fail(ev.reasons[0], ev.codes[0])
	for iid in st().instances:
		var o: Dictionary = st().instances[iid]
		if o.def == def_id and st().world_pos(o).distance_to(pos) < 0.005 and absf(angle_difference(float(o.yaw), yaw)) < 0.01:
			return fail("There is already one exactly there.", "duplicate_pose")
	var cost := {}
	var plan := {}
	if not from_owned:
		cost = BuildDefs.cost(def, variant)
		plan = inv.plan_take(cost)
		if not plan.ok:
			return fail(catalog_status(def_id, variant).message, "missing_materials")
	# Commit: consume, then record. Nothing below can fail.
	var consumed: Array = []
	var t := now()
	if from_owned:
		st().owned[def_id] = int(st().owned[def_id]) - 1
		if int(st().owned[def_id]) <= 0:
			st().owned.erase(def_id)
	else:
		consumed = inv.apply_take(plan)
	var iid := st().new_id("inst")
	var inst := {
		"id": iid, "def": def_id, "variant": variant, "room": String(req.room), "pos": BuildState.vec(pos), "yaw": snappedf(yaw, 0.0001),
		"parent": parent, "lpos": [0.0, 0.0, 0.0], "lyaw": 0.0,
		"phase": "completed" if from_owned else "under_construction",
		"start": t, "done": t + float(def.get("duration", 0.0)), "duration": float(def.get("duration", 0.0)),
		"consumed": consumed, "history": [], "upgrade": {}, "data": {}, "container": "",
		"provenance": {"method": "purchased" if from_owned else "constructed", "recipe": def_id, "origin_def": def_id},
	}
	st().instances[iid] = inst
	_relink(iid)
	if from_owned:
		_make_container(inst)
	if rid != "":
		_recent.append(rid)
		if _recent.size() > RECENT_LIMIT:
			_recent.pop_front()
	_commit("place", iid)
	return ok({"id": iid})

## Recomputes an instance's parent-relative transform from its world transform.
func _relink(iid: String) -> void:
	var inst: Dictionary = st().instances[iid]
	if inst.parent == "" or not st().instances.has(inst.parent):
		inst.lpos = [0.0, 0.0, 0.0]
		inst.lyaw = 0.0
		return
	var par: Dictionary = st().instances[inst.parent]
	var d := st().world_pos(inst) - st().world_pos(par)
	var l := Basis(Vector3.UP, -float(par.yaw)) * d
	inst.lpos = BuildState.vec(l)
	inst.lyaw = snappedf(float(inst.yaw) - float(par.yaw), 0.0001)

func _make_container(inst: Dictionary) -> void:
	if inst.container != "" or not BuildDefs.is_storage(BuildDefs.buildable(inst.def)):
		return
	var cid := st().new_id("cont")
	st().containers[cid] = BuildState.make_grid(inst.def)
	inst.container = cid

# ------------------------------------------------------------------ time

## Seconds of progress for a timed record, as {"frac", "remaining", "ready"}.
func progress(rec: Dictionary, at := -1.0) -> Dictionary:
	var t := at if at >= 0.0 else now()
	var dur := maxf(0.001, float(rec.duration))
	var rem := maxf(0.0, float(rec.done) - t)
	return {"frac": clampf(1.0 - rem / dur, 0.0, 1.0), "remaining": rem, "ready": t >= float(rec.done)}

## A clock set back would leave more time to wait than the job lasts. Never wait longer than the job.
func _clamp_clock(rec: Dictionary, t: float) -> bool:
	if float(rec.done) - t > float(rec.duration) + 1.0:
		rec.start = t
		rec.done = t + float(rec.duration)
		return true
	return false

## Moves finished timers to READY_TO_FINALIZE. Never finalizes anything. Returns the ids that became ready.
func tick(at := -1.0) -> Array:
	var t := at if at >= 0.0 else now()
	var became: Array = []
	var dirty := false
	for iid in st().instances:
		var inst: Dictionary = st().instances[iid]
		if inst.phase == "under_construction":
			dirty = _clamp_clock(inst, t) or dirty
			if t >= float(inst.done):
				inst.phase = "ready_to_finalize"
				became.append(iid)
		elif inst.phase == "completed" and not (inst.upgrade as Dictionary).is_empty() and inst.upgrade.get("state", "") == "building":
			dirty = _clamp_clock(inst.upgrade, t) or dirty
			if t >= float(inst.upgrade.done):
				inst.upgrade.state = "ready"
				became.append(iid)
	for jid in st().surface_jobs:
		var j: Dictionary = st().surface_jobs[jid]
		if j.phase == "building":
			dirty = _clamp_clock(j, t) or dirty
			if t >= float(j.done):
				j.phase = "ready"
				became.append(jid)
	st().last_seen = t
	if not became.is_empty() or dirty:
		_commit("tick")
		for id in became:
			job_ready.emit(id)
	return became

# ------------------------------------------------------------------ finishing and cancelling

## Charge only once, after the final spatial check. The tool remains in inventory.
func _commission(def: Dictionary) -> String:
	var price := int(def.get("commission", 0))
	if price == 0:
		return ""
	if inv.count("tool_vehicle") < 1:
		return "Bring a mechanic's tool roll from Materials."
	if not profile.spend(price):
		return "Need %d scrip for installation." % price
	return ""

## Finishes a construction ghost that has run its timer. Blockers are bodies
## that must not end up inside solid furniture, normally the player.
func finalize(iid: String, blockers: Array = []) -> Dictionary:
	if not st().instances.has(iid):
		return fail("That is not there any more.", "missing")
	var inst: Dictionary = st().instances[iid]
	if inst.phase == "completed":
		return ok({"already": true})
	if inst.phase == "under_construction":
		var r := int(ceil(progress(inst).remaining))
		return fail("Still being built, about %s left." % BuildDefs.duration_text(r), "not_ready")
	if inst.phase != "ready_to_finalize":
		return fail("That cannot be finalized.", "bad_phase")
	var def := BuildDefs.buildable(inst.def)
	if def.is_empty():
		return fail("This furniture's definition is missing, so it cannot be finished.", "no_definition")
	var ev := evaluate({"id": iid, "def": inst.def, "room": inst.room, "pos": st().world_pos(inst), "yaw": float(inst.yaw), "parent": inst.parent, "ignore": [iid]})
	if not ev.ok:
		return fail("It cannot be finished here: " + String(ev.reasons[0]), ev.codes[0])
	if _blocked_by(inst, def, blockers):
		return fail("Something is standing where it would go. Step out of the way.", "occupied")
	var missing := _commission(def)
	if missing != "":
		return fail(missing)
	inst.phase = "completed"
	_make_container(inst)
	_commit("finalize", iid)
	return ok()

func _blocked_by(inst: Dictionary, def: Dictionary, blockers: Array) -> bool:
	var p := BuildDefs.placement(def)
	if not bool(p.get("solid", p.category == "functional")):
		return false
	var me := BuildValidator.pose(def, st().world_pos(inst), float(inst.yaw))
	for b in blockers:
		var o := BuildGeo.obb(Vector2(b.pos.x, b.pos.z), Vector2(float(b.radius) * 2.0, float(b.radius) * 2.0), 0.0)
		if BuildGeo.y_overlap(me.y0, me.y1, b.pos.y, b.pos.y + float(b.height)) and BuildGeo.penetration(me.obb, o) > 0.0:
			return true
	return false

## Cancels unfinished construction (including a finished timer not yet finalized) with a full refund.
func cancel(iid: String) -> Dictionary:
	if not st().instances.has(iid):
		return fail("That is not there any more.", "missing")
	var inst: Dictionary = st().instances[iid]
	if inst.phase not in ["under_construction", "ready_to_finalize"]:
		return fail("That is already built. Dismantle it instead.", "bad_phase")
	var refund := _refund_records(inst, false)
	var plan := inv.plan_deposit(refund)
	if not plan.ok:
		return fail("There is no room to take the materials back.", "no_room")
	inv.apply_deposit(refund)
	st().instances.erase(iid)
	_commit("cancel", iid)
	return ok()

## The item records to return for an instance. Constructed furniture returns exactly what it consumed.
func _refund_records(inst: Dictionary, include_upgrades := true) -> Array:
	var out: Array = []
	for c in inst.consumed:
		out.append(c)
	if include_upgrades:
		for h in inst.history:
			for c in h.get("consumed", []):
				out.append(c)
	return out

# ------------------------------------------------------------------ relocation

## Checks moving a completed piece with everything it supports, without changing anything.
## {"ok", "reason", "code", "plan": [{id, def, pos, yaw, parent, completed}], "room"}.
func plan_relocation(iid: String, pos: Vector3, yaw: float, new_parent: String = KEEP, room := "") -> Dictionary:
	if not st().instances.has(iid):
		return fail("That is not there any more.", "missing")
	var root: Dictionary = st().instances[iid]
	if root.phase != "completed":
		return fail("Only finished furniture can be moved.", "bad_phase")
	var parent := String(root.parent) if new_parent == KEEP else new_parent
	var group := st().subtree(iid)
	for gid in group:
		var g: Dictionary = st().instances[gid]
		if not (g.upgrade as Dictionary).is_empty():
			return fail("Finish or cancel the upgrade before moving it.", "upgrading")
		if g.phase != "completed":
			return fail("Something on it is still under construction.", "bad_phase")
	if parent != "" and parent in group:
		return fail("That would make furniture support itself.", "cycle")
	var room_id := room if room != "" else String(root.room)
	var root_pos := st().world_pos(root)
	var d_yaw := yaw - float(root.yaw)
	var basis := Basis(Vector3.UP, d_yaw)
	var plan: Array = []
	for gid in group:
		var g: Dictionary = st().instances[gid]
		var np := pos
		var ny := yaw
		if gid != iid:
			np = pos + basis * (st().world_pos(g) - root_pos)
			ny = float(g.yaw) + d_yaw
		plan.append({"id": gid, "def": g.def, "pos": np, "yaw": ny, "parent": parent if gid == iid else g.parent, "completed": true})
	for m in plan:
		var ev := evaluate({"id": m.id, "def": m.def, "room": room_id, "pos": m.pos, "yaw": m.yaw, "parent": m.parent, "ignore": group, "extra": plan})
		if not ev.ok:
			var def := BuildDefs.buildable(m.def)
			var who := "" if m.id == iid else "%s: " % String(def.get("name", m.def))
			var r := fail(who + String(ev.reasons[0]), ev.codes[0])
			r["plan"] = plan
			return r
	return ok({"plan": plan, "room": room_id})

## Moves a completed piece, with everything it supports, in one step. `new_parent` is KEEP to
## leave support as it is. Either every member lands validly or nothing moves.
func relocate(iid: String, pos: Vector3, yaw: float, new_parent: String = KEEP, room := "") -> Dictionary:
	var p := plan_relocation(iid, pos, yaw, new_parent, room)
	if not p.ok:
		return p
	var room_id: String = p.room
	for m in p.plan:
		var g: Dictionary = st().instances[m.id]
		g.pos = BuildState.vec(m.pos)
		g.yaw = snappedf(m.yaw, 0.0001)
		g.room = room_id
		g.parent = m.parent
	for m in p.plan:
		_relink(m.id)
	_commit("relocate", iid)
	return ok({"moved": p.plan.size()})

# ------------------------------------------------------------------ dismantling

## What blocks dismantling a completed piece, as readable lines. Empty when nothing does.
func dismantle_blockers(iid: String) -> Array:
	var out: Array = []
	if not st().displays.get(iid, {}).is_empty():
		out.append("return the displayed items to the stash")
	for cid in st().children_of(iid):
		var c: Dictionary = st().instances[cid]
		out.append("%s is resting on it" % String(BuildDefs.buildable(c.def).get("name", c.def)))
	var inst: Dictionary = st().instances.get(iid, {})
	if not inst.is_empty() and not (inst.upgrade as Dictionary).is_empty():
		out.append("an upgrade is in progress")
	return out

## Takes completed furniture apart. Constructed pieces return their recorded materials and
## any upgrade materials; purchased pieces return to the owned list. Stored items are moved to
## other storage. If any of it cannot be delivered, nothing changes.
func dismantle(iid: String) -> Dictionary:
	if not st().instances.has(iid):
		return fail("That is not there any more.", "missing")
	var inst: Dictionary = st().instances[iid]
	if inst.phase != "completed":
		return fail("Cancel the construction instead.", "bad_phase")
	var blockers := dismantle_blockers(iid)
	if not blockers.is_empty():
		return fail("Clear it first: " + "; ".join(PackedStringArray(blockers)) + ".", "blocked")
	var purchased := String(inst.provenance.get("method", "")) == "purchased"
	var items: Array = []
	for c in inst.consumed:
		items.append(c)
	for h in inst.history:
		for c in h.get("consumed", []):
			items.append(c)
	var grid := st().container_of(iid)
	if grid != null:
		for s in grid.stacks():
			items.append(s)
	var plan := inv.plan_deposit(items, String(inst.container))
	if not plan.ok:
		return fail("There is no room to put away what it holds and returns. Make space first.", "no_room")
	inv.apply_deposit(items, String(inst.container))
	if purchased:
		var origin := String(inst.provenance.get("origin_def", inst.def))
		st().owned[origin] = int(st().owned.get(origin, 0)) + 1
	if inst.container != "":
		st().containers.erase(inst.container)
	st().instances.erase(iid)
	_commit("dismantle", iid)
	return ok()

# ------------------------------------------------------------------ upgrades

func upgrade_options(iid: String) -> Array:
	var inst: Dictionary = st().instances.get(iid, {})
	if inst.is_empty() or inst.phase != "completed":
		return []
	return BuildDefs.buildable(inst.def).get("upgrades", [])

## Starts an in-place upgrade. Materials are spent now; the piece keeps working as it is until the
## upgrade is finalized, and cancelling refunds the materials in full.
func begin_upgrade(iid: String, upgrade_id: String) -> Dictionary:
	if not Coop.authority() or profile.raid_in_progress or profile.coop_pending:
		return fail("Only the bunker owner can make changes here.")
	var check := upgrade_check(iid,upgrade_id)
	if not check.ok:
		return check
	var inst: Dictionary = st().instances[iid]
	var up: Dictionary = check.upgrade
	var previous := {}
	for step in check.plan.steps:
		var source: InvGrid = step.source.grid
		if not previous.has(source):
			previous[source] = source.entries.duplicate()
			source.set_block_signals(true)
	var consumed := inv.apply_take(check.plan)
	var t := now()
	inst.upgrade = {"id": upgrade_id, "target": up.target, "state": "ready" if up.duration == 0 else "building", "start": t, "done": t + float(up.duration),
		"duration": float(up.duration), "consumed": consumed}
	var saved: bool = not autosave or profile.save()
	if not saved:
		inst.upgrade = {}
		for step in check.plan.steps:
			step.stack.count += step.n
	for source in previous:
		if not saved:
			source.entries = previous[source]
		source.set_block_signals(false)
		if saved:
			source.changed.emit()
	if not saved:
		return fail("Couldn't save. Materials returned.")
	changed.emit("upgrade_begin", iid)
	return ok()

## Read-only preflight shared by the menu and the committing action.
func upgrade_check(iid: String, upgrade_id: String) -> Dictionary:
	if not st().instances.has(iid):
		return fail("That is not there any more.", "missing")
	var inst: Dictionary = st().instances[iid]
	if inst.phase != "completed":
		return fail("Finish building it first.", "bad_phase")
	if not (inst.upgrade as Dictionary).is_empty():
		return fail("An upgrade is already under way.", "busy")
	var up := BuildDefs.upgrade_def(upgrade_id)
	if up.is_empty() or up.source != inst.def:
		return fail("That upgrade does not apply to this piece.", "bad_upgrade")
	var target := BuildDefs.buildable(String(up.target))
	var why := _upgrade_fits(iid, inst, target)
	if why != "":
		return fail(why, "no_fit")
	var plan := inv.plan_take(up.cost)
	if not plan.ok:
		var bits := []
		for id in plan.missing:
			bits.append("%d more %s" % [int(plan.missing[id]), ItemDB.display_name(id)])
		return fail("Needs " + ", ".join(PackedStringArray(bits)) + ".", "missing_materials")
	return {"ok":true,"upgrade":up,"plan":plan}

## Whether the target would stand where the piece stands, keep its children and keep its contents. "" if it would.
func _upgrade_fits(iid: String, inst: Dictionary, target: Dictionary) -> String:
	var pos := st().world_pos(inst)
	var group := st().subtree(iid)
	if target.id == "field_case" and group.size() > 1:
		return "Clear the tabletop before fitting the case."
	var plan: Array = [{"id": iid, "def": target.id, "pos": pos, "yaw": float(inst.yaw), "parent": inst.parent, "completed": true}]
	for gid in group:
		if gid == iid:
			continue
		var g: Dictionary = st().instances[gid]
		plan.append({"id": gid, "def": g.def, "pos": st().world_pos(g), "yaw": float(g.yaw), "parent": g.parent, "completed": true})
	for m in plan:
		var ev := evaluate({"id": m.id, "def": m.def, "room": inst.room, "pos": m.pos, "yaw": m.yaw, "parent": m.parent, "ignore": group, "extra": plan})
		if not ev.ok:
			return ("It would no longer fit: " if m.id == iid else "What it supports would no longer rest on it: ") + String(ev.reasons[0])
	var grid := st().container_of(iid)
	if grid != null and not grid.is_empty():
		if not BuildDefs.is_storage(target):
			return "It holds items, and the improved version cannot."
		var cap := BuildDefs.capability(target, "storage")
		var trial := InvGrid.new(int(cap.w), int(cap.h))
		trial.allow_bulky = true
		for e in grid.entries:
			var copy := ItemStack.from_dict(e.stack.to_dict())
			if not trial.place(copy, e.pos, e.rot) and not trial.add_auto(copy):
				return "Its contents would not fit the improved version."
	return ""

func finalize_upgrade(iid: String, blockers: Array = []) -> Dictionary:
	if not Coop.authority() or profile.raid_in_progress or profile.coop_pending:
		return fail("Only the bunker owner can make changes here.")
	if not st().instances.has(iid):
		return fail("That is not there any more.", "missing")
	var inst: Dictionary = st().instances[iid]
	var up: Dictionary = inst.upgrade
	if up.is_empty():
		return ok({"already": true})
	if up.state != "ready":
		return fail("The upgrade is still under way.", "not_ready")
	var target := BuildDefs.buildable(String(up.target))
	if target.is_empty():
		return fail("The improved version's definition is missing.", "no_definition")
	var why := _upgrade_fits(iid, inst, target)
	if why != "":
		return fail(why, "no_fit")
	if _blocked_by({"phase": "x", "pos": inst.pos, "yaw": inst.yaw}, target, blockers):
		return fail("Something is standing where it would go. Step out of the way.", "occupied")
	var previous := inst.duplicate(true)
	var funds: int = profile.currency
	var storage := st().containers.duplicate()
	var seq := st().seq
	var missing := _commission(target)
	if missing != "":
		return fail(missing)
	var old_def: String = inst.def
	inst.history.append({"upgrade": up.id, "from": old_def, "to": up.target, "consumed": up.consumed, "at": now()})
	inst.def = up.target
	if not BuildDefs.variants(target).has(inst.variant):
		inst.variant = BuildDefs.default_variant(target)
	inst.upgrade = {}
	# Resize the physical container, keeping every item where it was.
	if inst.container != "":
		var old: InvGrid = st().containers[inst.container]
		if BuildDefs.is_storage(target):
			var bigger := BuildState.make_grid(String(inst.def))
			for e in old.entries:
				if not bigger.place(e.stack, e.pos, e.rot):
					bigger.add_auto(e.stack)
			st().containers[inst.container] = bigger
	else:
		_make_container(inst)
	if autosave and not profile.save():
		st().instances[iid] = previous
		st().containers = storage
		st().seq = seq
		profile.currency = funds
		profile.changed.emit()
		return fail("Couldn't save. The upgrade is still ready.")
	changed.emit("upgrade_done",iid)
	return ok()

func cancel_upgrade(iid: String) -> Dictionary:
	if not Coop.authority() or profile.raid_in_progress or profile.coop_pending:
		return fail("Only the bunker owner can make changes here.")
	if not st().instances.has(iid):
		return fail("That is not there any more.", "missing")
	var inst: Dictionary = st().instances[iid]
	if (inst.upgrade as Dictionary).is_empty():
		return fail("There is no upgrade to cancel.", "bad_phase")
	var refund: Array = inst.upgrade.consumed
	if not inv.plan_deposit(refund).ok:
		return fail("There is no room to take the materials back.", "no_room")
	# A refund can merge with supplies in any grid. Keep the live stack
	# references so an unsuccessful disk write cannot deliver a second copy.
	var job: Dictionary = inst.upgrade
	var previous := {}
	var merged := {}
	var carried: Loadout = profile.loadout
	var slots := carried.slots.duplicate()
	carried.set_block_signals(true)
	for source in inv.sources():
		var grid: InvGrid = source.grid
		previous[grid] = grid.entries.duplicate()
		grid.set_block_signals(true)
		for stack: ItemStack in grid.stacks():
			if stack.max_stack() > 1:
				merged[stack] = [stack.count,stack.potency,stack.moisture,stack.temp_c,stack.recovered,stack.found_in_raid]
	var unplaced := inv.apply_deposit(refund)
	inst.upgrade = {}
	var saved: bool = unplaced.is_empty() and (not autosave or profile.save())
	if not saved:
		inst.upgrade = job
		carried.slots = slots
		for stack: ItemStack in merged:
			var old: Array = merged[stack]
			stack.count = old[0]
			stack.potency = old[1]
			stack.moisture = old[2]
			stack.temp_c = old[3]
			stack.recovered = old[4]
			stack.found_in_raid = old[5]
	for grid: InvGrid in previous:
		if not saved:
			grid.entries = previous[grid]
		grid.set_block_signals(false)
		if saved:
			grid.changed.emit()
	carried.set_block_signals(false)
	if not saved:
		return fail("Couldn't return the materials. The upgrade is still in place.")
	carried.changed.emit()
	changed.emit("upgrade_cancel", iid)
	return ok()

# ------------------------------------------------------------------ purchased furniture

func grant_owned(def_id: String, n := 1) -> Dictionary:
	if not BuildDefs.has_buildable(def_id):
		return fail("Unknown furniture.")
	st().owned[def_id] = int(st().owned.get(def_id, 0)) + n
	_commit("owned", def_id)
	return ok()

## Moves a stack between carried, the stash and containers, then saves.
func transfer(stack: ItemStack, dest: String) -> Dictionary:
	if not inv.transfer(stack, dest):
		return fail("It will not fit there.", "no_room")
	_commit("storage")
	return ok()

# ------------------------------------------------------------------ state of a piece

func set_data(iid: String, key: String, value) -> void:
	if st().instances.has(iid):
		st().instances[iid].data[key] = value
		_commit("data", iid)

func toggle_light(iid: String) -> bool:
	var inst: Dictionary = st().instances.get(iid, {})
	if inst.is_empty() or inst.phase != "completed" or not BuildCaps.is_light(BuildDefs.buildable(inst.def)):
		return false
	var on := not bool(inst.data.get("light", false))
	set_data(iid, "light", on)
	return on

# ------------------------------------------------------------------ rooms

func unlock_room(room_id: String, dev := false) -> Dictionary:
	var room := BuildDefs.room(room_id)
	if room.is_empty():
		return fail("Unknown room.")
	if st().room_unlocked(room_id):
		return ok({"already": true})
	if not dev:
		var req: Dictionary = room.requires
		if req.has("room") and not st().room_unlocked(String(req.room)):
			return fail("Open %s first." % String(BuildDefs.room(String(req.room)).name))
		var cost := int(req.get("cost", 0))
		if not profile.can_afford(cost):
			return fail("Opening this room costs %s." % UITheme.money(cost))
		profile.spend(cost)
	st().rooms[room_id] = true
	_commit("room", room_id)
	return ok()

# ------------------------------------------------------------------ interior finishes

func surface_finish(surface_id: String) -> Dictionary:
	return st().finishes.get(surface_id, {"finish": BuildDefs.DEFAULT_FINISH, "variant": ""})

func surface_job(surface_id: String) -> String:
	for jid in st().surface_jobs:
		if st().surface_jobs[jid].surface == surface_id:
			return jid
	return ""

func begin_finish(surface_id: String, finish_id: String, variant := "") -> Dictionary:
	var s := BuildDefs.surface(surface_id)
	var f := BuildDefs.finish(finish_id)
	if s.is_empty() or f.is_empty():
		return fail("Unknown surface or finish.", "unknown")
	if not st().room_unlocked(String(s.room)):
		return fail("That room is not yours to change yet.", "room_locked")
	if not s.category in f.categories:
		return fail("That finish does not suit a %s." % s.category, "wrong_surface")
	if surface_job(surface_id) != "":
		return fail("Work is already under way on that surface.", "busy")
	var cur := surface_finish(surface_id)
	if cur.finish == finish_id and String(cur.variant) == variant:
		return fail("It already has that finish.", "same")
	if variant != "" and not (f.get("variants", {}) as Dictionary).has(variant):
		return fail("That colour does not exist.", "bad_variant")
	var lock := String(f.get("recipe", ""))
	if lock != "" and not st().recipe_unlocked(lock):
		return fail("You have not learned that finish.", "locked_recipe")
	var cost := BuildDefs.finish_cost(finish_id, surface_id)
	var t := now()
	if cost.is_empty() or float(f.get("duration", 0.0)) <= 0.0:
		_set_finish(surface_id, finish_id, variant)
		_commit("finish", surface_id)
		return ok({"instant": true})
	var plan := inv.plan_take(cost)
	if not plan.ok:
		var bits := []
		for id in plan.missing:
			bits.append("%d more %s" % [int(plan.missing[id]), ItemDB.display_name(id)])
		return fail("Needs " + ", ".join(PackedStringArray(bits)) + ".", "missing_materials")
	var consumed := inv.apply_take(plan)
	var jid := st().new_id("job")
	st().surface_jobs[jid] = {"id": jid, "surface": surface_id, "finish": finish_id, "variant": variant, "phase": "building",
		"start": t, "done": t + float(f.duration), "duration": float(f.duration), "consumed": consumed}
	_commit("finish_begin", jid)
	return ok({"id": jid})

func _set_finish(surface_id: String, finish_id: String, variant: String) -> void:
	if finish_id == BuildDefs.DEFAULT_FINISH:
		st().finishes.erase(surface_id)
	else:
		st().finishes[surface_id] = {"finish": finish_id, "variant": variant}

func finalize_finish(jid: String) -> Dictionary:
	if not st().surface_jobs.has(jid):
		return ok({"already": true})
	var j: Dictionary = st().surface_jobs[jid]
	if j.phase != "ready":
		return fail("The work is still under way.", "not_ready")
	_set_finish(String(j.surface), String(j.finish), String(j.variant))
	st().surface_jobs.erase(jid)
	_commit("finish", String(j.surface))
	return ok()

func cancel_finish(jid: String) -> Dictionary:
	if not st().surface_jobs.has(jid):
		return fail("That job is gone.", "missing")
	var j: Dictionary = st().surface_jobs[jid]
	if not inv.plan_deposit(j.consumed).ok:
		return fail("There is no room to take the materials back.", "no_room")
	inv.apply_deposit(j.consumed)
	st().surface_jobs.erase(jid)
	_commit("finish_cancel", jid)
	return ok()

# ------------------------------------------------------------------ inspection

## Problems in the saved state, for the development tools and tests.
func audit() -> Array:
	var out: Array = list_copy(st().diagnostics)
	for iid in st().instances:
		var inst: Dictionary = st().instances[iid]
		if inst.parent != "" and not st().instances.has(inst.parent):
			out.append("%s: parent missing" % iid)
		if inst.container != "" and not st().containers.has(inst.container):
			out.append("%s: container missing" % iid)
		if inst.phase == "completed" and BuildDefs.is_storage(BuildDefs.buildable(inst.def)) and inst.container == "":
			out.append("%s: storage piece without a container" % iid)
	for cid in st().containers:
		var owned := false
		for iid in st().instances:
			if st().instances[iid].container == cid:
				owned = true
		if not owned:
			out.append("container %s has no furniture" % cid)
	return out

static func list_copy(a: Array) -> Array:
	return a.duplicate()
