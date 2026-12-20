class_name InvGrid
extends RefCounted
## Grid storage with item footprints, 90° rotation and stacking.

signal changed

var width: int
var height: int
## Stashes and world containers can hold bulky salvage. Carried bags cannot.
var allow_bulky := false
## Kilograms the grid may hold, 0 for no limit. A bag stowed in it counts against it.
var max_weight := 0.0
## The weight-limited grid this one sits inside, if any.
var _holder: WeakRef = null
## Thermal cases hold items, never other containers.
var no_containers := false
## Each entry: {"stack": ItemStack, "pos": Vector2i, "rot": bool}
var entries: Array = []

func _init(w: int = 1, h: int = 1) -> void:
	width = w
	height = h

func is_empty() -> bool:
	return entries.is_empty()

func stacks() -> Array:
	var out := []
	for e in entries:
		out.append(e.stack)
	return out

## Snapshot the clicked stack first. Bulk moves never sweep up other individual gear.
func transfer_stacks(stack: ItemStack, matching: bool) -> Array:
	var out := [stack]
	if matching and stack.max_stack() > 1:
		for e in entries:
			if e.stack != stack and e.stack.id == stack.id:
				out.append(e.stack)
	return out

## Both Loadout and InvGrid can accept part of a stack. Keep any remainder in
## its original cells, even if other stacks of the same type have space.
func transfer_to(stack: ItemStack, destination: Object) -> bool:
	var entry := find_entry(stack)
	if entry.is_empty() or destination == self:
		return false
	var before := stack.count
	remove(stack)
	if destination.add_auto(stack):
		return true
	place(stack, entry.pos, entry.rot)
	return stack.count < before

func split_half(stack: ItemStack) -> bool:
	if not contains(stack) or stack.count < 2:
		return false
	var part := stack.split(int(stack.count / 2))
	var spot := find_space(part)
	if not spot.is_empty() and place(part, spot.pos, spot.rot):
		return true
	stack.merge_from(part)
	return false

func find_entry(stack: ItemStack) -> Dictionary:
	for e in entries:
		if e.stack == stack:
			return e
	return {}

func contains(stack: ItemStack) -> bool:
	return not find_entry(stack).is_empty()

func entry_at(cell: Vector2i) -> Dictionary:
	for e in entries:
		var fp: Vector2i = e.stack.footprint(e.rot)
		if cell.x >= e.pos.x and cell.y >= e.pos.y and cell.x < e.pos.x + fp.x and cell.y < e.pos.y + fp.y:
			return e
	return {}

## Whether a stack of this kind may live in this grid at all.
func accepts(stack: ItemStack) -> bool:
	return restriction(stack) == ""

func restriction(stack: ItemStack) -> String:
	if stack == null:
		return "Item unavailable"
	if not allow_bulky and ItemDB.is_bulky(stack.id):
		return "Bulky item · needs free hands or cargo space"
	if no_containers and stack.contents != null:
		return "This storage cannot hold containers"
	if stack.holds_grid(self):
		return "A bag cannot go inside itself"
	return ""

func refusal(stack: ItemStack, pos := Vector2i.ZERO, rot := false, exact := false) -> String:
	var reason := restriction(stack)
	if reason != "":
		return reason
	if _too_heavy(stack):
		return "Weight limit exceeded" if max_weight > 0 and total_weight()+stack.total_weight() > max_weight+0.001 else "Outer container weight limit exceeded"
	var fp := stack.footprint(rot)
	if exact:
		if not Rect2i(Vector2i.ZERO,Vector2i(width,height)).encloses(Rect2i(pos,fp)):
			return "Outside grid · needs %d × %d cells" % [fp.x,fp.y]
		if not can_place(stack,pos,rot):
			return "Cells occupied"
		return ""
	if can_fit(stack):
		return ""
	return "No free space for %d × %d cells" % [fp.x,fp.y]

## Whether `extra` more kilograms fit under this grid's limit and every limit around it.
func room_for(extra: float) -> bool:
	if max_weight > 0.0 and total_weight() + extra > max_weight + 0.001:
		return false
	var outer: InvGrid = _holder.get_ref() if _holder != null else null
	return outer == null or outer.room_for(extra)

## Moving something already here adds no weight.
func _too_heavy(stack: ItemStack) -> bool:
	return find_entry(stack).is_empty() and not room_for(stack.total_weight())

func can_place(stack: ItemStack, pos: Vector2i, rot: bool, ignore: ItemStack = null) -> bool:
	if not accepts(stack) or _too_heavy(stack):
		return false
	var fp := stack.footprint(rot)
	if pos.x < 0 or pos.y < 0 or pos.x + fp.x > width or pos.y + fp.y > height:
		return false
	var r := Rect2i(pos, fp)
	for e in entries:
		if e.stack == ignore or e.stack == stack:
			continue
		if r.intersects(Rect2i(e.pos, e.stack.footprint(e.rot))):
			return false
	return true

func place(stack: ItemStack, pos: Vector2i, rot: bool) -> bool:
	if not can_place(stack, pos, rot):
		return false
	var existing := find_entry(stack)
	if not existing.is_empty():
		entries.erase(existing)
	if stack.contents != null:
		stack.contents._holder = weakref(self) if max_weight > 0.0 or _holder != null else null
	entries.append({"stack": stack, "pos": pos, "rot": rot})
	changed.emit()
	return true

func remove(stack: ItemStack) -> bool:
	var e := find_entry(stack)
	if e.is_empty():
		return false
	entries.erase(e)
	if stack.contents != null:
		stack.contents._holder = null
	changed.emit()
	return true

## First free position scanning rows; tries unrotated then rotated.
func find_space(stack: ItemStack) -> Dictionary:
	if not accepts(stack):
		return {}
	for rot in [false, true]:
		var fp := stack.footprint(rot)
		if rot and fp.x == fp.y:
			continue
		for y in range(0, height - fp.y + 1):
			for x in range(0, width - fp.x + 1):
				if can_place(stack, Vector2i(x, y), rot):
					return {"pos": Vector2i(x, y), "rot": rot}
	return {}

## Merges into matching stacks first, then places the remainder.
## Returns true when the whole stack was stored. On partial success stack.count is the leftover.
func add_auto(stack: ItemStack) -> bool:
	if not accepts(stack) or _too_heavy(stack):
		return false
	if stack.max_stack() > 1:
		for e in entries:
			if e.stack.can_merge_with(stack):
				e.stack.merge_from(stack)
				if stack.count <= 0:
					changed.emit()
					return true
	var spot := find_space(stack)
	if spot.is_empty():
		changed.emit()
		return false
	return place(stack, spot.pos, spot.rot)

func can_fit(stack: ItemStack) -> bool:
	if not accepts(stack) or _too_heavy(stack):
		return false
	var room := 0
	if stack.max_stack() > 1:
		for e in entries:
			if e.stack.can_merge_with(stack):
				room += e.stack.max_stack() - e.stack.count
		if room >= stack.count:
			return true
	return not find_space(stack).is_empty()

func count_of(item_id: String) -> int:
	var n := 0
	for e in entries:
		if e.stack.id == item_id:
			n += e.stack.count
	return n

## Removes up to n items of id, smallest stacks first. Returns the amount taken.
func take(item_id: String, n: int, origins = null) -> int:
	var matching := []
	for e in entries:
		if e.stack.id == item_id:
			matching.append(e)
	matching.sort_custom(func(a, b): return a.stack.count < b.stack.count)
	var taken := 0
	for e in matching:
		if taken >= n:
			break
		var t: int = min(n - taken, e.stack.count)
		if origins != null:
			for i in t:
				origins.append(e.stack.raid_origin)
		e.stack.count -= t
		taken += t
		if e.stack.count <= 0:
			entries.erase(e)
	if taken > 0:
		changed.emit()
	return taken

func total_weight() -> float:
	var w := 0.0
	for e in entries:
		w += e.stack.total_weight()
	return w

func total_value() -> int:
	var v := 0
	for e in entries:
		v += e.stack.total_value()
	return v

func clear() -> void:
	entries.clear()
	changed.emit()

func to_dict() -> Dictionary:
	var arr := []
	for e in entries:
		arr.append({"item": e.stack.to_dict(), "x": e.pos.x, "y": e.pos.y, "r": e.rot})
	return {"w": width, "h": height, "bulky": allow_bulky, "entries": arr}

static func from_dict(d: Dictionary) -> InvGrid:
	var g := InvGrid.new(int(d.get("w", 1)), int(d.get("h", 1)))
	g.allow_bulky = bool(d.get("bulky", false))
	var displaced := []
	for e in d.get("entries", []):
		var s := ItemStack.from_dict(e.get("item", {}))
		if s == null:
			continue
		if not g.place(s, Vector2i(int(e.get("x", 0)), int(e.get("y", 0))), bool(e.get("r", false))):
			displaced.append(s)
	for s in displaced:
		if not g.add_auto(s):
			push_warning("InvGrid: could not restore %s from save" % s.id)
	return g
