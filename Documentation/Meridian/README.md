# Vektor PC-9 Meridian

**Rare 9 mm primary · 5 × 2 inventory cells · 5,650 scrip for the complete factory kit**

Vektor introduced the PC-9 in 2041 for corporate security teams. A small batch went to Eidolon contractors. Look for the inventory stamp above the selector and the white V on the magazine heel.

[![Cransh M4 and equipped Meridian with the revised grip and stock](Contours/M4/quarter.webp)](Contours/M4/quarter.webp)

[Compare the grip and stock in the gunsmith](Contours/compare.png) · [See the updated model in play](Contours/README.md)

Buy a factory kit at the Arms Dealer, check DeCay for used examples or search high-security and military containers. The kit includes a 30-round magazine, a low reflex sight and a removable cap. A full load of 9mm Ball adds 120 scrip. The Gunsmith supplies replacement parts. Use the bunker bench to preview optics, change rail positions or order a build. Powered AR sights still require their own supply and charge.

## Review the asset

| Review | Evidence |
| --- | --- |
| Current grip and stock | [Matched captures, corrections and performance](Contours/README.md) · [Grip](Contours/compare_grip.png) · [Stock](Contours/compare_stock.png) |
| Reference and art decision | [Arsenal audit](Benchmark.md) · [Visual score and provenance](Art.md) · [11 pre-integration comparisons](Phase1/README.md) |
| Original equipped build | [11 matched pairs and 26 live views](Phase2/README.md) · [Close-up](Phase2/detail.webp) · [Rain](Phase2/rain.webp) · [Inspection](Phase2/inspect.webp) |
| Customization | [Physical and studio benches, FIELD OS](Bench/README.md) · [Sight and hand corrections](Fit/README.md) |
| Ownership | [Supply, escrow, storage, extraction and death](Persistence.md) |
| Audio | [Five variations, sources and playback tests](Audio.md) · [Example WAV](../../assets/audio/weapons/shot_meridian_3.wav) |

The visual review scored **91.95/100** before gameplay registration. The lowest category was rendering efficiency at 84. The comparison uses the last playable Cransh M4 exterior reconstructed from revision `a2c6c003`. Its old ID now loads an SLR. In Phase 1 both shells used the same MCX pose. In Phase 2 the Meridian uses the equipped catalog item with fitted hand contacts. The M4 remains a review specimen.

## Rail alignment

The [optic](Rails/optic.webp), [vertical grip](Rails/under.webp) and [side view](Rails/side.webp) show the previous model above the revision. The original ribs repeated at 98.5% of the gunsmith step. Over a long row the attachment positions drifted away from the gaps. The revised Blender mesh follows the gunsmith grid on both rails and drops one redundant upper rib. Socket heights, hand contacts and saved adjustment stops are unchanged.

Godot measured 1.000 for both repeat spacing and shoulder width against the [SLR art reference](../../tools/weapons/scale/reference-v1.json). The [regression test](../../tests/test_meridian.gd) samples both sides of all 53 upper and 26 lower ribs. The full scale audit matched 25,123 assemblies and 42,460 refits. The factory model now has 64,498 triangles across nine surfaces. [Detail levels](Rails/comparison.csv) · [First person](Rails/first.webp) · [Inspection](Rails/inspect.webp)

## Gameplay tuning

These are factory builds with standard ammunition, before character modifiers. The rate column uses the game’s rounds per minute. Aim time is in seconds. Spread and recoil are the game's stat values.

| Weapon | Mode | Rate | Capacity | Damage | Aim time | Aimed spread | Vertical / horizontal recoil | Scrip |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| GHM9G | Automatic | 450 | 33 | 34 | 0.177 | 0.20 | 0.74 / 0.22 | 3,715 |
| **PC-9 Meridian** | **Automatic** | **420** | **30** | **37** | **0.195** | **0.06** | **0.34 / 0.08** | **5,650** |
| SLR | Automatic | 480 | 30 | 46 | 0.223 | 0.18 | 1.07 / 0.42 | 2,810 |
| L115A3 | Bolt | 40 | 5 | 112 | 0.498 | 0.021 | 4.90 / 0.92 | 9,490 |

Hold the trigger for full auto. Low recoil and 0.03 bloom keep the Meridian accurate through sustained fire. The GHM9G aims faster, fires faster and carries three more rounds. Rifles retain the advantage against plating and at distance. With the standard damage event on a Brute's front torso, the Meridian deals 7.4 damage and the SLR deals 46. This uses the existing ammunition and armor rules. The Meridian inherits 9 mm falloff, uses compact handling and earns rifle progression. A reload takes 2.10 seconds, or 2.65 when empty. The normal retained chamber can bring the count to 31.

## Production files

- [Packed Blender 5.3.1 source](PC9.blend) and [four Godot modules](../../assets/weapons/meridian/) with the [color](../../assets/weapons/meridian/meridian_albedo.png), [normal](../../assets/weapons/meridian/meridian_normal.png) and [ORM](../../assets/weapons/meridian/meridian_orm.png) maps. The original game exterior was authored from both supplied profiles. No Meridian mesh was provided.
- [Item definitions](../../data/armory.json) under `rifle_meridian`, `part_mag_meridian`, `part_meridian_reflex` and `part_meridian_cap`. [Grid](../../assets/ui/items/rifle_meridian.png) and [large](../../assets/ui/items/large/rifle_meridian.png) icons for the gun and all three loose parts were baked from the final assembly.
- [Weapon art standard](../../.agents/skills/last-haul-weapon-art-standard/SKILL.md) and [matched capture tool](../../tools/weapons/meridian_compare.gd). The standard is linked in the [project instructions](../../AGENTS.md).

## Verification and limits

- [Combat and art tests](../../tests/test_meridian.gd) passed 74 assertions, including two five-shot trigger holds, release, ammunition use and reloads. The [ownership tests](../../tests/test_meridian_persistence.gd) passed 233 in the short run and 284 with two headless Everglades deployments. The original isolated run used the scripts, tests and data from `6cc729e2` with only the Meridian changes overlaid and the current imported assets. Combat, both deployments, ownership and audio passed all 1,262 checks. The separate market run covered 15,000 simulated hours. These checks establish initial balance and ownership behavior. Player economy and long-term usage data are still needed for tuning.
- The weapon, grip, attachment and third-person suites passed 88,910 checks together. The full Godot scale run matched 25,123 assemblies and 42,460 refits with zero unreviewed catalog changes. The Meridian added 1,265 assemblies and 1,820 refits. Existing records were compared before extending the baselines. All 161 hand contexts and 760 sight pictures passed the automatic checks. [Fit review](Fit/README.md) distinguishes sampled visual inspection from automated coverage.
- The [current measurements](Contours/README.md#warm-frame-cost) compare both Meridian versions back to back. On an RTX 4090 at native 1080p High, the [original equipped build](Phase2/README.md#frame-cost) averaged 7.21 ms with 7.88 ms p95. The M4 averaged 7.12 ms with 7.96 ms p95. Lower-end hardware, long populated sessions, live multiplayer and physical audio playback remain untested.
- The Linux run used Godot 4.7.2 with a locally available build of the matching native scavenger debug library and upscaling off. The [native build instructions](../../native/SConstruct) cover fresh checkouts. No native binary is included with this weapon. The project's latency extension has no Linux binary. For clean runtime checks a linked test project omitted that extension. The [architecture checks](Persistence.md#reproduction) used the documented Git fallback for missing historical evidence. The asset catalog had zero errors and 16 unrelated review warnings.
- The original revision `6cc729e2` reproduced the same 21 failed assertions as the revised checkout. Twelve existing weapons lack explicit reliability profiles. Two skill assertions reject current effect names. Seven finish assertions cover Redline clothing and Rook ammunition. The Meridian has an explicit reliability profile and passed its material checks. No unrelated items were changed to clear these failures.
- The broader headless suites reported navigation warnings and shutdown resources on both revisions. The audio trace identified wind and bird streams. The aiming sweep reported one retained resource on exit. The bench and an M45 control both reported seven texture handles at shutdown. Their cause remains open. The starter carrier briefly obscures the support wrist during the pouch exchange. The return stroke and chamber count were verified.

### Reproduce the core checks

Use a disposable profile and the project's native dependencies. Run from the repository root after import. The individual reports above give the longer raid, market, camera and audio procedures.

```sh
export XDG_DATA_HOME="$(mktemp -d)"
LH_SUITES=meridian,meridian_persistence,audio LH_MERIDIAN_RAID=1 godot --headless --path . res://tests/test_runner.tscn
LH_SUITES=meridian,weapons,grips,third_person,weapon_parts,attachments godot --headless --path . res://tests/test_runner.tscn
python tools/weapons/audit_art.py
python tools/weapons/scale/verify.py --godot "$(command -v godot)" --job "$(mktemp -d)" --full
python tools/assets/check_catalog.py
```
