# Lighting and atmospheric depth

Use the [art bible](LAST_HAUL_ART_BIBLE.md) and the [revised Woodlands frames](../Woodlands/README.md). Design the view from a player’s position. At each important approach, the light should reveal the route, the surfaces and the place's history.

## Outdoor light

Start from the existing outdoor sky, time and weather systems. Preserve moving sun and moon, cloud attenuation and the day-to-night transition. Balance a directional key with diffuse sky fill. Retain color and texture under tree cover. Test low sun, overcast, dusk, night and rain. Match shadow range, cascade splits and softness to the playable foreground. Inspect contact, leaks, flicker and bias in motion.

Set haze from scale and sightlines. Keep nearby threats, thresholds and signs distinct, separate the middle distance and let distant terrain converge with the horizon. Save local volumetrics for meaningful shafts, damp interiors and weather. Keep the scene legible with volumetrics disabled. Dense street fog and the former Eden cutoff are location-specific experiments.

Woodlands works through [ZoneWoodlands](../../scripts/world/zone_woodlands.gd), [ZoneOutdoor](../../scripts/world/zone_outdoor.gd) and [ZoneGrade](../../scripts/world/zone_grade.gd). Use local adjustments inside the shared cycle. Compare the [first dusk check](../Woodlands/before/dusk-first.jpg) with [the corrected frame](../Woodlands/after/dusk.jpg). Diffuse twilight fill restored the road without bleaching the sky.

## Interiors

Use visible fixtures, plausible falloff and task light. Balance windows against adjacent exterior exposure. Check entry in both directions, under a flashlight and with power states where applicable. Preserve warm and cool separation and readable shadow detail. Check contact under furnishings. Limit overlapping shadowed practicals and fade distant lights. Use probes selectively for surfaces that need local reflections.

## Presentation and cost

Start with Forward+ and AgX in the existing project. Adjust exposure before contrast, saturation or bloom. Keep grading restrained. Test distant foliage, dark corners, wet surfaces, HUD text and aiming visibility. Avoid forced retro effects, oversharpening and persistent optical distortion. Verify the frame with screen effects disabled.

Compare SSAO, SSIL, GI, reflections and volumetric lighting individually where possible. Keep expensive features scalable through the existing graphics settings. Record the visual benefit, frame time and memory at matching cameras. See [performance](PERFORMANCE_STANDARDS.md) and the [historical lighting notes](LIGHTING_STANDARDS_LEGACY.md).
