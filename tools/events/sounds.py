"""Seamless turbine and warning loops. No sampled third party recordings."""
from pathlib import Path
import numpy as np
from scipy.signal import butter, sosfilt
from scipy.io.wavfile import write

rate = 24000
t = np.arange(4 * rate) / rate
rng = np.random.default_rng(407)
def noise(hz):
    a = rng.normal(size=len(t))
    b = sosfilt(butter(2,hz,fs=rate,output='sos'),np.tile(a,2))[len(t):]
    return b / b.std()

def render(name, a):
    write(Path('assets/events') / (name+'.wav'),rate,(np.tanh(a)*30000).astype('<i2'))

p = 2*np.pi*t
roar = noise(260)*.44 + noise(1460)*.18 + noise(5600)*.054
render("pass",roar*(.82+.12*np.sin(3*p))+.078*np.sin(847*p+3*np.sin(p))+.099*np.sin(98*p))
phase = p*547 + 232*np.sin(.5*p)
render("siren",(.58*np.sin(phase)+.14*np.sin(phase*2)+.08*np.sin(phase*3))*(.74+.26*np.cos(.5*p)))
