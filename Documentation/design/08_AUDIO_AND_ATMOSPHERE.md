# Audio and Atmosphere

**Status:** Sound identity and gameplay relevance are **DECIDED**. Detailed mix, cue library, music composition and platform limits are **UNDECIDED**.

## Sound identity

Use an intimate, grounded and tension-led soundscape. The player needs enough quiet to notice meaningful changes. Avoid constant music, undifferentiated loudness and effects that hide important cues.

| Source | Direction |
|---|---|
| Weapons | Heavy, mechanically convincing and individually recognizable; handling and distance affect sound |
| Footsteps | Surface-specific and useful for estimating movement and direction |
| Infected | Distinctive sounds that signal species, state, distance and behavior where plausible |
| Environment | Wind, machinery, electrical faults, distant activity and hazards establish place and may attract threats |
| UI | Subtle mechanical/electronic feedback with clear success, failure and warning states |
| Music | Sparse, atmospheric and tension-driven; leave room for world information |

## Gameplay sound

Gunfire, machinery, movement, impacts and environmental disturbances can affect AI behavior. The response depends on source, intensity, propagation and actor senses. Communicate consequences through world reactions rather than a hidden universal “noise meter.” Avoid every sound attracting every creature regardless of distance or environment.

Sound cues should be learnable and distinguish information types. Spatial audio and occlusion can support threat awareness, but provide visual or accessibility alternatives for critical information. Exact hearing simulation and accessibility settings are **UNDECIDED**.

## Atmosphere and effects

Audio and visuals should reinforce location, weather, architecture and biological condition. Wind and machinery vary by space and distance. Weather and localized sources explain dust, smoke, steam or biological particles. Sound should remain coherent when source audio is occluded; avoid a cue that implies a threat is visible when it is behind several structures.

## Map ambience

After the loading overlay clears, the raid checks the player's area once per second and crossfades when its ambience changes; it fades out when the raid exits. Woodlands uses the terrain forest mask to shift between wind through trees in dense canopy and birds in open meadow. Everglades uses the existing districts: machinery at the depot, wind along the coast, and birds in the swamp. Rain overrides the outdoor choice. Whiteout and Badlands use open-field wind, while frozen maps remain unchanged. Dynamic-ambience maps skip the shared legacy wind and drone beds and generated flood-water drip loops so they cannot compete with the selected track.

## Production guidance

Set loudness, dynamic range, bus routing, distance curves and mix priorities from representative combat and exploration scenes. Protect cues for player damage, close threats, interaction completion and extraction. Music should yield when it masks these cues. Record implementation limits and source licensing with audio assets.
