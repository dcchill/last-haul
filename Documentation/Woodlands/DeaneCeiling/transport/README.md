# Deane • Directional transport

## Fixture decision before prototyping

Use the original entry and aisle. Preserve the [earlier trials](../block/README.md). In the [linear chart](chart.csv) the sky-only exposed card agrees to within .001 in mean RGB after matching sky radiance. The deepest cavity receives .114 mean RGB in Godot and .027 in Cycles. The sun is off, the material is uniform and the input is constant. The High-style fixture without GI has no directional sky visibility response in this geometry. The direct-only recess also shows a separate discrepancy. Do not attribute that part to indirect light.

1. Test a six-direction irradiance field with actual first-hit visibility and a colored diffuse bounce in the streamed Deane footprint. Compare visible surfaces with the same directional mean, plus a visibility-only ablation. Reuse original direct lights and contact data. The previous three disks omitted occluders, and the earlier ceiling map replaced direct proxy lights on one material. This field samples incident directions throughout the room. Reject loss of visibility, leakage across shelves, grid artifacts or a negligible full-frame effect.
2. Test view-dependent specular occlusion using the reflected ray and directional clearance, with localized first-hit return. The current shelf suppresses a fixed reflection fraction based on tier height. This test replaces it with occluder-aware sampling and follows the eye. No projection of a photographed façade, no additional reflection capture. Reject if only a diagnostic shows a difference or if gloss crawls in motion.

No production edits. The risks are static occupancy, coarse cell interpolation, double counting of proxy light, additional texture fetches, and daylight calibration outside the clear benchmark.

## Decision after the retest

[Open the comparison](index.html) · [Reproduce](replay.md) · [View measurements](views.csv) · [Motion](motion.csv) · [Timing](time.csv)

**Keep the existing build.** The directional calculation reproduces most of the controlled cavity separation. The best live approximation subtly separates the lit enamel edges from the shelf backs and retains more floor detail than the first field. It still leaves the broad ceiling pool, the weak separation at the rear door and the glazing gap. The [earlier reference review](../block/README.md) identifies the Yonghui shelf lips, alternating office window bays and street reflections used for comparison. No variant meets that standard. All trials stay in the Deane Market review. No additional maps, light edits, AO changes, shadow changes or exposure changes in the live scene.

## What the fixtures establish

[Godot](g_matched.png) · [Cycles](c_exposure.png) · [Raw samples](chart.csv) · [Texture comparison](scores)

576 × 288 orthographic controls, same geometry and viewing axis. Forward+ on the 4090, Cycles CPU at 48 samples with denoising and five bounces. Values below are linear RGB means over central 20 × 20 patches unless marked display. The Godot tap reads before tone mapping. Each chart PNG has a same-name EXR. The main pair uses a constant radiance dome and matched open-card sun response. Direct proxies and weather are absent. Exposure is 1.27 in both main views.

* **Sun.** With a white 3.03 sun and no world light the grey card reads .34985 versus .11135. Their ratio is approximately π. Dividing the Godot input by π for this diagnostic brings the combined open card to .225 versus .224 and the .22 roughness metal to .545 versus .552. This conversion is specific to these inputs. A separate direct visibility error survives. In the sun-only test the middle recess retains 97% of open grey in Godot versus 4% in Cycles. Moving the orthographic camera from 6 to 2.5 m gives the same .340 in Godot. The geometric ray from its center meets the top at depth .432 m, inside the .55 m hood. The direct discrepancy remains open.
* **Sky.** A flat Godot background at .782 produces .114 on grey and zero on metal with the sun off. A sky shader with the same background multiplier gives a visible sky of .633 yet combined metal of .444. Encoding (.65,.78,1) × .782 in the dome at unit multiplier gives sky-only metal .537 versus .538 and grey .114 versus .113. Use linear values for g_unit and c_sky because their display exposures differ. This test isolates input handling. The earlier constant 3.03 sky, outdoor energy .782 and actual directional regional sky are three different inputs.
* **Exposure.** At 1 and 1.27 the .18 patch stays within .001 of .18 before display. Display red moves from 118 to 131 and 117.5 to 130.8. At 2.0 input and 1.27 exposure, the two AgX outputs reach 231 and 223.1. Highlight appearance still differs.
* **Maps.** Expand the BoxMesh front atlas by 3 × 2 to match full-face coordinates. The Deane brick base, green roughness and raw normal red-channel correlations are .987, .991 and .951 on the inner 80 × 80 pixels. A 5% crop gives .998, .998 and .990. The raw normal blue mean absolute difference reaches .039 at full scale. These checks cover sampling and orientation. Tangent reconstruction, custom projections, contact masks, weather and the entire export remain unverified.
* **Glazing.** The bare .5 emitter and .425 transmission control agree within .001. The [neutral game film](g_film.png) gives .437 and the [storefront branch](g_store.png) gives .354 against .500 for the [thin Fresnel substitute](c_film.png). Age .65, no strikes, front view, fixture-local sill coordinates. The export omits a consequential material response. The sample measures the final composite. Optical transmission remains unmeasured. The live trial keeps the glass intact.

## Directional test without the sun

[Independent calculation](cavity.py) · [Results](cavity.csv)

| Depth m | Forward+ | Visible sky | With three returns | Cycles |
|---|---:|---:|---:|---:|
| .03 | .11375 | .11363 | .11367 | .11128 |
| .55 | .11375 | .06160 | .06521 | .06157 |
| 1.25 | .11375 | .02347 | .02637 | .02656 |

For each of the 400 sample points, trace 192 cosine-weighted directions against the actual aperture and continue blocked paths with .18 diffuse reflectance. This checks the transport principle independently of the grid. First-hit visibility accounts for most separation. Further returns improve the deep card and slightly overestimate the middle one. The chart demonstrates a limit of this no-GI configuration. It cannot establish a limit of Godot generally.

## Deane implementation

The [bake](field.py) reads the existing 642-instance export and traces 1,555,200 rays on a 36 × 25 × 9 grid at .4 m spacing. Omit pure glazing and overlay meshes. Use an upper sky boundary and an approximate .22 lower street return. Three iterations sample a neighboring cell along the hit normal with approximate slot reflectance. The six signed axes encode cosine-weighted irradiance and narrower cosine-to-the-eighth reflection cones. Alpha stores directional clearance. Each packed RGBA16F field is 1,166,400 bytes. The comparison loads two, including both in the final baseline.

The [temporary bindings](transport) use Godot’s [spatial shader outputs](https://docs.godotengine.org/en/stable/tutorials/shaders/shader_reference/spatial_shader.html) for indirect diffuse and radiance. The 125 bindings include two enamel surfaces on private batches. Albedo, contact maps, direct lights, player light behavior and existing grade code remain in place. Only the named opaque families participate. The reflected view direction uses geometric normals, clearance and roughness to mix cone return with diffuse return, replacing the fixed shelf reflection term for that test. This coarse field cannot resolve individual thin lips or moving blockers.

The first field uses the room mean as its reference and blends at .65 in the core. Its visibility-only counterpart uses the same denominator. The [revision](local.py) instead divides each lobe by the local six-axis mean with a .001 neutral prior. This preserves the angular average per probe and channel by construction. The local variant sacrifices absolute falloff, so its appearance cannot validate physically correct irradiance. The combined test adds the reflection approximation.

## Visibility and performance

Display luma uses Rec. 709 weights on 8-bit values before JPEG encoding. Under 16 is a diagnostic chosen for this review. It cannot replace a gameplay readability test.

| Variant | Entry under 16 | Aisle under 16 | Looking out under 16 |
|---|---:|---:|---:|
| Current | 2.80% | 4.76% | 19.99% |
| Visibility | 7.04% | 23.30% | 22.02% |
| Three returns | 5.11% | 17.96% | 21.36% |
| Specular alone | 8.53% | 4.90% | 22.40% |
| Local | 3.12% | 7.10% | 21.34% |
| Combined | 8.43% | 6.99% | 23.03% |

The local entry brightens 8.8% and darkens 3.2% of pixels by at least four codes. Reject room-wide normalization for the aisle loss. Reject the specular blend for counter and floor loss at entry. In the [current](base.mp4), [local](local.mp4) and [combined](joint.mp4) replays, mean dark coverage is 8.60%, 9.45% and 10.41%. Check ticks 498 and 678. Positions and yaw follow [the original walk](../A.csv) from tick 450 through 756 at 10 Hz with 1.64 m eye offset. Grade stays snapped. The clips omit body physics and adaptation. No obvious grid jumps in sampled views. Fine temporal shimmer remains unqualified.

RTX 4090, Godot 4.7.2 Forward+, High, clear 10:15, 80° entry, 2560 × 1440. Three interleaved blocks of 16 frames per mode after six settling frames. [Initial](initial.csv) median GPU times were 6.096 / 6.649 / 6.606 ms for current, bounced and specular. [Retest](final.csv) median and p95 were 6.120 / 7.052 ms current, 6.556 / 7.421 local and 6.798 / 7.545 combined. Three additional draws. Xvfb wall medians were 44.0–44.9 ms in the retest. Balatro shared the GPU with permission. The Linux latency extension was unavailable. Treat these as paired viewport costs only. No idle throughput, 4K, streaming cost, weather, night, moving-light or wider release signoff.

For further research prioritize surface-specific visibility across thin shelves and measured incident radiance at the openings. Keep direct proxy overlap separate from sky transport. A live regional sky capture and a faithful dirty glazing export are still required to attribute the whole Cycles difference.
