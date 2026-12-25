# Woodlands photorealism and environmental integration

The fidelity pass builds on the redeveloped Woodlands at `8d6f4995`, with the owner’s follow-up commit `4ee59a71` retaining the new scan sources. It follows the 24 December Woodlands Photorealism and Environmental Integration Master Goal and the 56 real photographs in the owner's reference package. It keeps the regional road network, terrain survey, property identities, reachable rooms, entrances, loot and FIELD OS routes, storage, insertion and map limits.

[Open the native Godot comparison gallery](index.html), containing 445 current views and 197 matched comparisons. [Camera and placement register](register.csv). [Reference photograph index and attribution](reference-photos.csv). The owner’s private illustrative targets and photography were used for study. The game uses its original geometry, original regional asset families and individually licensed PBR scans.

## Baseline and references

The original General Store four-view set, revised Station 07 rooms and [owner-approved regional check B](../Pass/README.md) were opened before changes. The General Store and Station 07 meshes and fixture assets retain their approved construction. Lighting and surroundings were reviewed on the same approaches.

| Real photography group | Features applied |
| --- | --- |
| Staunton, Covington, Lynchburg Fifth Street, Clifton | Historic main streets, recognizable storefronts, municipal paving, road grain and subdued ordinary service infrastructure |
| Arlington View homes, boarded American houses and abandoned shops | House foundations, legible yard boundaries, worn paint, undisturbed open spaces, selective growth |
| Peeling Virginia lime render and masonry, concrete staining, paint and efflorescence | Rain paths from actual window sills and roof edges, salt barriers, exposed substrate, contact grime, oxidation |
| Darlington factory, abandoned industrial and retail interiors | Intact construction with focused damage, retained glass and fittings, surface wear concentrated around old work and access routes |
| Route 231, neglected asphalt, Monongahela woodland and industrial rail margins | Patch repair, gravel shoulder transition, fallen leaves, woody debris, coppice and natural plant succession |
| Wet woodland roads, fog and Appalachian valley photographs | Discontinuous water response, directional sun, diffuse sky light, restrained distance haze |
| Regional aerials and owner-provided screenshot | Site context and ridge/valley continuity. No alteration to the current map layout. |

The initial captured game showed good existing proportions, building detail, woodland canopy and rural road geometry. The local West End street deck was pale and comparatively featureless at eye level. Brick and lime finish often appeared uniformly maintained, glass was consistently clean, interior plaster lacked localized damage, sealed houses had repetitive pristine finishes, and the middle-distance woodland floor had sparse understory.

## Implemented and reviewed

- **51 actual West End properties.** Opening-led rain traces, capillary dampness, coating loss, salts and substrate variation use unique survey-derived atlases. The [mask register](../../../../../assets/puas/woodlands/weather/register.json) records bounds, source-plan and image hashes for 1,314 exterior apertures. The actual finish adapter preserves source surfaces, materials, geometry and the optional PEDS receiver. Deane lime render exposes local red masonry. Freshet's industrial brick, plinths and glazed window rows have exposure-dependent finishes. Davis and Hicks preserve their own masonry, trim, signage and condition. Selected fixed panes show fine cracks without changing collision or operability. Interior plaster and ceiling wear, window grime, worn timber decks and apron seams retain the existing rooms.
- **157 sealed exterior studies.** The material adapter uses the original surveyed building bodies to recover elevation above grade, roof height and site-specific age for the existing cell-batched shells and trim. All original study identities stay in the register as sealed studies. Their roofs, painted timber, masonry and foundation finishes vary by material and location. Reclamation favors 89 of the residential corners near original porch and wall edges. Existing fences, meters, service connections and vehicle positions remain in context.
- **Roads and approaches.** Real aggregate and alternate repair courses operate at surveyed metre scale. Road-specific tread damage, erosion and faded paint blend at the original deck edges. Herringbone pedestrian paving uses a native photographic map, and concrete/yard/gravel courses retain their physical joints. The rural DEM ribbon and distant continuation use the same repair scan with its original road and shoulder masks. Rain varies roughness and color by surface exposure and low spots. The original street and road collision packets remain in service.
- **Mundane detail.** Leaves, papers, crushed cans and branches accumulate around 42 of the 52 measured inlets using the existing drain orientation and crossfall. Davis gains a wrapped, banded, rusted rain leader and scupper connection on a surveyed unobstructed rear wall. Close-up inspection exposed original drain pipes at Deane and Freshet beside the prototype additions. The revised placement guard rejects existing vertical service runs and intervening openings, retaining existing plumbing there and on other already-serviced properties. Only one new leader passed.
- **Vegetation and ground.** Photograph-derived leaf sprays replace angular wall foliage in the district and near existing paved edges. The original rooted runners, alternate species, understory scans, tree poses, trunk collisions and protected survey clearings are retained. The same parent-tree coppice follows the existing far-tree stream, adding living middle-distance layers instead of extending the fine grass field everywhere. A higher share of deadfall appears in moist stands. The leaf-litter course, road margin and shaded foreground foliage respond independently to soil and rain.
- **Lighting.** The COVE regional profile has a more natural blue sky and slightly reduced clear haze, directional daylight with modestly weaker direct energy, a small weather-dependent diffuse sky contribution, and increased shadow readability. Moving through rainy woods on Ultra exposed a much darker SDFGI response than fixed-camera lighting previews. A modest Woodlands-only, weather-sensitive diffuse fill uses the existing indirect-light support, easing down at sunset and through room thresholds. The existing AGX tone mapping, day cycle, exposure adaptation, cloud motion, actual lamps, weather and optional Godot GI settings remain in use. The Woodlands-specific rain uniform feeds the new materials and opt-in siding and foliage shaders. Richmond and other maps retain their existing finish and atmosphere defaults.
- **Retained strong assets.** The original General Store, Station 07, vehicles, the sawmill, farm machinery, hay barn and many already detailed objects were reviewed in their surroundings. Their approved meshes, fixtures and interactions remain in use. The stronger rural material families and the original geometry are extended through the existing Valley and settlement deployments.

## Iteration record

The first native pilot ([intermediate record](iteration/)) exposed the soft surface of the local deck, uniform chalk-like walls and overly reflective glazing. The second pilot identified the separate Lime and Coating mesh groups, refined light response and added site-specific grime. Subsequent close views showed excessive opacity in some windows and duplicate rain leaders. The corrected version confines cracks to small fixed panes; keeps varied window reflections and interior legibility; rejects roof leaders where the source already has one; and replaces angular foliage with photographed leaf cutouts. The final comparison includes the revised inlet clusters and shared bitumen/gravel transition. The full frontage survey also revealed foreground vehicles, branches and a clipped camera at six registered properties; both oblique player-height angles were retested in the actual scene. The [alternate survey](approach-rechecks/current-manifest.json) retains the site identities.

The original photo packet's realism target remains higher than the game in several ordinary areas. Sealed frontages are intentionally low-detail studies with repetitive house silhouettes and limited facade variation. Very close views still resolve texture-based rather than geometric material relief, and long-range forest clearing transitions are less detailed than photographs. Windows retain intact collision and fine cracks; structural window destruction, full geometric interior debris, a full static light bake and adaptive exposure tuning remain open. These limits are visible in the gallery and retain their open architecture status.

## Licensed sources

Five CC0 Poly Haven scanned materials were individually verified, registered before acquisition and matched against their published file hashes. See [Cove credits](../../../../../assets/terrain/cove/CREDITS.md), [exact source URLs and MD5s](../../../../../assets/terrain/cove/fidelity/sources.json), and [asset catalog](../../../../AssetProduction/ASSET_ACQUISITION_CATALOG.xlsx).

| Scan | Native scale | Native maps |
| --- | --- | --- |
| Concrete | 4 m | 4K diffuse, OpenGL normal, ARM |
| Concrete Wall 008 | 2.7 m | 4K diffuse, OpenGL normal, ARM |
| Road Damaged | 2.2 m | 4K diffuse, OpenGL normal, ARM |
| Herringbone Pavement | 2 m | 2K diffuse, OpenGL normal, ARM |
| Worn Brick Wall | 2 m | 2K diffuse, OpenGL normal, ARM |

The textures are imported with mipmaps, normal-map handling and high-quality VRAM compression. The elevation maps use linear lossless channels, independent alpha, and mipmaps. The leaf atlas and decorative debris reuse the project's previously licensed scans and original Woodlands assets.

## Reproduce the review

Godot 4.7.2 Forward+ on an RTX 4090, native 1920 × 1080, render scale 1, FOV 80°, High or Ultra as indicated. The baseline and current camera bases, positions, time and weather values are in the group manifests. The player-walk sequence deliberately switches the existing Low and High presets near the end, with the per-frame scale and haze recorded. The camera register only labels a comparison matched when these settings agree.

Run the existing regional review scene with an isolated profile and a directory outside tracked project content.

```sh
godot --path . --resolution 1920x1080 --disable-vsync --audio-driver Dummy \
  res://tools/environment/regional.tscn -- /tmp/woodlands-review \
  woodlands high range select district town sites city-profile regional-roads \
  redevelopment fidelity roads avenue deane_wall freshet_wall cary_pavement \
  franklin_view_sales county_verge forest road_03
```

Use `fidelity-weather` for the same sunny, dry overcast, wet, twilight and night cameras. Omit `high` for Ultra. Use `fidelity-peds` separately for optional PEDS. Use `woodlands high range district district-fronts preview` and `woodlands high range district site-fronts preview` for the full registered approach surveys. Use `woodlands high range district fidelity-recheck preview` for alternate angles. The capture scene remains a disposable review harness, using the deployed map. See the [publisher](../../../../../tools/maps/woodlands/fidelity/master_review.py) and actual manifests for the precise registered commands and comparisons.

## Checks and release status

The final checks and observed runtime metrics are recorded in [validation.md](validation.md). The goal deliberately defers optimization and any rollout to other maps until the owner has reviewed this direction. Retest and approval of the current visual direction are the release gates.
