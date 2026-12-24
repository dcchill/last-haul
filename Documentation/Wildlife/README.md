# HELIX wildlife in Last Haul

**Solo deployments • 23 December 2026 • Field review open**

A group of deer may scatter while one animal stands watching. A boar can give up a chase at the edge of its ground. In Whiteout a lone wolf can call, move around the survivor and pause before rushing. Moving out of its line or leaving the hollow can be enough.

[See the four species in motion](Field.md) · [Read the evidence and Dispatch guide](Evidence.md) · [Review timing and regressions](Performance.md)

![Whiteout wolf at fir hollow](Field/wolf-3.jpg)

## Where to look

| Deployment | Activity | What the survivor can do |
| --- | --- | --- |
| Woodlands | Deer, boar and dogs near clearings, farms and settlements. The terrain grid also covers backcountry. | Watch herd flight, avoid a defensive rush, follow a disturbance. The exploration map has no extraction or specimen harvest. |
| Everglades | Boar and deer inland of the channels. A live contamination volume at EDEN increases the chance of an altered animal outside. | Check the Conservatory record for **Back on the survey**. Bring home early tissue on the same trip. |
| Badlands | Small dog groups near washes and settlement edges. | Follow a bark, watch where the pack turns or leave the area. Recover altered tissue when safe. |
| Whiteout | Deer and occasional wolves near the tree line. One den northwest of the interior can roll an apex. | Check the C02 record for **The wolf tag**. The apex calls and circles before committing. The assignment never guarantees an animal. |

Approach a settled altered carcass and hold the usual interact control. A basic harvest takes three seconds. If the pack is full, the specimen remains on the body. Bring it through an exit to use the existing bunker, Trading Post, Biolab and DeCay systems. Normal wildlife pays nothing. No new infection meter, adaptation credit, animal HUD or mandatory mission was added.

The wildlife director stays off in co-op. The game has no replicated animal bodies or harvest ownership. Both specimen assignments say to deploy solo. Unsupported maps, explicitly empty deployments and the cleared Whiteout fixture stay empty. Existing bird, cricket and wind ambience plays independently.

## Round 5 decisions

| ID | Status | Evidence and limit |
| --- | --- | --- |
| 5.1 | Pass | Four land profiles support ordinary and altered animals. A herd can include both. Existing ambient wildlife is unchanged and excluded from the [counts](Population.md). |
| 5.2 | Partial | [Matched views and clips](Field.md) show local hair loss, asymmetric posture, altered gait timing and delayed flight. Close turns, the deer jaw and procedural falls still need art review. |
| 5.3 | Partial | [Four independent rigs](Sourcing.md) cover feral dog, deer, wild boar and the Whiteout wolf. The small buck retains some red stag features. The feral pack uses one domestic breed. |
| 5.4 | Pass | [Decision tests](Population.md) cover herd flight, territorial limits, a missed rush and apex circling. A [dog engages a Drifter](Contacts.md) without a player command. |
| 5.5 | Pass | Data splits non-apex altered groups into early, advanced and extreme. Measured 64.94%, 30.18% and 4.88%. Pitch, stance, coat, thresholds and persistence change. Early signs are deliberately subtle. |
| 5.6 | Pass | [Live EDEN exposure and climate checks](Population.md) raise the altered share at the margin from 9.39% to 24.91%. Placement uses ground, cover, building, water, navigation and distance checks. See [site views](Field.md) for limits. |
| 5.7 | Pass | Seed 4 produced the Whiteout apex, warning and disengagement. [Northern Ridge Trail extraction](Population.md) returned one apex sample after reload. 135 of 4,096 eligible seeds rolled one. |
| 5.8 | Pass | [Three items, two extra assignments](Evidence.md), nested proof, single claim, interruption, sale, analysis and loss on death or MIA exercise the existing lifecycle. |
| 5.9 | Pass | [Contact checks](Contacts.md) cover herd avoidance, Drifter priority, scav and Redline defence, West JCC, Eidolon event guards, vehicles, weather masking and obstruction. Some contacts use deliberately arranged positions. |
| 5.10 | Pass | [32 controlled approaches per named site](Field.md) produced 602 ordinary groups out of 663 encountered. The [larger seed sweep](Population.md) also found ordinary dominance. Open-world player travel patterns remain unmeasured. |

## Integration and tuning

Read the [initial project audit](Integration.md) before changing the feature. The simulation uses the existing raid and route services. Live animals have no save schema. Their identity is zone, seed, site and group index. Inactive records retain wounds, location, home, yaw, signal and death within the deployment. A resumed session follows existing interrupted-raid settlement. Carried specimens use normal inventory serialization.

| Edit | Control |
| --- | --- |
| [data/wildlife.json](../../data/wildlife.json) | Region activity, named sites and Woodlands grid stride in metres. Habitats weight species. Each profile sets group sizes, model, call, forage, body dimensions, speed in m/s, health, melee damage, reach, territory, hearing, sight, memory, warning, rest and courage. The stage array supplies weights, scale factors, coat patch, tilt and pitch. |
| [Habitat](../../scripts/wildlife/habitat.gd) and [raid](../../scripts/raid/raid.gd) | An independent roll per site uses the raid seed. Ordinary sites begin at 8.7% altered. The nearest active source within 80 m adds up to 23 percentage points. The sole den has an independent 3.5% apex roll. Retain a single den and a singleton predator when extending regions. Heat, precipitation and dusk affect occupancy. Test raids can opt in with the wildlife condition. |
| [Director](../../scripts/wildlife/director.gd) | At most eight live bodies, 160 m wake, 135 m draw limit, 195 m retirement, 34 m insertion buffer, 42 m encounter accounting. One or two decisions and route requests per physics tick depending on horde pressure. Five concurrent animal voices. Six settled bodies with nearby protection, 210 s expiry and deployment-long death records. Inspect metrics() and seen_groups. |
| [Animal](../../scripts/wildlife/animal.gd), [contacts](../../scripts/wildlife/contacts.gd) and [operations](../../scripts/events/operations.gd) | Watch, investigate, warn, rush, escape and recovery use shared paths and DamageInfo. Warnings and calls emit local Stimuli and world_events.trace. Add later investigation hooks there. Native scav, legacy scav, Drifter, vehicle and HELIX integrations are detailed in [Contacts](Contacts.md). |
| [Pelt](../../scripts/wildlife/pelt.gd), [shader](../../shaders/wildlife_coat.gdshader) and [audio](../../data/sfx.json) | In-place skeletal clips, local neck rotation, terrain normal, wet surface and bind-space coat. Keep measured stride speed and hitboxes aligned when replacing a mesh. [Model register](../../assets/wildlife/CREDITS.md), [recording credits](../../assets/audio/CREDITS.md#wildlife-recordings) and [conversion tools](Sourcing.md) document the inputs. |
| [Evidence](../../scripts/wildlife/evidence.gd), [tags](../../scripts/wildlife/field_tag.gd), [items](../../data/items.json) and [orders](../../scripts/campaign/orders.gd) | Issue one specimen only after settling. Match a nonempty deployment ticket for fresh proof. Extend the species label table and the region allowlist together with a new item or source. [Evidence](Evidence.md) covers the inventory, market, bunker and settlement paths. |

### Combat reference

The [live Drifter tuning](../../data/drifters.json) sets reach at 1.48 m, scratch damage at 9 and bite damage at 14. The [ordinary scav](../../scripts/ai/scavenger.gd) has 100 health and the [Stalker](../../scripts/ai/stalker.gd) has 85. The heaviest extreme boar reaches 83.52 health and an apex wolf has 71.92. An extreme animal retains the species' base damage. Head hits multiply damage by 1.85. The game applies the ordinary melee damage and bleed paths, with no added player HELIX exposure.

| Species | Health | Contact damage | Reach | Warning | Recovery | Territory radius |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Dog | 39 | 9 | 1.22 m | 0.68 s | 1.90 s | 30 m |
| Deer | 55 | 11 | 1.52 m | 0.82 s | 3.20 s | 42 m |
| Boar | 72 | 18 | 1.45 m | 0.94 s | 2.80 s | 18 m |
| Wolf | 62 | 15 | 1.45 m | 0.75 s | 2.25 s | 37 m |

The dog tests a flank before closing. Deer normally flee, with a defensive warning restricted to some advanced or extreme animals inside 3.4 m. Even an ordinary boar can object inside 5 m. The boar trades a stronger hit for the longest warning and shortest territory. The [sidestep test](Population.md) measures the missed rush. Wolves can investigate after losing sight, but a warning still expires and a rush commits to the last observed line. Recheck contact timing after changing the [measured movement speeds](Sourcing.md#foot-and-skin-review).

### Review priorities

* **High for release** — Repeat the [performance comparisons](Performance.md) on an otherwise idle target machine. Keep visibility and graphics settings matched. Resolve any reproducible p95 overrun. Existing failing native regression tests are listed there.
* **Medium** — Inspect steep contacts, dog and deer falls, head strikes and turns close to the player. Check the deer jaw during scanning and the stag's regional silhouette. The [sourcing review](Sourcing.md) lists the remaining action gaps and alternatives.
* **Medium** — Repeat a continuous player-led route in weather with speakers or headphones. The captures have no audio. Spot-check the procedural Woodlands cells beyond the named stations, vehicle-speed entry, alarm priority, side visibility and repeated save transfers.
* **Out of scope** — No multiplayer synchronization, new map, containment redesign, permanent ecology save, technology system or global event scheduler.
