"""Cuts, levels and joins the instrument recordings into app/sound/*.mp3.

Usage: python3 tools/sounds/build.py VSCO_DIR PIANO_DIR OUT_DIR   (needs numpy and ffmpeg)
  VSCO_DIR   checkout of https://github.com/sgossner/VSCO-2-CE (CC0)
  PIANO_DIR  the "audio" folder of the npm package @audio-samples/piano-velocity8 (Salamander Grand Piano, CC BY 3.0)

Every note sits in a slot of equal length (SLOT in app/js/audio.js). The script prints [MIDI pitch, deviation]
for each note: that list must match SAMPLES in app/js/audio.js."""
import subprocess, glob, os, re, sys
import numpy as np
SR = 44100
VSCO, PIANO, OUT = sys.argv[1:4]
SRC = dict(violin='Strings/Violin Section/susVib/*', viola='Strings/Viola Section/susvib/*', cello='Strings/Cello Section/susvib/*', flute='Woodwinds/Flute/susvib/*',
           oboe='Woodwinds/Oboe/Vib/*', clarinet='Woodwinds/Clarinet/susLong/*', bassoon='Woodwinds/Bassoon/vib/*', organ='Keys/Organ/Quiet/*', piano=None)
RANGE = dict(violin=(52, 90), viola=(47, 80), cello=(34, 72), flute=(58, 90), oboe=(57, 90), clarinet=(49, 86), bassoon=(33, 70), organ=(33, 90), piano=(33, 92))

def load(f):
    r = subprocess.run(['ffmpeg', '-v', 'error', '-i', f, '-ac', '1', '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True)
    return np.frombuffer(r.stdout, np.float32).copy()

def pitch(x):
    a = x[int(.5 * SR):int(.5 * SR) + 16384]; a = a - a.mean(); n = len(a)
    ac = np.fft.irfft(np.abs(np.fft.rfft(a, 2 * n)) ** 2)[:2000]; c = np.concatenate([[0], np.cumsum(a * a)])
    d = 2 * ac / np.maximum(np.array([c[n - t] + c[n] - c[t] for t in range(2000)]), 1e-9); t = 12
    while t < 1999 and d[t] > 0: t += 1
    pk = [i for i in range(t + 1, 1998) if d[i] > d[i - 1] and d[i] >= d[i + 1] and d[i] > 0]
    if not pk: return None
    i = next(i for i in pk if d[i] > .88 * max(d[j] for j in pk))
    return 69 + 12 * np.log2(SR / (i + (d[i - 1] - d[i + 1]) / (2 * (d[i - 1] - 2 * d[i] + d[i + 1]))) / 440)

os.makedirs(OUT, exist_ok=True)
for name, pat in SRC.items():
    piano = name == 'piano'; hold, slot = (7, 7.4) if piano else (5, 5.4); got = {}
    for f in sorted(glob.glob(os.path.join(PIANO, '*') if piano else os.path.join(VSCO, pat))):
        x = load(f)
        if len(x) < SR: continue
        if piano:
            m = re.match(r'([A-G]#?)(\d)', os.path.basename(f)); p = float('C C# D D# E F F# G G# A A# B'.split().index(m[1]) + 12 * (int(m[2]) + 1))
        else: p = pitch(x)
        if p is None or not RANGE[name][0] - 3 <= p <= RANGE[name][1] + 3: continue
        env = np.abs(x); on = max(0, int(np.argmax(env > .04 * env.max())) - int(.012 * SR)); y = x[on:on + hold * SR]
        fi, fo = int(.006 * SR), min(len(y) // 4, SR // 2); y[:fi] *= np.linspace(0, 1, fi); y[-fo:] *= np.linspace(1, 0, fo) ** 1.5
        g = .09 / np.sqrt((y[:SR] ** 2).mean()) if piano else .1 / np.sqrt((y[int(.15 * SR):int(1.5 * SR)] ** 2).mean()); y = y * min(g, .95 / np.abs(y).max())
        r = round(p)
        if name == 'organ' and r % 3: continue          # one duplicate take; the organ is sampled in minor thirds
        if r not in got or len(y) > len(got[r][1]): got[r] = (round(p - r, 3), y)
    S = int(slot * SR); x = np.zeros(S * len(got), np.float32)
    for i, k in enumerate(sorted(got)): x[i * S + int(.1 * SR):][:len(got[k][1])] = got[k][1] * .95
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(SR), '-ac', '1', '-i', '-', '-b:a', '96k', os.path.join(OUT, name + '.mp3')], input=x.tobytes())
    print(name, [[k, float(got[k][0])] for k in sorted(got)], f'{len(x) / SR:.1f}s')
