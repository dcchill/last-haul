# PC-9 Meridian · acquisition and ownership

## Price and supply

The [factory kit](../../data/armory.json) costs **$5,650** at neutral prices. The receiver contributes $4,800, the detachable magazine $180, the reflex $550 and the cap $120. A new character starts with $1,800. The assembled GHM9G costs $3,715 and the MCX $3,200. The [Sentinel and Spectre](../AROptics/ECONOMY.md) cost $20,000 and $95,000. Standard 9mm Ball costs $120 per 30 at the counter.

* The [Arms Dealer](../../scripts/core/trading.gd) sells the assembled primary. The Gunsmith supplies its three removable parts individually under the usual part surcharge and relay rules. The [bench](../../scripts/gunsmith/order.gd) still requires an owned AR optic or a valid separate order.
* The [existing loot tables](../../data/loot_tables.json) each gained one rare entry. Each hit requests one receiver with its factory kit. A packed 5 × 2 item must fit in the existing grid. There is no fixed pickup, extra roll or starting grant.
* The [relay](../../scripts/decay/economy.gd) can recover used guns from those same tables. In a 12,500-hour run with seed 4512 that route alone produced only two listings. An additional surplus draw now uses the existing consignment service. When neither optic was drawn, one in 128 hash outcomes can request a used factory kit. Stock, available seller, region outages and book capacity still apply. An existing offer blocks a new consignment. Unpurchased consignments expire within 12–24 market hours or leave earlier. A later owner can resell the same gun.

## Field checks

The [test](../../tests/test_meridian_persistence.gd) builds a real `LootContainer` for each seed from 0 through 4095 at the default rarity multiplier. The last column counts grids containing at least one Meridian after packing.

| Source | Rolls | Weight added / new total | Positive grids |
| --- | --- | --- | --- |
| Military crate | 2–3 | 0.30 / 149.53 | 22 of 4,096 (0.54%) |
| High security | 3–4 | 0.35 / 72.80 | 78 of 4,096 (1.90%) |

Removing those two entries reproduced the original table data exactly. The larger totals reduce existing per-draw shares by about 0.20% and 0.48% respectively at default rarity. Individual seeded outcomes can change. The actor's rare loot modifier still applies.

Two live Everglades runs each registered six military sources and two high-security sources. They included the [Ranger Station](../../scenes/maps/everglades/buildings/ranger_station.tscn) ammunition locker, [Gulf Cold Storage](../../scenes/maps/everglades/buildings/cold_store.tscn) crates and sealed container, and the [exterior](../../scenes/maps/everglades/districts/dressing.tscn) supply trucks and buried cache. The test invokes the ordinary prompt and search methods on visible, unsearched sources. The separate seed sweep verifies recovery, a failed fit and reopening. It does not require an item to appear on either deployment.

The tables are also referenced in [Badlands](../../scripts/world/badlands/records.gd) and [Whiteout](../../scripts/world/whiteout/fitout.gd), and in dormant Eidolon HQ and Shipping Terminal content if loaded. No map, placement, lock, quest, search count or regional access rule changed. The [coverage ledger](../Architecture/coverage.csv) records physical sources. Its generated fields had no Meridian-specific change. The verifier checked all 528 rows against the stored surveys. No fresh placement survey was needed.

## Settlement and persistence

On a disposable profile, the tests complete a wooden crate, workbench, table and computer with the bunker builder. They exercise stale price rejection, a single purchase debit, primary and stash transfers, physical storage, a bench change to an owned Sentinel, cap removal, the returned factory parts, optic wear and power, manifest validation, resale and duplicate attempts. No save schema or inventory service changed.

Seed 24 produced a used $5,141 Redline sale without its cap. The test checks Underground access, freight, purchase, save in transit, early and duplicate claims, delivered condition and parts, player escrow, cancellation and a single fee. A separate test saves and reloads a live consignment and verifies expiry without a repost.

Two headless Everglades raids deploy the purchased weapon with 13 rounds, exercise the extraction beacon, reload the profile, deploy again and trigger fatal fall damage. The test moves the player directly, advances the beacon countdown and passes the actual test-mode results to the profile. It verifies the receiver identity and magazine after extraction and the loss after death. The shorter journal checks also cover interrupted admission, duplicate settlement, ammunition, fouling, lubrication, protected stash and recovery provenance.

## Relay simulation

One 240-account market, seed 4512, level 3, reputation 15, seven deliveries, 15,000 simulated hours and no player purchases. Live hours include inaccessible or time-limited offers. Multiple owners can list one receiver over time.

| Item | New consignments observed | Distinct offers including resales | Hours with stock |
| --- | ---: | ---: | ---: |
| Meridian | 91 | 225 | 3,603 |
| Sentinel | 31 | 31 | 521 |
| Spectre | 1 | 1 | 23 |

The existing optic supply tests returned 416 Sentinel and 81 Spectre draws per 200,000 trial hours. Their draw function and precedence are unchanged. Trading, relisting and regional price pressure can alter the subsequent simulation.

## Reproduction

Use the imported Godot 4.7.2 project with the native scavenger extension. These commands use a temporary Linux profile directory.

```sh
export XDG_DATA_HOME="$(mktemp -d)"
LH_SUITES=meridian_persistence,trading,inventory,profile,ar_economy,service_record,weapon_parts godot --headless --path . res://tests/test_runner.tscn
LH_SUITES=meridian_persistence LH_MERIDIAN_RAID=1 godot --headless --path . res://tests/test_runner.tscn
LH_SUITES=meridian_persistence LH_TESTS=market_supply LH_MERIDIAN_MARKET=1 godot --headless --path . res://tests/test_runner.tscn
godot --headless --path . res://tests/decay.tscn
godot --headless --path . res://tests/coop/checks.tscn
godot --headless --path . --fixed-fps 60 res://tools/architecture/allocations.tscn
godot --headless --path . --fixed-fps 60 res://tools/architecture/searches.tscn
python tools/architecture/verify.py
python tools/architecture/verify.py --phase2-from 0cb14b49
```

The seven focused suites passed 77,782 checks. The Meridian suite with both deployments passed 284 checks. The long market comparison passed two additional checks. The DeCay suite passed, including recovery and settlement. The local co-op suite passed 111 checks. No live multiplayer session was run.

The [Badlands allocation replay](../../tools/architecture/allocations.gd) passed 7,840 comparisons with 14,379 stacks and 1,460 loose placements. The [Everglades search check](../../tools/architecture/searches.gd) passed all four ordinary search and reopen stops, four surface pickups and saved departure through South Highway Roadblock. Those checks exercise the wider inventory system. They do not establish line of sight to every secured source.

The default architecture command fails on the missing historical `phase2/before/perimeter.json` before and after the change. The Git fallback supplied 3,351 absent historical files and passed, including the 339-image capture index. Godot reported the missing Linux latency extension, existing Everglades scene UID fallbacks and navigation warnings. No Meridian script errors occurred in the final runs.
