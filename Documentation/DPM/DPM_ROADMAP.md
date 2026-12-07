# DPM roadmap and status

"Built" means implemented and covered by automated tests in `tests/test_dpm.gd`. Poses were also checked in rendered images. Movement feel still needs a human playtest.

| Milestone | Status | Notes |
| --- | --- | --- |
| 1. Physical foundation | Built | Omnidirectional momentum, directional sprint, stairs, slopes, debug overlay |
| 2. Stances and transitions | Built | Stand, crouch, prone, jump, fall, land, capsule headroom checks |
| 3. Advanced movement | Built | Slide, dive, defensive fall, vault, mantle, chaining |
| 4. Procedural character | Built | Balance, center of mass, leaning, foot planting, two-bone IK on a generated body |
| 5. First and third person | Built | Shared simulation, chase camera, weapon inertia, aim convergence |
| 6. Environment | Built, maps partial | Surfaces and AI sound work. Maps only tag 4 of the 11 materials |
| 7. Physical condition | Built | Load, mass distribution, limb injuries, stamina, temperature and HELIX modifiers |
| 8. Refinement | Not started | Needs playtesting, tuning, profiling, NPC reuse and network work |

## Owner decisions

- **Player body:** skinned cmodel survivors with six outfits and five heads, chosen in the New Game creator. The generated segments remain as a fallback.
- **Limb injuries:** added as a gameplay system.
- **Voxel destruction:** not planned, so it is out of scope for DPM. `docs/architecture.md` still describes it.

## Known issues

- No HELIX adaptation uses the new `handling_mult`, `balance_mult`, `recovery_mult` or `stagger_resist_mult` effects yet.
- Injury damage is untuned. One unarmored brute hit (40 damage) can cripple a limb.
- The body is rigid segments, so joints are visibly simple and clothing does not deform.
- Vaults use a generic tucked pose. Hands do not yet plant on the obstacle.
- The body dips about 3 cm after each stair step as it settles onto the tread.
- Prone uses a short upright capsule, so the drawn legs can pass through nearby walls.
- Slides reuse quiet footstep recordings. Water and mud also borrow the grass steps.
- Escaping a shallow pit uses the mantle path but has no dedicated arena station or test.
