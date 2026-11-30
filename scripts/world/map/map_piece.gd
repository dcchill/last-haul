@tool
class_name MapPiece
extends Node3D
## Something placed on a map in the Godot editor. In the editor it draws a preview.
## At raid start the zone calls emit() on every piece, which creates the real thing,
## then removes the piece. See docs/map_editing.md.

var _shown: Node3D
static var _loot_tables: Dictionary = {}

func _ready() -> void:
	refresh()

## Rebuilds the editor preview. Property setters call this.
func refresh() -> void:
	if not Engine.is_editor_hint() or not is_inside_tree():
		return
	if is_instance_valid(_shown):
		_shown.free()
	_shown = _preview()
	if _shown != null:
		add_child(_shown, false, Node.INTERNAL_MODE_FRONT)
		# Owned by the piece rather than the scene: clicks on it select the piece,
		# and it is never saved.
		_shown.owner = self
	update_configuration_warnings()

func _preview() -> Node3D:
	return null

## Creates the piece's content in the zone.
func emit(_zone: Zone) -> void:
	pass

## The nearest MapBuilding above this piece, or null.
func building() -> MapBuilding:
	var n := get_parent()
	while n != null and not n is MapBuilding:
		n = n.get_parent()
	return n as MapBuilding

## The node created content belongs under, and this piece's transform within it.
func host(zone: Zone) -> Node3D:
	var b := building()
	return b if b != null else zone

func host_xform(zone: Zone) -> Transform3D:
	return zone._rel_xform(host(zone)).affine_inverse() * zone._rel_xform(self)

# ------------------------------------------------------------------ preview helpers

static func prop_preview(kind: String) -> Node3D:
	if kind == "":
		return null
	var mi := MeshInstance3D.new()
	mi.mesh = Props.entry(kind).mesh
	return mi

## A small coloured post for things with no model.
static func marker(color: Color, size := Vector3(0.3, 1.6, 0.3)) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var m := BoxMesh.new()
	m.size = size
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	if color.a < 1.0:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material = mat
	mi.mesh = m
	mi.position.y = size.y * 0.5
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

## A flat rectangle outline on the ground, centred on the piece.
static func outline(size: Vector2, color: Color, y := 0.06) -> MeshInstance3D:
	var h := size * 0.5
	var p := PackedVector3Array()
	var c := [Vector3(-h.x, y, -h.y), Vector3(h.x, y, -h.y), Vector3(h.x, y, h.y), Vector3(-h.x, y, h.y)]
	for i in 4:
		p.append_array([c[i], c[(i + 1) % 4]])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = p
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arrays)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	m.surface_set_material(0, mat)
	var mi := MeshInstance3D.new()
	mi.mesh = m
	return mi

static func loot_table_names() -> Array:
	if _loot_tables.is_empty():
		var data = JSON.parse_string(FileAccess.get_file_as_string("res://data/loot_tables.json"))
		if data is Dictionary:
			_loot_tables = data.tables
	return _loot_tables.keys()

static func kind_problem(kind: String) -> PackedStringArray:
	if kind == "":
		return ["No prop kind set."]
	Props.entry(kind)
	if Props.unknown.has(kind.get_slice("#", 0)):
		return ["Unknown prop kind: %s" % kind]
	return []

func _get_configuration_warnings() -> PackedStringArray:
	return PackedStringArray()
