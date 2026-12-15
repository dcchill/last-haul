# Making Woodlands props

Use the [art bible](../../ArtDirection/LAST_HAUL_ART_BIBLE.md), the closest revised [Station 07 detail](../station07/README.md), the [valley layout](../cove/README.md) and the [asset checklist](../../AssetProduction/QUALITY_CHECKLIST.md). Start with the placed object in daylight and a second view from the side that actually receives the player's attention.

## What takes precedence

For Woodlands, retire the old PSX, pixelated PBR, Eden and low-poly style targets, hand-faceted manufactured curves, block proportion exaggeration, flat colour slots as a finished material, primitive-only assembly, universal triangle ceilings and a 256 px ceiling. Keep the actual Godot importer, material slot, coordinate, collision, file and memory contracts. These local decisions leave shared assets, skills and other maps alone.

## Construction review

1. Establish the metres, pivot, footing, service side, viewer height, approach distance and swept clearance. Locate the corresponding real construction. Identify what supports the load, opens, folds, fills, drains or takes contact. Record the variants and original transforms before replacing the visuals.
2. Draw the large silhouette first. Check cab arches, trunk flare, rail profiles, door returns and secondary negative spaces from both sides. Refuse a slab with marks standing in for the entire assembly. Fit separate mechanisms only when the source has a real state change.
3. Add interfaces in order of use. Connect supports to the ground, bearings to the shaft, ducts to flanges and cable to its entry. Put seams under compression, edge breaks on exposed rims, scuffs at repeated contact, rust at damaged margins and dust where it can settle. Check the unlit back of a handle and the underside of a flange. A fastener should attach something.
4. Use the material at its real scale. Run fibres along the grain and around curved members. Keep the cut plane distinct. Check tangent direction and handedness on reflected pieces. Tinted paint and rubber are dielectric. Reserve metal response for exposed surfaces. Keep AO in the red ORM channel and roughness in green. Use linear normal and scalar imports, sRGB colour, mipmaps, anisotropic filtering and suitable VRAM compression. Evaluate the print at the shortest playable distance.
5. Choose density by projected size. Keep large arcs smooth and flat panels simple. Separate near furniture, long-distance structure and repeated machine modules. Test mesh LODs under a native-resolution camera. Profile foliage separately with seeded tiles, shadows, overlapping crown ranges and ground fade. Preserve stand density, physical trunks, route visibility and existing clearance.
6. Before accepting, compare the same approach and close camera, both neutral angles and at least one changed light condition. Review silhouette, assembly, edge/shading, material, close view, context, integration and efficiency. Keep any failed gate open with its repair. Check the collision trace, walk the openings and repeat the dense and interior timing samples. Record other workloads.

## Physical studies

- The line uses [industrial wood handling](<https://www.holzkurier.com/content/holz/holzkurier/de/schnittholz/2018/05/rise-wdt-durchdacht.html>), a [pedestal enclosure](<https://bullseyeindustrialsales.com/hoffman-pedestal-mounted-operator-station-hmi-pushbutton-enclosure-11-x-20-265362>) and [sawmill extraction systems](<https://www.cattinair.fr/industries/bois/aspiration-poussieres%E2%80%90copeaux-scieries.html>) as construction references. The channel, repeated bearing housings, hood, sloping controls and suspended duct share the existing conveyor axis.
- The retired vehicle study used a [working farm pickup](<https://hillsboromarkets.org/blog/anniversary-story-1969-chevrolet-c-20-pickup-truck>). The work surfaces use a [shop bench](<https://www.proventura.de/metallbearbeitung/werkbank-hahnkolb-ca-1-400x700-mm--id-162872-item.html>) for drawer margins, bracing and hand clearance.
- The field ward uses [bed spacing and portable medical equipment](<https://abc13.com/post/covid-beds-hospitals-bellville-medical-center/10991274/>). The tower uses [communications site photographs](<https://spectrumpower.ro/en/valeni.htm>). The forest study uses [Pocono woodland imagery](<https://www.poconomountains.com/coupon/roots-to-stillness-meditation-and-forest-bathing%3A-cultivating-calm-in-a-chaotic-world/15428/>) alongside the project's own field references.

These are visual studies. The meshes, decals and layout are original project work. No external photograph or borrowed mesh is included. See [Woodlands credits](../../../assets/terrain/cove/CREDITS.md) and [surface credits](../../../assets/materials/CREDITS.md).

## Rebuilding the three libraries

Use the repository root, Windows, Python with NumPy and Pillow, installed Arial Bold and Blender 5.3 with the glTF exporter. Keep the original source GLBs and [recorded source inventory](before/census.json). The rebuild reads that inventory and rejects missing or surplus static IDs. Reimport from a cleanly closed editor.

```powershell
python tools/maps/woodlands/fidelity/decals.py
python tools/maps/woodlands/fidelity/hay.py
$blender = 'C:/Program Files/Blender Foundation/Blender 5.3/blender.exe'
foreach ($file in 'mill','library','sitework') {
    & $blender -b --factory-startup --disable-autoexec --python-exit-code 1 -P "tools/maps/woodlands/fidelity/$file.py"
    if ($LASTEXITCODE -ne 0) { throw "$file export failed" }
}
.\Godot_v4.7.2-stable_win64_console.exe --headless --path . --import
.\Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tools/maps/woodlands/bounds.gd
```

The [bounds check](../../../tools/maps/woodlands/bounds.gd) reads all 116 original scene hierarchies with Godot's importer. It compares their source-space bounds against the static table used at deployment. Append `-- write` only when deliberately rebuilding that table, then compare every affected placement and collision signature. The table avoids loading the old scenes just to find the pivots and blocking volumes.

[Forms](../../../tools/maps/woodlands/fidelity/forms.py) works in a Y-up frame with metres and a positive Z front. The exporter converts to Blender coordinates, preserves hard boundaries, triangulates, weights normals and emits tangents. [Mill](../../../tools/maps/woodlands/fidelity/mill.py) builds the line, [library](../../../tools/maps/woodlands/fidelity/library.py) builds the loose stock and service bench, and [sitework](../../../tools/maps/woodlands/fidelity/sitework.py) builds shared fittings. [Workshop](../../../tools/maps/woodlands/fidelity/workshop.py) reuses selected source-space project geometry. Its reader targets the checked-in static, unskinned, tightly packed GLBs. New skinned, compressed or nested-transform meshes need an appropriate importer.

The five road vehicles retain their original shared GLBs and part transforms. The Blender export excludes them. The farm tractor uses the original procedural assembly in `cove_building.gd`. Apply material changes through `VEHICLE_SLOTS`, the local sill shader and the tractor's `farm_` finishes. Validate the [same-angle vehicle pairs](boards/vehicles-01.jpg), surface counts, tractor emissions and collision signatures.

Keep the named objects, case, import sidecars and material slot names. [Runtime binding](../../../scripts/world/terrain/cove_fittings.gd) duplicates the imported meshes once per active library. It replaces the slot placeholders with project PBR resources. Use the review scene to see the finished materials. Raw Blender slot colours alone are insufficient evidence.

## Reproducing the review

Use separate folders for production and experiments. The checked-in baseline is immutable input for the comparison. The review scene creates a temporary profile, freezes the clock and uses the real raid, zone and terrain. The `static` option fixes the population at the baseline value for repeatable art checks. Leave that flag off for gameplay population tests.

```powershell
$review = Join-Path (Get-Location) 'Documentation/Woodlands/fidelity'
$godot = '.\Godot_v4.7.2-stable_win64_console.exe'
function Invoke-WoodlandsReview([string]$folder, [string]$size, [string]$logName, [string[]]$options) {
    $dest = Join-Path $review $folder
    New-Item -ItemType Directory -Force -Path $dest | Out-Null
    $log = Join-Path $dest $logName
    & $godot --path . --position -5000,-5000 --resolution $size --disable-vsync --log-file $log res://tools/maps/woodlands/review.tscn -- $dest $size @options
    if ($LASTEXITCODE -ne 0) { throw "Review failed in $folder" }
}
Invoke-WoodlandsReview after 1280x720 profile.txt @('cove','both','detail','static')
Invoke-WoodlandsReview after 1280x720 dense.txt @('survey','timed','static')
Invoke-WoodlandsReview repeat 1280x720 repeat.txt @('cove','both','detail','static','repeat')
Copy-Item -LiteralPath (Join-Path $review 'repeat/repeat.txt') -Destination (Join-Path $review 'after/repeat.txt')
Invoke-WoodlandsReview after 1280x720 approaches.log @('survey','quick','static')
Invoke-WoodlandsReview after 800x600 objects.log @('catalog','no_fx','static','quick')
Invoke-WoodlandsReview after 1280x720 barn.txt @('count','survey','select','static','lashings','loft_ties','loft')
Invoke-WoodlandsReview after 1280x720 vehicles.txt @('vehicles','cove','both','detail','static','quick')
Invoke-WoodlandsReview near 960x540 near.log @('catalog','close','static','quick')
Invoke-WoodlandsReview dusk 1280x720 dusk.log @('dusk','survey','quick','static','select','console','patch','van','filters','cots','lift','forest','verge','kitchen','tractor')
Invoke-WoodlandsReview live 1280x720 valley.log @('live','cove','static')
Invoke-WoodlandsReview live 1280x720 houses.log @('live','settlement','static')
Invoke-WoodlandsReview live 1280x720 office.log @('live','static')
python tools/maps/woodlands/fidelity/report.py
python tools/maps/woodlands/fidelity/boards.py
```

Read every capture before updating [review decisions](../../../tools/maps/woodlands/fidelity/review.json). The report checks coverage and source contracts. A passing script cannot judge appearance. For a new variant, extend the [family definitions](../../../tools/maps/woodlands/fidelity/families.py), obtain a reference and a baseline, and add its visual assessment. The reference run uses a debug-capable Godot executable because the call-site census uses the script stack.
