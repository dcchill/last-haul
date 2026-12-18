"""Rebuild short, non-looping mono receiver takes from voice.ps1 stems."""
import json
import sys
import zlib
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy import signal

DEST = Path("assets/lore/radio")
STEMS = Path(".tmp/lore_voice")


def chair_drag(rate, rng):
    """Short stick-slip across a hard floor. Both copies share this sound."""
    time = np.arange(round(rate * .67)) / rate
    friction = signal.sosfilt(signal.butter(2, [145, 1650], fs=rate, btype="bandpass",
                                           output="sos"), rng.normal(size=len(time)))
    grain = 1 + .35 * np.sin(2 * np.pi * (25 * time + 32 * time**2))
    tone = signal.chirp(time, 580, .52, 225, method="quadratic")
    drag = np.exp(-((time - .25) / .15) ** 4) * grain * (.12 * friction + .031 * tone)
    return drag + .20 * friction * np.exp(-((time - .47) / .016) ** 2)


def mix(row):
    key = row["id"]
    rng = np.random.default_rng(zlib.crc32(key.encode()))
    raw, rate = sf.read(STEMS / (key + ".wav"))
    edges = np.flatnonzero(abs(raw) > 0.002)
    raw = raw[max(0, edges[0] - rate // 14):edges[-1] + rate // 10]
    old = row["mode"] == "archive"
    last = key == "qw_last"
    band = [310, 3400] if last else ([245, 4300] if old else [185, 5200])
    filters = signal.butter(3, band, fs=rate, btype="bandpass", output="sos")
    vocal = signal.sosfilt(filters, raw)
    # Soft limiting retains the consonants over a narrow receiver bandwidth.
    vocal = .78 * np.tanh(vocal * .28 / np.sqrt(np.mean(vocal**2)))
    if last:
        vocal = np.concatenate((chair_drag(rate, rng), vocal))
    out = np.pad(vocal, (int(.17 * rate), int(.32 * rate)))
    t = np.arange(len(out)) / rate
    noise = signal.sosfilt(filters, rng.normal(size=len(out)))
    out += noise * ((.012 if last else .006) if old else .003)
    # Squelch opens and closes around each take. Old copies have a small
    # amount of flutter and a brief dropout, never a missing word.
    for start in [.018, t[-1] - .21]:
        out += noise * .11 * np.exp(-((t - start - .04) / .026) ** 2)
    if old:
        out *= .97 + .025 * np.sin(t * 19.3)
        at = rng.uniform(1.2, t[-1] - .6)
        out *= 1 - .24 * np.exp(-((t - at) / .028) ** 2)
    out *= np.minimum(1., np.minimum(t, t[-1] - t) / .012)
    path = DEST / (key + ".ogg")
    sf.write(path, out, rate, format="OGG", subtype="VORBIS")
    check, actual = sf.read(path)
    peak = abs(check).max()
    rms = 10 * np.log10(np.mean(check**2))
    if actual != rate or not (.2 < peak < 1.0 and -23 < rms < -10):
        raise ValueError(f"Review {key}: peak {peak}, RMS {rms}")
    print(f"{key:18s} {len(check)/rate:.2f}s  peak {peak:.2f}  RMS {rms:.1f} dBFS")


if __name__ == "__main__":
    DEST.mkdir(parents=True, exist_ok=True)
    for entry in json.loads(Path("data/lore/evidence.json").read_text(encoding="utf-8")):
        if entry["kind"] == "radio" and (len(sys.argv) == 1 or entry["zone"] in sys.argv[1:]):
            mix(entry)
