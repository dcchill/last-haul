extends MeshInstance3D
## One depth-tested label for the local player's current interaction.
const HEIGHT := 84
const FONT_SIZE := 32
const MAX_TEXT := 800

var screen: SubViewport
var face: Control
var surface: StandardMaterial3D
var target: Node3D
var anchor: Vector3
var caption := ""
var progress := 0.0
var opacity := 0.0
var key_label := ""
var key_width := 0

func _ready() -> void:
	name = "WorldPrompt"
	top_level = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	hide()

func _build() -> void:
	screen = SubViewport.new()
	screen.disable_3d = true
	screen.transparent_bg = true
	screen.gui_disable_input = true
	screen.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(screen)
	face = Control.new()
	face.draw.connect(_paint)
	screen.add_child(face)
	surface = StandardMaterial3D.new()
	surface.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	surface.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	surface.disable_fog = true
	surface.albedo_texture = screen.get_texture()
	surface.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	mesh = QuadMesh.new()
	material_override = surface

func _process(dt: float) -> void:
	var p := get_parent() as Player
	var cam := get_viewport().get_camera_3d()
	if p.ui_open or p.dead or not p.input_enabled or p.seated() \
			or get_tree().paused or cam == null or (cam != p.camera and cam != p.view.chase):
		_clear()
		return
	var active := p.world_prompt and is_instance_valid(p.focus) and not p.focus.is_queued_for_deletion()
	if active:
		if screen == null:
			_build()
		target = p.focus
		anchor = p.focus_anchor
		_update_text(p.focus_prompt.trim_prefix("[F] "), p.hold_fraction(), p.interaction_key())
	elif not visible or not is_instance_valid(target) or p.focus != null or progress > 0.0:
		_clear()
		return
	var point := target.to_global(anchor)
	var view := cam.get_camera_transform()
	var depth := (view.origin - point).dot(view.basis.z)
	if depth <= cam.near * 2.0:
		_clear()
		return
	var goal := 1.0 if active else 0.0
	opacity = goal if Game.settings.ui_reduce_motion else move_toward(opacity, goal, dt * 12.0)
	if opacity <= 0.0:
		_clear()
		return
	# Lift off the surface and keep the near edge clear of the reticle.
	var lift := minf(depth * 0.16, 0.22)
	var projection := cam.get_camera_projection()
	var height := minf((depth - lift) * 0.102 / projection.y.y, 0.28)
	var width := height * screen.size.x / HEIGHT
	var right_edge := (depth - lift) * 0.95 / projection.x.x
	var x := minf(width * 0.5 + height * 0.45, right_edge - width * 0.5)
	var offset := Vector3(x, height * 1.2, lift)
	global_transform = Transform3D(view.basis.scaled_local(Vector3(width, height, 1)), point + view.basis * offset)
	surface.albedo_color.a = opacity
	show()

func _clear() -> void:
	if visible:
		hide()
	target = null
	opacity = 0.0

func _update_text(text: String, fraction: float, key := "") -> void:
	if key_label == key and caption == text and progress == fraction:
		return
	if caption != text or key_label != key:
		caption = text
		key_label = key
		key_width = 0 if key == "" else maxi(52, ceili(UITheme.text_width(key, FONT_SIZE)) + 28)
		var width := ceili(UITheme.font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x)
		screen.size = Vector2i(mini(width, MAX_TEXT) + (key_width + 56 if key_width else 44), HEIGHT)
		face.size = screen.size
	progress = fraction
	face.queue_redraw()
	screen.render_target_update_mode = SubViewport.UPDATE_ONCE

func _paint() -> void:
	var rect := Rect2(Vector2.ZERO, face.size)
	face.draw_rect(rect, UITheme.SHADOW)
	face.draw_rect(rect, UITheme.LINE, false, 3)
	var font := UITheme.font()
	if key_width:
		face.draw_rect(Rect2(16, 16, key_width, 52), UITheme.ACCENT)
		face.draw_string(font, Vector2(16, 53), key_label, HORIZONTAL_ALIGNMENT_CENTER, key_width, FONT_SIZE, UITheme.INK)
	var x := 34 + key_width if key_width else 22
	var split := caption.find(" ")
	var verb := caption.left(split + 1)
	face.draw_string(font, Vector2(x, 53), verb, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, UITheme.ACCENT)
	var start := x + font.get_string_size(verb, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	face.draw_string(font, Vector2(start, 53), caption.substr(split + 1), HORIZONTAL_ALIGNMENT_LEFT,
		face.size.x - start - 16, FONT_SIZE, UITheme.TEXT, TextServer.JUSTIFICATION_NONE,
		TextServer.DIRECTION_AUTO, TextServer.ORIENTATION_HORIZONTAL, TextServer.OVERRUN_TRIM_ELLIPSIS)
	if progress > 0.0:
		face.draw_rect(Rect2(0, HEIGHT - 6, face.size.x * progress, 6), UITheme.ACCENT)
