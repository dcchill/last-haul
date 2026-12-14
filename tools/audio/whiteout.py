"""Whiteout extension for build_sfx.py. Rebuild with --whiteout <source_dir>.
The source directory contains the credited Ogg and WAV files plus the
extracted dry and wet FLAC recordings. Needs numpy, scipy and soundfile.
"""
from pathlib import Path
import json

HEADING = "## Whiteout recordings"
CREDITS = """## Whiteout recordings

- [Time Voice Pack](https://opengameart.org/content/time-voice-pack) by RiddlesYouThis, [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/). Excerpts rearranged into station announcements, equalised and given a short echo.
- [4 dry snow steps](https://opengameart.org/content/4-dry-snow-steps) and [9 wet snow steps](https://opengameart.org/content/9-wet-snow-steps) by Iwan “qubodup” Gabovitch, CC0.
- [Glass Break](https://opengameart.org/content/glass-break) by Till Behrend, submitted by TinyWorlds, CC0.

The Whiteout build converts these recordings to mono, trims silence, normalizes levels and resamples to 22.05 kHz.

| Clip | Original recording | Licence |
|---|---|---|
"""

def read_existing(audio, manifest):
    page = Path(audio, "CREDITS.md").read_text(encoding="utf8")
    tail = "\n" + HEADING + page.split(HEADING)[1] if HEADING in page else ""
    bank = json.loads(Path(manifest).read_text(encoding="utf8"))
    return tail, {k: v for k, v in bank.items() if k.startswith("wo_")}

def build(source, audio, manifest):
    import numpy as np
    import soundfile as sf
    from scipy.signal import butter, resample_poly, sosfilt
    src, out = Path(source), Path(audio, "whiteout")
    out.mkdir(exist_ok=True)
    bank = json.loads(Path(manifest).read_text(encoding="utf8"))
    credits = Path(audio, "CREDITS.md")
    lines = credits.read_text(encoding="utf8").split(HEADING)[0].rstrip()+"\n\n"+CREDITS
    def sample(name, start=0, end=None):
        x, sr = sf.read(src/name, always_2d=True)
        x = x[int(start*sr):int(end*sr) if end else None].mean(axis=1)
        x = resample_poly(x, 22050, sr)
        x -= x.mean()
        x[:64] *= np.linspace(0, 1, 64)
        x[-224:] *= np.linspace(1, 0, 224)
        return x/np.max(np.abs(x))

    def export(cue, files, gain, pa=False):
        nonlocal lines
        paths = []
        for idx, (original, x) in enumerate(files):
            if pa:
                x = sosfilt(butter(3, [365, 4200], fs=22050, btype="band", output="sos"), x)
                x = np.convolve(x, np.r_[1., np.zeros(1480), .18, np.zeros(1780), .09])
            name = f"{cue}_{idx+1}.wav"
            sf.write(out/name, x*.88/np.max(np.abs(x)), 22050, subtype="PCM_16")
            paths.append("res://assets/audio/whiteout/"+name)
            lines += f"| whiteout/{name} | {original} | {'CC BY 3.0' if pa else 'CC0'} |\n"
        bank[cue] = dict(files=paths, gain_db=gain, loop=False)

    for texture in ("wet", "dry"):
        files = sorted(src.glob("snow_step_"+texture+"-*.flac"))
        assert len(files) >= 4
        export("wo_step_"+texture, [(f.name, sample(f.name)) for f in files[:4]], -3)
    export("wo_glass", [("glass_breaking.wav",sample("glass_breaking.wav"))], -3)
    words, values, units = "announcements.ogg", "secondsandminutes.ogg", "granularity.ogg"
    evac = sample(words,5.27,7.19)
    emergency, lockdown = sample(words,9.44,10.62), sample(words,11.04,12.06)
    for cue, message in (("evacuate",evac),("lockdown",np.r_[emergency,lockdown]),("urgent",np.r_[emergency,evac])):
        export("wo_pa_"+cue, [(words, message)], -4, True)
    for key, a,b in [(40,17.30,18.25),(30,15.62,16.68),(20,14.13,15.08),(10,12.78,13.61),(5,5.77,6.54),("last",15.62,16.68)]:
        unit = sample(units,.19,1.13) if key=="last" else sample(units,1.62,2.61)
        message = np.r_[sample(values,a,b),unit,np.zeros(4530),evac]
        export("wo_pa_"+str(key), [(values+" + "+units+" + "+words, message)], -4, True)
    Path(manifest).write_text(json.dumps(bank,indent=2)+"\n", encoding="utf8", newline="\n")
    credits.write_text(lines,encoding="utf8",newline="\n")
    print("Whiteout audio",len(list(out.glob("*.wav"))),"recordings")
