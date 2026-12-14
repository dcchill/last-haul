# Geometry and collision

Apply the [art bible](LAST_HAUL_ART_BIBLE.md) at the nearest expected view and at the most common play distance. [Station 07](../Woodlands/after/approach.jpg) shows the scale of a walkable entrance, frame, foundation and practical light.

## Geometry budgets

Set a budget from screen coverage, viewing distance, instance count, deformation, shadow passes, overdraw and measured frame cost. Record actual triangles, slots and LODs for each important family. Keep technical limits enforced by the chosen generator or import path. There is no universal class ceiling or minimum triangle count. Preserve an asset's defining shape before reducing cost.

| Use | Spend geometry on | Move to materials or simplify first |
|---|---|---|
| Handled item or equipment | Profile, cutouts, contact edges and visible joins | Fine engraving, stitching and surface wear |
| Character or infected | Anatomy, articulation, layers and distinctive silhouette | Repeated fasteners and unseen inner faces |
| Building | Depth at thresholds, roof edges, structure and utilities | Repetitive trim and recessed fine detail |
| Vegetation | Trunk taper, branch angle, irregular crowns, curved fronds | Needle detail and distant branches using tested cutouts |
| Repeated background object | Outline and major light breaks | Hidden internals, minor parts and distant shadows |

## Construction

* Work in metres. Check against the player capsule and a 1.8 m reference. Keep local floors distinct from surveyed terrain elevation. Apply transforms at export. Preserve negative space and real wall thickness.
* Use continuous shading on round forms, split normals at real edges and choose bevels from the way light catches the part. Inspect curves up close and across LODs. Avoid accidental faceting, seams, coplanar overlap, floating pieces and needless subdivisions.
* Preserve existing pivots, sockets, rigs, surface names, public keys and attachment transforms. Use snake_case. The usual prop origin is floor center facing +Z. Wall props use the lower back edge. Follow the consuming system when its conventions differ.
* Test lower detail in motion. Choose automatic mesh LOD, hand-authored substitutes, impostors or visibility distances per family. Preserve the outline, ground contact and lighting across transitions. Use spatial MultiMeshes for repeated plants and batch static pieces by finish where practical.

## Collision and traversal

Match visible solids using simple boxes or convex shapes where practical. Keep surface tags and physical metadata, door clearance, cover, interaction reach and navigation. Use the same deterministic placement for visible trunks and their collision. Keep small ground cover decorative where appropriate. Verify slopes, doorways, steps and changes across streamed tile boundaries with the real player. Run affected navigation and interaction checks after footprint changes.

[Earlier kit measurements and conventions](GEOMETRY_STANDARDS_LEGACY.md) remain available for maintaining existing exports.
