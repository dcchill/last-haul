"""Rebuild short animal calls from public CC0 recordings with --wildlife <dir>.

Stage the HQ MP3 previews listed in assets/audio/CREDITS.md outside the project.
Use the original preview filenames. No request or download runs during a build.
"""
from hashlib import sha256
import json
from pathlib import Path
import subprocess

import numpy as np

HEADING = "## Wildlife recordings"
SR = 32000

# Freesound public preview, author and checked source hash (23 December 2026).
SOURCES = {
    "snort": ("816601_1050391", "kvgarlic", "3601b4b7e1127849c8d4d2ac1229aa7161292b06afcb370919d0a60e79625c50"),
    "bark": ("737885_13973196", "Vrymaa", "8670d05cb90c54a3fa7f02d7ebbbe96c5e7167278651bae580ceecbe8df56456"),
    "whine": ("530604_1621161", "_natiKatz", "0025083c7ad5c2788e60dc38562124d351d4cc741af17f7642ed7ea8a1298b9d"),
    "pant": ("181767_3153523", "keweldog", "dbcfeb9ca144e70e089041cb2af21d4faf0a3b06ea3f1d8ae2c666291e930e6c"),
    "grunt": ("620078_13582756", "wwstudioswastaken", "c879ad6a36bf75ebc6fca0d2289c7c11588a014648765df5b91c06a81a62aa16"),
    "squeal": ("260640_2362629", "TheAcidRomance", "db777879e136105d26309f110297931d022a564f7b098d26683907fe019ec2a2"),
    "breath": ("233186_4056007", "JarredGibb", "2c079f0e9e96dcd4016e330f98c11793acd4332e885969895eaa00e8326eccab"),
    "growl": ("434049_181941", "klangfabrik", "b9ee51d21d6b2b964ffdb409f9c83b2d57837b2103c6c18a71c51938be691d8e"),
    "yip": ("158780_229952", "Paresh", "29aaeaeca02d40d98905805fa52995a0d03273a7c77418c245687bf525dfe9e8"),
    "howl": ("500646_339183", "betchkal", "e2d2eb3f8d16d2b34b8beb8a66ca14bdd5cde9c4fa039d0924578346fddd0c19"),
}

# Cue, gain in dB, recording, [in, out] in seconds, filter chain.
# The warning snorts in kvgarlic's field recording occur between louder birds.
CUTS = [
    ("deer", -6, "snort", [(40.68, 41.16), (44.14, 44.68)], "highpass=f=600,lowpass=f=6000"),
    ("deer_distress", -5, "snort", [(51.38, 51.99)], "highpass=f=700,lowpass=f=6800"),
    ("deer_breath", -14, "snort", [(44.15, 44.57)], "lowpass=f=2900,asetrate=28800"),
    ("dog", -5, "bark", [(.16, .89), (1.51, 2.92)], "highpass=f=95"),
    ("dog_distress", -6, "whine", [(.04, 1.94), (2.32, 3.75)], "highpass=f=140"),
    ("dog_breath", -14, "pant", [(2.45, 3.78), (6, 7.31)], "highpass=f=150"),
    ("boar", -5, "grunt", [(1.37, 2.37), (5.68, 6.74)], "lowpass=f=4400"),
    ("boar_distress", -6, "squeal", [(8.21, 8.9), (10.28, 10.83)], "lowpass=f=7000,asetrate=29200"),
    ("boar_breath", -12, "breath", [(1.2, 1.65), (2.52, 2.98)], "highpass=f=105"),
    ("wolf", -5, "growl", [(1.78, 2.68), (5.5, 6.82)], "lowpass=f=5400,asetrate=29200"),
    ("wolf_distress", -6, "yip", [(17.08, 18.46)], "highpass=f=150"),
    ("wolf_breath", -13, "pant", [(10.1, 11.44), (14, 15.24)], "lowpass=f=4200,asetrate=27600"),
    ("wolf_howl", -7, "howl", [(40.36, 48.42)], "highpass=f=150,atempo=1.65"),
]


def read_existing(audio, manifest):
    page = Path(audio, "CREDITS.md").read_text(encoding="utf8")
    section = page.partition(HEADING)[2].split("\n## ")[0].rstrip()
    bank = json.loads(Path(manifest).read_text(encoding="utf8"))
    return ("\n"+HEADING+section+"\n" if section else ""), {
        k: v for k, v in bank.items() if k.startswith("wild_")
    }


def render(src, out, start, end, filters):
    base = ["ffmpeg", "-nostdin", "-v", "error"]
    raw = subprocess.check_output(base + [
        "-i", str(src), "-af", f"atrim={start}:{end},asetpts=PTS-STARTPTS,aresample={SR},{filters}",
        "-ar", str(SR), "-ac", "1", "-f", "f32le", "-"
    ])
    x = np.frombuffer(raw, "<f4").copy()
    if len(x) < SR // 5 or not np.isfinite(x).all() or not np.any(x):
        raise ValueError(f"Bad cut in {src} at {start}")
    x -= x.mean()
    fade = min(len(x) // 4, SR // 10)
    x[:640] *= np.linspace(0, 1, 640)
    x[-fade:] *= np.linspace(1, 0, fade)
    # Tame the brief peaks on grunts so their quieter attack stays audible.
    if np.max(np.abs(x)) > 8 * np.sqrt(np.mean(x*x)):
        x = np.tanh(x / (6 * np.sqrt(np.mean(x*x))))
    x *= 0.75 / np.max(np.abs(x))
    subprocess.run(base + [
        "-f", "f32le", "-ar", str(SR), "-ac", "1", "-i", "-",
        "-c:a", "libvorbis", "-q:a", "5", "-fflags", "+bitexact", "-y", str(out)
    ], input=x.tobytes(), check=True)


def build(source, audio, manifest):
    out = Path(audio, "wildlife")
    bank = json.loads(Path(manifest).read_text(encoding="utf8"))
    credits = Path(audio, "CREDITS.md")
    previous, _ = read_existing(audio, manifest)
    page = credits.read_text(encoding="utf8")
    if previous:
        page = page.replace(previous, "", 1)
    before, heading, after = page.partition("## Whiteout recordings")
    for key, _, digest in SOURCES.values():
        path = Path(source, key + "-hq.mp3")
        if sha256(path.read_bytes()).hexdigest() != digest:
            raise ValueError(f"Recording changed, check licence and cut times for {path}")
    out.mkdir(exist_ok=True)
    lines = [HEADING, "",
             "The creators below released these Freesound recordings under "
             "[CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). "
             "Checked and retrieved 23 December 2026. No attribution required.", "",
             "For the boar, the source is domestic pig. The wolf uses a dog for the close growl "
             "and pant, with wolf recordings for the howl and yip. Deer exertion uses a shortened "
             "alarm snort. The wildlife builder trims, filters, level matches and fades the public HQ "
             "previews into mono 32 kHz Vorbis one-shots. Some cuts have speed or pitch adjustments.", "",
             "| Clip | Freesound author and page | Source | Seconds |", "|---|---|---|---|"]
    for name, gain, src, ranges, filters in CUTS:
        key, author, _ = SOURCES[src]
        num = key.split("_")[0]
        filename = key + "-hq.mp3"
        url = f"https://freesound.org/people/{author}/sounds/{num}/"
        preview = f"https://cdn.freesound.org/previews/{int(num)//1000}/{filename}"
        cue = "wild_" + name
        files = []
        for index, (start, end) in enumerate(ranges, 1):
            clip = f"{cue}_{index}.ogg"
            render(Path(source, filename), out / clip, start, end, filters)
            files.append("res://assets/audio/wildlife/" + clip)
            lines.append(f"| wildlife/{clip} | [{author}]({url}) | [{filename}]({preview}) | {start}–{end} |")
        bank[cue] = dict(files=files, gain_db=gain, loop=False)
    Path(manifest).write_text(json.dumps(bank, indent=2)+"\n", encoding="utf8", newline="\n")
    text = before.rstrip() + "\n\n" + "\n".join(lines) + "\n\n" + heading + after
    credits.write_text(text.rstrip()+"\n", encoding="utf8", newline="\n")
