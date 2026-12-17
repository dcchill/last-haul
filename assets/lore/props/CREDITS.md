# Quarantine War field records

The [assembly manifest](manifest.json) lists each site, its visible parts, paper IDs, sign, stock families, high-detail triangle count and finished dimensions. The [evidence matrix](../../../Documentation/Lore/EVIDENCE_MATRIX.md) explains which records support each other. The physical prints reproduce text from the [record library](../../../data/lore/evidence.json). Inspection in FIELD OS provides the accessible copy.

## Sources and usage

All new geometry, graphics and surface placement are original Last Haul work, built locally from the [site arrangements](../../../tools/lore/props/sites.py), [fittings](../../../tools/lore/props/fittings.py) and [print masters](../../../tools/lore/props/printwork.py). No externally sourced meshes, logos, product photographs or decals are embedded. The project supplies the [mesh studio](../../../tools/loot/form.py), [print type loader](../../../tools/loot/press.py), [wear shader](../../../shaders/loot.gdshader) and its existing grain and patina textures. See the [loot art credits](../../loot/CREDITS.md). The visual references are the [Station 07 desk](../../../Documentation/Woodlands/station07/after-desk.jpg) and the [lower equipment comparison](../../../Documentation/Loot/wear/goods-pair.jpg).

Chakra Petch Bold by the Chakra Petch Project Authors and IBM Plex Mono Medium by IBM Corp. are the unmodified project fonts. Both are distributed under the SIL Open Font License 1.1. See [Chakra Petch](../../ui/type/chakrapetch/OFL.txt) and [IBM Plex Mono](../../ui/type/ibmplexmono/OFL.txt).

The existing portable radio, notice board and Station 07 furniture informed the construction. The family desk needs attached mittens, paper stock and a compact lower shelf. Lifeline needs individually marked cargo and the sites require readable per-record printing. The original assemblies group fittings and paper into one material surface per site. The [world instance](../../../scripts/lore/evidence_props.gd) creates only static dressing. The owning station controls collision, reading and sound. No part enters inventory.

## Identity and condition

* The wartime emergency forms retain a navy letterhead with three overlapping roofs. Treat it as form artwork. The [common JCC insignia](../../../Documentation/Lore/JCC_AND_REDLINE.md#personnel-and-insignia) is the Federal Shield. The regional relay hangs two incompatible amendments side by side.
* Lifeline uses ochre rail lines, heavy freight lettering and angled registration marks. Six mill cases carry only the first red booking stroke. Empty sleeves and intact black seals connect the bunker workbench to the rail stores.
* Eidolon uses dark teal, a nested leaf, precise labels and uncoated paper. The visitor desk retains the egret count card. The nursery trolley carries metal batch tags. The cable desk retains the site owner's sign beneath the later relief paperwork.
* Redline uses oxide red, a clipped angular wordmark and a separate locking seal. The transfer case has guarded latches and clean control glass.
* Local pages use ruled buff stock, a blue pen mark and an individual signature field. Their physical clues include a ribbon on a jar neck, mismatched socks and a folded keepsake in a work-shirt pocket.

The stock shader distinguishes coated metal, exposed steel, timber, textile and matte paper. It varies grain, scratches, base dirt and edge wear by material, local position and a stable per-site offset. Fold lines and handling stains follow the paper edges. All sites share the two existing surface maps. Per-site print atlases use 1024 by 1024 pixels with VRAM compression, mipmaps and anisotropic filtering. The upright floor pivot is centred on the horizontal bounds and local +Z faces the reader. Dimensions are millimetres in the generator and metres in Godot. The mesh packer requests native LODs. Visibility ends at 62 m.

## Rebuild and check

Run from the project root. Python needs NumPy and Pillow. To refresh only selected sites, append their names to the Python command. Rebuild affected atlases after editing any physical text. Each arrangement expects two printed documents and one receiver. More recordings can share the receiver.

```powershell
python -B -X utf8 tools/lore/props/build.py
& .\Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tools/lore/props/pack.gd
& .\Godot_v4.7.2-stable_win64_console.exe --headless --path . --import
& .\Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tools/lore/props/review.gd
& .\Godot_v4.7.2-stable_win64_console.exe --path . --position -5000,-5000 --script res://tools/lore/props/review.gd
```

The first review checks the real resources, dimensions, material bindings, UV limits, paper IDs, focus and speaker coordinates. The graphical pass also writes one studio comparison per map in `.tmp/lore_props`. The right column is at reading distance. Verify actual floor contact, approach and reach on each map as a separate gameplay check.
