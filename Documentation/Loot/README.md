# Loot and inventory art

Apply the mandatory [architecture and environmental loot standard](../ARCHITECTURAL_AND_ENVIRONMENTAL_LOOT_STANDARD.md) when creating or changing buildings, interiors, site assets, generators or loot placements.

[Field equipment](field/README.md) covers the remaining 29 armor pieces, helmets, rigs and packs. Compare [before](field/before-issue.jpg), [revised](field/issue.jpg), [stitching](field/stitching.jpg) and [helmet details](field/helmets.jpg). The linked historical gallery predates this pass.

[JCC standard issue](jcc/README.md) is the [gold standard for armor](../ArtDirection/LAST_HAUL_ART_BIBLE.md#armor-quality-standard). Browse the [26 items](jcc/issue.jpg), [rig stitching](jcc/stitching.jpg), [helmet details](jcc/helmets.jpg) and [worn patrol kit](jcc/patrol_front.jpg). The older gallery counts below describe its original snapshot.

Every new or revised item follows the [prop and item wear standard](../ArtDirection/MATERIAL_STANDARDS.md#prop-and-item-wear). Match JCC finishes for helmets, rigs and armor. For other items use the lower image in the closest comparison below.

[Browse the offline gallery](index.html) · [Per-ID manifest](manifest.json) · [Performance and validation](VALIDATION.md) · [Sources and credits](../../assets/loot/CREDITS.md)

**Surface wear pass** · [Archived armor comparison](wear/gear-pair.jpg) · [Clothing](wear/clothes-pair.jpg) · [Supplies and equipment](wear/goods-pair.jpg) · [Close view](wear/near-pair.jpg) · [Approach](wear/approach-pair.jpg) · [Materials and checks](wear/README.md)

The original gallery covers **282 live IDs**, plus **nine retired records** for migration. There are **519 fixed views** including 236 additional finishes and one HD option. The gallery starts on the base objects. Select **All variants** to see the full set, **Turns and pickup** for two more angles and the bunker floor, or a category to compare related items. Open an image for the full sheet at native pixel size. Review notes expand beneath the name. The gallery works from disk.

| Model disposition | IDs | What changed |
|---|---:|---|
| Rebuilt | 169 | New single-surface meshes in [assets/loot](../../assets/loot/). Includes 50 individual book designs and two helmet shells that use the existing worn straps. |
| Materially refined | 13 | Twelve existing bags, rigs and leather pieces keep their geometry and receive a fabric or leather finish. The command helmet keeps its shell and gains a seal, stamped mark, indicator collar and fittings. |
| Blocked for model approval | 100 | Ten weapon and 90 part records stay with the dedicated art pipeline. Their thumbnail and inspection presentation is updated. Fitted geometry approval is outstanding. |
| Intentionally abstract | 9 | Migration values in [retired_items.json](../../data/retired_items.json) are outside ItemDB. Old files stay unreferenced. |

These counts describe production work. **Release approval remains open.** Each live record has an `acceptance` assessment and a separate `release_gate`. Four benchmarks have reviewed views without a specific individual concern. Every other record has an unresolved check or issue. The shared hardware and lighting checks apply to the whole set.

## Evidence

| View | Evidence |
|---|---|
| Six sample items | [Before and after inspection](inspection-pair.jpg) · [first prototype](benchmark/inspection.jpg) · [second angle](after/reverse.jpg) |
| Real inventory | [FIELD OS comparison](display-pair.jpg) · [physical tablet](after/field.jpg) · [food inspect](after/field_food.jpg) |
| Loose objects | [Bunker comparison](world-pair.jpg) · [Everglades approach](raid/approach.jpg) · [near view](raid/world.jpg) · [flashlight on](raid/flashlight.jpg) |
| Worn pack | [Bunker comparison](equipped-pair.jpg) · [deployed](raid/equipped.jpg) |
| Hands occupied | [Medical case](raid/carry_val_antibiotics.jpg) · [centrifuge](raid/carry_val_centrifuge.jpg) · [door](raid/carry_veh_door.jpg) · [engine](raid/carry_veh_engine.jpg) · [transmission](raid/carry_veh_transmission.jpg) |
| Whole catalogue | [All 41 pairs of contact sheets](sheets/) · [example grid](sheets/food-1.jpg) · [example turns and floor](sheets/angles-food-1.jpg) |

The six benchmarks are `med_kit`, `food_canned`, `ammo_9mm`, `elec_radio`, `bag_hiker` and `wo_security`. They cover soft goods, drawn metal, folded stock, electronics, wearable gear and faction credentials. Review used the same game camera and screen paths for each comparison. Loose items were staged for the comparison. The real raid uses rolled weather and spawn conditions.

## Catalogue and bindings

The [audit](../../tools/loot/review.gd) enumerates ItemDB, including the generated skill books. It checks direct table entries and vendor IDs and records stock available to the disposable profile. The [reconciler](../../tools/loot/catalogue.py) joins the three definition files, books, retired IDs and build references to the measured [baseline](before/inventory.json) and [current catalogue](after/inventory.json). Tables, sampled shops and recipe text matches aid discovery. An empty list can still belong to a gated, procedural or mission reward. Migration records, a stack's quantity, furniture scenery and digital screens do not create additional physical IDs.

The manifest records grouped sources, dimensions in metres from the loose visual bounds, material families, LOD0 triangles, mesh surfaces, per-variant PNG hashes, equipped and held paths, previous icon assignments and findings. IDs and file paths are project-relative. Evidence links are relative to this directory. Sheet indices start at zero and run left to right in five columns for the grid and three for the other views. Runtime combinations are represented by their stack binding, with fixed variants listed separately.

- [ItemModels](../../scripts/art/item_models.gd) serves the loose, bulky and inspection geometry. [PlayerBody](../../scripts/player/player_body.gd) uses the worn mount for gear and retains the built-in vest exclusion. Shared fitted assets keep their authored offsets. The pre-existing simple interaction volumes remain in place. Floor alignment uses visual bounds. No changes to collision rules, equipment capacity, stack data, economic data or save schema were needed.
- Clothing and plain slot-only items retain their existing player presentation. Ordinary item actions have no additional hand prop in this player path. Bulky carry uses the existing hands state. Dedicated fitted models retain the existing rig and node contracts.
- [ItemIcons](../../scripts/ui/item_icons.gd) resolves real stack imagery. Lists with only an ID show its base view. [ItemDraw](../../scripts/ui/item_draw.gd) retains runtime quantity, condition, rotation, rarity and found-in-raid information. [FIELD OS](../FieldOS/README.md) uses [one inspector](../../scripts/field_os/preview.gd) that redraws on changes. A modified assembly initially displays its base image, then updates via one queued offscreen preview. This cache holds 64 textures. The product mesh cache retains 24 recent keys and live instances keep their resources.
- The [shared studio](../../scripts/art/item_studio.gd) uses orthographic framing, soft environmental fill, three directional lights and four-sample MSAA. Turning recomputes the required camera extent. The neutral views normalize object size for identification. Compare floor views for scale.

## Production standard

Follow the [art bible](../ArtDirection/LAST_HAUL_ART_BIBLE.md), [approved Woodlands captures](../Woodlands/README.md), [revised desk](../Woodlands/station07/after-desk.jpg) and [quality checklist](../AssetProduction/QUALITY_CHECKLIST.md). External image searches were rate limited with HTTP 429. The project references, current descriptions and existing fitted assets guided this work. No external product photographs or new licensed packs are embedded. The project fonts and original artwork are credited [here](../../assets/loot/CREDITS.md).

1. **Start with the ID.** Read the definition and real footprint, inspect the original mount and state changes, then set the real-world envelope. Establish the shape from multiple directions. Test a side silhouette, edge-on view and floor approach before multiplying variants.
2. **Explain the construction.** Follow the path a hand takes. Give a bag a tensioned gusset, reinforced lifting points, bound openings, working edges and graspable pulls. Give a tin rolled rims, a recessed top and a print wrap clear of the seams. Molded cases need separate shells, limits to the lid and believable control recesses. Keep the back and underside credible. Check contacts where loops, hardware or panels meet.
3. **Separate materials.** Use [form.py](../../tools/loot/form.py) for indexed surfaces, rounded profiles, sweeps, folds, local frames and UVs. Work in millimetres in the generator and convert once to metres. Store sRGB vertex paint, a substrate and print selector in alpha, and linear roughness and metal fraction in UV2. [The shader](../../shaders/loot.gdshader) samples print as color and the shared grain as linear relief. Object-space projection and surface gradients avoid a tangent-space normal map requirement. Raise cloth relief at the weave, keep paper matte and limit polished highlights to handled or exposed hard surfaces. Review edge wear, creases, cap ridges and corners up close. Do not bake directional light into print.
4. **Design the label around the object.** Edit [press.py](../../tools/loot/press.py) and the family source. Keep the main word and silhouette recognizable at one cell. Reserve small type for close views. Give related products a hierarchy and use individual cover designs, tab colors or controlled illustrations for identity. Keep real clues and codes in the authoritative data. Omit dosing, operating instructions, invented performance claims, arbitrary condition marks and rarity colors.
5. **Review in game.** Check both turns, dropped shadows and contact, 40 px grid cells, actual tablet, carried view and relevant torso or head mount. Check motion, changes of condition, loadout combinations, lighting and frame-time tails before approving a family. Correct silhouette or construction at the source. A good bake alone cannot approve an item.

### Editable sources and rebuild

Follow [the shape and bevel standard](../ArtDirection/GEOMETRY_STANDARDS.md#prop-and-item-edges) for new parts. For a portable radio, use `hard_box` for the faceplate, `turn` for the knobs and `sweep` for a bent handle. Use shaped sections for a tapered casing and `cushion` for moulded corners or soft parts. Check the silhouette and bevel highlights in side light before judging texture detail.

For rectangular stock, `hard_box('steel', (0, 30, 0), (150, 60, 85))` uses millimetres. Its default chamfer is 8% of the smallest dimension, capped at 1.25 mm. Use `bevel=0` for tight mating faces. The 10% limit on explicit chamfers applies only to this helper. Choose larger radii and multiple bevel segments wherever the reference calls for them. Run [the shape tests](../../tools/loot/test_form.py) with `python -B tools/loot/test_form.py` after changing the helper.

For every addition, refresh the audit before building. Register a studio builder or an imported model so the item has a physical finish. The audit marks generated clothing, armour, rigs and backpacks for sewing maps by category. All carriers, vests and rigs use [individual fabric patterns](../../tools/loot/jcc_sewing.py). Other generated items use front and back projections. Imported gear keeps its own UVs. The medical bag and rigid exoframe exceptions live in [the surface rules](../../tools/loot/surfaces.gd). Run `weather.py` after `studio.py` with the same IDs whenever a sewn model changes. Check new prints, folds and edge wear against the references above before publishing.

Godot 4.7.2 stable, Python 3.12, NumPy 1.26.4, SciPy 1.15.3 and Pillow 12.1.1 were used. Blender 5.3 was available. The production path uses indexed arrays and Godot's native importer so labels, geometry and LOD generation stay reproducible together. Family sources include [provisions](../../tools/loot/provisions.py), [electronics](../../tools/loot/electrics.py), [gear](../../tools/loot/gear.py), [documents](../../tools/loot/publishing.py), [cases and supplies](../../tools/loot/stores.py) and [workshop](../../tools/loot/workshop.py). Register a new route in [studio.py](../../tools/loot/studio.py) after its gameplay ID exists.

Run from the project root. Use a graphical Vulkan session for the render steps. The proof images, transfer arrays and working inventories under `.tmp` are disposable. A complete first build populates all of them. The review scenes redirect profile saves. Keep the historical `before` directory intact.

```powershell
$godot = '.\Godot_v4.7.2-stable_win64_console.exe'
New-Item -ItemType Directory -Force .tmp | Out-Null
& $godot --headless --path . --import
& $godot --headless --path . res://tools/loot/review.tscn -- audit
python -B tools/loot/studio.py
python -B tools/loot/weather.py
& $godot --headless --path . --script res://tools/loot/pack.gd
& $godot --headless --path . --import
$display = @('--path','.','--position','-5000,-5000','--resolution','1600x900','--disable-vsync')
& $godot @display res://tools/icons/bake_item_icons.tscn
& $godot --headless --path . --import
& $godot @display res://tools/loot/verify.tscn
& $godot @display res://tools/loot/wear_review.tscn -- after
& $godot @display res://tools/loot/review.tscn -- after
& $godot @display res://tools/loot/review.tscn -- raid
& $godot @display res://tools/loot/lineup.tscn
python -B tools/loot/catalogue.py
python -B tools/loot/cache.py
```

[pack.gd](../../tools/loot/pack.gd) requests native LOD generation above 1,000 triangles and saves compressed meshes. Print imports use mipmaps. The [baker](../../tools/icons/bake_item_icons.gd) crops the actual 512 px inspection buffer and preserves aspect ratio, writing transparent 96 px previews and footprint-sized grid images. It rejects empty or clipped sources. The [cell check](../../tools/loot/verify.gd) records actual drawn cells. The [lineup](../../tools/loot/lineup.gd) checks two other angles and captures unscaled bunker crops.

For subsequent work, rerun the audit and pass space-separated IDs to `studio.py` before packing. After import run `python -B tools/loot/cache.py` **before** replacing the manifest. It compares published model, shader, studio and image fingerprints, returning a comma-separated list of stale IDs. Pass a nonempty list after `--` to the baker. A full bake is safest after shared changes. Refresh the remaining checks and sheets. Empty cache output after reconciliation means the recorded files match. Inspect the source diff and proof images independently before accepting a new manifest.
