@tool
class_name ArchComponent
extends Resource
## The logical definition of an architectural component: what it is, how big, how it
## connects. It holds no generated mesh. A procedural definition names a generator and its
## parameters; ArchCatalog.make_part() resolves those into an ArchPart (real dimensions,
## sockets, collision). A handcrafted definition names a module of data/kit.json and lists
## its sockets by hand. Hybrid ones do both: a generated shell with kit modules inserted.

@export var id := ""
@export var display_name := ""
@export var description := ""
## wall, corner, junction, partition, floor, ceiling, column, beam, door, window, trim
@export var category := ""
## handcrafted, procedural or hybrid
@export var creation := "procedural"
@export var generator := ""
@export var kit := ""
## Default parameters of the generator. Each may be overridden when a part is made.
@export var params := {}
## Allowed range per parameter, {name: [min, max]}.
@export var ranges := {}
## Material slots to PBR keys; "variants" and "colours" are pools for seeded variation.
@export var materials := {}
@export var sockets: Array[ArchSocket] = []
## Local collision boxes [[centre, size], ...] of a handcrafted component.
@export var boxes := []
@export var size := Vector3.ZERO
## Rotation about Y snaps to this many degrees unless `free_rotation` is set.
@export var snap_deg := 90.0
@export var free_rotation := false
## Connection categories this component refuses or is limited to (empty: no limit).
@export var only_categories := PackedStringArray()
@export var tags := PackedStringArray()
## Library group (structural, wall, opening, floor_ceiling, stair, detail, infrastructure) and
## the architectural kits that offer this component (shared, medtac, corporate, industrial).
@export var group := ""
@export var kits := PackedStringArray()
## Where the geometry or model came from: "procedural", or "kit:<module>" for a library asset.
@export var source := ""
## Kit modules instanced inside a hybrid component: [{kit, pos, yaw}].
@export var inserts := []

func is_procedural() -> bool:
	return creation != "handcrafted"

func to_dict() -> Dictionary:
	var out := {"id": id, "name": display_name, "category": category, "creation": creation}
	if generator != "":
		out["generator"] = generator
	if kit != "":
		out["kit"] = kit
	out["description"] = description
	out["params"] = params
	out["ranges"] = ranges
	out["materials"] = materials
	out["rotation"] = {"snap_deg": snap_deg, "free": free_rotation}
	out["tags"] = Array(tags)
	if group != "":
		out["group"] = group
	if not kits.is_empty():
		out["kits"] = Array(kits)
	if source != "":
		out["source"] = source
	if not only_categories.is_empty():
		out["only_categories"] = Array(only_categories)
	if not sockets.is_empty():
		out["sockets"] = sockets.map(func(s: ArchSocket): return s.to_dict())
	if not inserts.is_empty():
		out["inserts"] = inserts
	return out
