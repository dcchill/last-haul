extends RefCounted
## HAHA is a switch on the worn item. Keep its state separate from the scope and save data.
const SHADER := preload("res://assets/shaders/thermal/thermal_visor.gdshader")

var helmet: ItemStack
var _screen: MeshInstance3D
var _material: ShaderMaterial
var _mask: int
var _environment: Environment
var _refresh := 0.0

func toggle(player: Player) -> void:
	var worn := player.loadout.get_slot("helmet")
	if worn == null or worn.id != "helmet_haha":
		return
	if worn.durability <= 0.0:
		player.condition.notice.emit("HAHA visor damaged", "warn")
		return
	if helmet == null and not player.camera.current:
		player.condition.notice.emit("Switch to first person to use HAHA", "info")
		return
	helmet = worn if helmet == null else null
	Sfx.play("relay_click", -12.0, 0.02)
	player.condition.notice.emit("HAHA  ·  White hot" if helmet else "HAHA  ·  Off", "info")

func update(player: Player, dt: float) -> void:
	if helmet == null and not imaging():
		return
	if helmet != null and (helmet != player.loadout.get_slot("helmet") or helmet.durability <= 0.0):
		helmet = null
	var cam := player.camera
	if helmet == null or not cam.current or player.ui_open or player.tablet_active \
			or player.weapons.scope_overlay() > 0.0 or player.binoculars_active():
		_stop(cam)
		return
	var sensor := player.weapons.thermal
	if not imaging():
		if _screen == null:
			_build(cam)
		_mask = cam.cull_mask
		_environment = cam.environment
		cam.cull_mask = (_mask | ThermalSignature.PROXY_LAYER) & ~Zone.CHARACTER_LAYER
		cam.environment = sensor.thermal_environment()
		ThermalSignature.set_imaging(true)
		_screen.show()
		_refresh = 0.0
	_refresh -= dt
	if _refresh <= 0.0:
		_refresh = 1.0 / maxf(1.0, float(ThermalOptic.cfg().get("update_hz", 10.0)))
		sensor.refresh_signatures(cam)
		_material.set_shader_parameter("ambient_c", sensor.ambient_c)
		_material.set_shader_parameter("floor_c", ThermalOptic.floor_c(sensor.ambient_c))
		_material.set_shader_parameter("span_c", ThermalOptic.span_c(sensor.ambient_c))
		_material.set_shader_parameter("bloom", sensor.bloom)

func imaging() -> bool:
	return is_instance_valid(_screen) and _screen.visible

func shutdown(cam: Camera3D) -> void:
	helmet = null
	_stop(cam)

func _stop(cam: Camera3D) -> void:
	if not imaging():
		return
	_screen.hide()
	cam.cull_mask = _mask
	cam.environment = _environment
	_environment = null
	ThermalSignature.set_imaging(false)

func _build(cam: Camera3D) -> void:
	_material = ShaderMaterial.new()
	_material.shader = SHADER
	_material.render_priority = Material.RENDER_PRIORITY_MIN
	_screen = MeshInstance3D.new()
	_screen.name = "ThermalVisor"
	var quad := QuadMesh.new()
	quad.size = Vector2(2, 2)
	_screen.mesh = quad
	_screen.material_override = _material
	_screen.layers = PlayerBody.FP_ONLY_LAYER
	_screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_screen.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_screen.position.z = -0.1
	cam.add_child(_screen)
