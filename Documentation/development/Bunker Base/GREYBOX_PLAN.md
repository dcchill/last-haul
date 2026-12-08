# Bunker greybox implementation contract

The supplied `bunker_floor_1.png` and `bunker_floor_2.png` govern adjacency and
room order. North is -Z, east is +X, metres; the northwest wall centre is (0, 0).
This is a standalone development scene, not a deployable extraction zone.

## Approved interpretation before implementation

- Main wall centrelines: X 0–32, Z 0–44. Wings X 0–8 and 24–32; hall X 8–24.
- Ground floor Y 0, upper walking surface Y 4, roof underside Y 8.
- West ground bays: materials Z 0–4; taped off 4–8; arms 8–16;
  stairs 16–24; random goods 24–29; food 29–34; gunsmith 34–44.
- East ground bays: food Z 0–8; apparel/armor 8–16; access 16–24;
  medical 24–44. The 6 m wide access corridor extends east to X 40.
- Upper west: reserved Z 0–4 and 4–8; locked 8–12; reserved 12–16;
  stairs 16–24; quarters levels 1–4 at 24–29, 29–34, 34–39, 39–44.
- Upper east: reserved Z 0–4, 4–8, 8–12; locked 12–16;
  no room opposite the stairs; reserved 24–29; locked 29–34;
  reserved 34–39; locked 39–44.
- Three metre balcony ring inside the hall; central opening X 11–21, Z 3–41.
  The east side remains connected across the interruption in the drawing.
- Returning steel stairs occupy the existing 8 × 8 m west stair bay.
- Red rooms, named locked rooms and the taped-off room are blocked by solid
  placeholders. All four quarters connect internally through open future doors.
  Only the starting section has a balcony entrance; expansions form one private suite.

## Scene and implementation

The baked, editable bunker scene contains Structure, Floors, TradingHall,
Shops, Stairs, Balcony, PersonalQuarters, ReservedRooms, Lighting and Markers.
The one-off bunker generator uses the existing Arch catalog, layout, assembly
and builder; no shared framework or material changes. Its output uses local,
untextured greybox materials. Placeholders are boxes, labels and markers.
The separate walkthrough scene instantiates the actual Player and uses an
isolated disposable save. No raid, hub, economy, AI or construction integration.

## Approved deviations and boundaries

The owner chose 44 m length instead of approximately 40 m, stretching the four
southern bays to 5 m for approximately 160 m² gross quarters. The balcony's
east interruption is bridged for a continuous loop. The reference's unlabelled
red rooms are sealed reserved rooms. Open quarters expansion doorways are for
architectural validation, not an implemented unlocking system.

Minor clearance changes may be measured and recorded; further significant
layout changes require approval. Existing uncommitted work and all other maps
remain untouched. Detailed art and all proposed bunker gameplay are excluded.

## Validation and evidence

Check room counts, ordering, markers, dimensions and locked collision. Walk the
real Player through every shop and quarters section, ascend/descend stairs and
circle the balcony both ways without teleporting between route checkpoints.
Rendered runs supplement headless physics checks. Capture two top views and
first-person hall, balcony, stair, shop, quarters and entrance views. Record
measured clearances, discrepancies, corrections, test commands and limitations
in GREYBOX_VALIDATION.md. No unperformed visual/manual check is a pass.
