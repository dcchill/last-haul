# Decision and remaining checks

**Keep the current build.** The measurable gap at the ceiling involves overlapping window proxies, different material paths and disconnected responses across tile, rail and fixture. The broader gap remains unresolved. The neutral fixture exaggerates the transport difference. The street comparison is sensitive to the sky, glass and missing road layers. These results do not justify a fork, renderer migration, plugin dependency, new lighting manager or wider deployment.

| Requirement | Status | Evidence and limits |
|---|---|---|
| Prior work and freeze | VERIFIED | [Disposition ledger](../README.md#prior-work-and-disposition), [activation and controls](README.md#diagnostic-record). The rejected switches remain confined to historical replay code. |
| Gameplay baseline | PARTIAL | Existing real player walk and new High surveys. Fixed still grade and moving adaptation are distinct. No populated, equipped comparison, broad landscape or additional biome. |
| Video and photos | VERIFIED for observable features | Actual public playback sampled visually, vertical and compressed. No recording settings or engine inference. Photo sources remain local. |
| Godot and Cycles | VERIFIED four primary frames, PARTIAL parity | [Interior Godot](market_in_clear.jpg), [Cycles](market_in.png), [exterior Godot](street_clear.jpg), [Cycles](street.png). Equivalent cameras, site geometry and input limitations in the [report](README.md). |
| Diagnosis | PARTIAL | The same display layout persists. Strong room-depth difference across renderers. The tile-only control isolates one contributor. Missing street inputs and incompatible material responses limit attribution. |
| Distinct prototypes | VERIFIED | Actual High fixture and pilot tests, three mechanisms. [Area](first), [plane](second), [transfer](third). Debug output excluded from visual acceptance. |
| Substantial improvement | FAILED | The first crushed floor detail. The second scarcely changed daylight glazing. The third shifted a patch without changing the overall room impression. |
| Integration | NOT APPLICABLE | No qualified winner. The review scripts generate disposable scenes under .godot. Exiting discards all changes. No production switches, new assets in the shipping path, shared settings or scene edits. |
| Walk and performance | PARTIAL | All three runs match the first ten trace fields at all 166 samples. Each completed 1,001 physics ticks over 53.59 m with no airborne ticks. The walk uses a hidden player, 1.64 m follower, 60 Hz simulation, 1440 × 810 at 10 fps for 16.6 s. Limited temporal assessment. Warm 1440p and 4K captures on one 4090. No independent cold starts or other hardware qualification. |
| Compatibility | PARTIAL | Each walk checked 51 properties, 209 rooms, 100 search points, 48 doors, nine locks and 64 navigation regions. All 15 focused tests passed. Standard verification lacked phase2/before/perimeter.json. Git fallback at 0cb14b49 passed. Existing Linux latency library and worn-material warnings remain. No fresh loot persistence, save/load, combat, adverse weather, night, NPC, extraction or other-map qualification. |
| Engine and owner | VERIFIED recommendation, owner decision open | Stock Godot represented all three experiments. No missing API has been demonstrated. No propagation or engine changes. |

[Current walk](../A.mp4) · [Area](portal.mp4) · [Reflection](reflection.mp4) · [Ceiling](transfer.mp4) · [Paired viewer](index.html)

If another study is authorized, measure how the same window radiance reaches tile, rail, tray and product surfaces together. Start with a single calibrated bay under clear and overcast skies using synchronized outside radiance and actual shader outputs. Require a continuous gradient across those interfaces at entry and on return. Do not repeat independent per-surface darkening, static display-image reflections, or the extra-shadow test.
