# DPM environment

## Collision queries

`DPMEnv` reads the real physics world, so it does not depend on cube-shaped geometry.

- **Ground:** floor contact and normal from `CharacterBody3D`, material from a ray every 4 ticks.
- **Headroom:** a capsule covering knee height to head height, so thin beams cannot be skipped.
- **Steps:** treads up to 0.38 m are walked up after checking the tread and the capsule's path.
- **Ledges:** forward rays find a wall, downward rays find a walkable top and its thickness, then capsule checks validate the rise and landing.

Vaulting is chosen when the obstacle is thin and the far side fits the body. Otherwise DPM mantles onto the top.

## Surfaces

Profiles exist for concrete, metal, wet metal, wood, grass, dirt, gravel, mud, snow, rubble and water. Current maps only tag `concrete`, `metal`, `wood` and `grass`, so the other seven appear only in the arena until map colliders are tagged. Water is a ground material here. Swimming and depth are not simulated.

## AI sound

Footsteps, slides and landings use the existing `Stimuli.emit` with kind `footstep`. Radius depends on stance, sprinting, load, bulky carry and surface noise. No separate perception system was added.

## Foot placement

Each step casts one ray to find the real ground and its normal, so feet follow stairs, slopes and debris.

## Destruction

Voxel destruction is not planned, so DPM has no destruction-specific code.
