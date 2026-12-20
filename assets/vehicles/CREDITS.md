# Vehicle assets

| Asset | Source | Licence |
|---|---|---|
| `jltv/jltv.glb` | [JLTV](https://sketchfab.com/3d-models/jltv-429bf4a57386462db28781d910511e40) by ALI1388 | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |
| `mh6/mh6.glb` | [MH-6 Little Bird Helicopter](https://sketchfab.com/3d-models/mh-6-little-bird-helicopter-be9854fc20404cd8b8c9ab299618efc1) by ALI1388 | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/) |
| `suv/suv.glb` | Original geometry built by `tools/vehicles/suv/suv.py` | Project-owned |

The JLTV and MH-6 were supplied as untextured static meshes. Both were scaled, simplified, split into moving parts and fitted with [project PBR materials](../materials/CREDITS.md). The JLTV adds window glass, weathered texture maps and working instruments and service parts from the original SUV. The MH-6 adds hinged glazed doors, instrument marks, a distant mesh, rotor discs and removable transport benches with lap belts and foot rails. It uses the Kestrel's runtime materials for paint, wear and damage. The vehicle definitions retain the original save identifiers, `suv_utility` and `kestrel`.

The retired SUV's silhouette follows listing pictures of a commercial low-poly Jeep Cherokee
model. No geometry or texture from that product is used, and it carries no brand
lettering. The seven-slot grille is a recognisable Jeep design; change it before any
public release if that matters.
