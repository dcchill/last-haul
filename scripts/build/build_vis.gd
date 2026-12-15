class_name BuildVis
extends Node3D
## World-space visuals for build mode: the construction grid, the placement footprint, the
## contact marker and the bracket outline. Everything is one quad or one small line mesh drawn
## by a shader, reused for every placement, so nothing is created per frame. Ghost materials are
## shared per look. None of it has collision or touches the furniture's own materials.

const GRID_SHADER := preload("res://shaders/build/build_grid.gdshader")
const GHOST_SHADER := preload("res://shaders/build/build_ghost.gdshader")
const FOOT_SHADER := preload("res://shaders/build/build_footprint.gdshader")

const OLIVE := Color(0.60, 0.74, 0.42)
const AMBER := Color(0.93, 0.68, 0.26)
const RED := Color(0.90, 0.30, 0.25)
const BONE := Color(0.89, 0.875, 0.84)

const GRID_OFFSET := 0.008
const FOOT_OFFSET := 0.014

static var _ghosts: Dictionary = {}

var _grid: MeshInstance3D
var _grid_mat: ShaderMaterial
var _measure := Label3D.new()
var _foot: MeshInstance3D
var _foot_mat: ShaderMaterial
var _lines: MeshInstance3D
var _line_mat: StandardMaterial3D

func _init() -> void:
	name = "BuildVis"
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	_grid_mat = ShaderMaterial.new()
	_grid_mat.shader = GRID_SHADER
	_grid_mat.render_priority = 1
	_grid = _quad(plane, _grid_mat)
	_foot_mat = ShaderMaterial.new()
	_foot_mat.shader = FOOT_SHADER
	_foot_mat.render_priority = 2
	_foot = _quad(plane, _foot_mat)
	_measure.font=UITheme.font()
	_measure.font_size=28
	_measure.outline_size=8
	_measure.pixel_size=0.002
	_measure.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	_foot.add_child(_measure)
	_line_mat = StandardMaterial3D.new()
	_line_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_line_mat.vertex_color_use_as_albedo = true
	_line_mat.render_priority = 3
	_lines = MeshInstance3D.new()
	_lines.mesh = ImmediateMesh.new()
	_lines.material_override = _line_mat
	_lines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_lines.extra_cull_margin = 16.0
	add_child(_lines)
	hide_all()

func _quad(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 16.0
	add_child(mi)
	return mi

func hide_all() -> void:
	_grid.visible = false
	_foot.visible = false
	_lines.visible = false
	(_lines.mesh as ImmediateMesh).clear_surfaces()

# ------------------------------------------------------------------ grid

## info: {normal, axis_u, axis_v, point (world, on the surface), spacing: Vector2, origin: Vector2,
## rect: Rect2 in plane coordinates, cursor: Vector2 (plane), snapping: bool, marker: bool, reach}.
func show_grid(info: Dictionary) -> void:
	var n: Vector3 = info.normal
	var u: Vector3 = info.axis_u
	var v: Vector3 = info.axis_v
	var pt: Vector3 = info.point + n * GRID_OFFSET
	_grid.global_transform = Transform3D(Basis(u, n, u.cross(n)), pt)
	var rect: Rect2 = info.rect
	_grid_mat.set_shader_parameter("axis_u", u)
	_grid_mat.set_shader_parameter("axis_v", v)
	_grid_mat.set_shader_parameter("quad_size", Vector2(12.0, 12.0))
	_grid_mat.set_shader_parameter("spacing", info.spacing)
	_grid_mat.set_shader_parameter("major", info.get("major", Vector2.ONE))
	_grid_mat.set_shader_parameter("origin", info.origin)
	_grid_mat.set_shader_parameter("rect_min", rect.position)
	_grid_mat.set_shader_parameter("rect_max", rect.end)
	_grid_mat.set_shader_parameter("cursor", info.cursor)
	_grid_mat.set_shader_parameter("cursor_on", 1.0 if bool(info.get("marker", true)) else 0.0)
	_grid_mat.set_shader_parameter("snapping", 1.0 if bool(info.get("snapping", true)) else 0.0)
	_grid_mat.set_shader_parameter("reach", float(info.get("reach", 3.2)))
	_grid.visible = true

func hide_grid() -> void:
	_grid.visible = false

# ------------------------------------------------------------------ footprint

## pose: {pos, yaw, normal, size: Vector2, centre: Vector2, clear: float, arrow: bool, up: Vector3 (wall)}.
func show_footprint(pose: Dictionary, color: Color) -> void:
	var n: Vector3 = pose.normal
	var yaw: float = pose.yaw
	var right := Basis(Vector3.UP, yaw) * Vector3.RIGHT
	var basis: Basis
	if absf(n.y) > 0.5:
		# Floor, ceiling, support top: local Z is the object's front.
		var front := Basis(Vector3.UP, yaw) * Vector3.BACK
		basis = Basis(right, n, front)
		if n.y < 0.0:
			basis = Basis(right, n, right.cross(n))
	else:
		# Wall: local Z points down the wall, so the rectangle hangs from the mount point.
		basis = Basis(right, n, right.cross(n))
	_foot.global_transform = Transform3D(basis, (pose.pos as Vector3) + n * FOOT_OFFSET)
	_foot_mat.set_shader_parameter("color", color)
	_foot_mat.set_shader_parameter("size", pose.size)
	_foot_mat.set_shader_parameter("centre", pose.centre)
	_foot_mat.set_shader_parameter("quad_size", Vector2(maxf(4.0, (pose.size as Vector2).x * 2.0 + 1.0), maxf(4.0, (pose.size as Vector2).y * 2.0 + 1.0)))
	_foot_mat.set_shader_parameter("clear_depth", float(pose.get("clear", 0.0)))
	_foot_mat.set_shader_parameter("arrow", 1.0 if bool(pose.get("arrow", true)) else 0.0)
	_measure.text="%.2f × %.2f m" % [pose.size.x,pose.size.y]
	_measure.position=Vector3(pose.centre.x,0.07,pose.centre.y+pose.size.y*0.5)
	_measure.modulate=color.lightened(0.35)
	_foot.visible = true

func hide_footprint() -> void:
	_foot.visible = false

# ------------------------------------------------------------------ bracket outline

## Corner brackets around a local-space box, placed by xform. Thin, restrained, depth-tested.
func show_brackets(box: AABB, xform: Transform3D, color: Color, pad := 0.03) -> void:
	var im := _lines.mesh as ImmediateMesh
	im.clear_surfaces()
	var lo := box.position - Vector3.ONE * pad
	var hi := box.end + Vector3.ONE * pad
	var seg := clampf(minf(minf(hi.x - lo.x, hi.y - lo.y), hi.z - lo.z) * 0.28, 0.06, 0.28)
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	for ix in 2:
		for iy in 2:
			for iz in 2:
				var c := Vector3(hi.x if ix else lo.x, hi.y if iy else lo.y, hi.z if iz else lo.z)
				var dx := Vector3(-seg if ix else seg, 0, 0)
				var dy := Vector3(0, -seg if iy else seg, 0)
				var dz := Vector3(0, 0, -seg if iz else seg)
				for d in [dx, dy, dz]:
					im.surface_set_color(color)
					im.surface_add_vertex(xform * c)
					im.surface_set_color(Color(color, 0.0))
					im.surface_add_vertex(xform * (c + d))
	im.surface_end()
	_lines.visible = true

func hide_brackets() -> void:
	_lines.visible = false
	(_lines.mesh as ImmediateMesh).clear_surfaces()

# ------------------------------------------------------------------ ghost materials

## Shared translucent materials for a model: one per surface, tinted by state
## ("valid", "invalid", "building", "ready"). Created once per look, then reused.
static func ghost_mats(def_id: String, variant: String, state: String) -> Array:
	var key := "%s|%s|%s" % [def_id, variant, state]
	if _ghosts.has(key):
		return _ghosts[key]
	var def := BuildDefs.buildable(def_id)
	var mesh: ArrayMesh = BuildModels.for_def(def).mesh
	var over: Dictionary = BuildDefs.variants(def).get(variant, {}).get("overrides", {})
	var out: Array = []
	for s in mesh.get_surface_count():
		var surf := mesh.surface_get_name(s)
		var mkey := String(over[surf]) if over.has(surf) else surf
		out.append(state_material(state, base_color(mkey)))
	_ghosts[key] = out
	return out

## A material key's main colour, for ghosts and swatches. Safe for emissive and PBR keys.
static func base_color(key: String) -> Color:
	if Mats.DEFS.has(key):
		return Mats.tint(key)
	var m := Mats.get_mat(key)
	if m is StandardMaterial3D:
		return (m as StandardMaterial3D).albedo_color
	if m is ShaderMaterial:
		for p in ["albedo", "tint", "base_color"]:
			var val = (m as ShaderMaterial).get_shader_parameter(p)
			if val is Color:
				return val
	return Color(0.55, 0.55, 0.52)

static func state_material(state: String, base: Color) -> ShaderMaterial:
	var key := "m|%s|%s" % [state, base.to_html(false)]
	if _ghosts.has(key):
		return _ghosts[key]
	var m := ShaderMaterial.new()
	m.shader = GHOST_SHADER
	m.set_shader_parameter("base", base)
	match state:
		"valid":
			m.set_shader_parameter("tint", OLIVE)
			m.set_shader_parameter("tint_mix", 0.30)
			m.set_shader_parameter("alpha", 0.52)
		"invalid":
			m.set_shader_parameter("tint", RED)
			m.set_shader_parameter("tint_mix", 0.55)
			m.set_shader_parameter("alpha", 0.50)
		"building":
			m.set_shader_parameter("tint", AMBER)
			m.set_shader_parameter("tint_mix", 0.45)
			m.set_shader_parameter("alpha", 0.46)
			m.set_shader_parameter("hatch", 0.16)
		"ready":
			m.set_shader_parameter("tint", OLIVE)
			m.set_shader_parameter("tint_mix", 0.40)
			m.set_shader_parameter("alpha", 0.58)
			m.set_shader_parameter("pulse", 1.0)
	_ghosts[key] = m
	return m

static func state_color(state: String) -> Color:
	match state:
		"valid", "ready": return OLIVE
		"invalid": return RED
		"building": return AMBER
	return BONE
