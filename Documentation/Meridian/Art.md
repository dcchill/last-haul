# Vektor PC-9 Meridian · visual approval

23 December 2026 · Codex review · [Benchmark](Benchmark.md) · [Matched Godot frames](Phase1/README.md) · [Blender source](PC9.blend) · [Runtime art](../../assets/weapons/meridian/)

## Decision before catalog registration

**Pass for integration, 91.95/100.** I inspected both profiles, perspective, detail, FIELD OS, live first- and third-person poses, chase, Road 31 and the Station 07 interior pairs with the retired Cransh M4. The candidate holds up beside it. The player frames at this stage use the same existing MCX animation pose for both shells. Gameplay and actual equipped alignment still require a separate review.

| Criterion | Score | Weight | Observation |
| --- | ---: | ---: | --- |
| Concept resemblance | 97 | 20% | Open brace, pitched magazine, long dark vent rows, flared grip heel, raised glass and three narrow amber bars match both owner profiles. Depth and rear surfaces were inferred. |
| Geometry and shading | 92 | 20% | The frame has visible thickness, separate cutout walls, seam breaks and contrasting controls. Some very small chamfers lose contrast in direct sun. |
| Material realism | 90 | 20% | Grain on the contact panel, rubbed edges, worn case shoulders and tighter highlights around metal recesses survive the inspection view. The dark side has less value separation in shade. |
| First-person fidelity | 90 | 20% | The low glass, twin fastener heads, ridged catch and rail edge stay legible under the desk lamp. The near stock is simpler than the receiver. |
| Arsenal consistency | 93 | 15% | The shape sits at the existing carbine scale. Vektor marks read in the same hierarchy as the series M and Field 07 graphics. |
| Rendering efficiency | 84 | 5% | Nine visible surfaces, all with LODs. More triangles than Cransh. Warm p95 rose 0.63 ms, within the 16.67 ms target on this machine. |

## Construction and correction log

The two supplied side views defined the contours and contrasting panels. No Meridian mesh was present in the workspace or connected Blender scene. I authored an original, nonfunctional game exterior. The two faces differ around the inspection window, levers, number plate and label direction. The shell has a charcoal liner behind the slotted skin. The broader stock comb and palm contact have a softer edge than the plate lips. The trigger, magazine and top catch have separate animation pivots. The low sight and tip are separate exports. The loose art uses the same sheets.

I used Blender MCP with Blender 5.3.1 to inspect the Checkpoint reference, edit the meshes and materials and check solid, wire and textured views. Local Blender mesh tools, bevels, weighted normals and direct array checks covered the missing scenario helper packages. The projected profile initially inverted the winding. I reversed it before the first export, checked volume and rebaked occlusion. The [first Godot finish](first-pass.webp) looked cloudy. The V also repeated inside the glass frame. I confined the print to the outer cheek, cut broad color and roughness variation, deepened the vent backing and added the visible rear pad and fasteners. I removed empty triangles after beveling and repeated the full comparison with compressed mipmaps.

The source atlas measured 3,014 median texels per scene metre with area-weighted p95 stretch 1.15×. The 4K set shares one UV layout. After the gate, the magazine became a separate module for the inventory and reload systems. The four runtime exports still reference the same sheets. The packed Blender file reopens in material preview with eight editable mesh groups and both backup sights hidden. All three packed images matched the external files byte for byte. Local occlusion comes from hemisphere samples on the combined shell. Channel order is red occlusion, green roughness and blue metallic. Color uses sRGB BPTC. Normal and packed maps use linear S3TC with OpenGL tangent normals. Six opaque surfaces have all three maps. Glass and two indicator surfaces retain dedicated optical materials. The native material path consumes packed AO directly. The original factory assembly had 56,718 triangles with the backup sights hidden, nine tangent-bearing surfaces and nine automatic LOD chains. The [revised grip and stock](Contours/README.md) bring the factory view to 64,590 triangles with the same surface and LOD counts.

## Provenance

Original geometry and textures created for Last Haul from the owner-supplied left and right profiles on 23 December 2026. The V is redrawn from those references. No third-party mesh, image, service output or downloaded texture is included. Local DejaVu Sans and Bold were used to rasterize short inscriptions. [Font notice](DejaVu-LICENSE.txt) from the installed DejaVu package. No font files are shipped. Project-owned M4, Parallax and M45 art served as visual checks only.
