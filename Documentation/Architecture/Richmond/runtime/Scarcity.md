# Trial supply limits for Richmond

The [trial](../../../../tools/architecture/puas/scarcity.py) runs only on explicit request. Use `python -m tools.architecture.puas.scarcity` with the imported East Main stage. Reports stay in a fresh directory under `.godot`. The active map, campaign and normal pilot tests keep their original allocations.

## Comparison with River Bend

The [simulation](../../../../tools/architecture/puas/scarcity.gd) reads the civilian block anchors and stock tables in [River Bend](../../../../data/terrain/river_bend.json). It applies the same native LootContainer packing and ItemStack value calculation to each table across 256 repeatable seed sets. One allocation may fill multiple physical compartments. Rare counts include individual units above uncommon. Values are gross item values in scrip before travel, risk, bag space, extraction losses or sale discounts. This comparison excludes special buildings, street finds, actors, quest cargo and vendors.

| Sample | Mean allocations admitted | Mean stocked | Mean units | Mean value | 95th percentile value | 95th percentile rare units |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Mercy Springs | 58 | 58 | 203.60 | 19,064.39 | 22,435 | 3 |
| Orchard Exchange | 39 | 39 | 133.41 | 13,907.66 | 17,288 | 3 |
| Camp Haven | 35 | 35 | 125.83 | 13,157.00 | 16,886 | 4 |
| East Main pilot with varying seeds | 14 | 12.61 | 40.59 | 5,536.77 | 7,970 | 2 |
| Proposed sites without limits | 140 | 126.82 | 412.54 | 55,977.79 | 62,586 | 13 |
| Proposed sites with limits | 35.73 | 32.61 | 106.95 | 13,465.84 | 13,894 | 3 |

The city rows are a **pressure test**. They repeat the pilot's 14-table mix across the actual proposed frontages of 140 potentially accessible parcels. The other 60 frontages receive no offers. No building is created or credited by this exercise. The [measured distributions](scarcity/availability.json) include the densest source-centred 100 m circle for each sample.

## Proposed budget

The [allocator](../../../../tools/architecture/puas/scarcity_budget.gd) tests a ceiling of 39 offers per admission, gross value 13,900 and three rare units. These round the middle River Bend site's source count, mean value and 95th percentile rare count. For each planning group and each 100 m circle centred on a registered source, the trial permits 14 allocations, 6,200 value and one rare unit. The three densest River Bend circles contained 14–15 sources with 95th percentile values of 6,209–6,439 and one rare unit.

The host seed and admission number shuffle the district queues. Each round considers one candidate from each remaining district. An offer that exceeds any cap is withheld in full. There is no second roll. A source debits every overlapping circle, including across district edges. The check recomputes all 140 neighbourhood totals after each pass and repeats the schedule in reverse registration order. All six districts were represented in every trial. Across every centre the separate maxima were 11 allocations, 6,111 value and one rare unit.

## Playable control

On bake 42 the ordinary fixed pilot rolls contained 39 units worth 6,779 with two rare units. The research scene admitted 13 allocations, 11 stocked, with 36 units worth 5,719 and one rare unit. All 39 storage handles remained searchable. Before insertion the adapter rejected a second admission, checked the registered inventory and left each existing grid in place. It refuses tagged cargo, keys, FIELD OS access items or unsupported loose sources.

* [Deane Market](scarcity/main_1801.txt) passed 381 checks over 140.20 m. The player took two stacks, streamed the site out and back, reopened the empty drawers and extracted.
* [Canal Cycle](scarcity/main_1809.txt) passed 262 checks over 63.06 m. This admission withheld the entire packet. Both camera modes opened the empty compartments, with zero transfers.

A full rollout still needs playtesting. District rotation favoured smaller queues, with individual sources selected 33–150 times in 256 runs. An average of 32.61 stocked buildings among 140 candidates may make large stretches too empty. This trial has no campaign depletion or replenishment model. The fixed pilot inventory and synthetic full-city table mix cannot determine long-run earnings.
