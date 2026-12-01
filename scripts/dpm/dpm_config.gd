class_name DPMConfig
extends Resource
## Every DPM tuning value. The live values are in res://data/dpm/default_config.tres.

const PATH := "res://data/dpm/default_config.tres"

@export_group("Locomotion")
@export var walk_speed := 3.4
@export var sprint_speed := 5.6
@export var crouch_speed := 1.7
@export var prone_speed := 0.75
@export var aim_speed_mult := 0.62
@export var item_speed_mult := 0.55
@export var accel := 16.0
@export var decel := 18.0
## Share of acceleration lost as the body nears sprint speed.
@export_range(0.0, 0.95) var accel_falloff := 0.55
## Lateral grip (m/s^2) that bends momentum toward the new direction.
@export var turn_grip := 28.0
## Extra turning resistance at full sprint speed.
@export var sprint_turn_resist := 0.9
@export var walk_lateral_eff := 0.95
@export var walk_back_eff := 0.85
@export var sprint_lateral_eff := 0.82
@export var sprint_back_eff := 0.62
@export var body_turn_rate := 9.0
## Tallest obstacle walked up without a climb, such as a stair.
@export var step_height := 0.38
@export var step_reach := 0.12

@export_group("Air")
@export var gravity := 9.8
@export var air_accel := 3.0
@export var jump_velocity := 4.1
@export var jump_stamina := 14.0
@export var jump_min_stamina := 15.0
@export var coyote_time := 0.1
@export var jump_buffer := 0.12

@export_group("Landing")
@export var land_feedback_speed := 3.0
@export var stagger_speed := 7.2
@export var injury_speed := 9.0
@export var injury_per_speed := 9.0
@export var dive_injury_speed := 7.5
@export var recover_min := 0.22
@export var recover_max := 0.9
@export var recover_speed_mult := 0.45

@export_group("Stance")
@export var capsule_radius := 0.32
@export var stand_height := 1.75
@export var crouch_height := 1.15
@export var prone_height := 0.66
@export var eye_stand := 1.62
@export var eye_crouch := 1.04
@export var eye_prone := 0.46
@export var height_rate := 3.6
@export var eye_rate := 3.2

@export_group("Slide")
@export var slide_min_speed := 4.3
@export var slide_exit_speed := 1.5
@export var slide_boost := 0.7
@export var slide_max_speed := 9.5
@export var slide_drag := 3.4
@export var slide_steer := 1.1
@export var slide_slope_gain := 0.85
@export var slide_stamina := 6.0
@export var belly_drag_mult := 1.7

@export_group("Dive")
@export var dive_impulse := 2.2
@export var dive_up := 2.7
@export var dive_max_speed := 8.2
@export var dive_air_mult := 0.35
@export var dive_stamina := 20.0
@export var fall_back_impulse := 1.5
@export var fall_back_up := 1.3

@export_group("Traversal")
@export var ledge_min := 0.45
@export var mantle_max := 2.05
@export var mantle_max_bulky := 1.1
@export var ledge_reach := 0.7
@export var rise_speed := 3.4
@export var cross_speed := 2.8
@export var vault_keep := 0.85
@export var vault_exit_min := 2.4
@export var mantle_keep := 0.4
@export var traverse_stamina := 9.0
@export var traverse_stuck_ticks := 6

@export_group("Condition")
@export var body_mass := 75.0
## Carried kg at which handling is neutral.
@export var reference_load := 15.0
@export var inertia_exponent := 0.8
@export var min_handling := 0.5

@export_group("Equipment profile")
@export var pack_height := 1.25
@export var pack_back := 0.2
@export var rig_height := 1.2
@export var hands_height := 1.1
@export var hands_forward := 0.32

@export_group("Balance")
@export var com_height_frac := 0.56
@export var com_shift := 0.08
@export var balance_limit := 2.4
@export var balance_max_accel := 30.0
@export var balance_air_mult := 0.25
@export var balance_stiffness := 60.0
@export var balance_damping := 12.0
## Turning grip kept when balance is fully lost.
@export var balance_grip_min := 0.8
@export var support_stand := 0.22
@export var support_crouch := 0.3
@export var support_slide := 0.4
@export var support_prone := 0.6
@export var lean_gain := 0.22
@export var lean_max := 0.42
## Shove speed (m/s, at reference mass) that knocks a steady body off its feet.
@export var stagger_impulse := 3.2
@export var shove_gain := 0.6
@export var stagger_time := 0.55

@export_group("Injuries")
## Severity added per point of damage taken by a region.
@export var injury_per_damage := 0.022
@export var leg_speed_worst := 0.32
@export var leg_speed_other := 0.1
@export var leg_jump := 0.5
@export var leg_balance := 0.35
@export var torso_balance := 0.2
@export var torso_handling := 0.25
@export var torso_drain := 0.6
@export var arm_sway := 0.8
@export var shoulder_sway := 0.6
@export var ledge_both_arms := 0.75
## Severity removed from every region between raids.
@export var injury_settle := 0.35
## Severity healed per second, per point of HELIX regeneration.
@export var injury_regen := 0.012

@export_group("Body presentation")
@export var body_posture_rate := 11.0
@export var body_plant_rate := 12.0
@export var stride_base := 0.42
@export var stride_per_speed := 0.12
## Steps lengthen faster as speed rises, which keeps cadence human at a run.
@export var stride_per_speed_sq := 0.018
@export var stride_max := 1.7
## Metres the body travels over a planted foot when walking and when running.
@export var stance_walk := 0.74
@export var stance_run := 0.74
## The same when stepping straight sideways.
@export var stance_side := 0.42
@export var foot_lift := 0.09
@export var foot_reset_distance := 0.2
@export var foot_max_stretch := 1.0
## How far past its normal contact a planted foot may trail before it steps early.
@export var foot_overdue_slack := 0.08
## Planted toes turn with the hips beyond this angle (radians).
@export var foot_yaw_limit := 0.7
## Farthest the hips turn from the body toward the direction of travel (radians).
@export var hip_turn_max := 0.95
@export var hip_turn_rate := 9.0
## Most the hips sink to keep a planted foot in reach.
@export var pelvis_drop_max := 0.16

@export_group("Weapon dynamics")
@export var weapon_reference_kg := 3.0
@export var weapon_accel_gain := 0.0016
@export var weapon_max_offset := 0.035
@export var weapon_turn_gain := 0.012
@export var weapon_max_tilt := 0.09
@export var weapon_pitch_gain := 0.003
@export var weapon_roll_gain := 0.003
@export var weapon_stiffness := 130.0
@export var weapon_damping := 15.0
@export_range(0.0, 1.0) var weapon_aim_steady := 0.72
@export var weapon_pose_rate := 10.0

@export_group("Camera")
@export var camera_roll_gain := 0.14
@export var camera_slide_roll := 2.2
@export var camera_max_roll := 3.5
@export var camera_land_pitch := 0.55
@export var camera_rate := 9.0
@export var chase_distance := 2.6
@export var chase_shoulder := 0.5
@export var chase_height := 0.14
@export var chase_clearance := 0.18
@export var chase_return_rate := 5.0
@export var chase_aim_range := 220.0

@export_group("Noise")
@export var slide_noise_radius := 11.0
@export var slide_noise_interval := 0.35
@export var surface_sample_ticks := 4

static var _shared: DPMConfig

static func shared() -> DPMConfig:
	if _shared == null:
		_shared = load(PATH) as DPMConfig
		if _shared == null:
			push_error("DPM: missing %s, using script defaults" % PATH)
			_shared = DPMConfig.new()
	return _shared

@export_group("Water")
## Feet depth at which the survivor starts and stops swimming. The gap stops flicker.
@export var swim_enter_depth := 1.35
@export var swim_exit_depth := 1.1
## Feet depth when floating, which leaves the eyes just clear of the surface.
@export var swim_float_depth := 1.48
@export var swim_speed := 1.9
@export var swim_fast_speed := 2.8
@export var swim_vertical_speed := 1.4
@export var swim_accel := 5.0
## Extra braking per m/s above swimming speed, such as after a jump in.
@export var swim_entry_drag := 3.0
## Looking this far down (radians) while swimming forward ducks under.
@export var swim_dive_pitch := 0.5
## Load factor above which gear drags the swimmer down, and how hard (m/s).
@export var swim_sink_load := 0.5
@export var swim_sink_rate := 1.0
@export var swim_overload_sink := 1.8
@export var swim_exhausted_sink := 0.35
## How far above the surface a bank can be and still be climbed from the water.
@export var swim_climb_reach := 0.65
@export var swim_stroke_interval := 1.1
@export var swim_stroke_noise := 6.0
@export var swim_fast_noise := 14.0
## Stamina per second. Treading water at the surface recovers a little.
@export var swim_stamina := 3.5
@export var swim_fast_stamina := 11.0
@export var swim_tread_regen := 5.0
## Wading: slowdown begins here and is full at swimming depth.
@export var wade_depth := 0.3
@export var wade_speed_mult := 0.55
