# Meridian sight picture and hand placement

[Equipped review](../Phase2/README.md) · [Bench](../Bench/README.md) · [Compatibility fixture](../../../tests/attachment_options.json)

## Corrections seen in the player camera

The [first factory dot](aim-before.png) sat near the bottom of the exposed glass. The rear projector masks the lower part of the lens. Moving the sight marker to the centre of the usable area restored the [normal aim view](../Phase2/aim.webp). The original glass stays transparent on the world and inventory models. Only the player camera applies the aiming shader.

The first contact fit put the right thumb through the grip. Compare the inspection crop [before](thumb-before.png) and [after](thumb-after.png). The correction changes the base of the thumb and keeps the trigger finger independent. I checked the return stroke in the [equipped view](../Phase2/seat.webp). The hands use their own [contact rows](../../../scripts/player/weapon_grips.gd). The existing MCX carry and pouch exchange supply the motion. Other weapons retain their own reload selection.

The finger test still marked the left thumb at every stop on two vertical grips. I lowered the support hand slightly on those two fits using the existing [local offsets](../../../scripts/player/grip_resolver.gd). Retest on all 161 contexts found zero contact flags and zero failures. Maximum measured wrist offset was 0.0004 mm on the camera rig and 0.0009 mm on the body rig. This measures joint targets. Surface contact still needs visual inspection. Both grips were rendered at all 11 stops in idle, aim and body views.

## Selected Godot frames

| Assembly | Placement | Player view |
| --- | --- | --- |
| Factory reflex at closest stop | [Mount](reflex-rear.jpg) | [Aim](aim-rear.jpg) |
| Factory reflex at furthest stop | [Mount](reflex-forward.jpg) | [Aim](aim-forward.jpg) |
| AR-1 Sentinel | [Closest stop](sentinel.jpg) | [Powered](../Phase2/sentinel.webp) |
| AR-2 Spectre | [Furthest stop](spectre.jpg) | [Powered in rain](../Phase2/spectre.webp) |
| Conventional attachments | [6× scope](scope.jpg) · [Bipod](bipod.jpg) | [4× and vertical grip](../Phase2/scope.webp) |
| Revised support hand | [Heretic forward](heretic.jpg) | [Ridged rearward](ridged.jpg) |

All 14 optics were offered at the bench. The 39 distinct compatible parts include dependent risers and magnifiers. The native checks enforce dependencies and prevent unsupported combinations. The factory window accepts a riser. Pair magnifiers with compatible optics such as Sentinel and Spectre.

The 91 default assembly views showed seated mounts and a single visible magazine. The full sweep captured 1,265 assemblies including finish and travel variations with no scale warnings or reported gaps. The aiming sweep gave 760 clear frames including backup irons, alternate positions, paired sights, power modes and zoom. I inspected the 103 default sight pictures and selected extremes. The sweep checks projected position, bounds and the relevant reticles. It cannot rule out every occlusion during movement. The historical review CSV retains its automatic visual hold for combinations without individual sign-off.

## Repeat on a fresh import

Use the project version of Godot, a display for captures and a disposable user-data directory. Each command writes to its own directory outside the project.

```sh
OUT="$(mktemp -d)"
export XDG_DATA_HOME="$OUT/user"
godot --headless --path . res://tools/animation_review/hand_matrix.tscn -- "$OUT/hands" only rifle_meridian geometry
godot --path . res://tools/animation_review/hand_matrix.tscn -- "$OUT/grips" only rifle_meridian from=119 to=140 geometry capture
godot --path . res://tools/weapons/attachments/fit_review.tscn -- "$OUT/fits" --host=rifle_meridian --scale --stops --finishes --capture
LH_ADS_HOST=rifle_meridian LH_ADS_STOPS=all godot --path . res://tools/weapons/attachments/ads_review.tscn -- "$OUT/aim" rifle_meridian studio motion
```

Case numbers follow catalog order. If the catalog changes, match the examples by weapon, attachment and stop in the generated CSVs.
