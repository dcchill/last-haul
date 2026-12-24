# Wildlife evidence

In the Badlands, Everglades and Whiteout, aim at the remains of an altered animal and hold **Interact** once the body has settled. The base hold is three seconds. Releasing the key cancels the search. If the pack is full, make room and try again while the body is still there. The animal can have died in a fight with another actor. Neither the harvest nor the two Dispatch requests check who killed it.

The prompt identifies the species. Biology knowledge or Specimen Insight also identifies the item before collection. Ordinary wildlife yields no specimens. Woodlands exploration has no extraction and offers no harvest.

## What to carry home

Each specimen takes one inventory cell and keeps its own field label. A gray wolf in the extreme stage carries the advanced specimen unless it is the designated Whiteout apex. Inspect a sample to read its origin. The [item definitions](../../data/items.json) set the weights and values.

| Item | Source | Mass | Base value | Trading Post |
| --- | --- | --- | --- | --- |
| Wildlife Tissue · `bio_wildlife` | Early | 0.08 kg | 340 | 204 scrip |
| Advanced Wildlife Specimen · `bio_wildlife_advanced` | Advanced or extreme | 0.19 kg | 780 | 468 scrip |
| Apex Wolf Sample · `bio_wildlife_apex` | Whiteout apex | 0.32 kg | 1,550 | 930 scrip |

Move the specimen into the bunker stash after extraction. Choose **Medical & Biolab → Specimen analysis** to earn Biology experience. Analysis uses the selected sample unless the Specimen Specialist perk saves it. It grants no adaptation points. The [Trading Post](../../scripts/core/trading.gd) accepts individual sales and excludes specimens from bulk salvage. The three values sit just below the Drifter Adrenal Sac, Stalker Auditory Gland and Brute Dermal Plate respectively.

[DeCay](../../scripts/decay/market.gd) accepts biological listings from the bunker with underground access at level 3, reputation 5 and three completed deliveries. Air pickup excludes wildlife specimens, including old ones. An abandoned aircraft can return a specimen to play with its found flag cleared before any successful extraction. Requiring a stash listing closes that route to early payment. No wildlife item enters general loot tables or the trader's purchase catalog.

## Optional Dispatch work

After one completed dispatch, the two requests join the extra assignments. The standing requests stay available. Accept one in Operations, inspect its field record and extract from that region carrying the specified sample on the same deployment. Both jobs leave the sample with the survivor. Taking a job does not force an encounter.

| Request | Desk and record | Proof | Fee |
| --- | --- | --- | --- |
| Back on the survey · `field_tissue` | Everglades, Conservatory · `qw_census` | Wildlife Tissue | 235 scrip |
| The wolf tag · `wolf_sample` | Whiteout, C02 research · `qw_receipt` | Apex Wolf Sample | 400 scrip |

[Orders](../../scripts/campaign/orders.gd) checks carried pockets and bags, including a bag packed inside another bag. Cargo stored separately aboard a vehicle or aircraft stays subject to the garage or hangar rules and does not count as carried proof. A specimen from an earlier trip cannot satisfy a new request, even after a scav marks it found again. The [career settlement](../../scripts/campaign/career.gd) handles payment, standing, cooldown and pin removal.

## Lifecycle and checks

- [The animal](../../scripts/wildlife/animal.gd) attaches one [harvest interaction](../../scripts/wildlife/evidence.gd) after settling. The raid reserves the encounter ID before inventory signals fire. A failed transfer releases the reservation. Successful transfer records one pickup and the usual harvest experience.
- The [field tag](../../scripts/wildlife/field_tag.gd) stores the current solo deployment ticket, species and stage. An empty ticket never counts. This avoids matching equal raid numbers after a transfer between survivors. [ItemStack](../../scripts/inventory/item_stack.gd) rebuilds the label on load, using the existing tag accepted by the co-op inventory manifest. The harvest interaction is local to the authority's player. The manifest check covers later deployment with a saved specimen. It does not exercise multiplayer harvesting.
- [Profile settlement](../../scripts/core/profile.gd) checks the admission and resolves Dispatch before clearing found flags on extraction. On death or MIA it clears the loadout, including pockets, nested bags and insulated cases. Cases grant no protection from loss. Interrupted raids follow existing MIA recovery. [Owned aircraft](../../scripts/aircraft/aircraft_hangar.gd) left in the field retain ordinary recovery rules.
- [The evidence suite](../../tests/test_wildlife_evidence.gd) uses a disposable profile and a raid fixture with map generation disabled. It tests the player interaction ray, obstruction, cancellation, full pack retry, duplicate claims, nested storage, death, MIA, extraction, reloading, replayed settlement, sales, listing and [Biolab](../../scripts/ui/hub.gd) selection. The fixture supplies the desk visit and carcass. It does not measure wild encounter frequency or fly a recovery mission.

On 23 December 2026, Godot 4.7.2 passed 85 evidence checks including the solo notice and empty-ticket check. The earlier targeted run passed 10,222 checks across the suites below. The working tree lacked the Linux native scav and latency extensions. This run used the fallback AI and provides no native performance comparison.

```sh
XDG_DATA_HOME="$(mktemp -d)" LH_SUITES=wildlife_evidence,campaign,trading,inventory,profile,helix,profile_migration \
  godot --headless --path . --fixed-fps 60 res://tests/test_runner.tscn
```

## Godot item review

The [original model generator](../../tools/loot/provisions.py) builds a narrow glass vial with an ivory cap, a squat jar with an orange cap and a steel return canister with a dark lid and rubber foot. All three have ribbed grips, wrapped labels and rear graduations. [The studio](../../tools/loot/studio.py) routes their three IDs through the [existing item pipeline](../Loot/README.md). The caps and silhouettes distinguish the items in one cell. Read the print in inspection. Compare the [Drifter Adrenal Sac floor view](Specimens/bio_adrenal_floor.png) at the same camera and scale. The fixed floor crop cuts off long prompt text.

| Grid | Inspection | Second angle | Reverse | Bunker floor |
| --- | --- | --- | --- | --- |
| ![Vial](../../assets/ui/items/bio_wildlife.png) | [Early](Specimens/bio_wildlife.png) | [Side](Specimens/bio_wildlife_side.png) | [Back](Specimens/bio_wildlife_back.png) | [Drop](Specimens/bio_wildlife_floor.png) |
| ![Jar](../../assets/ui/items/bio_wildlife_advanced.png) | [Advanced](Specimens/bio_wildlife_advanced.png) | [Side](Specimens/bio_wildlife_advanced_side.png) | [Back](Specimens/bio_wildlife_advanced_back.png) | [Drop](Specimens/bio_wildlife_advanced_floor.png) |
| ![Canister](../../assets/ui/items/bio_wildlife_apex.png) | [Apex](Specimens/bio_wildlife_apex.png) | [Side](Specimens/bio_wildlife_apex_side.png) | [Back](Specimens/bio_wildlife_apex_back.png) | [Drop](Specimens/bio_wildlife_apex_floor.png) |

The wider loot checks had seven pre-existing findings across `cloth_redline_cap`, `cloth_redline_wrap`, `cloth_redline_gloves` and `ammo_rook`. The three wildlife items had no reported failures. The captures here cover the inventory studio and bunker floor. Visibility of a dropped vial in deep snow or vegetation remains unverified.
