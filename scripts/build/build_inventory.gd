class_name BuildInventory
extends RefCounted
## The one place construction touches items. It reads three kinds of storage in a fixed order:
## carried inventory, then physical containers (by id), then the settlement stash. The
## aggregate it offers is a view over those grids, never a second inventory.
##
## Every change is planned first on the real data without changing it, then applied. A plan
## that fails changes nothing. Deposits are rehearsed on copies, so a refund that cannot be
## delivered is refused before anything moves.

var profile: Object

func _init(p: Object) -> void:
	profile = p

func state() -> BuildState:
	return profile.bunker

## Storage sources in consumption order: [{"key", "label", "grid", "kind"}]. `exclude` is a container id to leave out.
func sources(exclude := "") -> Array:
	var out: Array = []
	var carried: Loadout = profile.loadout
	if carried != null:
		for g in carried.all_grids():
			out.append({"key": "carried", "label": carried.grid_title(g), "grid": g, "kind": "carried"})
	var st := state()
	var ids := st.containers.keys()
	ids.sort()
	var owners := _owner_names()
	for cid in ids:
		if cid == exclude:
			continue
		out.append({"key": cid, "label": owners.get(cid, "Container"), "grid": st.containers[cid], "kind": "container"})
	out.append({"key": "stash", "label": "Settlement stash", "grid": profile.stash, "kind": "stash"})
	return out

## Container id to the name of the furniture that holds it, in one pass.
func _owner_names() -> Dictionary:
	var out := {}
	for iid in state().instances:
		var inst: Dictionary = state().instances[iid]
		if inst.container != "":
			out[inst.container] = String(BuildDefs.buildable(inst.def).get("name", inst.def))
	return out

# ------------------------------------------------------------------ aggregate view

func count(item_id: String) -> int:
	var n := 0
	for s in sources():
		n += (s.grid as InvGrid).count_of(item_id)
	return n

func counts(item_ids: Array) -> Dictionary:
	var out := {}
	var srcs := sources()
	for id in item_ids:
		var n := 0
		for s in srcs:
			n += (s.grid as InvGrid).count_of(id)
		out[id] = n
	return out

## Every stack in accessible storage with where it lives, for the storage browser.
## Filter is a case-insensitive substring of the item name or id.
func listing(filter := "") -> Array:
	var out: Array = []
	var f := filter.strip_edges().to_lower()
	for s in sources():
		for e in (s.grid as InvGrid).entries:
			var stack: ItemStack = e.stack
			var name := ItemDB.display_name(stack.id)
			if f != "" and f not in name.to_lower() and f not in stack.id:
				continue
			out.append({"id": stack.id, "name": name, "count": stack.count, "source": s.label, "key": s.key, "stack": stack})
	return out

## Totals by item across all accessible storage.
func totals() -> Dictionary:
	var out := {}
	for s in sources():
		for e in (s.grid as InvGrid).entries:
			out[e.stack.id] = int(out.get(e.stack.id, 0)) + e.stack.count
	return out

## Moves one stack between storage places by key ("carried", "stash" or a container id).
## True when the whole stack moved. A stack that cannot all fit stays where it was.
func transfer(stack: ItemStack, dest: String) -> bool:
	var src: InvGrid = null
	for s in sources():
		if (s.grid as InvGrid).contains(stack):
			src = s.grid
			break
	if src == null:
		return false
	var to_grid: InvGrid = null
	if dest == "stash":
		to_grid = profile.stash
	elif state().containers.has(dest):
		to_grid = state().containers[dest]
	elif dest != "carried":
		return false
	if to_grid == src:
		return false
	# Rehearse on a copy first so a refused move changes nothing.
	var copy := ItemStack.from_dict(stack.to_dict())
	if dest == "carried":
		if not Loadout.from_dict(profile.loadout.to_dict()).add_auto(copy) and not _carried_fits(stack):
			return false
	elif not InvGrid.from_dict(to_grid.to_dict()).add_auto(copy):
		return false
	src.remove(stack)
	var placed: bool = profile.loadout.add_auto(stack) if dest == "carried" else to_grid.add_auto(stack)
	if not placed:
		if stack.count > 0:
			src.add_auto(stack)
		return false
	return true

func _carried_fits(stack: ItemStack) -> bool:
	return profile.loadout.can_store(stack)

# ------------------------------------------------------------------ taking

## Plans taking `cost` ({item: n}). {"ok", "missing": {item: short}, "steps": [...]} and nothing changes.
func plan_take(cost: Dictionary, exclude := "") -> Dictionary:
	var srcs := sources(exclude)
	var steps: Array = []
	var missing := {}
	var ids := cost.keys()
	ids.sort()
	for id in ids:
		var need := int(cost[id])
		for s in srcs:
			if need <= 0:
				break
			var matching := []
			for e in (s.grid as InvGrid).entries:
				if e.stack.id == id:
					matching.append(e.stack)
			matching.sort_custom(func(a, b): return a.count < b.count if a.count != b.count else a.uid < b.uid)
			for stack in matching:
				if need <= 0:
					break
				var t := mini(need, stack.count)
				steps.append({"source": s, "stack": stack, "n": t})
				need -= t
		if need > 0:
			missing[id] = need
	return {"ok": missing.is_empty(), "missing": missing, "steps": steps}

## Carries out a plan and returns the exact record of what was consumed, with item state,
## so a later refund returns the same things whatever the recipe says by then.
func apply_take(plan: Dictionary) -> Array:
	var record: Array = []
	for step in plan.steps:
		var stack: ItemStack = step.stack
		var grid: InvGrid = step.source.grid
		var portion := stack.to_dict()
		portion["count"] = step.n
		record.append({"id": stack.id, "count": step.n, "src": step.source.key, "item": portion})
		stack.count -= step.n
		if stack.count <= 0:
			grid.remove(stack)
		else:
			grid.changed.emit()
	return record

# ------------------------------------------------------------------ depositing

## Rehearses delivering `records` ([{id,count,item}] or ItemStack dicts) on copies of the
## destinations. Returns {"ok", "unplaced": int}. Nothing real changes.
func plan_deposit(items: Array, exclude := "") -> Dictionary:
	var trial := _trial(exclude)
	var left := 0
	for it in items:
		var stack := _stack_of(it)
		if stack == null:
			continue
		# Rehearse with a copy, so merging into trial stacks never touches the real one.
		if it is ItemStack:
			stack = ItemStack.from_dict(stack.to_dict())
		if not _put(trial, stack):
			left += 1
	return {"ok": left == 0, "unplaced": left}

## Delivers for real, in the same order as the rehearsal. Returns the stacks that did not fit
## (empty after a successful plan_deposit) so a caller can put them back.
func apply_deposit(items: Array, exclude := "") -> Array:
	var real := {"carried": profile.loadout, "containers": state().containers, "stash": profile.stash, "exclude": exclude}
	var failed: Array = []
	for it in items:
		var stack := _stack_of(it)
		if stack == null:
			continue
		if not _put(real, stack):
			failed.append(stack)
	return failed

func _stack_of(it) -> ItemStack:
	if it is ItemStack:
		return it
	var d: Dictionary = it.get("item", it)
	if d.is_empty():
		return null
	var s := ItemStack.from_dict(d)
	if s == null:
		push_warning("BuildInventory: item '%s' no longer exists; it cannot be returned" % d.get("id", "?"))
	return s

func _trial(exclude: String) -> Dictionary:
	var carried := Loadout.from_dict(profile.loadout.to_dict())
	carried.pockets = InvGrid.from_dict(profile.loadout.pockets.to_dict())
	var cont := {}
	for cid in state().containers:
		var g := InvGrid.from_dict((state().containers[cid] as InvGrid).to_dict())
		g.allow_bulky = true
		cont[cid] = g
	var stash := InvGrid.from_dict(profile.stash.to_dict())
	stash.allow_bulky = true
	return {"carried": carried, "containers": cont, "stash": stash, "exclude": exclude}

## Carried first, then containers by id, then the stash. Leftover counts roll to the next one.
func _put(dest: Dictionary, stack: ItemStack) -> bool:
	if (dest.carried as Loadout).add_auto(stack):
		return true
	var ids: Array = (dest.containers as Dictionary).keys()
	ids.sort()
	for cid in ids:
		if cid == dest.exclude:
			continue
		if (dest.containers[cid] as InvGrid).add_auto(stack):
			return true
	return (dest.stash as InvGrid).add_auto(stack)
