# Borealis circulation and shell review

[Floor register](Floors.html) · [Site atlas](Atlas.html) · [Schedule](Schedule.md) · [Production ledger](README.md)

## Authority and construction

Start with [plan.py](../../tools/maps/whiteout/plan.py) for locations and floor elevations. A building's +Z is the principal approach. Its footprint is the outer face of the envelope. The lower deck is 120 mm above the civil pad, supported on a 260 mm slab. Upper decks are dimensioned from finished floor to finished floor. [Rooms](../../tools/maps/whiteout/rooms.py) groups each functional wing, ordered left to right. [The plan compiler](../../tools/maps/whiteout/floors.py) allocates the frontages, openings, landings and slab voids. Run `python tools/maps/whiteout/floors.py` from the repository root after changing a schedule. It writes the building scenes, plan data and offline floor register. The register opens directly in a browser. Select a diagram number or directory entry for room dimensions. The URL fragment saves the building and level.

The [structural assembler](../../scripts/world/whiteout/structure.gd) uses the same geometry for solids and drawn surfaces except for simplified sloping stair collision, window trim and guardrails. Primary circulation follows the entrance axis. A01 and the research buildings have return galleries on the ends of the double-loaded corridors. D01, G01 and H01 keep full equipment aisles between the service wings. D01 and H01 have open machinery decks with perimeter access above. The D01 floor-to-roof height is 14 m. Establish the two vertical routes independently before fitting equipment.

The measurement includes circulation space inside finished exterior walls. It subtracts partition footprints (excluding clear openings), plant voids and stair openings, with a conservative double count at a few wall junctions. It excludes roof, outdoor works, bridges, approaches and sloping stair area. Tables and machines remain to be placed. Final navigable clearance must be measured separately.

## Surface connections

The bridge between C01 and C02 joins the inner bypasses on the second floor. It rises 2 m over 27.5 m. An insulated orange pair runs above the road between D01 and the D02 cooling banks. The [graded walk](Footways.md) leaves Plant Road south of the pipe supports and descends to the raised cooling yard. The dam road serves the H03 switchyard and H04 tank farm. H01 faces the headworks. B02 occupies the high exposed shoulder above B01. Its three dishes, framing and relay masts break the skyline. All four open compounds have physical bases.

## Executed checks

- After vegetation, the first dense navigation bake stalled during synchronization with 549,618 polygons. Whiteout now uses the matching edges of adjacent 120 m tiles and watershed partitioning. Wait for every region and check all 20 insertion points. The next map QA started in 13.024 s with 389,211 polygons and returned paths for all 60 insertion and standard exit combinations. Godot also logged edge merge warnings. The QA result reports only the tool's own checks.
- Initial surface layout, 32 buildings and 512 rooms. The shared QA script started in 16.797 s with 398,857 polygons. No navigation, approach or geometry errors. Twenty buildings triggered the repeated-dimensions warning. This was before functional frontage weights, secondary suite doors and the link bridge. Chrome selected all 512 entries across 52 floor drawings.
- Updated surface layout, 514 rooms and 47,916.7 m² of horizontal deck before underground cuts. The first 3,263-point capsule check exposed 40 seam failures. The bridge at first ran beyond its opening. Aligning it to the actual rotated width and overlapping collision at the flights and landings resolved those failures. The revised run passed 3,331 checks across 598 openings, 66 stair flights and 514 room centres. The capsule uses the player's 0.32 m radius and 1.75 m standing height. The checks sample clearance and floor contact. They do not simulate player input. The same run passed 1,004 terrain probes and 1,204 off-boundary rays.

```powershell
& .\Godot_v4.7.2-stable_win64_console.exe --headless --path . res://tools/maps/whiteout/review.tscn -- "$env:TEMP/whiteout-access" access
```

## Underground and egress

The second surface QA reached all 514 rooms after the bridge and circulation changes. Launch took 13.079 s with 399,881 polygons. D01 and H05 retained dimension warnings. The engine separately reported ten pairs of navigation edge merge errors. Repeat the full QA with furnished geometry.

[Station schedules and landings](../../tools/maps/whiteout/sublevels.py) add a 39 × 46 m joint grid under the occupied shoulder. Its north transfer rises to E02. Its southern return plant rises to D01. Stairs at both ends serve B1 at 72.12 m, B2 at 64.12 m and B3 at 56.12 m. Both use intermediate landings. Close the lift and the entire stair itinerary remains available. B1 also includes the higher A01 basement and A03 shelter, accessed from both executive stairs. The C02 restricted receiving annex forms a separate upper B2 sector with two stairs. These satellite suites connect to the main levels via the surface routes only.

| Horizontal deck | Area m² | Underground share |
|---|---:|---:|
| Surface, after penetrations | 47,788.5 | |
| B1 infrastructure | 16,590.8 | 34.7% |
| B2 research | 19,234.5 | 40.3% |
| B3 computing | 11,941.7 | 25.0% |
| Total buried | 47,767.0 | 100% |

The two areas differ by 21.5 m² using the same net measure. The [register](Floors.html) includes all 60 enclosed sections, 80 levels and 857 named rooms. Sector solids remain available to the pathfinder. The powered freight lift keeps its landing scenery ready during deployment. Other underground shells stream on approach. Visibility follows the camera independently of the car.

The first automated walk entered B3, then aimed through a wall at the middle of a double-loaded wing. The revised route follows the gallery. Godot's DPM player walked 615.85 m in 11,891 ticks at 60 Hz, from (21.5, 88.15, 184) in the snow to D01, B1, B2, B3, both circulation branches at the Gamma station, the north stairs and daylight beyond E02. One test setup relocation at the start. Neutral climate, no lift, no furnishings or encounter pressure.

The first mesh missed stacked landings. The revised bake uses monotone partitioning on shaft tiles. Local walk links run along first flights and across intermediate landings. The follow-up raid baked 412,786 polygons in 19,142 ms under concurrent host load. All 100 regions had navigation. The [traversal test](../../tools/maps/whiteout/traverse.gd) passed 106 shaft segments and 886 local and inter-level route checks. A standalone run also passed 5,797 physical clearance checks with 124 flights and 1,006 openings. Retest after moving barriers or equipment. Both terrain and routes are distinct from final art acceptance.

```powershell
& .\Godot_v4.7.2-stable_win64_console.exe --headless --fixed-fps 60 --path . res://tools/maps/whiteout/review.tscn -- "$env:TEMP/whiteout-cross" live shafts walk routes access
```

## Revision 14

The furnished H05 plan placed the upper corridor 1.72 m away from the lower one. The slab covered the return flight. Seven capsule samples touched concrete and four routes ended one floor low. Both decks now use the same 0.88 m offset. A rail closes the exposed edge above the outbound flight. The [floor generator](../../tools/maps/whiteout/floors.py) updates the scene, game plan and floor register together. The [schedule test](../../tests/test_whiteout.gd) checks the head and turn of each return flight against the slab above.

See the [lift and H05 review](Performance.md) for the new captures, player walks, tile queries and remaining engine warnings. Running on stairs, roof access and sustained AI traffic through the stairwells still need broader testing.
