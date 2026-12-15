"""Original ambient cue for the title. Render from the project root."""
import array
import math
import random
import wave

rate = 22050
rng = random.Random(801)
frames = array.array("h")
noise = 0
notes = [(1, 146.83), (4.1, 220), (6.8, 329.63), (11.5, 174.61),
         (14.3, 261.63), (16.2, 293.66), (20, 110)]
for i in range(rate * 26):
    t = i / rate
    noise += (rng.uniform(-1, 1) - noise) * 0.035
    y = noise * 0.35
    for hz, gain in [(55, .09), (73.42, .19), (110.2, .047), (147.4, .033)]:
        y += gain * math.sin(math.tau * hz * t) * (.63 + .33 * math.cos(.79 * t))
    for start, hz in notes:
        dt = t - start
        if dt > 0:
            p = math.tau * hz * dt
            y += (.14 * math.sin(p) + .032 * math.sin(p * 2.003)) * min(dt * 4, 1) * math.exp(-dt * .53)
    frames.append(int(y * min(1, t, (26 - t) / 3) * 32767))
with wave.open("assets/ui/type/quarters.wav", "wb") as out:
    out.setparams((1, 2, rate, 0, "NONE", ""))
    out.writeframes(frames.tobytes())
