# Mill Creek shops

The 10 × 10 m Pharmacy was the first installation. The [National Park Service storefront study](https://www.nps.gov/orgs/1739/upload/its-13-missing-altered-storefronts.pdf) guided the relationship of the lettering, upper sashes, bulkheads and recessed entrance. The [New Graham Pharmacy archive](https://www.newgrahampharmacy.com/store-history) informed the prescription header and counter layout. [Walnut Hill Pharmacy in Petersburg](https://www.12onyourside.com/2025/09/12/report-va-outpaces-national-medicaid-drug-spending-solutions-are-set-be-tested-next-year/) showed how clerks group different bottle heights and closures along a narrow return. The photos were used for study only.

## What changed

| Previous source | Installation and checks |
|---|---|
| Eight repeated flat `main_street.glb::fascia0…7` signs, box awnings and pharmacy cross | `cove_commerce.gd` places eight individually fitted raised signs from `merchants.glb`. The Pharmacy has a bracketed two-sided prescription disc, scalloped shades and two windows of stock around the original 940 mm recess. |
| `main_street.glb::remedy0…7`, three jars and `cupboard` | Kept the stepped dispensary, counter, register, wash station and search locations. Replaced random shelf labels and bottle contents with 16 original packages, three departments, a checking shelf, pill drawers and a work surface. The new header clears the cupboard. Trays clear the register and unpacked cartons sit on the recessed crate lid. |
| Generic locked fronts and identical kick panels | The Post Office has a letter box, the Sheriff retains security grilles and both retain their HELIX notice. Hardware gets a seamed hood and key-cutting board. Barber has a pole and sewn canvas. Mountain Hotel retains the fractured roof above its marquee. Valley Bank retains the portico above fluted plinths. Closed entries remain locked. |
| Bare returns, dark entries and generic receiving walls | Tied service hoods to vents, protected conduit, switchgear, downpipe heads and receiving lights. Meter sets and curb drains serve four sites. Moved the louvre off the electrical riser and gave the existing glowing street lamps local light. Kept clear aprons. The diner retains its approved room. The General Store bypasses this kit. |

## Rebuild and review

From the project root, run these commands with Python, NumPy, Pillow, fontconfig, Liberation Serif and Sans, Blender 5.3.1 and Godot 4.7.2. The project supplies IBM Plex Mono. Blender MCP was unavailable on port 9876, so authoring used the existing Blender CLI pipeline.

```sh
python tools/maps/woodlands/merchant_print.py
blender --background --factory-startup --python-exit-code 1 --python tools/maps/woodlands/merchants.py
godot --headless --path . --import
```

The original meshes, type outlines and printed artwork ship in `assets/terrain/cove/merchants.glb` and `merchant_print.png`. The importer generates LODs. `cove_fittings.gd` binds existing project finishes and the new mipmapped print sheet. Repeating the build reproduced the artwork, topology, positions, UVs and materials. One tangent buffer varied by up to 0.000101.

Review in `tools/environment/regional.tscn` at 1920 × 1080, Ultra, 80° FOV, Forward+. Use `woodlands range select` with the following camera keys.

* Inspect `pharmacy_evening` including the west-light match to the rejection, `pharmacy_stock`, `pharmacy_inside`, `pharmacy_detail`, `pharmacy_return_lane` and `pharmacy_reverse`.
* Use `_approach`, `_jamb`, `_evening`, `_alley`, `_rear` and `_roof` on each of `pharmacy`, `cove_diner`, `post_office`, `hardware`, `mountain_hotel`, `sheriff`, `barber` and `valley_bank`. Cross-check `hardware_service`, `cove_diner_inside` and `general_store_approach`.

The kit test passed 192 assertions, including lot widths and package heights. A temporary adaptation of the regional market walk reached all 18 Pharmacy stops in 1,226 physics ticks, from the street through the entrance and shelf aisle, around the counter, along the return and out. The walk checks access and grounded movement. Individual loot interactions and performance on lower-end hardware still require separate verification.

A daylight retest caught weak sign contrast, dark civic thresholds and unsupported Sheriff grilles. Revised enamel lettering, lamps under the existing canopies and through-wall grille brackets address those findings. The alleys and boarded bays remain deeply shaded in morning light. The four-frame RTX 4090 previews at `pharmacy_stock` rose from 1,585 to 2,051 draw calls and from 4.79 to 5.25 ms GPU time. Concurrent outdoor changes and the short sample prevent attributing the whole difference to this kit.
