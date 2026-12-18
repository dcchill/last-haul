# Badlands exterior finishes

[Cladding](../../scripts/world/badlands/cladding.gd) applies masonry, stucco and metalwork to 120 buildings. It follows the [facade](../../scripts/world/badlands/architecture.gd) openings and the existing jamb, sill, corner and canopy dimensions. The control tower keeps its dedicated shell and the three screening tents keep fabric walls.

These finishes are visible at all graphics settings. The [PEDS system](../PEDS/README.md) adds a reversible layer of local weathering when Building weathering is set to Low or High. It stays off by default.

## Reference and design

| Reference | Observation and application |
|---|---|
| [Nellis dormitory opening](https://www.dvidshub.net/video/513530/consturction-and-opening-nellis-dorms), Mychal Fox and Megan Qualls, USAF via DVIDS | Rows of punched openings in warm brown wall surfaces sit behind a sheltered entrance. On the barracks, horizontal cast edges separate the masonry under the window line from the lighter upper finish. |
| [Nellis headquarters facade](https://www.dvidshub.net/image/8414584/nellis-air-force-base-dedicates-headquarters-building-retired-gen-john-p-jumper), Jose Miguel Tamondong, USAF via DVIDS | Strong lettering reads against an uninterrupted wall above the shaded public entry. The Ellis signs sit proud of the wall. The cladding steps back behind the canopy, with lighter plaster above the masonry. |
| [Hangar under construction](https://www.harperconstruction.com/news/2017/9/8/harper-construction-at-nellis-air-force-base), Harper Construction | The steel frame spans a high opening above low solid masonry and a paved apron. The game uses a cast base, a replaceable strip of painted steel where ground equipment scrapes the wall, galvanized seams and clear pockets for parked door leaves. |
| [Southwestern housing references](DOMESTIC.md) and the [revised Station 07 approach](../Woodlands/station07/after-verge.jpg) | Material changes at the sill, the base and the roof edge reveal the order of construction. The homes have a short masonry base, a sloped concrete cap and pale walls behind shutters and timber fascia. |

DVIDS marks the linked works public domain subject to [its terms](https://www.dvidshub.net/about/copyright). Harper Construction reserves rights. Images were used for observation only. All meshes, recipes and finish masks use original work and existing project resources.

## Material inventory

Ten Badlands recipes reuse the project's [PBR families](../../data/pbr_materials.json) through local shader material copies. Each wall takes the building's orientation for mapping and the surveyed height as its dirt line. The wall base projects beyond the structure. Sloped caps turn down at the outer face and return at each end. The shadow line under the cap and the gap between steel sheets remain physical features even with weathering disabled.

| Element | Local treatment |
|---|---|
| Cast base and cap | Dark aggregate and contact grime near grade, paler exposed coping, normal relief and occasional streaking under the edge |
| Masonry | Four mixes of copper, umber, ochre and ivory with different brick scale and mortar relief. Dark courses mark the base and head of wall panels. |
| Plaster | Warm clay and pale lime with fine relief, worn unevenly under the eaves |
| Steel | Faded olive and oxidized grey strike plates with exposed galvanized seams, kept clear of the apron door rails |

The [weather bake](../../tools/maps/badlands/weather.gd) uses the western airbase climate, seed 2035, two door exclusion volumes per building and a local grade of zero. That grade matches the leveled building pads. The 24 conventional Ellis AFB buildings get maintained JCC finishes. The Boneyard and Blackrock Quarry get derelict finishes on ten buildings. There are 68 abandoned finishes, including the Eidolon property, and 18 neglected ones. These describe exterior upkeep only. The setup leaves faction ownership and simulation untouched.

## Rebuild and verify

Run from the repository root with an imported Godot project.

```powershell
$engine = ".\Godot_v4.7.2-stable_win64_console.exe"
& $engine --headless --path . res://tools/maps/badlands/weather.tscn
& $engine --headless --path . res://tools/maps/badlands/weather.tscn -- --publish
& $engine --headless --path . res://tools/maps/badlands/weather.tscn -- --verify
```

The first command validates a preview at `temp/peds/badlands_cladding.res`. Publication writes the [runtime bundle](../../addons/peds/published/badlands.res) and its [manifest](../../addons/peds/published/badlands.res.json). Verification checks the saved pair against a fresh build including the survey transforms, masks, climate recipe, geometry and plugin dependencies.

The job builds a separate scene containing only `Architecture/NNN Role/Cladding/Skin` meshes. It does not traverse the raid, generate world geometry, move doors or change collisions, navigation or loot. Keep this path and the host transforms in sync with the live map. Rebuild after changing the survey, role names, finish geometry or plugin.

## Checks

Godot 4.7.2 ran the preview, publication and a separate verification successfully. The published pair covers 120 targets with 34,768 triangles and 908 local details across the map. The manifest records 712 repair patches, 136 water marks and 60 small areas of chipped concrete. A separate bounds check on every finish triangle found all 240 entrance and exit openings clear. Low installed 390 decals and High installed 884 decal or mesh nodes. Both tiers bound every target, with no missing, stale or unsupported slots. Rollback restored the original meshes and removed the added nodes. Windows logged a certificate-store error during headless startup.

The [shared PEDS verifier](../../tools/peds/verify.gd) passed 1,977 checks, including the published Badlands pair. Its first run failed the synthetic cache invalidation fixture. Both Wing and the moved Annex were already cached, giving two hits when it expected one. The repeat run isolated the existing Annex cache entry and restored it afterwards. A warm cache can reproduce that fixture failure.

The daylight approach review revealed a different material over the center of the entrance. The lintel finish now follows the corresponding course on both sides. See the revised [cottage](fieldwork/walk/E025.jpg), [trailer](fieldwork/walk/E043.jpg), [headquarters](fieldwork/walk/E000.jpg), [barracks](fieldwork/walk/E009.jpg), [aircraft bay](fieldwork/walk/E018.jpg), [market](fieldwork/walk/E052.jpg), [Eidolon lab](fieldwork/walk/E098.jpg) and [evacuation ward](fieldwork/walk/E118.jpg). The automated checks verify mesh binding and reversibility. They do not measure frame cost, inspect every elevation or validate rendering on other GPUs.
