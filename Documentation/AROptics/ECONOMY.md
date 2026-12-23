# AR optics supply and pricing

A new profile starts with $1,800. The [attachment catalog](../../data/attachments.json) prices the Compact Holographic Sight at $1,150 and the previous highest-priced attachment, the Enhanced Thermal Module, at $7,200. [Dispatch fees](../../scripts/campaign/orders.gd) include $105 for Last school trip and $395 for Last mile by road. The Sentinel costs just over eleven starting balances and Spectre costs nearly fifty-three. Both sit above the existing optics. The standard holographic sight still has the smaller footprint, lower weight and lighter handling penalty.

| Item | Base | DeCay minimum | Full charge from empty | Repair from zero |
| --- | ---: | ---: | ---: | ---: |
| AR-1 Sentinel | $20,000 | $16,000 | $350 | $11,000 |
| AR-2 Spectre | $95,000 | $76,000 | $1,500 | $57,000 plus a photonic processor |

[Service](../../scripts/inventory/ar_optic.gd) scales with loss. Minimum nonzero repairs are $950 and $5,700. The Spectre needs the processor below 50% condition. The settlement pays 60% of the physical stack value, which accounts for wear and missing charge. Neither unit enters trader stock, ordinary crafting, routine barter, the general loot tables or a simulated Gunsmith's random component pool.

## Field recovery

[The raid host](../../scripts/raid/ar_supply.gd) combines the map seed with the saved solo admission ticket or co-op raid ID and makes one draw before play. The same numbered trip can yield different stock across careers. Of 10,000 outcomes, 70 select Sentinel and 14 select Spectre. It chooses at most one suitable, available holder for the selected sight. A full grid, absent source or an ineligible region cannot turn a miss into another roll. Existing table rolls, standard NPC equipment, search prompts and locks stay in place. A recovery starts with 66–97% condition and 25–94% charge. A guard may move or escape with it.

| Region | Sentinel | Spectre |
| --- | --- | --- |
| Badlands | West JCC headquarters steel locker or military crate, locked Site 09 Intake | Locked Site 09 Intake |
| Everglades | Sealed Depot Container at Gulf Cold Storage | None |
| Whiteout | Security lockers at E01, B2-04 or B2-08, E01 or B2-09 contract guards, C01 or B2-09 research cases, Overseer | C01 or B2-09 research cases, Overseer |

[One Nation](../../scripts/campaign/career.gd) has a separate, one-time surplus issue for A Nation Restored, A New Generation or A Fragile Peace. The first completed operation fixes the roll. Signing has an 8% Sentinel chance, a 1% Spectre chance and a 91% chance of neither. The stash, signature and freight changes save together. No room or a failed write leaves the signature open. Withdrawal, another admission and a reload cannot reroll the saved ticket.

## DeCay and the bench

[Simulated sellers](../../scripts/decay/economy.gd) have a single shared chance each market hour, six in 3,000 for Sentinel and one in 3,000 for Spectre. The seller must be an available Collector, JCC, Merchant, Gunsmith or Redline account. A full book or an existing live sale of the model blocks a new consignment. A special lot lasts 12–24 simulated hours before any early withdrawal. Unsold consignments leave the market. Actual resales can recirculate an existing item.

The estimate uses condition, remaining charge, regional pressure and recent sales. A consignment starts with 55–100% condition and 14–97% charge. Seller markup is limited to 97–104% of the estimate. Discounts, player postings, edits, fitted weapons and nested container sales respect the reserve. Spectre also requires Underground access, including when packed. A buy order can only draw from inventory. Buyers still need funds. Market progression and reputation alone supply no sight.

The [Gunsmith](../../scripts/gunsmith/order.gd) previews compatible configurations without ownership. A local order takes an owned part. Quote deCay checks an accessible live lot and includes actual charge, condition, freight and delivery time. Confirmation checks the live order again. The buyer pays once and assembly consumes the delivered parcel. A stale quote, missing stock or a failed save cannot leave a free attachment or a second shipment.

Godot 4.7.2 captures at 1600 × 900 show [Sentinel for sale](decay-sentinel.jpg), [Spectre on the Underground](decay-spectre.jpg), [owned Sentinel](Equipment/sentinel_order.jpg) and [unavailable Spectre preview](Equipment/spectre_preview.jpg). The sale views force one eligible consignment per capture on a funded test profile so both can be inspected at matching wear.

## Measured supply

The [economy tests](../../tests/test_ar_economy.gd) sample 200,000 map seeds, 200,000 simulated admissions and 200,000 hourly draws. A separate run advances the complete 240-account relay for 15,000 simulated hours, starting with seed 4512, level 3, reputation 15 and seven deliveries. No player purchases were made in that run.

| Measure | Sentinel | Spectre |
| --- | ---: | ---: |
| Winning map draws with an empty ticket | 1,391, about 1 in 144 | 309, about 1 in 647 |
| Winning admissions with decimal ticket strings | 1,352, about 1 in 148 | 284, about 1 in 704 |
| Winning hourly draws using state 421 | 416 | 81 |
| Distinct observed listings in full simulation | 23 | 6 |
| Hours with a live listing | 381 of 15,000 (2.54%) | 86 of 15,000 (0.57%) |
| First observed asks before freight | $18,366–$22,106 | $90,588–$97,960 |

Each [market hour](../../scripts/decay/market.gd) is five real minutes while connected. For perspective, 100 full [50-minute Whiteout raids](../../data/terrain/whiteout_facility.json) would allow about 0.7 Sentinel and 0.14 Spectre world allocations, plus up to 2 and 0.33 expected new relay offers respectively over the same 1,000 hours of market time. One qualifying signed ending adds 0.08 and 0.01 expected units per career. Transfers and resales move existing pieces. Offline catch-up also advances the market with compression, so an offer can appear and expire between visits. These rates describe opportunities. Extraction success, play schedules and player spending need longer playtesting.

### Deployed raids

Each sample used the existing seeded map generator, native scavenger simulation and host insertion path. An empty test ticket makes the samples repeatable. Live deployments supply an admission ID. Five winning raids each held exactly one sight. Recovery tests transferred the sight from each selected grid once, refused a second transfer and reloaded the recipient grid. An isolated Overseer check exercised the corpse equipment path for both sights. The same five raids with the legacy scavenger simulation produced the same types of holders.

| Zone and raid serial | Eligible storage grids | Actual holder |
| --- | ---: | --- |
| Everglades 63 | 1 | Sealed Depot Container, Sentinel |
| Badlands 24 | 3 | West JCC military crate, Sentinel |
| Badlands 161 | 1 | Locked Intake, Spectre |
| Whiteout 108 | 8 | E01 contract guard, Sentinel |
| Whiteout 1424 | 4 | Hardware lab research case, Spectre |

No prop, room, search location or geometry moved. The [coverage ledger](../Architecture/coverage.csv) records the nine participating sites. The [source check](../../tools/architecture/verify.py) checks the surveyed holder labels, tables and Intake lock. Full walking routes and lock-opening gameplay were outside the automated recovery check.

### Reproduction

Run after importing the project with Godot 4.7.2. The extra simulation loads five full maps and can take several minutes.

```sh
LH_SUITES=ar_economy,trading,campaign,architecture,build,profile godot --headless --path . res://tests/test_runner.tscn
LH_AR_SIM=1 LH_SUITES=ar_economy godot --headless --path . res://tests/test_runner.tscn
godot --headless --path . res://tests/decay.tscn
godot --headless --path . res://tests/coop/checks.tscn
python tools/architecture/verify.py
python tools/architecture/verify.py --phase2-from 0cb14b49
```

The focused suites passed 2,912 checks. The separate DeCay suite passed market recovery, auctions, transactions, assembly and deliveries. The co-op checks passed 111 checks with the native Linux scavenger extension. The first Linux save contention test exposed a live writer being treated as dead by a child-process check. The profile lock and co-op journal now share a Linux process directory check. A separate Godot process was denied access while the first held the lock and acquired the stale lock after the first exited. Tests also cover failed AR fitting and purchase writes, refunds, repeated claims and ownership after reload.

The default architecture command needs the absent Phase 2 perimeter survey. The first comparison found 48 unrelated regional review differences. The final run with `--phase2-from 0cb14b49` passed all 528 rows, including the nine optic sites, using Git for absent historical evidence. Linux runs also reported the missing optional latency extension and existing navigation mesh warnings.
