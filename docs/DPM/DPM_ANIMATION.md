# DPM animation

The player pose is solved in code by `scripts/dpm/dpm_body.gd`. It reads `DPMState` and never moves the character. There are no authored animation clips, so every pose is procedural.

## Pipeline, once per rendered frame

1. **Posture.** The current stance and action set eased targets for pelvis height and torso pitch.
2. **Gait.** Speed sets step length, cadence and the share of the cycle each foot spends on the ground. Fast gaits have a flight phase.
3. **Feet.** Each foot stays locked to its world position during stance and follows the gait cycle through its swing. A ray finds the real ground for the landing. Moving forward, the foot lands on its heel, flattens, then rolls over the toe.
4. **Pelvis.** The hips shift over the stance foot, drop on the swing side and turn with the leading leg. They sink when needed to keep planted feet in reach.
5. **Torso and head.** The torso leans with speed and `DPMState.lean`, and the shoulders turn against the hips. The chest and head twist toward the camera.
6. **Limbs.** `DPMIK` solves legs and arms with fixed bone lengths. Free arms swing with the opposite leg. A held weapon follows the steady chest.

Leg injuries shorten stance on the hurt leg and reduce its lift, which produces a limp. A crippled left arm hangs instead of supporting the weapon.

## First and third person

Head, torso, hips, thighs, arms and the held weapon use render layer 11, which the first-person camera does not draw. They still cast shadows. Shins and boots stay visible, so looking down shows your legs.

The first-person weapon is still the existing viewmodel. `DPMWeapon` adds acceleration lag, turn inertia, weapon-mass response, posture changes and shoulder-injury droop on top of it.

## Replacing the body

`SurvivorModel` reads the `joints` dictionary and foot data and drives its skeleton from them. `DPMBody` adopts each model's measured bone lengths, because hip height and arm length differ between outfits. `update_pose()` and the simulation do not depend on it.
