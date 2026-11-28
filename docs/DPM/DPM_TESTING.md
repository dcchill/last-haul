# DPM testing

## Automated tests

```text
godot --headless --path . res://tests/test_runner.tscn
```

Set `LH_SUITES=dpm` to run only the DPM suite. It drives a real `Player` through `DPMIntent` on real Jolt collision.

Covered: directional speed, acceleration, stopping distance, turning, ramps, stairs, ceilings, stance changes, jumping, slides, surface differences, all dive directions, vaulting, mantling, climb limits, load, AI sound, the debug overlay, IK, foot planting, balance, center of mass, perspective switching, third-person aim, camera collision, weapon inertia, every injury type, treatment, save and load, and stagger.

## Manual arena

Open and run `scenes/tools/dpm_arena.tscn`. Press H to switch view, F4 for the overlay and Esc to release the mouse.

| Area | Contents |
| --- | --- |
| Row 1 (z = 0) | Flat ground, 0.9 m and 1.2 m barriers, 1.7 m platform, 3.2 m wall, blocked ledge, 1.3 m and 0.85 m ceilings |
| Row 2 (z = 30) | 25° ramp, 40° ramp, stairs, corridor, doorway, rubble, elevated platforms with a gap |
| Row 3 (z = 60) | One lane per surface material |

The overlay draws velocity in green, acceleration in red, ground normal in blue, climb route in yellow, center of mass in magenta, foot placement in cyan and the capsule in white.

## Playtest checklist

- Do starts, stops and hard turns feel weighty without feeling slow?
- Is slide length satisfying on concrete, and clearly different on wet metal and mud?
- Does a dive into prone read clearly in first person?
- Do vaults trigger when expected, and never when you meant to jump?
- Is the small dip on stairs noticeable?
- Does the third-person gait read as walking and running at full speed?
- Is a limp clear, and are injuries too punishing?
- Does the chase camera stay comfortable in tight interiors?
- Do the survivor's clothes hold up in slides, dives and prone?
- Do the boots look right when you look down in first person?
