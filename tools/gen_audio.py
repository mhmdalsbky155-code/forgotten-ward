#!/usr/bin/env python3
"""Procedural sound bank for The Forgotten Ward (CC0, generated)."""
import numpy as np, wave, os, math
from scipy import signal

SR = 22050
OUT = os.path.join(os.path.dirname(__file__), "..", "audio")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(7)


def w(name, data, gain=0.9):
    d = np.asarray(data, dtype=np.float64)
    m = np.max(np.abs(d)) or 1.0
    d = d / m * gain
    pcm = (np.clip(d, -1, 1) * 32767).astype("<i2")
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as f:
        f.setnchannels(1)
        f.setsampwidth(2)
        f.setframerate(SR)
        f.writeframes(pcm.tobytes())
    print(name, len(d) / SR, "s")


def t(sec):
    return np.arange(int(SR * sec)) / SR


def env(n, a=0.005, d=0.2, s=0.0, r=0.1, sus=0.7):
    ln = int(SR * n)
    a_n, d_n, r_n = int(SR * a), int(SR * d), int(SR * r)
    e = np.zeros(ln)
    a_n = min(a_n, ln)
    e[:a_n] = np.linspace(0, 1, a_n)
    d_n = min(d_n, max(0, ln - a_n))
    e[a_n:a_n + d_n] = np.linspace(1, sus, d_n)
    s_n = max(0, ln - a_n - d_n - r_n)
    e[a_n + d_n:a_n + d_n + s_n] = sus
    r_start = a_n + d_n + s_n
    if r_start < ln:
        e[r_start:] = np.linspace(sus, 0, ln - r_start)
    return e


def lowpass(x, f, order=4):
    b, a = signal.butter(order, min(f / (SR / 2), 0.99), "low")
    return signal.lfilter(b, a, x)


def highpass(x, f, order=4):
    b, a = signal.butter(order, max(f / (SR / 2), 0.001), "high")
    return signal.lfilter(b, a, x)


def bandpass(x, lo, hi, order=4):
    b, a = signal.butter(order, [max(lo / (SR / 2), 0.001), min(hi / (SR / 2), 0.99)], "band")
    return signal.lfilter(b, a, x)


def noise(sec):
    return rng.normal(0, 1, int(SR * sec))


def thump(sec, f0=80, f1=40, decay=18):
    tt = t(sec)
    f = np.linspace(f0, f1, len(tt))
    ph = 2 * np.pi * np.cumsum(f) / SR
    return np.sin(ph) * np.exp(-decay * tt)


# ---- footsteps: four variants per surface -------------------------------------
def footstep(style):
    sec = 0.34
    tt = t(sec)
    n = noise(sec)
    if style == "tile":
        body = bandpass(n, 600, 5200) * np.exp(-34 * tt)
        th = thump(sec, 130, 70, 40) * 0.5
        s = body * 0.55 + th * 0.5
    elif style == "lino":
        body = bandpass(n, 300, 3200) * np.exp(-28 * tt)
        th = thump(sec, 110, 55, 34) * 0.7
        s = body * 0.4 + th * 0.7
    elif style == "concrete":
        body = bandpass(n, 220, 4200) * np.exp(-24 * tt)
        th = thump(sec, 90, 45, 30) * 0.8
        s = body * 0.35 + th * 0.75
    elif style == "wood":
        body = bandpass(n, 180, 2600) * np.exp(-22 * tt)
        res = np.sin(2 * np.pi * 190 * tt) * np.exp(-24 * tt) * 0.35
        res2 = np.sin(2 * np.pi * 320 * tt) * np.exp(-30 * tt) * 0.2
        s = body * 0.35 + res + res2
    elif style == "carpet":
        body = lowpass(n, 1400) * np.exp(-30 * tt)
        s = body * 0.5
    else:  # cloth
        body = lowpass(n, 900) * np.exp(-40 * tt)
        s = body * 0.25
    s *= env(sec, 0.002, 0.05, 0, 0.12, 0.5)
    # slight random pitch/level per variant handled by caller jitter
    return s


for style in ["tile", "lino", "concrete", "wood", "carpet"]:
    for i in range(4):
        s = footstep(style)
        s = np.roll(s, rng.integers(-200, 200))
        w(f"step_{style}_{i+1}", s, 0.85)
w("step_cloth", footstep("cloth"), 0.6)

# ---- one shots ----------------------------------------------------------------
def click(freq=2400, sec=0.05, dec=90):
    tt = t(sec)
    s = np.sin(2 * np.pi * freq * tt) * np.exp(-dec * tt)
    s += highpass(noise(sec), 3000) * np.exp(-dec * 1.6 * tt) * 0.5
    return s


w("torch_click", click(1800, 0.07, 60), 0.8)
w("keypad_beep", np.sin(2 * np.pi * 1180 * t(0.07)) * env(0.07, 0.002, 0.02, 0, 0.03, 0.6), 0.5)
w("keypad_ok", np.concatenate([np.sin(2 * np.pi * 880 * t(0.09)), np.sin(2 * np.pi * 1320 * t(0.14))]) * env(0.23, 0.004, 0.04, 0, 0.08, 0.6), 0.6)
w("keypad_err", np.concatenate([np.sin(2 * np.pi * 220 * t(0.16)), np.sin(2 * np.pi * 165 * t(0.2))]) * env(0.36, 0.004, 0.06, 0, 0.1, 0.6), 0.6)

# paper rustle
n = noise(0.5)
paper = bandpass(n, 1800, 7000) * (0.4 + 0.6 * np.abs(np.sin(2 * np.pi * 7 * t(0.5))))
paper *= env(0.5, 0.02, 0.1, 0, 0.2, 0.35)
w("paper", paper, 0.7)

# metal drawer
n = noise(0.6)
dr = bandpass(n, 300, 3000) * env(0.6, 0.01, 0.1, 0, 0.3, 0.25)
dr += np.sin(2 * np.pi * 240 * t(0.6)) * np.exp(-12 * t(0.6)) * 0.4
w("drawer", dr, 0.8)

# metal clang
tt = t(1.2)
clang = sum(np.sin(2 * np.pi * f * tt) * np.exp(-(4 + i) * tt) * a
            for i, (f, a) in enumerate([(320, 0.5), (517, 0.35), (840, 0.25), (1330, 0.15), (2210, 0.08)]))
clang += bandpass(noise(1.2), 1200, 6000) * np.exp(-30 * tt) * 0.4
w("metal_clang", clang, 0.85)

# door creak (friction sweep)
tt = t(1.6)
creak = bandpass(noise(1.6), 400, 1800)
mod = 0.5 + 0.5 * np.sin(2 * np.pi * (2.2 + 1.5 * np.sin(2 * np.pi * 0.7 * tt)) * tt)
creak = creak * mod * env(1.6, 0.15, 0.3, 0.2, 0.5, 0.6)
creak += np.sin(2 * np.pi * 120 * tt) * np.exp(-9 * tt) * 0.3
w("door_creak", creak, 0.8)

# door slam
tt = t(1.0)
slam = thump(1.0, 90, 40, 9) + bandpass(noise(1.0), 200, 3000) * np.exp(-14 * tt) * 0.5
w("door_slam", slam, 0.9)

# locked door rattle
tt = t(0.7)
rattle = sum(bandpass(noise(0.7), 800, 4000) * np.exp(-(30 + 12 * i) * (tt - i * 0.14) ** 2) for i in range(4))
w("door_locked", rattle, 0.8)

# glass break
tt = t(0.9)
glass = bandpass(noise(0.9), 3000, 9000) * np.exp(-10 * tt)
glass += sum(np.sin(2 * np.pi * f * tt) * np.exp(-14 * tt) * 0.15 for f in [3200, 4700, 6100, 8300])
w("glass_break", glass, 0.8)

# pickup / item
w("pickup", np.sin(2 * np.pi * 660 * t(0.12)) * env(0.12, 0.004, 0.03, 0, 0.06, 0.5), 0.5)
w("unlock", np.concatenate([click(1400, 0.08, 50), click(900, 0.12, 30)]) * 0.9, 0.7)
_ch = np.concatenate([np.sin(2 * np.pi * 523 * t(0.5)), np.sin(2 * np.pi * 784 * t(0.6)), np.sin(2 * np.pi * 1046 * t(0.7))])
_ch *= env(len(_ch) / SR, 0.01, 0.4, 0, 0.6, 0.3)
w("chime", _ch, 0.5)

# ---- loops --------------------------------------------------------------------
def loop_ambience(sec=12.0):
    tt = t(sec)
    brown = np.cumsum(rng.normal(0, 1, len(tt)))
    brown = lowpass(brown, 120)
    brown /= np.max(np.abs(brown))
    drone = 0.35 * np.sin(2 * np.pi * 41 * tt) + 0.2 * np.sin(2 * np.pi * 55.7 * tt) + 0.12 * np.sin(2 * np.pi * 82 * tt)
    lfo = 0.6 + 0.4 * np.sin(2 * np.pi * 0.07 * tt)
    s = brown * 0.5 * lfo + drone * 0.35
    # a distant drip every ~3.7s
    for k in range(int(sec / 3.7)):
        i = int((k * 3.7 + 0.8) * SR)
        if i + 2000 < len(s):
            seg = np.arange(2000) / SR
            s[i:i + 2000] += np.sin(2 * np.pi * 900 * seg) * np.exp(-60 * seg) * 0.05
    return s


amb = loop_ambience(16)
w("amb_ward_loop", amb, 0.55)

tt = t(6.0)
hum = 0.25 * np.sin(2 * np.pi * 100 * tt) + 0.12 * np.sin(2 * np.pi * 200 * tt) + 0.05 * np.sin(2 * np.pi * 300 * tt)
hum *= 0.7 + 0.3 * np.sin(2 * np.pi * 0.3 * tt)
hum += bandpass(noise(6.0), 2000, 6000) * 0.02
w("amb_hum_loop", hum, 0.4)

tt = t(4.0)
hb = np.zeros(len(tt))
for k in range(4):
    i = int(k * 1.0 * SR)
    seg = np.arange(int(0.35 * SR)) / SR
    beat = thump(0.35, 60, 35, 16)
    hb[i:i + len(beat)] += beat * (1.0 if k % 2 == 0 else 0.7)
w("heartbeat_loop", hb, 0.9)

tt = t(5.0)
breath = bandpass(noise(5.0), 250, 1400) * (0.5 + 0.5 * np.sin(2 * np.pi * 0.32 * tt))
breath *= 0.4 + 0.6 * np.abs(np.sin(2 * np.pi * 0.16 * tt))
w("breath_loop", breath, 0.5)

tt = t(3.0)
whis = bandpass(noise(3.0), 700, 3200)
whis *= (0.3 + 0.7 * np.abs(np.sin(2 * np.pi * 3.1 * tt)) ** 2)
whis *= env(3.0, 0.4, 0.6, 0.8, 0.8, 0.7)
w("whisper", whis, 0.5)

# scream: swept saw with formants
tt = t(1.8)
f0 = np.linspace(320, 700, len(tt)) * (1 + 0.03 * np.sin(2 * np.pi * 7 * tt))
ph = 2 * np.pi * np.cumsum(f0) / SR
saw = signal.sawtooth(ph)
scream = bandpass(saw, 400, 3000) * 0.7
scream += bandpass(noise(1.8), 1200, 5000) * 0.25
scream *= env(1.8, 0.15, 0.3, 0.6, 0.7, 0.8)
w("scream", scream, 0.8)

# sting (dissonant swell)
tt = t(3.0)
sting = (np.sin(2 * np.pi * 220 * tt) + np.sin(2 * np.pi * 233 * tt) + np.sin(2 * np.pi * 466 * tt) * 0.5)
sting *= np.linspace(0, 1, len(tt)) ** 2
sting += bandpass(noise(3.0), 2000, 8000) * np.linspace(0, 0.4, len(tt))
w("sting", sting, 0.7)

# generator start + loop
tt = t(3.0)
gen = np.zeros(len(tt))
f = np.concatenate([np.linspace(20, 60, int(1.2 * SR)), np.full(len(tt) - int(1.2 * SR), 60)])
ph = 2 * np.pi * np.cumsum(f) / SR
gen += np.sin(ph) * 0.5 + np.sin(2 * ph) * 0.2
gen += bandpass(noise(3.0), 100, 900) * 0.25
gen *= np.linspace(0.2, 1, len(tt))
w("generator_start", gen, 0.7)

tt = t(4.0)
genl = np.sin(2 * np.pi * 60 * tt) * 0.5 + np.sin(2 * np.pi * 120 * tt) * 0.2 + bandpass(noise(4.0), 100, 800) * 0.2
w("generator_loop", genl, 0.5)

# radio static loop
tt = t(4.0)
st = bandpass(noise(4.0), 300, 6000) * 0.7
st *= 0.6 + 0.4 * np.sin(2 * np.pi * 3.7 * tt)
w("radio_static_loop", st, 0.5)

# power on
tt = t(1.4)
pwr = thump(1.4, 120, 45, 5) + bandpass(noise(1.4), 1000, 5000) * np.exp(-6 * tt) * 0.3
w("power_on", pwr, 0.8)

# ritual hum loop
tt = t(6.0)
rit = (np.sin(2 * np.pi * 61 * tt) * 0.4 + np.sin(2 * np.pi * 91.5 * tt) * 0.3
       + np.sin(2 * np.pi * 122 * tt) * 0.2 + np.sin(2 * np.pi * 183 * tt) * 0.1)
rit *= 0.7 + 0.3 * np.sin(2 * np.pi * 0.25 * tt)
w("ritual_loop", rit, 0.6)

# elevator ding
w("ding", np.concatenate([np.sin(2 * np.pi * 1568 * t(0.6)), np.sin(2 * np.pi * 1046 * t(0.9))]) * env(1.5, 0.005, 0.3, 0, 0.5, 0.3), 0.5)

# wet squelch (blood / gore)
tt = t(0.5)
sq = bandpass(noise(0.5), 120, 1200) * np.exp(-9 * tt)
w("squelch", sq, 0.7)

# match strike / candle
tt = t(1.2)
fire = bandpass(noise(1.2), 400, 4000) * (0.4 + 0.6 * np.abs(np.sin(2 * np.pi * 11 * tt)))
fire *= env(1.2, 0.05, 0.2, 0.5, 0.5, 0.7)
w("fire_loop", fire, 0.45)

print("done")
