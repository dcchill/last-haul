# DPM animation

The player pose is solved in code by `scripts/dpm/dpm_body.gd`. It reads `DPMState` and never moves the character. There are no authored animation clips, so every pose is procedural.

## Pipeline, once per rendered frame

1. **Posture.** The current stance and action set eased targets for pelvis height and torso pitch.
2. **Gait.** The pelvis and legs turn toward travel (up to `hip_turn_max`) while the chest keeps facing the aim. Backward travel turns them the opposite way and the legs backpedal. Speed, direction and climbing rate set step length, cadence and the share of the cycle each foot spends on the ground. Movement begins by lifting the trailing foot. Fast gaits have a flight phase.
3. **Feet.** Each foot stays locked to its world position and heading during stance and follows the gait cycle through its swing. The landing spot is recomputed during the swing, so steps keep up with starts, stops and reversals. A foot that trails too far steps early. Rays find the real ground and stop the foot short of walls. Moving forward, the foot lands on its heel, flattens, then rolls over the toe.
4. **Pelvis.** The hips shift over the stance foot, drop on the swing side and turn with the leading leg. They sink, up to `pelvis_drop_max`, to keep planted feet in reach, and ease over stair treads instead of hopping with the capsule. Brief drops between treads still count as walking.
5. **Torso and head.** The torso leans with speed and `DPMState.lean`, and the shoulders turn against the hips. The chest and head twist toward the camera.
6. **Limbs.** `DPMIK` solves legs and arms with fixed bone lengths. Free arms swing with the opposite leg. A held weapon follows the steady chest.

Leg injuries shorten stance on the hurt leg and reduce its lift, which produces a limp. A crippled left arm hangs instead of supporting the weapon.

## First and third person

Head, torso, hips, thighs, arms and the held weapon use render layer 11, which the first-person camera does not draw. They still cast shadows. Shins and boots stay visible, so looking down shows your legs.

The first-person weapon is still the existing viewmodel. `DPMWeapon` adds acceleration lag, turn inertia, weapon-mass response, posture changes and shoulder-injury droop on top of it.

## Replacing the body

`SurvivorModel` reads the `joints` dictionary and foot data and drives its skeleton from them. `DPMBody` adopts each model's measured bone lengths, because hip height and arm length differ between outfits. `update_pose()` and the simulation do not depend on it.
