# Field recordings

The [evidence catalogue](../../../data/lore/evidence.json) is the track manifest. Every radio ID corresponds to one mono Vorbis file here. The source, transcript, date, location, current or archived status, and relationship to other copies are in that row. The 18 active recordings and three in frozen Terminal were rendered locally. No voice actors, cloned voices, sampled broadcasts or third-party sound libraries were used.

## Source and rights

The dialogue and nonverbal sound design were authored for Last Haul. The closing words of the Last Transmission come from the project's [canon](../../../Documentation/Lore/Last_Haul_Quarantine_War_Canon.md). The voices are synthetic English speech from Microsoft David Desktop and Microsoft Zira Desktop through the installed Windows System.Speech service, following the project's [existing offline process](../../../tools/audio/field_voice.ps1). Only the resulting recordings are included. Microsoft supplies the proprietary system voices. This project does not distribute the voice software or a licence to it. Commercial distribution clearance for the rendered speech has not been independently verified. Review it before publication or replace the takes with cleared performances.

The [voice build](../../../tools/lore/voice.ps1) lists the Zira IDs. David covers the others, including national command. A voice shared by two roles does not imply a shared character. The [mix](../../../tools/lore/mix.py) supplies original deterministic receiver noise, soft limiting, a band-limited radio response and a brief chair scrape at the head of the Last Transmission, as described by the witnesses. Local broadcasts keep more high frequencies than historical recordings. There is no online dependency or runtime speech synthesis.

## Rebuild

From the repository root on a machine with the two voices, NumPy, SciPy and SoundFile installed, run the following commands. The first step replaces the temporary stems in `.tmp/lore_voice`. To use recorded performances, supply your own mono WAV files there with matching IDs and skip that step.

```powershell
.\tools\lore\voice.ps1
python tools/lore/mix.py
.\Godot_v4.7.2-stable_win64_console.exe --headless --path . --import
```

The mixer decodes the outputs again and checks sample rate, peak and RMS. Preserve each Godot import sidecar. Confirm the whole line against its transcript in FIELD OS, test world playback at the source and at the edge of earshot, then exercise the radio volume and subtitle controls. Recheck the permissions for replacement sources and update this manifest.
