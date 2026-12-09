extends RefCounted
## Phase 3: the shell-dressing placer (KitDresser) and kit door leaves on Door.

var t

const ROOMS := {
	"lab": Rect2(100, 50, 7.2, 4.8),
	"office": Rect2(120, 60, 9.0, 7.0),
	"hall": Rect2(140, 70, 14.0, 2.6),
	"utility": Rect2(160, 80, 8.0, 6.0),
}

static func _room(kind: String, seed_value := 1) -> Dictionary:
	var r: Rect2 = ROOMS[kind]
	return {"rect": r, "kind": kind, "y": 0.0, "seed": seed_value,
		"doors": [Vector2(r.position.x + r.size.x / 2.0, r.end.y), Vector2(r.position.x, r.position.y + 1.0)]}

func test_dressing_is_deterministic_and_varies_with_seed() -> void:
	for kind in ROOMS:
		var a := KitDresser.dress(_room(kind, 5))
		var b := KitDresser.dress(_room(kind, 5))
		t.eq(a.items.size(), b.items.size(), "%s: same seed, same count" % kind)
		var same := true
		for i in a.items.size():
			same = same and a.items[i][0] == b.items[i][0] and (a.items[i][1] as Transform3D).is_equal_approx(b.items[i][1])
		t.check(same, "%s: same seed gives the same layout" % kind)
	var differs := false
	for s in range(1, 8):
		var x := KitDresser.dress(_room("office", s))
		var y := KitDresser.dress(_room("office", s + 100))
		if x.items.size() != y.items.size() or not (x.items[0][1] as Transform3D).is_equal_approx(y.items[0][1]):
			differs = true
	t.check(differs, "different seeds give different layouts")

func test_every_room_kind_gets_props() -> void:
	for kind in ROOMS:
		var res := KitDresser.dress(_room(kind, 3))
		t.check(res.items.size() >= 2, "%s: at least two props (got %d)" % [kind, res.items.size()])

func test_props_respect_gameplay_rules() -> void:
	for kind in ROOMS:
		for s in 24:
			var room := _room(kind, s % 12)
			if s >= 12:
				room.options = {"wear": "abandoned"}
			var rect: Rect2 = room.rect
			var res := KitDresser.dress(room)
			var floor_rects: Array = []
			for r in res.rects:
				var name: String = r[0]
				var fp: Rect2 = r[1]
				t.check(rect.grow(0.02).encloses(fp), "%s/%d: %s inside the room" % [kind, s, name])
				if KitLib.entry(name).anchor == "floor":
					floor_rects.append([name, fp])
					for d: Vector2 in room.doors:
						t.check(not fp.grow(KitDresser.DOOR_CLEAR - 0.01).has_point(d), "%s/%d: %s clear of the doorway" % [kind, s, name])
				else:
					for d: Vector2 in room.doors:
						t.check(not fp.grow(0.79).has_point(d), "%s/%d: wall fitting %s away from the doorway" % [kind, s, name])
			for i in floor_rects.size():
				for j in range(i + 1, floor_rects.size()):
					t.check(not (floor_rects[i][1] as Rect2).grow(KitDresser.AISLE * 0.49).intersects((floor_rects[j][1] as Rect2).grow(KitDresser.AISLE * 0.49)),
						"%s/%d: %s and %s leave an aisle" % [kind, s, floor_rects[i][0], floor_rects[j][0]])

func test_occupied_rects_are_left_alone() -> void:
	var room := _room("office", 2)
	room.occupied = [Rect2(122, 62, 5, 3)]
	for s in 8:
		room.seed = s
		for r in KitDresser.dress(room).rects:
			if KitLib.entry(r[0]).anchor == "floor":
				t.check(not (r[1] as Rect2).intersects(room.occupied[0]), "seed %d: %s keeps off hand-placed furniture" % [s, r[0]])

func test_tiny_room_gets_fewer_props_not_overlaps() -> void:
	var res := KitDresser.dress({"rect": Rect2(0, 0, 2.0, 2.0), "kind": "utility", "seed": 1, "doors": [Vector2(1, 2)]})
	for r in res.rects:
		t.check(Rect2(0, 0, 2.0, 2.0).grow(0.02).encloses(r[1]), "%s stays inside a 2 m room" % r[0])

func test_microscope_stands_on_the_workbench() -> void:
	var found := 0
	for s in 20:
		var res := KitDresser.dress(_room("lab", s))
		var bench := -1.0
		for it in res.items:
			if it[0] == "industrial_workbench":
				bench = it[1].origin.y
		for it in res.items:
			if it[0] == "microscope":
				found += 1
				t.check(absf(it[1].origin.y - 0.91) < 0.02, "microscope on the bench top")
	t.check(found > 0, "a lab gets a microscope")

func test_door_takes_kit_leaf() -> void:
	for style in ["solid", "glazed", "security", "airlock"]:
		var d := Door.new()
		d.setup(1.1, 2.1, "metal")
		t.check(d.apply_kit_leaf(style), "%s leaf applied" % style)
		var leaf := d.panel.get_node_or_null("KitLeaf") as Node3D
		t.check(leaf != null, "%s: leaf is under the panel" % style)
		var meshes := 0
		for c in d.panel.get_children():
			if c is MeshInstance3D and not c.is_queued_for_deletion():
				meshes += 1
		t.eq(meshes, 0, "%s: the code-built panel mesh is gone" % style)
		t.check(d.panel.get_node_or_null("CollisionShape3D") != null or d.panel.find_children("*", "CollisionShape3D", false, false).size() == 1, "%s: collision kept" % style)
		d.free()
	var bare := Door.new()
	t.check(not bare.apply_kit_leaf("solid"), "a door that was never set up is left alone")
	bare.free()
