@tool
class_name ArchSocket
extends Resource
## A connection point on an architectural component, in the component's local space
## (x east, y up, -z north, metres). `normal` points away from the component. Two sockets
## connect when their kinds are compatible (ArchRules), their normals oppose and their
## positions coincide once snapped.
##
## kind        width means                       height means
## wall_end    wall thickness                    wall height at this end
## wall_base / wall_top   (floor or ceiling edge that meets the wall's centreline)
## floor_edge / ceiling_edge   edge length
## face_base / face_top   trim mounting line on a wall face (width = run length)
## trim_mount  run length
## support_top / support_seat   bearing width

@export var id := ""
@export var kind := ""
@export var position := Vector3.ZERO
@export var normal := Vector3.ZERO
@export var width := 0.0
@export var height := 0.0
@export var tags := PackedStringArray()

static func make(p_id: String, p_kind: String, pos: Vector3, nrm: Vector3, w := 0.0, h := 0.0) -> ArchSocket:
	var s := ArchSocket.new()
	s.id = p_id
	s.kind = p_kind
	s.position = pos
	s.normal = nrm.normalized()
	s.width = w
	s.height = h
	return s

static func from_dict(d: Dictionary) -> ArchSocket:
	var s := make(String(d.id), String(d.kind), _v3(d.pos), _v3(d.normal), float(d.get("width", 0.0)), float(d.get("height", 0.0)))
	for t in d.get("tags", []):
		s.tags.append(String(t))
	return s

func to_dict() -> Dictionary:
	return {"id": id, "kind": kind, "pos": [position.x, position.y, position.z], "normal": [normal.x, normal.y, normal.z], "width": width, "height": height, "tags": Array(tags)}

## A copy placed by `xf` (rotation about Y plus translation).
func placed(xf: Transform3D) -> ArchSocket:
	var s := ArchSocket.make(id, kind, xf * position, xf.basis * normal, width, height)
	s.tags = tags
	return s

func is_vertical() -> bool:
	return absf(normal.y) > 0.9

## Unit vector along the socket's edge: horizontal and perpendicular to the normal.
func tangent() -> Vector3:
	if is_vertical():
		return Vector3.RIGHT
	return Vector3.UP.cross(normal).normalized()

static func _v3(a) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))
