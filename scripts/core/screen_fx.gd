extends Node
## Screen treatment. Since art direction decision D8 the defaults are native resolution,
## light grain, the zone grade, a gentle contrast curve and a light vignette
## (Documentation/ArtDirection/LIGHTING_STANDARDS.md section 7); the PSX-era effects
## below stay as player settings, off by default.
## The 3D view renders at a lower internal resolution and is upscaled smoothly and
## sharpened (a blocky nearest-style upscale is an opt-in setting); a full-screen
## pass adds the zone grade, a contrast curve, film grain, a light vignette, optional
## scanlines and a reduced-colour ordered dither. Every effect has
## a setting in Game.settings, and F8 (`post_fx`) turns the whole stack off so
## assets can be reviewed without it. Bloom lives in the world Environment.

const SHADER := preload("res://shaders/screen_fx.gdshader")
## Neutral grade, used outside raids and while post-processing is off.
const NEUTRAL := {"tint": Color(1, 1, 1), "sat": 1.0, "lift": 0.0}

## Texels per repeat of a surface texture (the addon's default).
const PSX_TEXELS := 128.0

## Upscaler choices for the 3D view (Game.settings.upscaler, and the settings menus).
## Auto keeps the original behaviour: FSR 1.0 below native scale, bilinear at native.
## FSR 2.2 is temporal (it uses motion vectors and jitter), so it also works at native scale as anti-aliasing.
const UPSCALERS := [["Auto", 0], ["FSR 2.2", 1], ["FSR 1.0", 2], ["Bilinear", 3]]

var _layer: CanvasLayer
var _rect: ColorRect
var _mat: ShaderMaterial
var _grade := NEUTRAL.duplicate()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer = CanvasLayer.new()
	# Above the heat shimmer (-1), below the HUD and menus (1+), so text stays clean.
	_layer.layer = 0
	add_child(_layer)
	_rect = ColorRect.new()
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_rect.material = _mat
	_layer.add_child(_rect)
	Game.settings_changed.connect(apply)
	get_tree().root.size_changed.connect(apply)
	apply()

func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("post_fx"):
		Game.set_setting("post_fx", not bool(Game.settings.post_fx))

func enabled() -> bool:
	return bool(Game.settings.get("post_fx", true))

## Called by the zone grade controller each frame. tint is a colour multiplier,
## sat a saturation factor, lift how far shadows are raised toward the tint.
func set_grade(tint: Color, sat: float, lift: float) -> void:
	_grade = {"tint": tint, "sat": sat, "lift": lift}
	if enabled():
		_push_grade()

func clear_grade() -> void:
	set_grade(NEUTRAL.tint, NEUTRAL.sat, NEUTRAL.lift)

## Engine scaling mode for an UPSCALERS choice at a render scale. The blocky retro upscale
## needs the plain bilinear image to snap, so it overrides the choice.
static func scaling_mode(choice: int, scale: float, blocky: bool) -> int:
	if blocky:
		return Viewport.SCALING_3D_MODE_BILINEAR
	match choice:
		1: return Viewport.SCALING_3D_MODE_FSR2
		2: return Viewport.SCALING_3D_MODE_FSR
		3: return Viewport.SCALING_3D_MODE_BILINEAR
	return Viewport.SCALING_3D_MODE_FSR if scale < 0.999 else Viewport.SCALING_3D_MODE_BILINEAR

func apply() -> void:
	var on := enabled()
	var root := get_tree().root
	var scale := clampf(float(Game.settings.get("render_scale", 1.0)), 0.25, 1.0) if on else 1.0
	var blocky := bool(Game.settings.get("blocky_upscale", false))
	# With the treatment off the 3D view is shown as rendered, so no upscaler (choice 3 = bilinear).
	var choice := int(Game.settings.get("upscaler", 0)) if on else 3
	root.scaling_3d_mode = scaling_mode(choice, scale, blocky)
	root.scaling_3d_scale = scale
	_rect.visible = on
	_mat.set_shader_parameter("internal_res", Vector2(root.size) * scale)
	_mat.set_shader_parameter("block", 1.0 if blocky else 0.0)
	_mat.set_shader_parameter("sharpen", float(Game.settings.get("sharpen", 0.0)))
	_mat.set_shader_parameter("grain", float(Game.settings.get("grain", 0.15)))
	_mat.set_shader_parameter("dither", float(Game.settings.get("dither", 0.0)))
	_mat.set_shader_parameter("scanlines", float(Game.settings.get("scanlines", 0.0)))
	_mat.set_shader_parameter("vignette", 0.3)
	_apply_psx(on and bool(Game.settings.get("psx", false)))
	_push_grade()

## Drives the psx_visuals addon's shader globals (read by shaders/psx.gdshaderinc).
## Zero switches an effect off. The addon's post-process autoload stays unused: it
## would dither the HUD, and this pass already dithers the 3D view.
func _apply_psx(on: bool) -> void:
	var wobble := clampf(float(Game.settings.get("psx_wobble", 0.5)), 0.0, 1.0) if on else 0.0
	# Grid steps per field of view: 256 (the addon's default) at 0.5, 128 at full wobble.
	_set_global(&"psx_precision_xy", 128.0 / wobble if wobble > 0.01 else 0.0)
	_set_global(&"psx_affine_strength", float(Game.settings.get("psx_affine", 0.6)) if on else 0.0)
	_set_global(&"psx_precision_uv", PSX_TEXELS if on and bool(Game.settings.get("psx_texels", true)) else 0.0)

func _set_global(param: StringName, value: float) -> void:
	RenderingServer.global_shader_parameter_set(param, value)

func _push_grade() -> void:
	var t: Color = _grade.tint
	_mat.set_shader_parameter("grade_tint", Vector3(t.r, t.g, t.b))
	_mat.set_shader_parameter("grade_sat", _grade.sat)
	_mat.set_shader_parameter("grade_lift", _grade.lift)
