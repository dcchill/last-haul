# Rebuilding the supplied armory

## Texture resolution

Keep the supplied color, normal and packed material maps at their original dimensions up to 4096 pixels on the longest edge. The [converter](build.py) preserves smaller sheets, converts DirectX normals to OpenGL where needed and copies native JPEG albedo without recompression. The two M249 builds use the same source atlas under separate model paths.

### Material fidelity checks

Run the [cached texture probe](../pbr_audit.py) after import in a Godot rendering session. It resolves the active texture bindings from the GLBs and compares the decoded top mip with the source. Use its output to identify normal maps compressed as RGB color. The [targeted importer](../pbr_imports.py) stages normal-only BC5 corrections and specifically reviewed BC7 color or packed-data exceptions. Review candidate materials in [the studio](../fidelity.gd) and the real equipped [raid view](../raid_review.gd) before applying the named staged imports. Retain mipmaps and native dimensions. Record texture residency and draw calls with the visual comparison.

The original AR-15 SLR has a specular/glossiness workflow. Its [recovered-source converter](specgloss.py) decodes color and specular reflectance in linear space, converts glossiness to roughness and estimates metallic response. The 16 original source sheets retain the existing `_orm.jpg` binding, using the red channel for the dielectric specular parameter because these original maps contain no AO. The existing equipment shader explicitly handles this source family. Newer SLR attachments use ordinary ORM. The [source manifest](slr_source_materials.json) identifies the recovered archive and exact selected members. Preserve the private original source and check distribution rights before release.

For independent material recovery without exporting the geometry, run `python tools/weapons/armory/specgloss.py SOURCE_ARCHIVE OUTPUT Upper_Receiver Lower_Receiver Hand_Guard Magazine Pistol_Grip ButtStock Barrel Bolt Buffer Charging_Handle Dust_Cover Iron_Sight Lower_2 Magpul Metal Picatinny_Rail`. Import the output in a disposable Godot project using the existing relative texture paths and keep the original UIDs. Compare source and runtime response, then promote only the reviewed texture files and matching importer settings. The [overhaul record](../RENDERING_OVERHAUL.md) documents the measured pilot.

For a texture refresh, promote only the reviewed JPEGs. Keep the existing GLBs, import UIDs, mipmaps and VRAM compression. After import, run the [weapon tests](../../../tests/test_weapons.gd) with `LH_SUITES=weapons` and `LH_TESTS=armory_texture_resolutions` to check the dimensions Godot actually loads. See the [native texture review](../../../Documentation/AssetProduction/Equipment/Armory/README.md#native-textures).

## AK-105

This import uses the standalone `ak-105` folder. The recorded extraction used Blender 5.3.1 through bpy. Run the following from the project root using a fresh external staging directory and the Python dependencies below.

```powershell
$source = Join-Path $HOME 'Downloads\ak-105'
$stage = Join-Path $env:TEMP ("ak105-" + [guid]::NewGuid())
$builder = (Resolve-Path 'tools/weapons/armory/build.py').Path
py -B tools/weapons/armory/extract.py $source $stage
Push-Location $stage
try {
    py -B $builder $source $stage ak105
} finally {
    Pop-Location
}
```

Review the receiver, handguard, stock, grip, brake, single magazine and three shared 4096 × 4096 textures in `assets/weapons/ak105` under the stage. The builder copies the supplied `ak_albedo.jpg` directly to `ak_paint.jpg` and keeps the normal and packed material maps at source resolution. Keep the existing import UIDs. For the ammunition and icons use the workflow below with `ammo_545x39` for the studio and `rifle_ak105,part_mag_ak105,part_ak105_handguard,part_ak105_railed,part_ak105_stock,part_ak105_grip,part_ak105_brake,ammo_545x39` for the icon baker.

The factory guard uses object 9 (`HAND_GUARD`) from the verified extraction. The short option reuses `attachments/ak47/short_tactical_handguard`. Keep the retired AK-47 catalog ID retired. For [fit checks](../../../Documentation/AssetProduction/Equipment/Armory/README.md#ak-105), run the raid review with `rifle_ak105 ak105_kit studio roundtrip` and the fidelity review with `rifle_ak105 --builds` after separate absolute output directories.

## AKS-74U

Repeat the AK-105 commands in a fresh stage with `Downloads\krinkov-aks-74u` as the source and `aks74u` as the builder argument. Blender 5.3.1 through bpy loads only `source/AKSU-74_final.fbx`. Keep both original FBXs untouched. The extractor cuts the rear sight channel before hashing the triangle array. The builder aligns the action with the AK pose and reuses the native 4096² atlas for all six GLBs. Keep the rail in the receiver’s integrated modules. The AK-105 has its own rail in the receiver mesh.

Review the receiver, magazine, stock, grip, rail and suppressor under `assets/weapons/aks74u`. After import, bake `rifle_aks74u,part_mag_aks74u,part_aks74u_stock,part_aks74u_grip,part_aks74u_pbs`. Run the handling scene with `multi draft only rifle_aks74u rifle_ak105 clips empty tactical` after its absolute output directory.

Use a separate absolute capture folder for each [Woodlands review](../../../Documentation/AssetProduction/Equipment/Armory/README.md#aks-74u). Append the following arguments to the raid review command after the folder.

| View | Arguments |
| --- | --- |
| Factory | `rifle_aks74u studio roundtrip` |
| AK-105 parts on the AKS-74U | `rifle_aks74u reverse studio roundtrip low rain` |
| AKS-74U parts on the AK-105 | `rifle_ak105 alternate studio roundtrip` |
| Compact holographic sight | `rifle_aks74u rails studio roundtrip still` |
| VZOR-4 and magnifier | `rifle_ak105 paired studio roundtrip still` |

## Original armory

Run from the project root on Windows. Keep the original folder names and archives in the supplied `new guns` directory. Use an empty staging directory outside the repository. The source files stay untouched. The [review](../../../Documentation/AssetProduction/Equipment/Armory/README.md) lists the builds and the [catalog](../../../data/armory.json) holds their game properties.

Use Python with Blender's `bpy==4.3.0` for extraction. The conversion step uses NumPy, SciPy, Pillow and `meshoptimizer==0.2.30a0`. The commands assume 7-Zip and the Godot 4.7 console executable are available. Set `$blenderPython` and `$godot` to the appropriate executables.

```powershell
$source = Join-Path $HOME 'Downloads\new guns'
$stage = Join-Path $env:TEMP ("armory-" + [guid]::NewGuid())
New-Item -ItemType Directory -Path $stage
$builder = (Resolve-Path 'tools/weapons/armory/build.py').Path
# Stage the listed archive members here before extracting.
& $blenderPython -B tools/weapons/armory/extract.py $source $stage
Push-Location $stage
try {
    py -B $builder $source $stage slr l115a3 m200 vzor m249 m249_para
} finally {
    Pop-Location
}
& $blenderPython -B tools/weapons/attachments/field_grips.py $stage
```

Inspect archive listings first. Use the [verified member inventory](../../../Documentation/AssetProduction/Equipment/Fidelity/recovery.csv) to extract only the required model data and textures into an empty directory named for each source under the stage. Keep the original scene names. Reject traversal, links and executable content. The user-supplied archives stay private. Use a fresh directory for each candidate. [Review the imported candidates](../../../Documentation/AssetProduction/Equipment/Attachments/README.md) separately and back up the existing project files before promoting individual approved outputs. Do not copy whole receiver folders. The grip generator supersedes the two supplied grip bodies and reuses the project markers. After promotion run Godot import and `py tools/weapons/audit_art.py`.

The extractor records transformed triangles and an ordered object and material table. It also unpacks the VSS textures. The build checks each triangle array against [sources.json](sources.json) before using its object or connected component indices. Keep the manifest in order. Inspect the selections again if Blender or the supplied geometry changes. Append output folder names such as `m249 m249_para` to build only those models. Output is relative to the working directory, under `assets/weapons`.

Refresh the loot audit before building the four ammunition props. Regenerate the catalog icons after the models import.

```powershell
& $godot --headless --path . res://tools/loot/review.tscn -- audit
py tools/loot/studio.py ammo_9x39 ammo_338 ammo_408 ammo_58x42
& $godot --headless --path . --script res://tools/loot/pack.gd
& $godot --headless --path . --import
$ids = (Get-Content data/armory.json -Raw | ConvertFrom-Json).items.PSObject.Properties.Name
& $godot --path . --position -6000,-6000 res://tools/icons/bake_item_icons.tscn -- ($ids -join ',')
& $godot --headless --path . --import
$env:LH_SUITES = 'attachments,weapons,weapon_parts,inventory,parallax,thermal'
& $godot --headless --path . res://tests/test_runner.tscn
& $godot --path . --disable-vsync res://tools/weapons/raid_review.tscn -- "$stage\captures" smg_ghm9 roundtrip
```
