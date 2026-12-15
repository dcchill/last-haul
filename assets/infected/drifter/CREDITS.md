# Drifter cohort

These are local derivatives of the Last Haul scavenger character kit. [The Blender generator](../../../tools/drifters/build.py) imports the project's [body and rig builder](../../../tools/scavs/build_scavs.py), clothing, headwear, details and painted texture sources. The new work includes body reshaping, head profiles, eyes and jaw, vascular ridges, facial swelling, torn hems, a clipped research badge, skinning adaptations, material masks and distance silhouettes. No external character, motion capture, or newly licensed recording was imported. The previous Runner GLB is separate.

Run Blender 5.3 from the project root.

```
blender --background --factory-startup --python-exit-code 1 --python tools/drifters/build.py
godot --headless --path . --import
```

Keep the names D0 through D7 in both exports. Even and odd meshes are the two builds for each occupation in civilian, industrial, research and military order. They share the same bind pose and bone names. Changing the skeleton requires rechecking animated hitboxes and ragdolls. The near meshes have 5,246, 5,518, 6,434, 6,424, 5,508, 5,688, 6,442 and 6,714 triangles before importer LOD generation. The far export folds the arms and uses a 0.32 decimation ratio with a single vertex-color surface. Each independent character still submits geometry. Mesh sharing does not batch skeletons.

Work jackets have stitched collars, webbing and belt closures, with grime on handled cloth, abraded cuffs, hems and field equipment. The face and job markers must read at approach and contact. Follow the [art bible](../../../Documentation/ArtDirection/LAST_HAUL_ART_BIBLE.md), [Station 07 detail reference](../../../Documentation/Woodlands/station07/README.md) and [review log](../../../Documentation/Drifters/README.md). The current pass needs more natural eyes, wider clothing and face variety and a further lighting review.

Sound uses the existing [cue manifest](../../../data/sfx.json) and the original sources under assets/audio. The three breath and four shriek recordings retain their compatibility keys. Movement uses existing ground recordings. No new music was added.
