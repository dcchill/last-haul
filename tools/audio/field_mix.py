"""Build narrowband dialogue, squelch and short electro-mechanical movement cues."""
import json
from pathlib import Path

import numpy as np
from scipy import signal
from scipy.io import wavfile

rate = 22050
rng = np.random.default_rng(77)
out = Path('assets/audio/field')
out.mkdir(exist_ok=True)


def save(name, x, peak):
    x = x / max(.001, abs(x).max()) * peak
    wavfile.write(out / (name + '.wav'), rate, (x * 32767).astype('<i2'))


def band(x, lo, hi):
    return signal.sosfilt(signal.butter(3, [lo, hi], 'bandpass', fs=rate, output='sos'), x)


for key, event in json.loads(Path('data/radio.json').read_text())['events'].items():
    if event['sender'] != 'overseer':
        continue
    fs, y = wavfile.read(Path('.tmp/field') / (key + '.wav'))
    y = signal.resample_poly(y.astype(float), rate, fs)
    y /= abs(y).max()
    activity = np.flatnonzero(abs(y) > .012)
    y = y[max(0, activity[0]-440):activity[-1]+1600]
    t = np.arange(len(y)) / rate
    y = np.tanh(band(y, 180, 4850)*3.6)
    # Parallel clock-modulated copy. Keep consonants in the dry path.
    y += .14*np.sin(2*np.pi*62*t)*y + .16*np.pad(y, (278, 0))[:len(y)]
    save(key, y + .009*band(rng.normal(size=len(y)), 800, 4500), .86)

for name, length, f0, f1 in [('open', .133, 970, 1430), ('close', .109, 980, 725),
                              ('servo', .26, 470, 155), ('slip', .35, 580, 70)]:
    t = np.arange(int(rate*length))/rate
    tone = signal.chirp(t, f0, length, f1, method='quadratic')
    air = band(rng.normal(size=len(t)), 700, 3900)
    env = np.sin(np.pi*t/length)**.55
    if name in ('servo', 'slip'):
        teeth = 1 if name == 'servo' else np.sign(np.cos(t*170))
        latch = np.exp(-t*80) + np.exp(-abs(t-length+.04)*135)
        y = (.24*tone + .11*signal.sawtooth(2*np.pi*t*203)*teeth + .13*air)*env + latch*air
    else:
        y = (.24*tone*(t < .068) + .32*air)*env
    save(name, y, .36)
