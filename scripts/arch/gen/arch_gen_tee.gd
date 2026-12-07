@tool
class_name ArchGenTee
extends RefCounted
## A wall tee: a through wall of two arms (sockets a and b along x) and a branch stub (socket
## c along +z) that leaves the through wall's face, so a partition can end on a wall without
## a post. Parameters: arm, thickness, height. The branch socket stands at
## z = thickness / 2 + arm.

static func resolve(part: ArchPart) -> void:
	var p := part.params
	var arm: float = p.arm
	var t: float = p.thickness
	var H: float = p.height
	part.sockets["a"] = ArchSocket.make("a", "wall_end", Vector3(-arm, 0, 0), Vector3.LEFT, t, H)
	part.sockets["b"] = ArchSocket.make("b", "wall_end", Vector3(arm, 0, 0), Vector3.RIGHT, t, H)
	part.sockets["c"] = ArchSocket.make("c", "wall_end", Vector3(0, 0, t * 0.5 + arm), Vector3.BACK, t, H)
	for sid in ["a", "b", "c"]:
		part.sockets[sid].tags = PackedStringArray(["accept_lower"])
	part.prisms.append(ArchPrism.from_box(Vector3(0, H * 0.5, 0), Vector3(arm * 2.0, H, t)))
	part.prisms.append(ArchPrism.from_box(Vector3(0, H * 0.5, t * 0.5 + arm * 0.5), Vector3(t, H, arm)))
	part.size = Vector3(arm * 2.0, H, t + arm)

static func build_mesh(part: ArchPart, buf: ArchMeshBuf) -> void:
	var p := part.params
	var arm: float = p.arm
	var h: float = float(p.thickness) * 0.5
	var poly := PackedVector2Array([Vector2(-arm, -h), Vector2(arm, -h), Vector2(arm, h), Vector2(h, h), Vector2(h, h + arm), Vector2(-h, h + arm), Vector2(-h, h), Vector2(-arm, h)])
	buf.prism("surface", "surface", poly, 0.0, p.height, false)
