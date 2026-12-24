# Wildlife models and skeletal motion

Grab3D released the mesh, skin, embedded maps and five animation takes for each rig under [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). [Grab3D's licence](https://grab3d.com/license/) allows commercial game distribution, modification and redistribution with no attribution requirement. Each downloaded GLB identifies Grab3D, CC0-1.0 and a creation date of 14 December 2026 in the armature metadata. Files and terms checked 23 December 2026.

Grab3D [describes an AI-assisted process](https://grab3d.com/how-we-make-models/) with generated reference images, Meshy drafts and cleanup in Blender. The publisher supplies the finished assets. Its individual prompts, reference images and generator versions were unavailable for inspection.

| Game file | Creator page | Unmodified rigged download |
| --- | --- | --- |
| [boar.glb](boar.glb) | [Grab3D wild boar](https://grab3d.com/models/animals/wild-boar/) | [wild-boar-rigged.glb](https://grab3d.com/dl/wild-boar-rigged/wild-boar-rigged.glb) |
| [deer.glb](deer.glb) | [Grab3D red deer stag](https://grab3d.com/models/animals/red-deer-stag/) | [red-deer-stag-rigged.glb](https://grab3d.com/dl/red-deer-stag-rigged/red-deer-stag-rigged.glb) |
| [dog.glb](dog.glb) | [Grab3D Labrador retriever](https://grab3d.com/models/animals/labrador-retriever/) | [labrador-retriever-rigged.glb](https://grab3d.com/dl/labrador-retriever-rigged/labrador-retriever-rigged.glb) |
| [wolf.glb](wolf.glb) | [Grab3D Arctic wolf](https://grab3d.com/models/animals/arctic-wolf/) | [arctic-wolf-rigged.glb](https://grab3d.com/dl/arctic-wolf-rigged/arctic-wolf-rigged.glb) |

### Source checksums

The external staging directory for this pass was `/tmp/haul-wildlife-sources`. It may be cleared between sessions. To reproduce, save the linked originals at the relative paths below in an external cache and verify their SHA-256 values before conversion.

```text
afd07f660672f333a4524c9dd006f2af6ed4ccfdb3ae4c88aa0f3874bacd4df7  wild-boar/wild-boar-rigged.glb
38e6ab533258c65d242ac473cdf35a0f52c3b01a761de4b8ac61cf061c128231  red-deer-stag/red-deer-stag-rigged.glb
730b08f874cac9703312a170268041507d1af570407efe570833070cb3d4f1d9  labrador-retriever/labrador-retriever-rigged.glb
9956246f1d81138837ebefcc9fc6a0c183ed184e7a2f5f678b844fa7c14298c1  arctic-wolf/arctic-wolf-rigged.glb
```

Last Haul adapts the meshes, antler silhouette, skinning, clip timing and foot contacts. The game applies its own coat treatment and alters posture by exposure stage. See the [source evaluation and reproduction steps](../../Documentation/Wildlife/Sourcing.md), [Freesound recording credits](../audio/CREDITS.md#wildlife-recordings) and [acquisition catalog](../../Documentation/AssetProduction/ASSET_ACQUISITION_CATALOG.xlsx).
