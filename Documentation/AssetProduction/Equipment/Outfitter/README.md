# Service and compact accessory review

The 15 revised assets use shared 2048 square maps for each of three families. The service set carries warm ochre paint, Hornet has a muted orange stripe and Vektor uses faded yellow on green. Rubber has a finer raised pattern than the harder painted surfaces. Wear follows edges and the original contact masks. Each finish uses mipmaps and VRAM compression. The source nodes and material names match the backups. All 30 icon files were rebaked.

## Visual checks

[Left](detail-left.jpg) | [Right](detail-right.jpg) | [Top](detail-top.jpg) | [Rear](detail-rear.jpg) | [Quarter](detail-quarter.jpg) | [First Person](detail-first_person.jpg) | [Clay](detail-clay.jpg) | [Textured](detail-textured.jpg) | [Wireframe](detail-wireframe.jpg)

[Contour comparison](accessories.png) and [frame measurements](accessories.csv)

The closest framed contour comparisons retained at least 99.19% overlap. The 15 loose meshes fell from 100,438 to 55,706 triangles in total. The smallest overlap between automatic and full detail in the distance sweep was 98.19%. The default assemblies stayed identical. These are individual preview totals and do not describe a single scene.

## Godot captures

The first link shows the earlier alternate, revised alternate and Parallax. The second compares two saved variations with Parallax. At the Station 07 desk the markings are visible on the exposed sides. Several pieces are mostly hidden by the character or outside the camera during movement. Check those in the studio views.

- [rifle_m4_carbine](rifle_m4_carbine.jpg) and [alternate views](rifle_m4_carbine-views.jpg)
- [rifle_m16_service](rifle_m16_service.jpg) and [alternate views](rifle_m16_service-views.jpg)
- [smg_hornet](smg_hornet.jpg) and [alternate views](smg_hornet-views.jpg)
- [smg_vektor_m45](smg_vektor_m45.jpg) and [alternate views](smg_vektor_m45-views.jpg)

## Camera follow-up

The [alternate preview](camera.jpg) crossed the camera during the zoom animation. A first-person fade on that visual group clears the center. [Three restored previews](poses.jpg) show the result. The world model and saved selection remain intact.

The optional HD assembly measured 46,918 triangles with six normal-mapped surfaces and six imported detail levels counted by surface. The [studio view](hd-studio.jpg) shows softer transitions and brighter wood than the default. The [original HD camera](hd.jpg) intersected the mesh. [After the correction](hd-fix.jpg), the first-person player uses the 28,200 triangle default while the HD world mesh remains available. The HD preview used 400 MiB of scene texture memory with both models available. Its short capture averaged 1.97 ms per frame on the RTX 4090. The HD mesh remains experimental. Reproduce the separate world export with the review scene's `--hd` flag and the deployment preview with `hd roundtrip`.

[Equipment report](../README.md)
