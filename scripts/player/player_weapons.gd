class_name PlayerWeapons
extends Node
## Weapon handling: equip/holster, firing modes (semi/auto/pump), magazine and
## per-shell reloads, ammo types, ADS, recoil, spread and a procedural viewmodel.

signal fired(weapon_id: String)
signal hit_confirmed(kind: String)
signal notice(text: String, kind: String)

const HIP_POS := Vector3(0.16, -0.19, -0.36)
const VIEWMODEL_DEPTH := 0.92
const VIEWMODEL_RIGHT := 0.025
const VIEWMODEL_UP := 0.02
const SWAP_TIME := 0.32
const FLASH_TIME := 0.05
const SHOT_RETRIGGER_BLEND := 0.035
const SCOPE_LENS_SHADER := preload("res://scripts/player/scope.gdshader")
const REFLEX_SHADER := preload("res://scripts/player/reflex.gdshader")
var _reflex: ShaderMaterial
const ARDisplay := preload("res://scripts/player/ar_display.gd")
var ar_display: ARDisplay

var player: Player
var _profile_pose := false
var _pose_usec := 0
var viewmodel: Node3D
var model: Node3D
## Shared by the two presentations of this assembly, released on swap.
var held_meshes := {}
var _camera_fade: Array[MeshInstance3D] = []
const ViewHands := preload("res://scripts/player/view_hands.gd")
const AKMotion := preload("res://scripts/player/ak47_motion.gd")
var _ak: AKMotion
const M4Motion := preload("res://scripts/player/m4_motion.gd")
var _m4: M4Motion
const P9Motion := preload("res://scripts/player/p9_motion.gd")
var _p9: P9Motion
const Handling := preload("res://scripts/player/weapon_handling.gd")
var _handling: Handling
## Sampled once, even when only the third-person model is visible.
var grip_hands: Handling.Hands
var arms: ViewHands
var carry_model: Node3D
var flash: Node3D
var flash_light: OmniLight3D
var _scope_viewport: SubViewport
var _scope_camera: Camera3D
var _scope_texture: ViewportTexture
var _scope_display: MeshInstance3D
var _scope_center := Vector3.ZERO
## Half the lens quad's width, metres.
var _scope_radius := 0.0
## The zone's environment without tonemapping, so the lens picture is only tonemapped once.
var _scope_env: Environment

var slot := ""           # "primary" | "secondary" | "" (holstered)
var stack: ItemStack = null
var wdef: Dictionary = {}
var state := "idle"      # idle, drawing, holstering, reloading, pumping, lowered
var state_t := 0.0
var _draw_target := ""
var ads_t := 0.0
var _fire_cd := 0.0
var _bloom := 0.0
var _recoil_accum := 0.0
var _sway_t := 0.0
## Physical free-aim (DPMFreeAim): the weapon aims inside a region around the camera.
var aim := DPMFreeAim.new()
var low_ready := false
var _ready_w := 0.0
var _idle_t := 0.0
var _prefs := {}
var handling := {}
var _free_active := false
# Viewmodel animation. The "pose" is a critically damped follow of the target
# pose (no overshoot, smooth starts/stops); the "spring" layer is underdamped
# and receives impulses (recoil, mouse inertia, landings, reload jolts) so the
# weapon reacts with weight and settles naturally.
const POSE_W := 17.0
const SPR_POS_K := 170.0
const SPR_ROT_K := 150.0
var _pose_pos := Vector3.ZERO
var _pose_pos_v := Vector3.ZERO
var _pose_rot := Vector3.ZERO
var _pose_rot_v := Vector3.ZERO
var _spr_pos := Vector3.ZERO
var _spr_pos_v := Vector3.ZERO
var _spr_rot := Vector3.ZERO
var _spr_rot_v := Vector3.ZERO
var _shot_pose := Transform3D.IDENTITY
var _shot_from := Transform3D.IDENTITY
var _shot_blend := 0.0
var _presentation_origin := Vector3.INF
var _presentation_seated := false
var _presentation_suspended := false
var _inertia_stack: ItemStack
var _assembly_kg := 0.0
var _stride_preview := -1.0
var _vel_local := Vector3.ZERO
var _sprint_w := 0.0
var _gait_w := 0.0
var _lower_w := 0.0
var _was_on_floor := true
var _was_crouching := false
var _prev_vy := 0.0
var _arm_l := Vector3.ZERO
var _arm_r := Vector3.ZERO
var _arm_l_base := Vector3.ZERO
var _mag_rest := Vector3.ZERO
var _mag_rest_rot := Vector3.ZERO
var _act_rest := Vector3.ZERO
var _cycle_tween: Tween
var _semi_ready := true
var _needs_pump := false
var _reload_empty := false
var _shell_loading := false
var _reload_events: Array = []
var _wall_pull := 0.0
var _flash_t := 0.0
var _lowered_for_item := false
var pending_ammo := ""
## Rounds left in the current burst ("burst" fire mode).
var _burst_left := 0
## The build the current model was made from.
var _signature := ""
var rocket_lock := Rocket.Lock.new()
var shots_fired := 0
## Public presentation sample carried on the existing co-op snapshot. The
## sequence is the authoritative shot count; the receiver never commits ammo.
var confirmed_shot: Array = []
var _seen_confirmed_shot := -1
var hits := 0
var optic_powered := true
var _scope_zoom := 1.0
var _scope_zoom_target := 1.0
var _riser_active := false
var _magnifier: Node3D
var _magnifier_rest: Transform3D
var _magnifier_out := false
var _flip := 0.0
var aim_held := false
var _sights_by_weapon := {}

func wants_sights() -> bool:
	if ar_display:
		return true
	return stack != null and _sights_by_weapon.get(stack.get_meta("handle",stack.uid),false)

func _unhandled_input(event: InputEvent) -> void:
	if not player or player.remote or not aim_held or not player.view.third_person or not stack \
			or not Input.is_action_pressed("aim") or player.ui_open or not player.input_enabled or player.seated():
		return
	if event.is_action_pressed("scope_zoom_in") or event.is_action_pressed("scope_zoom_out"):
		_sights_by_weapon[stack.get_meta("handle",stack.uid)] = event.is_action_pressed("scope_zoom_in")
		get_viewport().set_input_as_handled()

func _stage_input(held: bool) -> void:
	aim_held = held
	if held and player.view.third_person and stack:
		if Input.is_action_just_pressed("scope_zoom_in"):
			_sights_by_weapon[stack.get_meta("handle",stack.uid)] = true
		elif Input.is_action_just_pressed("scope_zoom_out"):
			_sights_by_weapon[stack.get_meta("handle",stack.uid)] = false
var _laser_screen_point := Vector2.ZERO
var _laser_visible := false
var _clear_time := 1.0
## Reload speed is fixed when a reload starts, so timing, pose and parts can't drift apart.
var _reload_scale := 1.0
var _shots_since_reload := 0
var _shells_in := 0
## Malfunction decisions use their own stream so they replay from the raid seed.
var _rel_rng := RandomNumberGenerator.new()
## The M-77's integrated thermal optic (inactive for every other weapon).
var thermal: ThermalScope
## E-Frame stabilization multipliers for the weapon in hand (EFrame). All 1.0 without a module.
var _eframe: Dictionary = EFrame.NONE
const INSPECT_TIME := 2.4
## Aim drift of an unsupported gun, in degrees, before any modifier.
const SWAY_DEG := 0.05
const EXHAUSTED_SWAY_DEG := 0.04
## The switch on lasers and the stabiliser. On unless the player turns it off.
var device_on := true
## Which conditional attachment effects are applied to `wdef` right now.
var _state := {}

func _ready() -> void:
	viewmodel = Node3D.new()
	viewmodel.name = "ViewModel"
	# Both the gun and the wrist bones are posed in _process. Interpolating
	# the rigid meshes between physics ticks makes them trail the skin.
	viewmodel.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	player.camera.add_child(viewmodel)
	_scope_viewport = SubViewport.new()
	_scope_viewport.size = Vector2i(512, 512)
	# Linear HDR, tonemapped once with the rest of the frame.
	_scope_viewport.use_hdr_2d = true
	_scope_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_scope_viewport.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS
	_scope_viewport.world_3d = player.camera.get_world_3d()
	add_child(_scope_viewport)
	_scope_camera = Camera3D.new()
	_scope_camera.near = player.camera.near
	_scope_camera.far = player.camera.far
	_scope_camera.cull_mask = player.camera.cull_mask & ~PlayerBody.FP_ONLY_LAYER
	_scope_camera.set_cull_mask_value(2, false)
	_scope_camera.current = true
	_scope_viewport.add_child(_scope_camera)
	_scope_texture = _scope_viewport.get_texture()
	# Only an active visor or thermal scope should see the signature layer.
	player.camera.cull_mask &= ~ThermalSignature.PROXY_LAYER
	thermal = ThermalScope.new()
	thermal.name = "ThermalScope"
	thermal.weapons = self
	add_child(thermal)
	thermal.notice.connect(func(text: String, kind: String): notice.emit(text, kind))
	player.loadout.changed.connect(_on_loadout_changed)
	_rel_rng.seed = hash("reliability-%d" % int(Game.raid.conditions.get("seed", 1))) if Game.raid else 1

func equip_initial() -> void:
	var first := "primary" if player.loadout.slots["primary"] != null else ("secondary" if player.loadout.slots["secondary"] != null else "")
	_set_weapon("" if player.safe_mode else first)
	state = "drawing"
	state_t = 0.0

# ------------------------------------------------------------------ queries

func is_aiming() -> bool:
	return ads_t > 0.5 and state in ["idle", "pumping"]

func target_fov() -> float:
	var base: float = Game.settings.fov
	if stack == null:
		return base
	var ads_fov := float(wdef.get("ads_fov", base))
	if _scoped():
		return lerpf(base, base - 6.0, _ease(ads_t))
	return lerpf(base, ads_fov, _ease(ads_t))

func _scoped() -> bool:
	if _magnifier_out or _flip > 0.0:
		return false
	return stack != null and model != null and (_riser_active or model.get_meta("sight_kind", "") == "scope")

func _effective_scope_zoom() -> float:
	if _magnifier_out or _flip > 0.0:
		return 1.0
	return _scope_zoom * (WeaponParts.riser_magnification(stack) if _riser_active else 1.0)

func sensitivity_mult() -> float:
	if stack == null:
		return 1.0
	return lerpf(1.0, target_fov() / Game.settings.fov, ads_t) / lerpf(1.0, _effective_scope_zoom(), scope_overlay()) * lerpf(1.0, float(Game.settings.get("aim_ads_sens", 1.0)), _ease(ads_t))

# ------------------------------------------------------------------ free aim

## One mouse movement in degrees (x right, y up). Returns what the camera should turn by:
## all of it when free-aim is off, otherwise only what the weapon's region does not absorb.
func free_input(delta: Vector2) -> Vector2:
	if not _free_active:
		return delta
	return aim.feed(delta) * float(_prefs.get("camera", 1.0))

func free_aim_available() -> bool:
	return stack != null and model != null and not player.carrying_bulky() and not player.seated() and not player.view.third_person and not player.swimming()

## The gameplay modifiers on handling. Instability itself already lives in condition.sway_mult()
## (injury, cold, HELIX, character), so only recovery speed is derived from it, with caps.
func _handling_mods() -> Dictionary:
	var caps: Dictionary = DPMHandling.data().modifier_caps
	var sway := clampf(player.condition.sway_mult(), 0.5, float(caps.sway_max))
	var freq := 1.0 / sqrt(sway)
	if player.exhausted:
		freq *= 0.9
	var load_over := clampf((player.carried_weight() - player.dpm.cfg.reference_load) / maxf(1.0, player.dpm.cfg.reference_load), 0.0, 1.0)
	freq *= 1.0 - 0.1 * load_over
	return {"freq_mult": freq, "free_mult": clampf(1.0 / sqrt(sway), 0.0, 1.0) if sway > 1.0 else 1.0}

func _update_free_aim(dt: float) -> void:
	_prefs = DPMHandling.prefs(Game.settings)
	_free_active = free_aim_available()
	if not _free_active:
		if aim.intended != Vector2.ZERO or aim.actual != Vector2.ZERO:
			aim.reset()
		_ready_w = move_toward(_ready_w, 0.0, dt * 4.0)
		return
	var cfg: Dictionary = DPMHandling.data().free_aim
	var ads := _ease(ads_t)
	_idle_t += dt
	var delay := float(_prefs.low_ready_delay)
	var auto_low := delay > 0.0 and _idle_t > delay and ads_t < 0.05
	_ready_w = move_toward(_ready_w, 1.0 if (low_ready or auto_low) else 0.0, dt * float(DPMHandling.data().low_ready.rate))
	handling = DPMHandling.profile(wdef, _inertia_kg(), ads, _prefs, _handling_mods())
	var lim: Vector2 = handling.limit
	# Sprinting, using an item or a lowered weapon carry no free aim; the camera takes the weapon's offset.
	var carried := player.sprinting or _lowered_for_item or busy_with_item() or state in ["holstering", "drawing"]
	# Free aim is its own mode: normal aim keeps the weapon on the camera until the free_aim key is held.
	var wants_free := String(Game.settings.get("aim_free_mode", "hold")) == "always" or (Input.is_action_pressed("free_aim") and player.input_enabled and not player.ui_open)
	var free_w := (1.0 - _ease(_ready_w)) * (0.0 if carried or not wants_free else 1.0)
	aim.target_limit = (lim * maxf(free_w, 0.0)).max(Vector2(0.01, 0.01))
	aim.soft = float(cfg.soft_threshold)
	aim.base_share = float(cfg.get("camera_base_share", 0.0))
	aim.absorb_rate = float(cfg.ads_absorb_rate)
	aim.freq = handling.freq
	aim.damping = handling.damping
	aim.drag = handling.drag
	aim.max_dev = handling.max_dev
	aim.autocenter = float(cfg.hip_autocenter)
	var turn := aim.step(dt, _idle_t < 0.6) * float(_prefs.camera)
	if turn != Vector2.ZERO:
		player.turn_camera(turn)
	# Roll follows the weapon's sideways swing, small and never from ADS.
	player.free_aim_roll = deg_to_rad(aim.roll_deg(float(cfg.roll_gain), float(cfg.max_camera_roll_deg)) * float(_prefs.roll) * (1.0 - ads))

## The weapon's real aim: the camera turned by the physical weapon's offset.
func aim_basis() -> Basis:
	var cb := player.camera.global_basis
	if not _free_active:
		return cb
	return cb * Basis(Vector3.UP, -deg_to_rad(aim.actual.x)) * Basis(Vector3.RIGHT, deg_to_rad(aim.actual.y))

func busy_with_item() -> bool:
	return player.condition.using_item()

func scope_overlay() -> float:
	if not _scoped() or player.carrying_bulky():
		return 0.0
	var k := clampf((ads_t - 0.6) / 0.4, 0.0, 1.0)
	if player and player.view and player.view.third_person:
		k *= smoothstep(.84,1.0,player.view.sights)
	return k

func scope_magnification() -> int:
	return roundi(_effective_scope_zoom())

## Keep the zoom readout clear of the actual moving picture. HUD coordinates
## may be scaled independently of the render target.
func scope_label_y(height: float) -> float:
	var lens := viewmodel.transform * (model.transform * _scope_center)
	var focal := 0.5 * height / tan(deg_to_rad(player.camera.fov) * 0.5)
	var lower_rim := (_scope_radius - lens.y) * focal / maxf(player.camera.near, -lens.z)
	return minf(height - 30.0, height * 0.5 + maxf(78.0, lower_rim + 22.0))

func laser_visible() -> bool:
	return _laser_visible

func laser_screen_point() -> Vector2:
	return _laser_screen_point

## Where the shot will actually go relative to screen centre, in degrees
## (x = yaw left, y = pitch up). Optics draw their aim point here.
func aim_offset_deg() -> Vector2:
	return _aim_sway_offset()

func dot_sight() -> bool:
	return has_electronic_optic() and optic_powered and ads_t > 0.9 and (not player or not player.view or not player.view.third_person or player.view.sights > .98)

## Red-dot sights run on a battery; scopes and irons don't.
func has_electronic_optic() -> bool:
	return stack != null and model != null and (stack.parts.has("magnifier") or model.get_meta("sight_kind", "") == "dot")

## Whether there is anything to aim through: a working dot, or sights that line up.
func can_aim() -> bool:
	return stack != null and ((optic_powered if has_electronic_optic() else _scoped()) or WeaponParts.irons(stack))

## Re-checks the optic against the weapon's temperature and battery.
func update_optic() -> void:
	if ar_display:
		optic_powered = AROptic.powered(ar_display.part)
		return
	if not has_electronic_optic():
		optic_powered = true
		return
	var on := Reliability.optic_on(stack, optic_powered)
	if on != optic_powered:
		optic_powered = on
		if on:
			notice.emit("Optic back on", "good")
		elif stack.battery <= 0.01:
			notice.emit("Optic dead: battery flat. Fit a new one", "warn")
		else:
			notice.emit("Optic failed: battery too cold. Warm it or fit a fresh one", "warn")

func ammo_def() -> Dictionary:
	if stack == null:
		return {}
	return ItemDB.ammo(stack.ammo_type)

func reserve_count() -> int:
	if stack == null:
		return 0
	return player.loadout.count_item(stack.ammo_type)

func compatible_carried_ammo() -> Array:
	if stack == null:
		return []
	var out := []
	for id in ItemDB.ammo_ids_for_caliber(wdef.caliber):
		if player.loadout.count_item(id) > 0:
			out.append(id)
	return out

# ------------------------------------------------------------------ equip

func _on_loadout_changed() -> void:
	_eframe = EFrame.for_loadout(player.loadout, wdef)
	# Weapon removed or swapped via inventory; bulky item picked up or dropped.
	if player.carrying_bulky():
		if carry_model == null:
			_show_carry()
		return
	elif carry_model != null:
		carry_model.queue_free()
		carry_model = null
		if slot != "":
			_set_weapon(slot)
			state = "drawing"
			state_t = 0.0
	if slot != "" and player.loadout.slots[slot] != stack:
		_set_weapon(slot if player.loadout.slots[slot] != null else _fallback_slot())
		state = "drawing"
		state_t = 0.0
	elif stack != null and WeaponParts.signature(stack) != _signature:
		# Parts were swapped on the weapon in hand.
		_cancel_reload()
		_set_weapon(slot)
		state = "drawing"
		state_t = 0.0
	elif stack != null and model:
		WeaponModels.update_condition(model, stack)
	elif slot == "" and stack == null and not _lowered_for_item and state != "holstering":
		var fb := _fallback_slot()
		if fb != "" and state == "idle" and player.loadout.slots[fb] != null and _draw_target == "":
			pass

func _fallback_slot() -> String:
	for s in ["primary", "secondary"]:
		if player.loadout.slots[s] != null:
			return s
	return ""

func _set_weapon(s: String) -> void:
	if ar_display:
		ar_display.blank()
		AROptic.stow(ar_display.part)
		ar_display = null
	elif player.remote:
		AROptic.stow(AROptic.fitted(stack))
	aim_held = false
	rocket_lock.clear()
	_burst_left = 0
	if model:
		model.queue_free()
		model = null
	_scope_display = null
	_reflex = null
	slot = s
	stack = player.loadout.slots.get(s) if s != "" else null
	_inertia_stack = stack
	_assembly_kg = _measure_inertia_kg() if stack else 0.0
	_state = _conditions()
	wdef = WeaponParts.effective(stack, _state) if stack else {}
	_eframe = EFrame.for_loadout(player.loadout, wdef)
	_signature = WeaponParts.signature(stack)
	thermal.on_weapon(stack)
	_scope_viewport.size = Vector2i.ONE * scope_resolution()
	player.aim_flashlight(null)
	ads_t = 0.0
	var zoom := WeaponParts.zoom_range(stack)
	_scope_zoom = zoom.x
	_scope_zoom_target = zoom.x
	_riser_active = false
	_magnifier = null
	_magnifier_out = false
	_flip = 0.0
	_laser_visible = false
	_needs_pump = false
	_shell_loading = false
	_reload_events.clear()
	pending_ammo = ""
	optic_powered = true
	_ak = null
	_m4 = null
	_p9 = null
	_handling = null
	held_meshes.clear()
	var previous_hands := grip_hands
	grip_hands = null
	_reset_presentation_response()
	_flash_t = 0.0
	if stack == null:
		return
	# The experimental HD mesh clips through the first-person camera.
	model = WeaponModels.build_stack(stack, stack.id != "rifle_ak47")
	if not player.remote:
		WeaponModels.align_held_meshes(model, held_meshes)
	_camera_fade.clear()
	# This overlay crosses the first-person camera during the alternate zoom pose.
	if stack.id == "rifle_ak47" and model.has_node("Part_mount") and not model.has_node("Optic"):
		for mesh in model.get_node("Part_mount").find_children("*", "MeshInstance3D", true, false):
			_camera_fade.append(mesh)
	viewmodel.add_child(model)
	if wdef.get("pose", stack.id) == "rifle_ak47":
		_ak = AKMotion.new(model)
	elif model.has_meta("cransh"):
		_m4 = M4Motion.new(model)
	# Cache the closed socket before posing an empty pistol with its slide back.
	var act := model.get_node_or_null("Action") as Node3D
	if act:
		_act_rest = act.position
		act.set_meta("base_z", act.position.z)
	if stack.id == "pistol_p9" and not player.remote and model.has_node("Body/Barrel"):
		_p9 = P9Motion.new(model)
	if wdef.get("pose", stack.id) in Handling.Carry.PROFILE:
		_handling = Handling.new(stack, model, _p9.rig if _p9 else null)
	if _p9:
		for path in ["Body/Barrel", "Mag/Round"]:
			_handling.hands.profile.moving[path] = model.get_node(path)
	grip_hands = _handling.hands if _handling else Handling.Hands.new(stack, model)
	grip_hands.inherit_pose(previous_hands)
	var left := model.get_node_or_null("GripL") as Node3D
	var right := model.get_node_or_null("GripR") as Node3D
	_arm_r = right.position if right else Vector3.ZERO
	_arm_l_base = left.position if left else _arm_r
	_arm_l = _arm_l_base
	_build_flash()
	for mi in model.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.layers = 2
	_magnifier = model.get_node_or_null("Part_magnifier") as Node3D
	if _magnifier:
		_magnifier_rest = _magnifier.transform
	if has_electronic_optic():
		_build_reflex()
		var unit := AROptic.fitted(stack)
		if unit and _reflex and not player.remote:
			ar_display = ARDisplay.new(unit, model, _reflex)
			optic_powered = AROptic.powered(unit)
	if _scoped() or WeaponParts.riser_magnification(stack) > 1.0:
		_build_scope_display()
	var mag := model.get_node_or_null("Mag") as Node3D
	if mag:
		_mag_rest = mag.position
		_mag_rest_rot = mag.rotation
	# Start from the lowered "off-screen" pose so the draw animation rises in.
	_pose_pos = HIP_POS + _LOWERED_POS
	_pose_rot = _LOWERED_ROT
	if grip_hands.top_grip:
		_pose_rot = Handling.FMG_CARRY_ROT
	if _ak or _p9:
		_pose_pos = HIP_POS
		_pose_rot = Vector3.ZERO
	_pose_pos_v = Vector3.ZERO
	_pose_rot_v = Vector3.ZERO
	model.position = _pose_pos
	model.rotation = _pose_rot

const _LOWERED_POS := Vector3(0.06, -0.32, 0.07)
const _LOWERED_ROT := Vector3(-0.8, 0.35, 0.55)

func _pose_view_arms() -> void:
	if not viewmodel.is_visible_in_tree() or DisplayServer.get_name() == "headless":
		return
	var show_hands := not player.carrying_bulky() and not player.traversing() and not _lowered_for_item
	if arms == null:
		arms = ViewHands.new()
		viewmodel.add_child(arms)
	if player.body and player.body.parcel_pose>=0:
		arms.show()
		arms.empty(player.body)
		return
	arms.visible = show_hands
	if not arms.visible:
		return
	if model == null or player.helix.hands_busy():
		arms.empty(player.body)
	elif model.visible and grip_hands:
		grip_hands.pose(arms, model.transform)
	elif model.visible:
		arms.hold(model.transform, _arm_l, _arm_r, _arm_l_base.distance_to(_arm_r) > 0.12,
			_ak, _m4.wrist if _m4 else Transform3D.IDENTITY, _m4.fingers if _m4 else null)
	else:
		arms.hide()

func _build_flash() -> void:
	var mz := model.get_node_or_null("Muzzle") as Marker3D
	flash = Node3D.new()
	flash.name = "MuzzleFlash"
	var mk := MeshKit.new()
	for i in 4:
		mk.push_at(Vector3.ZERO, Vector3(0, 0, i * 45.0))
		mk.box("muzzle", Vector3(0, 0, -0.04), Vector3(0.09, 0.012, 0.1))
		mk.pop()
	mk.tube("muzzle", Vector3.ZERO, Vector3(0, 0, -0.14), 0.03, 0.0, 6)
	flash.add_child(mk.build_instance(false))
	flash.position = mz.position if mz else Vector3(0, 0, -0.5)
	flash.position += model.get_meta("flash_offset",Vector3.ZERO)
	flash.visible = false
	model.add_child(flash)
	flash_light = OmniLight3D.new()
	flash_light.name = "PulseLight"
	flash_light.light_color = Color(1.0, 0.75, 0.45)
	flash_light.omni_range = 7.0
	flash_light.light_energy = 0.0
	flash_light.shadow_enabled = false
	# Over before SDFGI could catch up with it.
	flash_light.light_bake_mode = Light3D.BAKE_DISABLED
	flash.add_child(flash_light)
	flash_light.position = Vector3(0, 0, -0.1)

func _holographic() -> bool:
	return stack.parts.has("optic") and stack.parts.optic.id in [
		"part_holo_compact", "part_m249_optic", "part_m249_para_optic"]

func _build_reflex() -> void:
	var optic := model.get_node_or_null("Optic") as Node3D
	if not optic:
		return
	_reflex = ShaderMaterial.new()
	_reflex.shader = REFLEX_SHADER
	_reflex.set_shader_parameter("holographic", _holographic())
	# Only replace glass on this viewmodel. Shared meshes also serve world and inventory views.
	var found := false
	for mesh: MeshInstance3D in optic.find_children("*", "MeshInstance3D", true, false):
		for i in mesh.mesh.get_surface_count():
			var mat := mesh.get_active_material(i)
			if mat and mat.resource_name == "SightGlass":
				mesh.set_surface_override_material(i, _reflex)
				found = true
	if found:
		return
	# The Field and PARA housings have open bores without a glass surface.
	var lens := optic.get_node_or_null("ScopeLens") as Marker3D
	if lens and optic.has_meta("lens_radius"):
		var window := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(0.024, 0.017)
		window.mesh = quad
		window.layers = 2
		window.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_reflex.set_shader_parameter("field_window", true)
		window.material_override = _reflex
		lens.add_child(window)

func _build_scope_display() -> void:
	var paired := WeaponParts.magnified(stack)
	var optic := model.get_node_or_null("Part_magnifier" if paired else "Optic") as Node3D
	var lens: Marker3D
	if optic:
		lens = optic.get_node_or_null("ScopeLens") as Marker3D
	if lens == null:
		return
	var use_dot: bool = paired or model.get_meta("sight_kind", "") == "dot"
	_scope_radius = (0.021 if _scope_zoom >= 6.0 else 0.018) * 0.76 / 0.94
	if optic.has_meta("lens_radius"):
		_scope_radius = float(optic.get_meta("lens_radius")) / 0.94
	_scope_display = MeshInstance3D.new()
	_scope_display.name = "ScopeDisplay"
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * _scope_radius * 2.0
	if paired:
		_scope_radius *= optic.scale.x
	_scope_display.mesh = quad
	# Give the glass the same render origin as its tube. Keep its optical
	# centre at the lens marker, including the magnifier's scale.
	_scope_display.position = optic.transform.affine_inverse().origin
	var center := lens.position + Vector3(0.0, 0.0, 0.0005)
	quad.center_offset = center - _scope_display.position
	_scope_center = optic.transform * center
	var material: ShaderMaterial
	if ThermalOptic.electronic(stack):
		material = thermal.lens_material(_scope_texture)
	else:
		material = ShaderMaterial.new()
		if ar_display:
			ar_display.pair(material)
		else:
			material.shader = SCOPE_LENS_SHADER
			material.set_shader_parameter("magnified_dot", use_dot)
			if use_dot:
				material.set_shader_parameter("holographic", _holographic())
				material.set_shader_parameter("dot_active", dot_sight())
		material.set_shader_parameter("scope_tex", _scope_texture)
		# After the weapon's grime passes, which otherwise paint the inside of the tube over the lens.
		material.render_priority = Material.RENDER_PRIORITY_MAX
	_scope_display.material_override = material
	_scope_display.layers = 2
	_scope_display.visible = false
	optic.add_child(_scope_display)

func _show_carry() -> void:
	if model:
		model.visible = false
	carry_model = ItemModels.build(player.loadout.hands.id)
	carry_model.position = Vector3(0, -0.42, -0.62)
	carry_model.rotation_degrees = Vector3(8, 0, 0)
	for mi in carry_model.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	viewmodel.add_child(carry_model)
	ads_t = 0.0

func request_slot(s: String) -> void:
	if player.carrying_bulky():
		notice.emit("Drop carried salvage first  [%s]" % Game.key_hint("drop_carry"), "info")
		return
	if s != "" and player.loadout.slots.get(s) == null:
		notice.emit("No %s equipped" % Loadout.SLOT_LABEL[s].to_lower(), "info")
		return
	if s == slot and state != "holstering":
		return
	_cancel_inspect()
	_cancel_reload(true)
	_draw_target = s
	state = "holstering"
	state_t = 0.0

func lower_for_item() -> void:
	_lowered_for_item = true
	_burst_left = 0
	_cancel_inspect()
	_cancel_reload()
	ads_t = 0.0

func raise_after_item() -> void:
	_lowered_for_item = false

## Both hands go to swimming: a reload in progress is lost.
func interrupt_for_swim() -> void:
	_cancel_inspect()
	_cancel_reload()
	_burst_left = 0
	ads_t = 0.0

func interrupt_for_sprint() -> void:
	if state == "reloading" and not _shell_loading:
		return # magazine reloads continue while moving
	ads_t = maxf(0.0, ads_t - 0.2)

# ------------------------------------------------------------------ frame

func _process(dt: float) -> void:
	if player.dead or player.down or player.rescue_scale < 1.0:
		if not _presentation_suspended:
			_reset_presentation_response()
			_presentation_suspended = true
		if ar_display:
			ar_display.blank()
			_scope_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		aim_held = false
		if viewmodel and (player.down or player.rescue_scale < 1.0):
			viewmodel.hide()
		return
	_presentation_suspended = false
	if player.remote:
		state_t += dt
		_fire_cd = maxf(0.0,_fire_cd-dt)
		_handle_states(dt)
		_update_flash(dt, false)
		if viewmodel:
			viewmodel.hide()
		return
	if player.ui_open:
		player.release_mouse_actions = true
	elif not Input.is_action_pressed("fire") and not Input.is_action_pressed("aim"):
		player.release_mouse_actions = false
	var can_act := (not player.body or player.body.parcel_pose<0) and not player.release_mouse_actions and player.input_enabled and not player.ui_open and not player.safe_mode and player.aircraft == null and (player.vehicle == null or player.vehicle.firing_blocker(player.seat_id) == "")
	state_t += dt
	_fire_cd = maxf(0.0, _fire_cd - dt)
	_bloom = maxf(0.0, _bloom - dt * 2.5)
	_scope_zoom = lerpf(_scope_zoom, _scope_zoom_target, 1.0 - exp(-8.0 * dt))
	if absf(_scope_zoom - _scope_zoom_target) < 0.01:
		_scope_zoom = _scope_zoom_target
	_handle_states(dt)
	if not can_act:
		rocket_lock.clear()
	_update_free_aim(dt)
	if can_act and Coop.authority():
		_handle_input(dt)
		# A burst finishes on its own once started, as long as nothing interrupts it.
		if _burst_left > 0 and stack != null and state == "idle" and _fire_cd <= 0.0 and not player.sprinting and not player.carrying_bulky() and not (player.traversing() or player.helix.hands_busy()):
			_try_fire()
	elif can_act and (player.view.third_person or ar_display != null):
		# Client camera only. Firing, ammo and hits still run on the host.
		_burst_left = 0
		_update_aim(dt)
	else:
		_burst_left = 0
		aim_held = false
		ads_t = move_toward(ads_t, 0.0, dt * 5.0)
	if ar_display:
		# Two units of the same model can have different charge and firmware.
		if ar_display.part != AROptic.fitted(stack):
			_set_weapon(slot)
		if ar_display:
			ar_display.controls(self, dt, can_act and not is_instance_valid(player._aim_debug))
	if can_act and stack and Input.is_action_just_pressed("toggle_riser"):
		_toggle_riser()
	if _magnifier and _flip != float(_magnifier_out):
		_update_magnifier(dt)
	_recover_recoil(dt)
	var pose_start := Time.get_ticks_usec() if _profile_pose else 0
	_animate(dt)
	_pose_view_arms()
	if _profile_pose:
		_pose_usec = Time.get_ticks_usec() - pose_start
	# Restore the normal camera before a raised scope copies its mask and environment.
	player.visor.update(player, dt)
	_update_scope_camera(dt)

func _handle_states(dt: float) -> void:
	match state:
		"holstering":
			if state_t >= (SWAP_TIME if stack else 0.0):
				_set_weapon(_draw_target)
				_draw_target = ""
				state = "drawing"
				state_t = 0.0
				if stack:
					Sfx.play("weapon_raise", -10.0)
		"drawing":
			if state_t >= draw_time():
				state = "idle"
		"reloading", "clearing":
			_process_reload()
		"pumping":
			if state_t >= float(wdef.get("cycle", 0.7)):
				_needs_pump = false
				state = "idle"
		"inspecting":
			_process_inspect()

func _handle_input(dt: float) -> void:
	if player.helix.hands_busy():
		_update_aim(dt)
		return
	if Input.is_action_just_pressed("weapon_primary"):
		request_slot("primary")
	elif Input.is_action_just_pressed("weapon_secondary"):
		request_slot("secondary")
	elif Input.is_action_just_pressed("holster"):
		request_slot("")
	if Input.is_action_just_pressed("drop_carry") and player.carrying_bulky():
		_drop_carry()
	if Input.is_action_just_pressed("low_ready") and stack != null:
		low_ready = not low_ready
		_idle_t = 0.0
	if Input.is_action_pressed("fire") or Input.is_action_pressed("aim") or Input.is_action_just_pressed("reload"):
		low_ready = false
		_idle_t = 0.0
	var blocked := _update_aim(dt)
	var aim := aim_held
	if stack != null and stack.id == Rocket.ITEM:
		if aim and ads_t > 0.8 and state == "idle" and stack.rounds > 0:
			rocket_lock.scan(player, player.eye_pos(), -aim_basis().z, dt)
		else:
			rocket_lock.clear()
	if blocked:
		return
	if Input.is_action_just_pressed("reload"):
		start_reload()
	if Input.is_action_just_pressed("cycle_ammo"):
		_cycle_ammo()
	_handle_devices(aim)

func _update_aim(dt: float) -> bool:
	var blocked := stack == null or player.carrying_bulky() or _lowered_for_item or player.sprinting or (player.traversing() or player.helix.hands_busy())
	_stage_input(Input.is_action_pressed("aim") and not blocked and (state in ["idle","pumping"] or (state == "reloading" and _shell_loading)))
	var ads_speed := 1.0 / maxf(0.05, float(wdef.get("ads_time", 0.25)) * player.character.mod("ads_time_mult") * float(_eframe.ads_time))
	ads_t = move_toward(ads_t, float(aim_held), dt * ads_speed)
	if _scoped() and aim_held:
		var zoom := WeaponParts.zoom_range(stack)
		var step := int(Input.is_action_just_pressed("magnify_in")) - int(Input.is_action_just_pressed("magnify_out"))
		if not player.view.third_person and step == 0:
			step = int(Input.is_action_just_pressed("scope_zoom_in")) - int(Input.is_action_just_pressed("scope_zoom_out"))
		var steps := WeaponParts.zoom_steps(stack)
		if step != 0 and thermal.forced_zoom() > 0.0:
			notice.emit("Backup glass is fixed at %d×" % int(thermal.forced_zoom()), "info")
		elif step != 0 and not steps.is_empty():
			# Fixed digital magnifications follow the equipped scope's steps.
			var i := clampi(steps.find(_scope_zoom_target) + step, 0, steps.size() - 1)
			if float(steps[i]) != _scope_zoom_target:
				_scope_zoom_target = float(steps[i])
				Sfx.play("relay_click", -18.0, 0.02)
		elif step != 0 and zoom.x < zoom.y:
			_scope_zoom_target = clampf(_scope_zoom_target + step, zoom.x, zoom.y)
	return blocked

func _handle_devices(aim: bool) -> void:
	if Input.is_action_just_pressed("weapon_device"):
		_toggle_device()
	if ThermalOptic.electronic(stack):
		if Input.is_action_just_pressed("optic_mode"):
			if aim:
				thermal.cycle_mode()
			else:
				notice.emit("Raise the scope to change mode  [%s]" % Game.key_hint("optic_mode"), "info")
		if Input.is_action_just_pressed("optic_power"):
			thermal.toggle_power()
	if Input.is_action_just_pressed("inspect_weapon") and state == "idle" and not aim:
		_start_inspect()
	var trigger := Input.is_action_pressed("fire")
	if not trigger:
		_semi_ready = true
	if trigger:
		_try_fire()

func _toggle_riser() -> void:
	if _magnifier:
		_magnifier_out = not _magnifier_out
	elif is_instance_valid(_scope_display) and WeaponParts.riser_magnification(stack) > 1.0:
		_riser_active = not _riser_active
	else:
		return
	Sfx.play("relay_click", -18.0, 0.02)

func _update_magnifier(dt: float) -> void:
	_flip = move_toward(_flip, float(_magnifier_out), dt / 0.20)
	var pin: Vector3 = _magnifier.get_meta("hinge")
	var pivot := _magnifier_rest * pin
	var turn := Basis(Vector3.FORWARD, signf(pin.x) * smoothstep(0.0, 1.0, _flip) * PI * 0.5)
	_magnifier.transform = Transform3D(turn, pivot - turn * pivot) * _magnifier_rest

func _drop_carry() -> void:
	var s := player.loadout.unequip("hands")
	if s and Game.raid:
		var pos := player.global_position + player.global_transform.basis * Vector3(0, 0.3, -0.9)
		Game.raid.spawn_loose_item(s, pos)
		notice.emit("Set down %s" % ItemDB.display_name(s.id), "info")

# ------------------------------------------------------------------ fire

func _try_fire() -> void:
	if player.helix.hands_busy() or _lowered_for_item: return
	_cancel_inspect()
	if state == "reloading" and _shell_loading and stack.rounds > 0:
		_cancel_reload()  # firing interrupts a per-shell reload
		state = "idle"
	if state != "idle" or _fire_cd > 0.0:
		return
	if not WeaponParts.has_barrel(stack):
		_burst_left = 0
		_fire_cd = 0.6
		notice.emit("No barrel fitted", "warn")
		return
	var mode: String = wdef.mode
	if mode == "burst" and _burst_left > 0:
		pass  # continuing a burst
	elif mode != "auto" and not _semi_ready:
		return
	elif mode == "burst":
		_burst_left = int(wdef.get("burst", 3))
	_semi_ready = false
	if mode == "pump" and _needs_pump:
		_pump()
		return
	if stack.rounds <= 0:
		_burst_left = 0
		Sfx.play("dry_fire", -6.0)
		_fire_cd = 0.25
		return
	if stack.jam != "":
		_burst_left = 0
		Sfx.play("dry_fire", -6.0)
		_fire_cd = 0.3
		notice.emit(String(Reliability.stoppage(stack.jam).get("label", "Jammed")), "warn")
		return
	var failed := Reliability.roll(stack, _rel_rng, ItemThermal.ammo_mult(stack.ammo_type, stack.temp_c))
	if failed != "":
		force_malfunction(failed)
		return
	_fire()

## Puts the weapon into a stoppage. Every malfunction enters through here.
func force_malfunction(kind: String) -> void:
	if stack == null or Reliability.stoppage(kind).is_empty():
		return
	stack.jam = kind
	_burst_left = 0
	_fire_cd = 0.3
	Sfx.play("dry_fire", -3.0)
	_impulse(Vector3(0, -0.08, 0.2), Vector3(-0.25, 0.1, 0.2))
	notice.emit(String(Reliability.stoppage(kind).label), "warn")

func _start_clear() -> void:
	var info := Reliability.stoppage(stack.jam)
	_clear_time = float(info.get("clear_s", 1.5)) / clampf(float(wdef.get("handling", 1.0)), 0.6, 1.4) * player.character.mod("clear_time_mult")
	ads_t = 0.0
	state = "clearing"
	state_t = 0.0
	_reload_events = [
		{"t": _clear_time * 0.3, "ev": "bolt"},
		{"t": _clear_time * 0.75, "ev": "mag_in_sound"},
		{"t": _clear_time, "ev": "cleared"},
	]

func _fire() -> void:
	if player.helix.hands_busy(): return
	player.helix.hostility = 12.0
	var a := ammo_def()
	if wdef.has("damage"):
		# The weapon's own base damage, scaled onto whatever round is loaded.
		a = a.duplicate()
		a["damage"] = float(a.get("damage", 0.0)) * WeaponParts.damage_scale(wdef)
	if AROptic.fitted(stack):
		AROptic.on_shot(stack.parts.optic, not player.remote)
	if ThermalOptic.fitted(stack):
		ThermalOptic.on_shot(stack)
	var reach := float(wdef.get("range", 1.0))
	if not is_equal_approx(reach, 1.0) and a.has("falloff"):
		a = a.duplicate()
		a["falloff"] = [float(a.falloff[0]) * reach, float(a.falloff[1]) * reach, a.falloff[2]]
	stack.rounds -= 1
	if not stack.round_origins.is_empty():
		stack.round_origins.pop_front()
	shots_fired += 1
	_shots_since_reload += 1
	_burst_left = maxi(0, _burst_left - 1)
	_fire_cd = 60.0 / float(wdef.rpm) * Reliability.cycle_mult(stack)
	Reliability.on_shot(stack, player.character.mod("foul_mult"), player.character.mod("lube_wear_mult"), float(wdef.get("heat", 1.0)))
	var aiming := ads_t > 0.8
	var base_spread := float(wdef.spread_ads if aiming else wdef.spread_hip) + Reliability.heat_spread(stack) * float(wdef.get("heat_penalty", 1.0))
	var hv := Vector2(player.velocity.x, player.velocity.z).length()
	base_spread += float(wdef.spread_move) * float(_eframe.recovery) * clampf(hv / Player.SPRINT, 0.0, 1.0)
	base_spread += _bloom
	if aiming and not can_aim():
		base_spread += WeaponParts.NO_SIGHT_SPREAD
	if not player.is_on_floor():
		base_spread += 3.0
	var dir := _aim_direction()
	var rocket := stack.id == Rocket.ITEM
	var origin := _rocket_origin() if rocket else muzzle_origin()
	var muzzle_block := {} if rocket else _muzzle_obstruction(origin)
	if not rocket and player.orbiting():
		dir = player.view.muzzle_aim(origin, dir)
	var pellets := int(a.get("pellets", 1))
	var shot_effects := _shot_effects()
	for i in pellets:
		var cone := base_spread * 0.5 + (float(a.get("spread", 1.0)) if pellets > 1 else 0.0)
		var d := _random_in_cone(dir, cone)
		if Game.raid and rocket:
			Rocket.spawn(Game.raid, player, origin, d, rocket_lock.locked(), shot_effects.no_damage)
			rocket_lock.clear()
		elif Game.raid and Game.raid.ballistics:
			Game.raid.ballistics.fire(origin, d, a, stack.id, player, origin, i == 0, shot_effects.headshot, shot_effects.no_damage, muzzle_block)
	_bloom = minf(_bloom + float(wdef.get("bloom", 0.0)) * 4.0 * player.character.mod("bloom_mult"), 2.5)
	var recoil := _apply_shot_recoil()
	var quiet := bool(wdef.get("suppressed", false))
	if Coop.active() and Game.raid:
		var locked := bool(wdef.get("slide", wdef.model == "pistol")) and stack.rounds == 0
		confirmed_shot = [shots_fired, roundi(Game.raid.elapsed * 1000.0), stack.id, recoil.x, recoil.y, quiet, locked]
	_play_shot_feedback(quiet, origin)
	Stimuli.emit(player.global_position, float(wdef.noise), "gunshot", player)
	player.condition.on_own_shot(float(wdef.noise))
	_play_shot_mechanics(_fire_cd)
	if wdef.mode == "pump":
		_needs_pump = true
		var fired_model := model
		get_tree().create_timer(0.18).timeout.connect(func():
			if is_instance_valid(self) and is_instance_valid(fired_model) and model == fired_model and _needs_pump and state == "idle" and stack and stack.rounds >= 0:
				_pump())
	fired.emit(stack.id)
	_wear_muzzle()
	WeaponModels.update_condition(model, stack)

## Both the confirmed local shot and the guest's presentation sample use the
## same sound, muzzle pulse and supported mechanical visuals. The sequence's
## authoritative ammo, recoil, noise and status updates happen only in _fire.
func _play_shot_feedback(quiet: bool, origin: Vector3) -> void:
	_flash_t = 0.0 if quiet else FLASH_TIME
	var sound := String(wdef.get("sound", wdef.model))
	var volume := (-3.0 if sound == "smg" else 0.0) + (float(wdef.get("suppressed_db", -13.0)) if quiet else 0.0)
	var shot = Sfx.play_at("shot_" + sound, origin, volume, 60.0, 0.05) if player.remote else Sfx.play("shot_" + sound, volume, 0.05)
	if quiet and shot != null:
		shot.pitch_scale *= float(wdef.get("suppressed_pitch", 0.82))

func _play_shot_mechanics(cycle_delay: float) -> void:
	if _p9:
		_p9.fire()
	elif bool(wdef.get("slide", wdef.model == "pistol")):
		_cycle_action(Handling.SLIDE_TRAVEL, 0.03, 0.07)
	elif bool(wdef.get("cycle_action", false)):
		_cycle_action(float(wdef.get("action_travel", 0.055)), cycle_delay * 0.3, cycle_delay * 0.55)

func receive_confirmed_shot(sample: Array, raid_age: float) -> void:
	if sample.is_empty():
		# A peer present before the first shot should hear it. Initial snapshots
		# that already contain a shot instead establish a cursor silently.
		_seen_confirmed_shot = maxi(_seen_confirmed_shot, 0)
		return
	if sample.size() != 7 or not sample[2] is String or not sample[5] is bool or not sample[6] is bool:
		return
	for i in [0, 1, 3, 4]:
		if not (sample[i] is int or sample[i] is float) or not is_finite(float(sample[i])):
			return
	var sequence := int(sample[0])
	if sequence <= 0:
		return
	if _seen_confirmed_shot < 0:
		_seen_confirmed_shot = sequence
		return
	if sequence <= _seen_confirmed_shot:
		return
	_seen_confirmed_shot = sequence
	if not stack or not is_instance_valid(model) or str(sample[2]) != stack.id or player.dead or player.down:
		return
	var age_ms := raid_age * 1000.0 - float(sample[1])
	if not is_finite(age_ms) or age_ms < -1.0 or age_ms > 250.0:
		return
	# An observer's pistol is a public visual stack. The visible slide catch
	# is sufficient for that prop; no other player's ammunition is synced.
	if player.remote and bool(wdef.get("slide", wdef.model == "pistol")):
		stack.rounds = 0 if bool(sample[6]) else 1
	_apply_visual_shot(float(sample[3]), float(sample[4]))
	_play_shot_feedback(bool(sample[5]), player.global_position + Vector3.UP * 1.3)
	_play_shot_mechanics(60.0 / float(wdef.rpm))

## A wearing muzzle device (the oil-can suppressor) loses a shot; spent, it stops working.
func _wear_muzzle() -> void:
	var muzzle: ItemStack = stack.parts.get("muzzle")
	if muzzle == null or not WeaponParts.part_of(muzzle).has("durability") or muzzle.durability <= 0.0:
		return
	muzzle.durability = maxf(0.0, muzzle.durability - 1.0)
	if muzzle.durability <= 0.0:
		notice.emit("%s is shot out" % ItemDB.display_name(muzzle.id), "warn")
		# Same model, new numbers: no need to redraw the weapon.
		_signature = WeaponParts.signature(stack)
		wdef = WeaponParts.effective(stack, _state)

# ------------------------------------------------------------------ conditional attachments

## The states the fitted parts care about, and whether each holds right now.
func _conditions() -> Dictionary:
	var out := {}
	if stack == null:
		return out
	for state_name in WeaponStats.states_used(stack.parts):
		match state_name:
			"laser", "stabilizer":
				out[state_name] = device_on
			"ir":
				out[state_name] = device_on and Game.raid != null and String(Game.raid.conditions.get("time", "day")) == "dusk"
			"bipod":
				out[state_name] = WeaponParts.bipod_braced(stack, player.crouching, player.is_on_floor(), Vector2(player.velocity.x, player.velocity.z).length())
	return out

func _refresh_conditions() -> void:
	var now := _conditions()
	if now != _state:
		_state = now
		wdef = WeaponParts.effective(stack, _state)

## Whether any fitted part has a switch, and flips it.
func _toggle_device() -> void:
	var found := false
	for p: ItemStack in stack.parts.values():
		var device: Dictionary = WeaponParts.part_of(p).get("device", {})
		found = found or device.has("laser") or device.has("stabilizer")
	if not found:
		return
	device_on = not device_on
	Sfx.play("relay_click", -12.0, 0.02)
	notice.emit("Weapon devices %s" % ("on" if device_on else "off"), "info")

## The device block of the part on the side rail.
func _side_device() -> Dictionary:
	var side: ItemStack = stack.parts.get("side") if stack != null else null
	return WeaponParts.part_of(side).get("device", {}) if side != null else {}

## Stamina per second that holding this weapon on target costs.
func aim_drain() -> float:
	return float(wdef.get("aim_drain", 0.0)) if stack != null and ads_t > 0.8 else 0.0

## How much steadier than a bare gun this one settles while aimed.
func _stability() -> float:
	return lerpf(1.0, float(wdef.get("stability", 1.0)), _ease(ads_t))

## What the movement simulation carries: a factory build weighs what it always did, and only parts
## heavier or lighter than the factory ones change how it swings.
func _inertia_kg() -> float:
	# Part changes rebuild the assembly through _set_weapon. Standalone
	# pose tooling can still supply a stack without equipping the player.
	return _assembly_kg if stack == _inertia_stack and stack != null else _measure_inertia_kg()

func _measure_inertia_kg() -> float:
	var d := stack.def()
	var kg := float(d.weapon.get("inertia_kg", d.get("weight", 3.0)))
	for p: ItemStack in stack.parts.values():
		kg += float(p.def().get("weight", 0.0))
	for id in WeaponParts.factory(stack.id).values():
		kg -= float(ItemDB.get_def(id).get("weight", 0.0))
	return maxf(0.5, kg)

func _shot_effects() -> Dictionary:
	var c: CharacterProgression = player.character
	var headshot_chance := c.mod("headshot_chance_add")
	var no_damage_chance := c.mod("no_damage_chance_add")
	return {
		"headshot": headshot_chance > 0.0 and randf() < headshot_chance,
		"no_damage": no_damage_chance > 0.0 and randf() < no_damage_chance,
	}

## Slide or charging handle kicked back by a shot, relative to where it rests.
func _cycle_action(travel: float, back: float, forward: float) -> void:
	var act := model.get_node_or_null("Action") as Node3D
	if act == null:
		return
	if _cycle_tween != null and _cycle_tween.is_valid():
		_cycle_tween.kill()
	_cycle_tween = act.create_tween()
	_cycle_tween.tween_property(act, "position:z", _act_rest.z + travel, back)
	if stack.id == "pistol_p9" and stack.rounds == 0:
		return # The follower catches the slide on the last shot.
	_cycle_tween.tween_property(act, "position:z", _act_rest.z, forward)

func _pump() -> void:
	if state != "idle":
		return
	state = "pumping"
	state_t = 0.0
	Sfx.play(String(wdef.get("cycle_sfx", "pump")), -4.0)
	var act := model.get_node_or_null("Action")
	if act:
		var base_z: float = act.get_meta("base_z", act.position.z)
		act.set_meta("base_z", base_z)
		var tw := act.create_tween()
		# The viewmodel samples the slide and wrist together from state_t.
		# Keep the original casing and impulse callbacks on their own clock.
		if _handling:
			tw.tween_interval(0.2)
		else:
			tw.tween_property(act, "position:z", base_z + 0.09, 0.2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func():
			_impulse(Vector3(0, -0.12, 0.35), Vector3(-0.3, 0, 0.25))
			if bool(wdef.get("casings", false)):
				_eject_casing())
		if _handling:
			tw.tween_interval(0.18)
		else:
			tw.tween_property(act, "position:z", base_z, 0.18).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
		tw.tween_callback(func(): _impulse(Vector3(0, 0.05, -0.4), Vector3(0.35, 0, -0.15)))

func on_projectile_hit(kind: String, actor: Node = null) -> void:
	hits += 1
	hit_confirmed.emit(kind)
	if actor is Infected:
		var id := str(actor.get_instance_id())
		player.character.award("gun_hit", {"source": id, "scale": 0.4 if kind == "armor" else 1.0})
		if kind == "kill":
			player.character.award("gun_kill", {"source": id})

## Seconds to bring the weapon up.
func draw_time() -> float:
	if not stack:
		return 0.0
	# Allow time for the folded FMG to swing open before the grip change.
	var base := 1.08 if grip_hands and grip_hands.top_grip else 0.45
	return base / float(wdef.get("handling", 1.0)) * player.character.mod("draw_time_mult")

## Seconds the reload under way takes in full. Everything that times or animates a reload
## asks here.
func reload_total() -> float:
	return float(wdef.reload_empty if _reload_empty else wdef.reload) * _reload_scale

func _aim_sway_offset() -> Vector2:
	var m := player.condition.sway_mult()
	var amp := SWAY_DEG * m * (0.6 if ads_t > 0.8 else 1.0) * float(wdef.get("sway", 1.0)) * float(_eframe.sway)
	if player.exhausted:
		amp += EXHAUSTED_SWAY_DEG * player.character.mod("exhausted_sway_mult")
	if player.condition.holding_breath:
		amp *= 0.15
	amp *= _scope_steadiness()
	return Vector2(sin(_sway_t * 1.3) * amp, sin(_sway_t * 2.1 + 0.7) * amp * 0.7)

## How much of the sway survives at the current scope view: 1 with no scope, and 1 / zoom
## once the scope picture is up, so magnified aim settles as steadily as the zoom demands.
func _scope_steadiness() -> float:
	return 1.0 / lerpf(1.0, maxf(1.0, _effective_scope_zoom()), scope_overlay())

func _scope_motion_scale() -> float:
	return lerpf(1.0, 0.1, _ease(scope_overlay()))

func _aim_direction() -> Vector3:
	var sway := _aim_sway_offset()
	return _rotated(-aim_basis().z, sway.x, sway.y)

func _uses_body_muzzle() -> bool:
	return player.remote or (player.orbiting() and not viewmodel.visible)

## The muzzle on the held weapon, in the same pose the player sees.
func muzzle_origin() -> Vector3:
	if _uses_body_muzzle() and player.body:
		return player.body.held_weapon_point(flash.position, flash.global_position)
	return flash.global_position

## Cover between the player and a clipped muzzle takes the shot immediately.
func _muzzle_obstruction(origin: Vector3) -> Dictionary:
	var exclude: Array[RID] = [player.get_rid()]
	if player.vehicle:
		exclude.append(player.vehicle.get_rid())
	var q := PhysicsRayQueryParameters3D.create(player.eye_pos(), origin, DPMEnv.WORLD_AND_DOORS, exclude)
	q.hit_from_inside = true
	return player.get_world_3d().direct_space_state.intersect_ray(q)

func _rocket_origin() -> Vector3:
	var eye := player.eye_pos()
	if flash == null or not _free_active:
		return eye
	var muzzle := flash.global_position
	var from := eye.lerp(muzzle, 1.0 - smoothstep(0.5, 0.9, ads_t))
	var q := PhysicsRayQueryParameters3D.create(eye, from, 1)
	q.exclude = [player.get_rid()]
	var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		return (hit.position as Vector3) + (eye - hit.position).normalized() * 0.02
	return from

func _rotated(dir: Vector3, yaw_deg: float, pitch_deg: float) -> Vector3:
	var right := dir.cross(Vector3.UP).normalized()
	var d := dir.rotated(Vector3.UP, deg_to_rad(yaw_deg))
	return d.rotated(right, deg_to_rad(pitch_deg)).normalized()

func _random_in_cone(dir: Vector3, deg: float) -> Vector3:
	if deg <= 0.0001:
		return dir
	var ang := deg_to_rad(deg) * sqrt(randf())
	var roll := randf() * TAU
	var up := Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.98 else Vector3.RIGHT
	var u := dir.cross(up).normalized()
	var v := dir.cross(u).normalized()
	return (dir * cos(ang) + (u * cos(roll) + v * sin(roll)) * sin(ang)).normalized()

func _apply_shot_recoil() -> Vector2:
	var strength := lerpf(0.60, 0.40, ads_t) * float(_eframe.recoil)
	var rv := float(wdef.recoil_v) * strength * randf_range(0.9, 1.1) * (1.15 if not player.crouching else 0.85)
	var rh := float(wdef.recoil_h) * strength * randf_range(-1.0, 1.0)
	# Part of the kick goes to the physical weapon (a muzzle flip that settles back) and the rest to the
	# camera, so one shot is never applied twice. Only the camera's share is later recovered.
	var wshare := float(DPMHandling.data().free_aim.get("recoil_weapon_share", 0.35)) if _free_active else 0.0
	if wshare > 0.0:
		var w := TAU * aim.freq
		aim.kick(Vector2(rh * wshare, rv * wshare) * w * 2.718)
	player.add_recoil(rv * (1.0 - wshare), rh * (1.0 - wshare))
	_recoil_accum += rv * (1.0 - wshare) * 0.90
	_idle_t = 0.0
	_apply_visual_shot(rv, rh)
	return Vector2(rv, rh)

func _apply_visual_shot(rv: float, rh: float) -> void:
	# Free aim already raises the model. Ease out the extra spring tilt as the sights align.
	var pulse := clampf(rv / 3.0, 0.15, 1.0) * lerpf(1.0, 0.35, ads_t)
	if _p9:
		return # The Fire take already includes the cosmetic kick.
	if _m4:
		_begin_authored_shot()
		_m4.shot_time = 0.0
		_m4.shot_weight = pulse
		return
	if _ak:
		_begin_authored_shot()
		_ak.shot_time = 0.0
		_ak.shot_weight = pulse
		return
	_impulse(Vector3(randf_range(-0.03, 0.03), 0.05, 0.4) * pulse,
		Vector3(0.4 * pulse, deg_to_rad(rh) * 3.0, randf_range(-0.25, 0.25) * pulse))

func _begin_authored_shot() -> void:
	_shot_from = _shot_pose
	_shot_blend = 0.0 if _shot_from.is_equal_approx(Transform3D.IDENTITY) else SHOT_RETRIGGER_BLEND

func _recover_recoil(dt: float) -> void:
	if _recoil_accum <= 0.0 or stack == null:
		return
	if _burst_left > 0:
		return
	if _fire_cd > 0.0 and wdef.mode == "auto" and Input.is_action_pressed("fire"):
		return
	var r := minf(_recoil_accum, float(wdef.recoil_recover) * player.character.mod("recoil_recover_mult") * dt)
	_recoil_accum -= r
	player.add_recoil(-r, 0.0)

## Mouse look: the weapon's inertia makes it lag behind the camera, then the
## spring catches it up. Heavier weapons lag more; aiming braces it.
func add_sway(rel: Vector2) -> void:
	if stack == null:
		return
	var k := 0.0045 * (1.0 - 0.65 * _ease(ads_t)) / clampf(float(wdef.get("handling", 1.0)), 0.6, 1.6) * _scope_steadiness() / _stability()
	# Heavier guns take a bigger push from every flick and swing longer.
	k *= _heft() * float(_prefs.get("inertia", 1.0)) if not _prefs.is_empty() else _heft()
	k *= _scope_motion_scale()
	var motion := rel.limit_length(500.0)
	_impulse(Vector3(-motion.x * k * 0.04, motion.y * k * 0.03, 0.0),
		Vector3(motion.y * k, motion.x * k, motion.x * k * 0.7))

## Viewmodel jab for a melee strike.
func melee_motion() -> void:
	if model == null and arms != null:
		arms.punch()
	ads_t = 0.0
	_impulse(Vector3(-0.05, 0.08, -0.9), Vector3(0.6, 0.5, -0.5))

func _impulse(pos_v: Vector3, rot_v: Vector3) -> void:
	_spr_pos_v = (_spr_pos_v + pos_v).limit_length(2.0)
	_spr_rot_v = (_spr_rot_v + rot_v).limit_length(8.0)

# ------------------------------------------------------------------ reload

func start_reload() -> void:
	if player and player.helix and player.helix.hands_busy():
		return
	_cancel_inspect()
	if stack == null or state != "idle":
		return
	_burst_left = 0
	if stack.jam != "":
		_start_clear()
		return
	if WeaponParts.needs_magazine(stack):
		notice.emit("Fit a magazine first", "warn")
		return
	var ammo_id := pending_ammo if pending_ammo != "" else stack.ammo_type
	if player.loadout.count_item(ammo_id) <= 0:
		var alts := compatible_carried_ammo()
		if alts.is_empty():
			notice.emit("No %s ammunition carried" % ItemDB.get_def(stack.ammo_type).get("short", ""), "warn")
			return
		ammo_id = alts[0]
	var cap := int(wdef.mag) + (1 if stack.rounds > 0 and wdef.reload_style == "mag" and ammo_id == stack.ammo_type else 0)
	if stack.rounds >= cap and ammo_id == stack.ammo_type:
		return
	if ammo_id != stack.ammo_type:
		# Switching ammo type: unload the current rounds back into the inventory.
		if stack.rounds > 0:
			var returns := [ItemStack.create(stack.ammo_type, stack.rounds)]
			if Coop.phase=="active":
				returns = preload("res://scripts/coop/escrow.gd").unloaded(stack)
			for back in returns:
				if not player.loadout.add_auto(back):
					if Coop.phase=="active" and Game.raid:
						Game.raid.spawn_loose_item(back,player.global_position)
					notice.emit("No room to keep the unloaded rounds", "warn")
			stack.round_origins.clear()
			stack.rounds = 0
		stack.ammo_type = ammo_id
		pending_ammo = ""
	ads_t = 0.0 if wdef.reload_style == "mag" else ads_t
	state = "reloading"
	state_t = 0.0
	_reload_empty = stack.rounds == 0
	if _ak and not _reload_empty:
		_ak.alternate = not _ak.alternate
	_shells_in = 0
	_reload_scale = player.character.mod("reload_time_mult")
	_shell_loading = wdef.reload_style == "shell"
	_reload_events.clear()
	if _shell_loading:
		_reload_events = [{"t": float(wdef.get("reload_start", 0.3)) * _reload_scale, "ev": "shell"}]
	else:
		var total := reload_total()
		_reload_events = [{"t": total * 0.18, "ev": "mag_out"}, {"t": total * 0.62, "ev": "mag_in"}]
		if _reload_empty:
			_reload_events.append({"t": total * 0.86, "ev": "bolt"})
		_reload_events.append({"t": total, "ev": "done"})

func _process_reload() -> void:
	while not _reload_events.is_empty() and state_t >= _reload_events[0].t:
		var ev: Dictionary = _reload_events.pop_front()
		match ev.ev:
			"mag_out":
				Sfx.play("mag_out", -6.0)
				Stimuli.emit(player.global_position, 5.0 * player.character.mod("handling_noise_mult"), "interaction", player)
				_impulse(Vector3(0, 0.12, 0), Vector3(0.4, 0, 0.3))
			"mag_in":
				Sfx.play("mag_in", -6.0)
				# Seating the magazine: an upward slap through the receiver.
				_impulse(Vector3(0, 0.45, 0.08), Vector3(1.1, 0.1, -0.4))
				var cap := int(wdef.mag) + (0 if _reload_empty else 1)
				var need := cap - stack.rounds
				var got := player.loadout.take_item(stack.ammo_type, need, stack.round_origins if Coop.phase=="active" else null)
				stack.rounds += got
				_learn_reload(got)
			"bolt":
				Sfx.play("bolt", -6.0)
				_impulse(Vector3(0.05, 0, 0.55), Vector3(-0.3, -0.5, 0.4))
			"done":
				state = "idle"
				_needs_pump = false
			"mag_in_sound":
				Sfx.play("mag_in", -8.0)
				_impulse(Vector3(0, 0.2, 0.04), Vector3(0.5, 0, -0.2))
			"cleared":
				var loses := bool(Reliability.stoppage(stack.jam).get("loses_round", false)) and not player.character.flag("clear_saves_round")
				player.character.award("gun_clear")
				player.character.award("diagnose")
				if loses and stack.rounds > 0:
					stack.rounds -= 1
					if not stack.round_origins.is_empty():
						stack.round_origins.pop_front()
				stack.jam = ""
				_needs_pump = false
				state = "idle"
				notice.emit("Stoppage cleared", "good")
			"shell":
				if stack.rounds >= int(wdef.mag) or player.loadout.take_item(stack.ammo_type, 1, stack.round_origins if Coop.phase=="active" else null) <= 0:
					_finish_shells()
					return
				stack.rounds += 1
				_shells_in += 1
				Sfx.play("shell_in", -6.0)
				_animate_shell()
				_impulse(Vector3(0, 0.1, -0.2), Vector3(0.25, 0, 0.15))
				if stack.rounds >= int(wdef.mag) or player.loadout.count_item(stack.ammo_type) <= 0:
					_reload_events = [{"t": state_t + 0.3, "ev": "shells_done"}]
				else:
					_reload_events = [{"t": state_t + float(wdef.reload) * _reload_scale, "ev": "shell"}]
			"shells_done":
				_finish_shells()

## Reloading teaches only when it answers real shooting: topping up for practice pays nothing.
func _learn_reload(rounds: int) -> void:
	var worth := mini(rounds, _shots_since_reload)
	_shots_since_reload = 0
	if worth >= maxi(2, int(float(wdef.mag) * 0.25)):
		player.character.award("gun_reload")

func _finish_shells() -> void:
	_learn_reload(_shells_in)
	_shells_in = 0
	_shell_loading = false
	_reload_events.clear()
	if _reload_empty and stack.rounds > 0 and wdef.mode == "pump":
		state = "idle"
		_needs_pump = true
		_pump()
	else:
		state = "idle"

func _cancel_reload(holstering := false) -> void:
	if state == "reloading" or state == "clearing":
		if _handling and not (holstering and state == "reloading" and not _ak):
			_handling.cancel()
		# During a swap the outgoing model keeps its last hand and part poses
		# until _set_weapon replaces it. The event queue still ends now.
		if _m4 and state == "reloading" and not holstering:
			_m4.reset_reload()
		_reload_events.clear()
		_shell_loading = false
		state = "idle"

func _cycle_ammo() -> void:
	var ids := ItemDB.ammo_ids_for_caliber(wdef.caliber)
	if ids.size() <= 1:
		notice.emit("Only one ammunition type for this caliber", "info")
		return
	var carried := compatible_carried_ammo()
	var cur := pending_ammo if pending_ammo != "" else stack.ammo_type
	var idx := ids.find(cur)
	for k in range(1, ids.size() + 1):
		var cand: String = ids[(idx + k) % ids.size()]
		if cand in carried and cand != cur:
			pending_ammo = cand if cand != stack.ammo_type else ""
			notice.emit("Next reload: %s" % ItemDB.display_name(cand), "info")
			return
	notice.emit("No other compatible ammunition carried", "info")

func _animate_shell() -> void:
	if _handling:
		return # The hand carries the round up to the event.
	var sh := model.get_node_or_null("Mag")
	if sh == null:
		return
	sh.visible = true
	sh.position = Vector3(0.0, -0.12, -0.02)
	var tw := create_tween()
	# Shell comes up to the loading port, then is thumbed forward into the tube.
	tw.tween_property(sh, "position", Vector3(0, -0.06, -0.07), 0.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(sh, "position", Vector3(0, -0.03, -0.15), 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): sh.visible = false)

# ------------------------------------------------------------------ viewmodel animation

func _ease(t: float) -> float:
	return t * t * (3.0 - 2.0 * t)

func _ease_out_back(t: float) -> float:
	var c1 := 1.3
	var c3 := c1 + 1.0
	return 1.0 + c3 * pow(t - 1.0, 3) + c1 * pow(t - 1.0, 2)

## 0 -> 1 between a and b, smoothed.
func _ramp(f: float, a: float, b: float) -> float:
	return _ease(clampf((f - a) / (b - a), 0.0, 1.0))

## Smooth 0 -> 1 -> 0 window over [a, b].
func _bump(f: float, a: float, b: float) -> float:
	if f <= a or f >= b:
		return 0.0
	return 0.5 - 0.5 * cos((f - a) / (b - a) * TAU)

func _update_flash(dt: float, local: bool) -> void:
	if not is_instance_valid(flash):
		return
	# Preserve the local random draw sequence. A remote observer has no
	# cosmetic reason to consume the host game's random stream every frame.
	var roll := randf() * TAU if local else fposmod(float(maxi(shots_fired, _seen_confirmed_shot)) * 2.39996, TAU)
	if _flash_t > 0.0:
		var bright := float(wdef.get("flash", 1.0))
		var pulse := clampf(_flash_t / FLASH_TIME, 0.0, 1.0)
		flash.visible = true
		flash.rotation.z = roll
		flash.scale = Vector3.ONE * bright * lerpf(0.65, 1.0, pulse)
		flash_light.light_energy = 3.0 * bright * pulse
	elif flash.visible:
		flash.hide()
		flash_light.light_energy = 0.0
	_flash_t = maxf(0.0, _flash_t - dt)

func _animate(dt: float) -> void:
	_sway_t += dt
	_laser_visible = false
	if model == null or player.carrying_bulky():
		viewmodel.transform = Transform3D.IDENTITY
		if carry_model:
			var cb := sin(Time.get_ticks_msec() * 0.006) * 0.01 * clampf(player.velocity.length() / 3.0, 0, 1)
			carry_model.position = Vector3(0, -0.42 + cb, -0.62)
		return
	_refresh_conditions()
	var seated := player.seated()
	if seated != _presentation_seated or player.global_position.distance_squared_to(_presentation_origin) > 2.25:
		_reset_presentation_response()
	_presentation_origin = player.global_position
	_presentation_seated = seated
	_update_flash(dt, true)
	_update_wall_pull(dt)
	_detect_body_events()

	var t := _sway_t
	var e := _ease(ads_t)
	for mesh in _camera_fade:
		mesh.transparency = smoothstep(0.65, 0.93, e)
		mesh.visible = e < 0.93
	var hip := 1.0 - e
	# Compress camera-space depth to narrow the gun and hands' effective FOV.
	# Restore the original projection at the sights and in chase view.
	var framing := 0.0 if player.view.third_person else hip
	viewmodel.transform = Transform3D(
		Basis.from_scale(Vector3(1.0, 1.0, lerpf(1.0, VIEWMODEL_DEPTH, framing))),
		(Vector3.RIGHT * VIEWMODEL_RIGHT + Vector3.UP * VIEWMODEL_UP) * framing)
	var scope_motion := _scope_motion_scale()
	var sight := model.get_node_or_null("Sight") as Marker3D
	var eye_d: float = {"scope": 0.05, "dot": 0.13, "bead": 0.17, "iron": 0.22}.get(model.get_meta("sight_kind", "iron"), 0.2)
	var ads_pos := Vector3(0, 0, -eye_d) - (sight.position if sight else Vector3.ZERO)
	ads_pos.z -= float(model.get_meta("sight_travel",0.0))
	ads_pos -= model.get_meta("eyepiece_offset",Vector3.ZERO)
	if _flip > 0.0:
		var front: Vector3 = model.get_meta("front_sight")
		var direct := Vector3.FORWARD * (0.19 + float(model.get_meta("sight_travel", 0.0))) - front
		ads_pos = ads_pos.lerp(direct, smoothstep(0.0, 1.0, _flip))
	var pos := Vector3.ZERO
	var rot := Vector3.ZERO

	# --- Locomotion
	var lv := player.global_transform.basis.inverse() * player.velocity
	_vel_local = _vel_local.lerp(lv, 1.0 - exp(-dt * 8.0))
	var hv := Vector2(_vel_local.x, _vel_local.z).length()
	var move_amt := clampf(hv / Player.SPRINT, 0.0, 1.0)
	var grounded := player.is_on_floor()
	var restricted := _lowered_for_item or busy_with_item() or player.swimming() or player.helix.hands_busy() or player.seated()
	var walking := grounded and not restricted and player.dpm.state.action == DPMState.Action.NONE
	var gait_target := (1.0 if state == "idle" else 0.35) if walking else 0.0
	_gait_w = lerpf(_gait_w, gait_target, 1.0 - exp(-player.dpm.cfg.weapon_stride_follow * dt))
	var walk_weight := clampf(move_amt * 2.0, 0, 1) * _gait_w
	var running := player.sprinting and walking and (not _handling or state == "idle")
	var sprint_rate := 1.0 / Handling.Carry.SPRINT_BLEND if _handling and state == "idle" else 4.5
	_sprint_w = move_toward(_sprint_w, 1.0 if running else 0.0, dt * sprint_rate)
	_lower_w = move_toward(_lower_w, 1.0 if (_lowered_for_item or busy_with_item() or player.swimming() or player.helix.hands_busy()) else 0.0, dt * 4.0)
	var bob_amp := move_amt * (1.0 - e * 0.85) * (1.0 + _sprint_w * 0.9) * _gait_w
	if _ak or _handling:
		bob_amp = 0.0
	# One gait clock, sampled at the body pose's rendered phase when available.
	var b: float = player.body.phase() * TAU - 0.9 if player.body and player.body.is_processing() else player._bob_t
	# Figure-eight: side-to-side once per stride, a dip on every footfall,
	# lagging the camera bob slightly so the weapon feels carried.
	pos.x += sin(b) * 0.013 * bob_amp
	pos.y += (sin(b * 2.0 - 0.7) * 0.5 - 0.5) * 0.014 * bob_amp
	rot.z += sin(b) * 0.03 * bob_amp
	rot.y += sin(b + 0.4) * 0.018 * bob_amp
	rot.x += sin(b * 2.0 - 1.1) * 0.012 * bob_amp
	# Strafing cants the weapon, forward motion pushes it in, vertical motion
	# makes it trail.
	rot.z -= clampf(_vel_local.x * 0.012, -0.08, 0.08) * (1.0 - e * 0.6)
	pos.x -= clampf(_vel_local.x * 0.003, -0.012, 0.012) * hip
	pos.z += clampf(-_vel_local.z * 0.003, -0.01, 0.015) * hip
	pos.y -= clampf(player.velocity.y * 0.004, -0.03, 0.03) * (1.0 - e * 0.5)
	# Idle breathing (reduced when aiming).
	var br := 1.0 - e * 0.65
	if _ak or _m4 or _p9:
		br = 0.0
	pos += Vector3(sin(t * 0.9) * 0.0015, sin(t * 1.7) * 0.0025, 0) * br
	rot += Vector3(sin(t * 1.7 + 0.6) * 0.004, sin(t * 0.9 + 0.3) * 0.003, 0) * br
	pos *= scope_motion
	rot *= scope_motion
	# Raising to the shoulder follows a slight arc (dip, cant, then settle).
	var arc := sin(e * PI)
	pos += HIP_POS.lerp(ads_pos, e) + Vector3(-0.01, -0.018, 0.015) * arc
	rot.z += 0.07 * arc
	# Aim drift (the actual shot direction) carried by the weapon.
	var swayv := _aim_sway_offset()
	rot.x += deg_to_rad(swayv.y)
	rot.y += deg_to_rad(swayv.x)

	# --- State poses
	var motion := Transform3D.IDENTITY
	if _p9:
		motion = _p9.pose(self, dt, walk_weight, _sprint_w, hip, fposmod((b + 0.9) / TAU, 1.0))
	elif _ak and state == "drawing":
		motion = _ak.draw(state_t / draw_time())
	elif _ak and not _handling and state == "reloading":
		motion = _ak.reload_pose(model, state_t / reload_total(), _reload_empty)
	elif _m4 and state == "reloading":
		motion = _m4.reload_pose(state_t / reload_total(), _reload_empty)
	else:
		var sp := _state_pose()
		pos += sp[0]
		rot += sp[1]
		if _handling:
			var swing := stride_swing()
			motion = _handling.carry.stride(b, walk_weight, _ease(_sprint_w), hip, swing)
		elif _ak:
			motion = _ak.movement(_sway_t, walk_weight, _ease(_sprint_w), hip)
		elif _m4:
			motion = _m4.movement(_sway_t, hip, state_t / SWAP_TIME if state == "holstering" else -1.0)
	# Sprint carry: muzzle down and across the body.
	var sw := 0.0 if _ak or _handling else _ease(_sprint_w)
	pos += Vector3(-0.05, -0.06, 0.05) * sw
	rot += Vector3(-0.4, 0.65, 0.22) * sw
	var lw := _ease(_lower_w)
	pos += Vector3(0.02, -0.3, 0.04) * lw
	rot += Vector3(-0.6, 0.2, 0.3) * lw
	pos += Vector3(0, -0.06, 0.12) * _wall_pull
	rot.x += 0.55 * _wall_pull
	# Low ready: weapon lowered naturally, reached by the same spring so it can be interrupted at any point.
	var lr := _ease(_ready_w)
	if lr > 0.0:
		var low: Dictionary = DPMHandling.data().low_ready
		pos += Vector3(low.pos[0], low.pos[1], low.pos[2]) * lr
		rot += Vector3(low.rot[0], low.rot[1], low.rot[2]) * lr
	# Physical inertia from the movement simulation.
	var dyn := player.dpm.weapon
	# E-Frame support settles movement-induced instability faster (stiffness goes with 1/sqrt(weight)).
	var carried_kg := _inertia_kg() * pow(float(_eframe.recovery), 2.0)
	if not seated:
		dyn.update(dt, player.dpm.state, player.dpm.cfg, carried_kg, e, LimbInjuries.shoulder_droop(player.survivor.injuries))
	var inertia_scale := scope_motion / _stability()
	var proc := float(Game.settings.get("aim_procedural", 1.0))
	pos += dyn.offset_pos() * inertia_scale * proc
	rot += dyn.offset_rot() * inertia_scale * proc

	_step_springs(pos, rot, dt)
	# The physical weapon's free-aim turn pivots about the shoulder, so the muzzle swings on an arc.
	var mb := Basis.from_euler(_pose_rot + _spr_rot)
	var mp := _pose_pos + _spr_pos
	if _ak or _m4:
		var shot := _ak.shot(dt) if _ak else _m4.shot(dt)
		if _shot_blend > 0.0:
			_shot_blend = maxf(0.0, _shot_blend - dt)
			shot = _shot_from.interpolate_with(shot, 1.0 - smoothstep(0.0, SHOT_RETRIGGER_BLEND, _shot_blend))
		_shot_pose = shot
		motion = motion * shot
	if _ak or _m4 or _handling:
		mb = mb * motion.basis
		mp += motion.origin
	if _free_active:
		var pv: Array = DPMHandling.data().free_aim.pivot
		var pivot := Vector3(pv[0], pv[1], pv[2])
		var fb := Basis(Vector3.UP, -deg_to_rad(aim.actual.x)) * Basis(Vector3.RIGHT, deg_to_rad(aim.actual.y))
		model.transform = Transform3D(fb * mb, pivot + fb * (mp - pivot))
	else:
		model.transform = Transform3D(mb, mp)
	if not _p9:
		_animate_parts(dt)
	if grip_hands:
		if _m4:
			grip_hands.sample_m4(_m4)
		elif not _handling:
			grip_hands.reset()
			grip_hands.left.origin += _arm_l - _arm_l_base
		if ar_display:
			ar_display.reach(grip_hands)
		grip_hands.advance(dt)
	player.aim_flashlight(model.get_node_or_null("Light") as Node3D if state != "holstering" else null, _side_device().get("light", {}))
	_update_laser()

func _update_scope_camera(dt := 0.0) -> void:
	if _reflex and not ar_display:
		var active := dot_sight() and not _scoped() and not player.ui_open and not player.dead
		_reflex.set_shader_parameter("dot_active", active)
		if active:
			_reflex.set_shader_parameter("aim_view", player.camera.global_basis.inverse() * _aim_direction())
	var live := is_instance_valid(_scope_display)
	var open := scope_overlay() if live and _scoped() else 0.0
	if live:
		_scope_display.visible = open > 0.0
	_scope_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if open > 0.0 else SubViewport.UPDATE_DISABLED
	if open <= 0.0:
		if ar_display:
			_reflex.set_shader_parameter("aim_view", player.camera.global_basis.inverse() * _aim_direction())
			ar_display.update(self, dt)
		thermal.update(0.0, dt, _scope_camera, _scope_env)
		return
	if has_electronic_optic() and not ar_display:
		_scope_display.material_override.set_shader_parameter("dot_active", dot_sight())
	_scope_camera.cull_mask = player.camera.cull_mask & ~PlayerBody.FP_ONLY_LAYER
	_scope_camera.set_cull_mask_value(2, false)
	_sync_scope_environment()
	thermal.update(open, dt, _scope_camera, _scope_env)
	if thermal.forced_zoom() > 0.0:
		_scope_zoom = thermal.forced_zoom()
		_scope_zoom_target = _scope_zoom
	# As the lens comes up, settle its picture onto the same aim direction used for shots.
	var eye := player.camera.global_position
	var to_lens := viewmodel.global_basis * (model.transform * _scope_center)
	var dist := maxf(to_lens.length(), 0.01)
	var aim_dir := to_lens.normalized().slerp(_aim_direction(), _ease(open))
	# Keep the direction local until the final transform. Adding a unit
	# vector to a distant eye loses precision that high zoom makes visible.
	_scope_camera.global_transform = Transform3D(Basis.looking_at(aim_dir, _scope_display.global_basis.y.normalized()), eye)
	var zoom := lerpf(1.0, _effective_scope_zoom(), open)
	var half_angle_tan := _scope_radius / (dist * zoom)
	if not ThermalOptic.electronic(stack):
		var offset := _scope_camera.global_basis.inverse() * to_lens
		var lens := _scope_display.material_override as ShaderMaterial
		lens.set_shader_parameter("eye_offset", Vector2(offset.x, -offset.y) / _scope_radius)
		lens.set_shader_parameter("half_angle_tan", half_angle_tan)
	var fov := rad_to_deg(2.0 * atan(half_angle_tan))
	if _riser_active and fov < 1.0:
		_scope_camera.set_frustum(2.0 * _scope_camera.near * half_angle_tan, Vector2.ZERO, _scope_camera.near, _scope_camera.far)
	else:
		_scope_camera.set_perspective(clampf(fov, 1.0, 179.0), _scope_camera.near, _scope_camera.far)

	if ar_display:
		ar_display.update(self, dt)

func _sync_scope_environment() -> void:
	var world := player.camera.get_world_3d()
	var env := player.camera.environment if player.camera.environment else world.environment
	if env == null:
		return
	if _scope_env == null:
		_scope_env = Graphics.GI.secondary_environment(env)
		_scope_env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
		_scope_env.tonemap_exposure = 1.0
		_scope_env.glow_enabled = false
		_scope_env.adjustment_enabled = false
		_scope_camera.environment = _scope_env
	# ZoneGrade shifts these as the player moves.
	for key in ["fog_light_color", "fog_density", "fog_sun_scatter", "ambient_light_energy", "volumetric_fog_enabled", "volumetric_fog_density"]:
		_scope_env.set(key, env.get(key))

func _update_laser() -> void:
	if model == null or not device_on or _side_device().get("laser", "") != "visible":
		return
	if ads_t >= 0.6 or player.ui_open or player.sprinting or player.carrying_bulky() or (player.traversing() or player.helix.hands_busy()):
		return
	var marker := model.get_node_or_null("Laser") as Marker3D
	if marker == null:
		return
	var start := marker.global_position
	var finish := start - marker.global_basis.z * 80.0
	var query := PhysicsRayQueryParameters3D.create(start, finish)
	query.exclude = [player.get_rid()]
	var hit := player.get_world_3d().direct_space_state.intersect_ray(query)
	var point: Vector3 = hit.position if not hit.is_empty() else finish
	if player.camera.is_position_behind(point):
		return
	_laser_screen_point = player.camera.unproject_position(point)
	_laser_visible = true

## Additive [position, rotation] offsets for the current weapon state.
func _state_pose() -> Array:
	if _handling and (state in ["inspecting", "clearing", "pumping", "reloading"] or _handling.folding(state)):
		return _handling.state_pose(self)
	var p := Vector3.ZERO
	var r := Vector3.ZERO
	match state:
		"holstering":
			var k := clampf(state_t / SWAP_TIME, 0, 1)
			k = k * k * k
			p += _LOWERED_POS * k
			r += _LOWERED_ROT * k
		"drawing":
			var dur := draw_time()
			var k := 1.0 - _ease_out_back(clampf(state_t / dur, 0, 1))
			p += _LOWERED_POS * k
			r += _LOWERED_ROT * k
		"reloading":
			if not _shell_loading:
				var f := clampf(state_t / reload_total(), 0, 1)
				# Cant the magwell toward the support hand, glance at it while
				# the magazine is out, then (empty) roll the other way to rack.
				var tilt := _ramp(f, 0.0, 0.16) * (1.0 - _ramp(f, 0.84, 1.0))
				r += Vector3(0.22, 0.08, -0.5) * tilt
				p += Vector3(-0.04, -0.02, 0.02) * tilt
				var look := _bump(f, 0.18, 0.66)
				p.y += 0.012 * look
				r.x += 0.06 * look
				if _reload_empty:
					var rack := _bump(f, 0.7, 0.98)
					r += Vector3(0.04, -0.08, 0.75) * rack
					p += Vector3(0.03, 0.01, -0.01) * rack
			else:
				var into := _ramp(state_t, 0.0, 0.25)
				r += Vector3(0.14, 0.1, -0.38) * into
				p += Vector3(-0.03, -0.025, 0.01) * into
		"clearing":
			# Roll the ejection port up and rack the action.
			var f := clampf(state_t / maxf(0.05, _clear_time), 0, 1)
			var tilt := _ramp(f, 0.0, 0.18) * (1.0 - _ramp(f, 0.85, 1.0))
			r += Vector3(0.18, -0.06, 0.62) * tilt
			p += Vector3(-0.03, 0.0, 0.02) * tilt
			var rack := _bump(f, 0.22, 0.5) + _bump(f, 0.55, 0.82) * 0.6
			p.z += 0.025 * rack
			r.x -= 0.05 * rack
		"inspecting":
			# Roll the right side up to the eye, then tip the muzzle to look along the optic.
			var f := clampf(state_t / INSPECT_TIME, 0, 1)
			var lift := _ramp(f, 0.0, 0.2) * (1.0 - _ramp(f, 0.82, 1.0))
			var tip := _bump(f, 0.45, 0.85)
			r += Vector3(0.25, 0.55, -0.75) * lift + Vector3(0.2, -0.35, 0.3) * tip
			p += Vector3(-0.08, 0.04, 0.06) * lift
		"pumping":
			var cyc := float(wdef.get("cycle", 0.7))
			var k := _bump(state_t, 0.0, cyc)
			r += Vector3(0.05, 0.04, 0.1) * k
			p += Vector3(-0.01, -0.01, 0.01) * k
	return [p, r]

## Authored carry swing preview is local and only available in debug builds.
func stride_swing() -> float:
	var amount := _stride_preview if OS.is_debug_build() and _stride_preview >= 0.0 else player.dpm.cfg.weapon_stride_swing
	return clampf(amount, 0.0, 1.0) if is_finite(amount) else 0.72

func _reset_presentation_response() -> void:
	player.dpm.weapon.reset()
	_spr_pos = Vector3.ZERO
	_spr_pos_v = Vector3.ZERO
	_spr_rot = Vector3.ZERO
	_spr_rot_v = Vector3.ZERO
	_shot_pose = Transform3D.IDENTITY
	_shot_from = Transform3D.IDENTITY
	_shot_blend = 0.0
	if _ak:
		_ak.shot_time = 1.0
	if _m4:
		_m4.shot_time = 1.0
	if _p9:
		_p9._shot = P9Motion.SHOT_TIME
	_flash_t = 0.0
	if is_instance_valid(flash):
		flash.hide()
	if is_instance_valid(flash_light):
		flash_light.light_energy = 0.0
	_vel_local = Vector3.ZERO
	_gait_w = 0.0
	_was_on_floor = player.is_on_floor()
	_was_crouching = player.crouching
	_prev_vy = player.velocity.y
	_presentation_origin = player.global_position
	_presentation_seated = player.seated()

## Weight relative to the reference weapon, clamped; drives impulse recovery.
func _heft() -> float:
	if stack == null:
		return 1.0
	return clampf(_inertia_kg() / float(DPMHandling.data().reference_kg), 0.6, 2.2)

## Critically damped follow for the pose; underdamped impulses on top.
func _step_springs(target_pos: Vector3, target_rot: Vector3, dt: float) -> void:
	# Keep the short FMG presentation in phase with its hinged parts.
	var frequency := 55.0 if _handling and _handling.folding(state) else POSE_W
	var follow := DPMWeapon.spring_coefficients(frequency * frequency, 2.0 * frequency, dt)
	var displacement := _pose_pos - target_pos
	_pose_pos = target_pos + displacement * follow.x + _pose_pos_v * follow.y
	_pose_pos_v = displacement * follow.z + _pose_pos_v * follow.w
	displacement = _pose_rot - target_rot
	_pose_rot = target_rot + displacement * follow.x + _pose_rot_v * follow.y
	_pose_rot_v = displacement * follow.z + _pose_rot_v * follow.w

	# Keep the existing weight-dependent response with a stable elapsed-time
	# solution. The second spring has half-critical damping on both channels.
	var mass := _heft() * clampf(float(_prefs.get("inertia", 1.0)), 0.5, 2.0)
	var stiffness_scale := pow(mass, 1.1)
	var pos_k := SPR_POS_K / stiffness_scale
	var rot_k := SPR_ROT_K / stiffness_scale
	var position := DPMWeapon.spring_coefficients(pos_k, sqrt(pos_k), dt)
	var orientation := DPMWeapon.spring_coefficients(rot_k, sqrt(rot_k), dt)
	var previous := _spr_pos
	_spr_pos = previous * position.x + _spr_pos_v * position.y
	_spr_pos_v = previous * position.z + _spr_pos_v * position.w
	previous = _spr_rot
	_spr_rot = previous * orientation.x + _spr_rot_v * orientation.y
	_spr_rot_v = previous * orientation.z + _spr_rot_v * orientation.w
	_spr_pos = _spr_pos.clamp(Vector3(-0.06, -0.06, -0.04), Vector3(0.06, 0.06, 0.09))
	_spr_rot = _spr_rot.clamp(Vector3(-0.35, -0.35, -0.4), Vector3(0.35, 0.35, 0.4))

func _update_wall_pull(dt: float) -> void:
	# Wall proximity pulls the weapon in so it doesn't clip through walls.
	var ob: Dictionary = DPMHandling.data().obstruction
	var reach := float(ob.default_length)
	if flash != null:
		reach = clampf(player.eye_pos().distance_to(flash.global_position) + float(ob.probe_extra), 0.5, 1.6)
	var q := PhysicsRayQueryParameters3D.create(player.eye_pos(), player.eye_pos() + -aim_basis().z * reach, 1)
	q.exclude = [player.get_rid()]
	var hit := player.get_world_3d().direct_space_state.intersect_ray(q)
	var pull_target := 0.0
	if not hit.is_empty():
		pull_target = 1.0 - player.eye_pos().distance_to(hit.position) / reach
	_wall_pull = move_toward(_wall_pull, pull_target, dt * 4.0)

## Jumps, landings and stance changes jolt the weapon.
func _detect_body_events() -> void:
	var on_floor := player.is_on_floor()
	var damp := 1.0 - 0.5 * _ease(ads_t)
	if player.seated() or player.swimming():
		_was_on_floor = on_floor
		_was_crouching = player.crouching
		_prev_vy = 0.0
		return
	if on_floor and not _was_on_floor:
		var impact := clampf(-_prev_vy / 6.0, 0.15, 1.6) * damp
		_impulse(Vector3(0, -0.55, 0.1) * impact, Vector3(-0.9, 0, randf_range(-0.3, 0.3)) * impact)
	elif not on_floor and _was_on_floor and player.velocity.y > 0.5:
		_impulse(Vector3(0, -0.3, 0) * damp, Vector3(-0.4, 0, 0) * damp)
	if player.crouching != _was_crouching:
		var dir := -1.0 if player.crouching else 1.0
		_impulse(Vector3(0, 0.2 * dir, 0) * damp, Vector3(0.25 * dir, 0, 0.1) * damp)
	_was_on_floor = on_floor
	_was_crouching = player.crouching
	_prev_vy = player.velocity.y

## Replicas can have an action clock (authority) or equipment alone. Run
## solely from that state at the body's existing distance-dependent rate.
func sample_remote_grip(dt: float) -> void:
	if _handling:
		_handling.parts(self, dt, false)
	elif _m4:
		if state == "reloading":
			_m4.reload_pose(state_t / reload_total(), _reload_empty)
		elif _m4._reloading and state != "holstering":
			_m4.reset_reload()
		grip_hands.sample_m4(_m4)
	else:
		grip_hands.reset()
	grip_hands.advance(dt)

## Magazine, action and support-hand animation.
func _animate_parts(dt: float) -> void:
	var pulled := not _semi_ready and Input.is_action_pressed("fire")
	if _handling:
		_handling.parts(self, dt, pulled)
		return
	var trigger := (grip_hands.profile.moving.get("Trigger") if grip_hands else model.get_node_or_null("Trigger")) as Node3D
	if trigger:
		trigger.rotation.x = move_toward(trigger.rotation.x, deg_to_rad(-18.0) if pulled else 0.0, dt * 8.0)
	if _m4:
		_arm_l = _arm_l_base
		return
	var mag := (grip_hands.profile.moving.get("Mag") if grip_hands else model.get_node_or_null("Mag")) as Node3D
	var act := (grip_hands.profile.moving.get("Action") if grip_hands else model.get_node_or_null("Action")) as Node3D
	var hand_target := _arm_l_base
	if _ak:
		_arm_l = _arm_l_base
		if state == "reloading":
			return
		if _ak.spare:
			_ak.spare.hide()
	var mag_style: bool = wdef.get("reload_style", "mag") == "mag"
	if mag_style and mag:
		var off := Vector3.ZERO
		var tilt := 0.0
		var vis := true
		var f := -1.0
		if state == "reloading" and not _shell_loading:
			f = state_t / reload_total()
		if f > 0.18 and f < 0.42:
			# Released magazine drops out under gravity.
			var u := (f - 0.18) / 0.24
			off = Vector3(0, -0.03 * u - 0.45 * u * u, 0.03 * u)
			tilt = 0.6 * u
			vis = u < 0.85
		elif f >= 0.42 and f < 0.62:
			# Fresh magazine rises from the pouch and is pushed into the well.
			var u := (f - 0.42) / 0.2
			var k := 1.0 - pow(1.0 - u, 3)
			off = Vector3(0, -0.24 * (1.0 - k), 0.03 * (1.0 - k))
			tilt = 0.35 * (1.0 - k)
		mag.position = _mag_rest + off
		mag.rotation = _mag_rest_rot + Vector3(tilt, 0, 0)
		mag.visible = vis
		if f >= 0.0:
			# Support hand: strip the old magazine, fetch the new one, seat it,
			# then (empty) reach up and rack the action.
			var grip := _mag_rest + Vector3(0, -0.07, 0.01)
			var hand := grip
			if f > 0.18 and f < 0.42:
				hand = grip + Vector3(0.02, -0.26, 0.08) * _ramp(f, 0.2, 0.4)
			elif f >= 0.42:
				hand = mag.position + Vector3(0, -0.07, 0.01)
			var reach := _ramp(f, 0.05, 0.17) * (1.0 - _ramp(f, 0.63, 0.76))
			hand_target = _arm_l_base.lerp(hand, reach)
			if _reload_empty and act:
				var rack := _bump(f, 0.72, 0.96)
				hand_target = hand_target.lerp(_act_rest + Vector3(-0.03, 0.0, 0.03), rack)
				act.position.z = _act_rest.z + 0.055 * _bump(f, 0.8, 0.92)
		elif act and (_cycle_tween == null or not _cycle_tween.is_valid()):
			act.position = _act_rest  # a cancelled reload must not leave the action open
	elif not mag_style and act:
		# Pump: the support hand rides the fore-end, or feeds shells.
		hand_target = _arm_l_base + (act.position - _act_rest)
		if _shell_loading and mag:
			hand_target = (mag.position + Vector3(0, -0.04, 0.02)) if mag.visible else Vector3(0.0, -0.14, 0.0)
	_arm_l = _arm_l.lerp(hand_target, 1.0 - exp(-dt * 16.0))

# ------------------------------------------------------------------ M-77 additions

## Side of the scope picture's SubViewport. The thermal optic's is configurable (thermal.json
## "thermal_optic.scope_resolution", overridden by the "scope_resolution" setting); others stay 512.
func scope_resolution() -> int:
	if not ThermalOptic.electronic(stack):
		return 512
	var finer := float(WeaponParts.electronic_optic(stack).get("enhance", {}).get("resolution", 1.0))
	return clampi(int(float(Game.settings.get("scope_resolution", ThermalOptic.cfg().get("scope_resolution", 512))) * finer), 128, 1024)

## The survivor took damage. A thermal optic in hand is jarred by it; falls jar it harder.
func on_holder_hurt(amount: float, cause: String) -> void:
	if amount > 0.0 and AROptic.fitted(stack):
		AROptic.on_holder_hurt(stack.parts.optic, amount, cause == "fall", not player.remote)
	if stack != null and ThermalOptic.fitted(stack) and amount > 0.0:
		ThermalOptic.on_holder_hurt(stack, amount, cause == "fall")

func _start_inspect() -> void:
	state = "inspecting"
	state_t = 0.0
	_reload_events = [{"t": 0.55, "ev": "look"}, {"t": 1.2, "ev": "check"}, {"t": 1.9, "ev": "report"}]

func _cancel_inspect() -> void:
	if state == "inspecting":
		_reload_events.clear()
		state = "idle"

func _process_inspect() -> void:
	while not _reload_events.is_empty() and state_t >= _reload_events[0].t:
		var ev: Dictionary = _reload_events.pop_front()
		match ev.ev:
			"look":
				Sfx.play("bolt", -16.0, 0.03)
				_impulse(Vector3(0, 0.05, 0.1), Vector3(0.1, 0.2, 0.1))
			"check":
				if ThermalOptic.fitted(stack):
					Sfx.play("relay_click", -14.0, 0.02)
			"report":
				notice.emit(inspect_text(), "info")
	if state_t >= INSPECT_TIME:
		_reload_events.clear()
		state = "idle"

## What a look over the weapon tells: rounds, mechanical state and, on the M-77, the optic.
func inspect_text() -> String:
	if stack == null:
		return ""
	var parts := ["%d in the magazine" % stack.rounds]
	var rel := Reliability.status(stack)
	parts.append(rel.capitalize() if rel != "" else "Action clean")
	if ThermalOptic.fitted(stack):
		parts.append("optic %d%%" % roundi(stack.optic * 100.0))
	return ", ".join(parts)

static var _casing_mesh: Mesh

## A spent case flicked out of the port when the bolt comes back. Viewmodel-only, short-lived.
func _eject_casing() -> void:
	var act := model.get_node_or_null("Action") as Node3D if model != null else null
	if act == null:
		return
	if _casing_mesh == null:
		var mk := MeshKit.new()
		mk.tube("brass", Vector3(0, 0, -0.028), Vector3(0, 0, 0.028), 0.006, 0.006, 6)
		_casing_mesh = mk.build()
	var casing := MeshInstance3D.new()
	casing.mesh = _casing_mesh
	casing.layers = 2
	casing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	viewmodel.add_child(casing)
	var start := viewmodel.to_local(act.global_position)
	casing.position = start
	var side := Vector3(0.22, 0.12, 0.05)
	var tw := casing.create_tween().set_parallel(true)
	tw.tween_property(casing, "position", start + side, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(casing, "rotation", Vector3(randf_range(3.0, 6.0), randf_range(-2.0, 2.0), randf_range(2.0, 5.0)), 0.5)
	tw.chain().tween_property(casing, "position", start + side + Vector3(0.05, -0.45, 0.05), 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(casing.queue_free)
