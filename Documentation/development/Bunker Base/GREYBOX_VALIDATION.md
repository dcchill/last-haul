# Bunker greybox validation and review

2026-12-07. The isolated two-floor greybox is implemented; detailed environment
production and bunker gameplay have not started.

## Deliverables and launch

- Scene: `res://scenes/maps/bunker/bunker_greybox.tscn` — baked ordinary Godot
  nodes, editable in the editor, with descriptive architectural groups.
- Walkthrough: `res://scenes/tools/bunker_walkthrough.tscn` — actual `Player`,
  normal movement and collision, disposable profile, mouse/WASD/Shift/Escape.
- Source: `tools/bunker/greybox.gd`; regenerate with `tools/bunker/build.gd`.
  Regeneration overwrites the baked scene, so retain architectural edits in the source.
- Measurements: [GREYBOX_DIMENSIONS.md](GREYBOX_DIMENSIONS.md).
- Reference interpretation: [GREYBOX_PLAN.md](GREYBOX_PLAN.md).
- Evidence: [screenshots](GREYBOX_SCREENSHOTS.md), `greybox_screens/walkthrough.json`,
  `rendered_walkthrough.log`, `compile.log`, `regression.log`, `bunker_tests.log`.

From the repository root, using the bundled console executable as `godot`:

```powershell
# Interactive review; no changes to main scene or normal hub deployment.
godot --path . res://scenes/tools/bunker_walkthrough.tscn

# Rebuild this bunker only.
godot --headless --path . --script res://tools/bunker/build.gd

# Compile and targeted regression checks.
godot --headless --path . --script res://tests/check_compile.gd
$env:LH_SUITES='bunker,arch,arch_pro,dpm,map_availability'
godot --headless --path . --fixed-fps 60 res://tests/test_runner.tscn

# Render the full real-controller route and capture evidence.
godot --path . --position -4000,-4000 --fixed-fps 60 res://tools/bunker/review.tscn -- 'Documentation/development/Bunker Base/greybox_screens'
```

## Validation performed

| Requirement | Evidence and result |
|---|---|
| Reference room placement and adjacency | Both top views compared with the supplied plans; 8 shops, 8 upper reserved rooms, 4 named locked rooms, 4 quarters, and ground taped-off room preserved |
| Two aligned floors | Walking surfaces Y 0 / 4, real atrium slab opening, fixed common coordinates |
| Accessible rooms | Continuous actual-controller route reaches all 8 customer positions, all 8 behind-counter staff positions, medical treatment approach and all 4 quarters sections |
| Stair traversal | Walks both flights up and down through the return landing; no jumping, noclip, speed overrides or checkpoint teleporting |
| Balcony circulation | Completes full clockwise and counterclockwise loops, including the eastern connecting span |
| Fall protection | Sampled continuous railing collision; actual player pushed against atrium railing remains on balcony; return landing gap is guarded |
| Views into hall | Real-player upper-balcony capture shows the lower trading hall; axial hall capture shows both floors |
| Shop space | Distinct counter/display/storage/workbench or treatment footprints; working passages walked with the actual capsule |
| Personal space | Single balcony entrance, open internal expansion doorways, mattress only in Level 1; all sections reached internally |
| Reserved areas | Doorway rays confirm sealed collision; upper frontages close against the roof |
| Floors and ceilings | Room floor samples supported; visible ceiling underside checked; roof and slabs inspected in rendered views |
| Loading | Standalone scene and rendered harness load without parse or scene runtime errors; shutdown diagnostics noted below |
| Existing game isolation | No raid registration, main scene, profile schema, shared architecture/controller/material change or map regeneration |

The compile check passed **278 scripts, zero failures**. The combined architecture,
architecture-production, DPM, map-availability and bunker run passed **3,104 checks,
zero failures** before the final additional landing-guard assertion. The final
bunker-only run passed **424 checks, zero failures**, recorded in `bunker_tests.log`.

The rendered route uses Windows/Vulkan Forward+ on Intel Iris Xe with Jolt.
`walkthrough.json` records reached checkpoint names, actual positions, tick count,
simulated seconds, distance, controller path and any failures. The complete route
reached **138 checkpoints**, covering **795.14 m in 15,562 physics ticks**
(259.37 simulated seconds), with no traversal or capture failures. Its distance
is large because it deliberately revisits shops and circuits;
that distance is not an ordinary arrival-to-room journey. `--fixed-fps 60`
accelerates validation while retaining the normal physics step and movement tuning.
Fifteen first-person views use the actual player's camera at physically reached
positions. Only the two top-down views use a separate camera and cutaway visibility.

## Issues found and corrected

- Routed the test path around structural columns rather than driving straight
  through them. Room access remains unobstructed.
- Shifted hall column lines to X 11 / 21 to retain approximately 2.55 m balcony
  clearance at the columns; added support locations around the entrance bay.
- Replaced elevated one-sided floor meshes with existing closed Arch ceiling
  slabs: collision alone had concealed missing underside faces.
- Extended upper frontages and partitions to the roof, removing a 0.25 m gap.
- Seated railing bodies on their slab/flight side and guarded the narrow return
  landing opening between flights.
- Shortened small-shop counters and moved displays to preserve counter-end and
  staff access; walked every staff position after the correction.
- Reduced signage size, disabled mirrored backs, and corrected camera aim for
  representative views. Hid roof beams in cutaways, not in gameplay.
- Removed unused PBR surface references from baked meshes; the bunker uses only
  local untextured greybox materials.
- Kept expansion access internal, through the starting room, rather than adding
  three additional balcony entrances into future private quarters.

## Deviations from the supplied drawings

1. **Approved:** overall length is 44 m instead of the initial approximately 40 m;
   the four southern quarters bays are 5 m long, for 160 m² gross personal space.
2. **Approved:** the eastern balcony continues across the drawn interruption.
3. **Approved interpretation:** unlabeled red rooms are sealed reserved areas;
   expansion doorways are open for validation, with no unlocking behavior.
4. **Minor dimensional resolution:** the access opening is narrowed to 6 m within
   its existing 8 m bay; balcony width is 3 m; frontage recesses are 0.4 m inside
   arms, gunsmith and medical bays. No room order or adjacency changes.
5. **Unspecified drawing detail resolved:** two returning flights fit inside the
   existing stair rectangle; Level 1 provides the personal suite's balcony entry.

## Limits and subsequent art pass

This is **scripted rendered first-person validation plus screenshot inspection**,
not a human-operated mouse/WASD playtest. Owner review of perceived scale,
walking distances and architectural appeal remains appropriate. Automated room
samples and route checks are not an exhaustive proof against every possible
collision edge case. No NPC navigation or navigation mesh was added or claimed.

The compile baseline already reports 18 leaked ObjectDB instances and 3 resources
in use at exit. The rendered player harness reports 32 instances / 3 resources;
the broad existing suites report 728 / 3. These shutdown diagnostics remain;
their cause was not investigated or changed in this greybox task. The architecture
suite intentionally logs `unknown component nonsense` in its invalid-input test;
it is not a bunker load error. Full project tests and a fresh gameplay walkthrough
of every existing extraction map were not performed. Map availability and shared
movement/architecture regressions were checked; existing map content was untouched.

For the subsequent architectural art pass, retain the approved footprint, measured
clearances, atrium opening and support grid. Replace placeholders with reinforced
concrete modules, steel stair/rail assemblies and blast-door treatments. Differentiate
shopfront proportions and counter equipment while protecting the tested aisles.
Develop the entrance portal and balcony underside as landmarks; make utilities
terminate at believable service points. Keep quarters construction surfaces plain
and unobstructed. Review these decisions before starting art; no art pass is included.
