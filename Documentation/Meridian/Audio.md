# Vektor PC-9 Meridian audio

The [Meridian](../../data/armory.json) selects `shot_meridian` through the existing sound key. Listen to [take 3](../../assets/audio/weapons/shot_meridian_3.wav). A short pistol attack sits over a lower carbine report. A quiet pair of metal clicks follows the attack and decays before the next shot. The amber indicators have no added electronic tone.

## Sources and rebuild

All inputs came from the existing [credited audio library](../../assets/audio/CREDITS.md#clip-sources). The project records both source packs as CC0. Still North Media and the freefirearmsfx team supplied the underlying recordings for `shot_pistol_3–5` and `shot_carbine_1–2`. The two clicks use a trimmed section of `mag_in_1`, from zer0_sol's Handgun Reload Sound Effect. The credit table lists the source combination for each take. No new recording, service or download was required.

Run `python tools/audio/build_sfx.py --meridian` with NumPy from the project root to rebuild just these five WAVs, their credits and the [manifest entry](../../data/sfx.json). The [builder](../../tools/audio/build_sfx.py) separates the layers around 490 Hz, slows the lower layer slightly, mixes the clicks, fades the tail and normalizes each take to −1.5 dBFS. Two isolated rebuilds reproduced all seven files byte for byte. Existing cue definitions stayed identical.

The five 0.86 s, 48 kHz, mono PCM16 files total 413,020 bytes. The Godot 4.7.2 import produced 85,595 bytes of compressed sample files. This is disk size. The [sound library](../../scripts/audio/sfx.gd) caches the variants on first use, avoids immediate repeats and plays one voice per shot with −1.5 dB cue gain. The layers add no runtime mixing nodes. No changes to shared bus or listener settings were needed.

## Playback checks

Run `godot --headless --path . --import` and then `LH_SUITES=audio godot --headless --path . res://tests/test_runner.tscn` in an isolated profile. On Linux the [audio tests](../../tests/test_audio.gd) passed 911 checks. The run reported the unavailable Linux latency upscaling extension and the intentional unknown cue warning.

- [Player weapons](../../scripts/player/player_weapons.gd) played one local SFX voice in each camera. Switching weapons, firing empty and reloading empty used the normal raise, dry click, removal, insertion and bolt cues. The [workbench range](../../scripts/gunsmith/view.gd) played a quieter shot.
- A live [scavenger actor](../../scripts/ai/scav/scav_agent.gd) emitted the Meridian cue from its world position. The standard distance limit of 80 game metres and the 6 m reference distance scale with listener hearing. The [distant fight path](../../scripts/ai/scav/scav_director.gd) also resolves the weapon's sound key in source. That event was not triggered in the test.

A separate Godot probe captured the SFX bus after its standard reverb and optional low-pass filter. It replayed take 3 at unity pitch on the 44.1 kHz Dummy driver with default hearing. Each capture lasted about a second. The capture buffer dropped zero frames.

| Listener | Peak dBFS |
|---|---:|
| Local | −3.02 |
| Local with muffling enabled | −9.04 |
| Spatial at 6 m | −9.27 |
| Spatial at 35 m | −29.79 |
| Spatial at 85 m, beyond cutoff | −96.80 |

An offline two-minute dry mix at 420 events per minute with the player's ±5% pitch variation peaked at −2.89 dBFS with zero clipped samples. This excludes other sounds and effects. Physical speakers or headphones, live co-op, sustained raid audio cost and listening under changing map ambience remain unverified.
