"""Every support sound, made from scratch (no samples). One idea per weapon, matching its model.

    python3 -I synth.py OUT_DIR     writes Supports_<Kind>.ogg, previews/<Weapon>.mp3 and ../../models/supportSounds.json

Each kind is one audio file (one Roblox upload); supportSounds.json says where each weapon's slices are, in seconds:
Fire, Hit, and for lasers Start, Loop (seamless) and Stop. Needs numpy, scipy and ffmpeg."""
import json, subprocess, sys, zlib
from pathlib import Path
import numpy as np
from scipy import signal as sg
from scipy.io import wavfile

SR = 44100
rng = np.random.default_rng(1)
tau = 2 * np.pi


# Building blocks --------------------------------------------------------------------------
def n(d):
    return int(d * SR)


def t(d):
    return np.arange(n(d)) / SR


def env(d, a=0.002, p=5.0):
    x = t(d)
    return np.minimum(1, x / max(a, 1e-4)) * np.exp(-p * x / d) * np.minimum(1, (d - x) / 0.008)


def swell(d, p=1.0):
    return np.sin(np.pi * np.clip(t(d) / d, 0, 1)) ** p


def osc(f, d, shape="sin", vib=0, vr=6, fm=0, ratio=2.0, fmp=4):
    """f: a pitch or a list of pitches glided through. fm: metallic edge that fades at rate fmp."""
    N = n(d) * 4
    u = np.arange(N) / N
    f = np.atleast_1d(np.array(f, float))
    fr = np.exp(np.interp(u, np.linspace(0, 1, len(f)), np.log(f))) if len(f) > 1 else np.full(N, f[0])
    fr = fr * (1 + vib * np.sin(tau * vr * u * d))
    ph = tau * np.cumsum(fr) / (SR * 4)
    if fm:
        ph = ph + fm * np.exp(-fmp * u) * np.sin(ph * ratio)
    s = {"sin": np.sin(ph), "saw": 2 * ((ph / tau) % 1) - 1, "sq": np.sign(np.sin(ph)), "tri": 2 * np.abs(2 * ((ph / tau) % 1) - 1) - 1, "pulse": np.where((ph / tau) % 1 < 0.2, 1.0, -0.25)}[shape]
    return sg.decimate(s, 4, ftype="fir")[: n(d)]


def flt(x, lo=None, hi=None, order=2):
    if lo and hi:
        return sg.sosfilt(sg.butter(order, [lo, min(hi, 20000)], "band", fs=SR, output="sos"), x)
    return sg.sosfilt(sg.butter(order, lo or hi, "high" if lo else "low", fs=SR, output="sos"), x)


def noise(d, lo=20, hi=18000):
    return flt(rng.standard_normal(n(d)), lo, hi) * 0.6


def whoosh(d, *f, width=0.5):
    """Noise whose colour glides through the pitches f."""
    u = np.linspace(0, 1, n(d))
    c = np.interp(u, np.linspace(0, 1, len(f)), np.log2(f))
    out = np.zeros(n(d))
    for b in np.arange(6, 14.2, 0.4):
        w = np.exp(-(((b - c) / width) ** 2))
        if w.max() > 0.01:
            out += w * flt(rng.standard_normal(n(d)), 2 ** (b - 0.25), 2 ** (b + 0.25), 1)
    return out / (np.abs(out).max() + 1e-9)


def pluck(f, d, damp=0.995, bright=6000):
    N = max(2, int(SR / f))
    x = np.zeros(n(d))
    x[:N] = rng.uniform(-1, 1, N)
    a = np.zeros(N + 2)
    a[0], a[N], a[N + 1] = 1, -0.5 * damp, -0.5 * damp
    y = flt(sg.lfilter([1], a, x), hi=bright)
    return y / (np.abs(y).max() + 1e-9)


def modal(f, ratios, d, p=6, spread=1.0):
    """Struck wood, metal or glass: partials that ring down, high ones first."""
    out = sum(np.sin(tau * f * r * t(d) + i) * env(d, 0.0008, p * (1 + spread * i * 0.35)) / (1 + i * 0.45) for i, r in enumerate(ratios) if f * r < 19000)
    return out / np.abs(out).max()


BELL = (0.5, 1, 1.19, 1.5, 2, 2.52, 3.01, 4.1, 5.4)
METAL = (1, 1.47, 2.09, 2.56, 3.39, 4.08, 5.21, 6.7)
WOOD = (1, 2.57, 4.9)
GLASS = (1, 2.32, 4.25, 6.63, 9.4)
DRUM = (1, 1.59, 2.14, 2.3, 2.65, 2.92)


def thump(f0, f1, d, p=6):
    x = t(d)
    return np.sin(tau * np.cumsum(f1 + (f0 - f1) * np.exp(-x * 28)) / SR) * env(d, 0.001, p)


def crackle(d, rate, f=3000, q=6):
    x = np.zeros(n(d))
    k = rng.poisson(rate * d) + 1
    x[rng.integers(0, n(d), k)] = rng.uniform(-1, 1, k) * 3
    return sg.lfilter(*sg.iirpeak(min(f, 18000), q, fs=SR), x) + 0.3 * x


def vowel(x, which="a"):
    F = dict(a=(800, 1150, 2900), o=(450, 800, 2830), u=(325, 700, 2700), e=(400, 1700, 2600), i=(280, 2250, 2900))[which]
    return sum(flt(x, f * 0.9, f * 1.1) * g for f, g in zip(F, (1, 0.7, 0.35))) * 3


def sat(x, k=2.0):
    return np.tanh(x * k) / np.tanh(k)


def crush(x, step=6, bits=5):
    y = np.repeat(x[::step], step)[: len(x)]
    return np.round(y * 2 ** (bits - 1)) / 2 ** (bits - 1)


def mix(*parts):
    """(start seconds, sound, gain) layered together."""
    N = max(n(s) + len(x) for s, x, _ in parts)
    out = np.zeros(N)
    for s, x, g in parts:
        out[n(s) : n(s) + len(x)] += g * x
    return out


def rev(x, size=0.6, wet=0.25, hi=6000):
    k = noise(size, 150, hi) * np.exp(-6 * t(size) / size)
    k /= np.sqrt((k**2).sum())
    w = sg.fftconvolve(x, k)
    return np.pad(x, (0, len(w) - len(x))) + wet * w * (np.abs(x).max() / (np.abs(w).max() + 1e-9)) * 2


def echo(x, gap, k=3, fade=0.5):
    return mix(*[(i * gap, x, fade**i) for i in range(k)])


def run(fn, notes, gap):
    return mix(*[(i * gap, fn(f), 1) for i, f in enumerate(notes)])


def cat(*xs):
    return np.concatenate(xs)


def E(x, a=0.002, p=5.0):
    return x * env(len(x) / SR, a, p)


def pew(f0, f1, d, fm=2.0, ratio=1.5, p=4, shape="sin", vib=0):
    """The laser shot: a falling metallic chirp."""
    return E(osc([f0, (f0 * f1**2) ** (1 / 3), f1], d, shape, vib, 30, fm, ratio), 0.001, p)


def boom(d=0.9, low=48, grit=1.0, hi=2600):
    return mix((0, thump(170, low, d, 4.5), 1.0), (0, E(noise(d, 40, hi), 0.001, 7), 0.9 * grit), (0, E(noise(0.08, 1500, 9000), 0.0005, 5), 0.6))


# Seamless loops: everything repeats exactly every LOOP seconds ------------------------------
LOOP = 1.6


def lt():
    return np.arange(n(LOOP)) / SR


def fit(f):
    return round(f * LOOP) / LOOP


def lo(f, shape="sin", am=0, ar=4, vib=0, vr=5, fm=0, ratio=2):
    x = lt()
    f, ar, vr = fit(f), fit(ar), fit(vr)
    ph = tau * f * x + vib * f / vr * np.sin(tau * vr * x) + rng.uniform(0, tau)  # so layers don't all jump at the loop point
    if fm:
        ph = ph + fm * np.sin(tau * fit(f * ratio) * x)
    if shape == "sin":
        s = np.sin(ph)
    else:
        step = 1 if shape == "saw" else 2
        s = sum(np.sin(k * ph) / k for k in range(1, max(2, int(9000 / f)), step))
        s /= np.abs(s).max()
    return s * (1 - am * (0.5 + 0.5 * np.sin(tau * ar * x)))


def ln(lo_, hi_, am=0, ar=4):
    N = n(LOOP)
    F = np.fft.rfftfreq(N, 1 / SR)
    c = np.exp(-(np.maximum(0, np.log2(np.maximum(F, 1) / hi_)) ** 2) * 6 - (np.maximum(0, np.log2(lo_ / np.maximum(F, 1))) ** 2) * 6)
    x = np.fft.irfft(c * np.exp(1j * rng.uniform(0, tau, len(F))), N)
    return x / np.abs(x).max() * (1 - am * (0.5 + 0.5 * np.sin(tau * fit(ar) * lt())))


def lhits(x, times, g=1.0):
    """One-shots placed around the loop; their tails wrap past the end."""
    out = np.zeros(n(LOOP))
    for i, s in enumerate(times):
        y = x[i % len(x)] if isinstance(x, list) else x
        np.add.at(out, (n(s) + np.arange(len(y))) % n(LOOP), y * g)
    return out


# The weapons --------------------------------------------------------------------------------
S = {}

# Autocannons: short, because they fire up to ten times a second.
S["Autocannon_Wooden"] = dict(  # rubber band twang, stone knock
    Fire=lambda: mix((0, E(pluck(150, 0.2, 0.97, 3000), p=5), 1), (0, E(osc([420, 190], 0.12, "tri", 0.05, 40), p=5), 0.5), (0.01, E(whoosh(0.12, 700, 1800)), 0.4)),
    Hit=lambda: mix((0, modal(420, WOOD, 0.12, 7), 1), (0, E(noise(0.05, 800, 5000)), 0.5)))
S["Autocannon_Common"] = dict(  # a cheeky blowpipe "poop", a wet splat
    Fire=lambda: mix((0, E(osc([240, 620, 880], 0.09), 0.004, 3), 1), (0, E(noise(0.05, 600, 3000), 0.002, 6), 0.5)),
    Hit=lambda: mix((0, E(osc([700, 160], 0.09), 0.001, 4), 0.8), (0, E(whoosh(0.12, 2500, 500)), 0.8)))
S["Autocannon_Uncommon"] = dict(  # typewriter clack, with a carriage bell on the hit
    Fire=lambda: mix((0, modal(1300, METAL, 0.07, 6), 0.7), (0, thump(260, 110, 0.09), 0.9), (0.022, modal(2300, METAL, 0.05, 7), 0.4), (0, E(noise(0.03, 2000, 9000)), 0.7)),
    Hit=lambda: modal(2100, BELL, 0.22, 5))
S["Autocannon_Rare"] = dict(  # a deep double chomp
    Fire=lambda: mix((0, thump(210, 70, 0.13), 1), (0, E(flt(osc([330, 120], 0.1, "saw"), hi=1500), p=5), 0.7), (0.05, modal(900, WOOD, 0.06, 7), 0.6), (0, E(noise(0.05, 300, 2500)), 0.6)),
    Hit=lambda: mix((0, E(whoosh(0.16, 500, 2200, 700)), 1), (0, modal(700, WOOD, 0.07), 0.6)))
S["Autocannon_Epic"] = dict(  # a drill's whirr and rasp
    Fire=lambda: sat(mix((0, E(flt(osc([190, 260], 0.12, "saw", 0.08, 90), 150, 5000), 0.004, 3), 1), (0, E(noise(0.04, 2500, 10000)), 0.5), (0, thump(170, 80, 0.08), 0.6)), 2.5),
    Hit=lambda: mix((0, E(osc([1800, 2600], 0.13, "saw", 0.1, 70), p=4), 0.5), (0, modal(1700, METAL, 0.12), 0.8)))
S["Autocannon_Legendary"] = dict(  # rail gun: magnetic snap and a supersonic crack
    Fire=lambda: mix((0, pew(5200, 180, 0.17, 3, 0.5, 5, "saw"), 0.7), (0, E(noise(0.05, 1800, 14000), 0.0003, 5), 1), (0, thump(230, 60, 0.16), 1), (0.02, modal(3100, METAL, 0.14, 6), 0.25)),
    Hit=lambda: mix((0, modal(1250, METAL, 0.2, 5), 1), (0, E(crackle(0.12, 400, 5000)), 0.5)))
S["Autocannon_Mythic"] = dict(  # orbiting electrons: a fluttering "piu"
    Fire=lambda: mix((0, pew(1900, 420, 0.14, 2.5, 3, 3.5, vib=0.12), 1), (0, pew(2850, 640, 0.1, 1, 2), 0.4)),
    Hit=lambda: mix((0, E(crackle(0.14, 500, 3600)), 1), (0, pew(900, 2400, 0.1, 2), 0.4)))
S["Autocannon_Exotic"] = dict(  # a spat thorn: "ptoo" and a woody dart
    Fire=lambda: mix((0, E(noise(0.03, 900, 6000), 0.0005, 4), 0.9), (0.012, E(vowel(osc([190, 330], 0.1, "saw"), "u"), 0.004), 0.8), (0.02, E(whoosh(0.12, 1200, 4500)), 0.6)),
    Hit=lambda: mix((0, modal(560, WOOD, 0.12, 6), 1), (0.01, E(osc(95, 0.14, "tri", 0.3, 28)), 0.5)))
S["Autocannon_Chromatic"] = dict(  # each shot is a toy-piano note
    Fire=lambda: mix((0, modal(880, (1, 2.01, 3.9, 5.2), 0.18, 5), 0.8), (0, modal(1320, (1, 2.01), 0.14, 6), 0.4), (0, E(noise(0.025, 1500, 7000)), 0.5)),
    Hit=lambda: run(lambda f: modal(f, (1, 2.0, 3.9), 0.12, 6), (1047, 1319, 1568), 0.035))
S["Autocannon_DarkMatter"] = dict(  # space bends: a reversed suck, then a dull thud
    Fire=lambda: mix((0, whoosh(0.06, 300, 2500) * np.linspace(0, 1, n(0.06)) ** 2, 0.6), (0.05, thump(130, 38, 0.18, 4), 1.1), (0.05, E(osc([170, 60], 0.16, "sin", 0, 0, 4, 1.41)), 0.6)),
    Hit=lambda: mix((0, osc([90, 420], 0.12) * np.linspace(0, 1, n(0.12)) ** 2, 0.8), (0.11, thump(110, 45, 0.12), 1)))
S["Autocannon_Godly"] = dict(  # the gavel falls
    Fire=lambda: mix((0, modal(310, WOOD, 0.16, 5), 1), (0, thump(190, 85, 0.14), 0.8), (0, modal(1568, BELL, 0.2, 5), 0.25), (0, E(noise(0.02, 1500, 8000)), 0.5)),
    Hit=lambda: mix((0, modal(784, BELL, 0.26, 5), 1), (0, modal(400, WOOD, 0.1), 0.6)))
S["Autocannon_Astral"] = dict(  # twinkling shooting stars
    Fire=lambda: mix((0, pew(3400, 1250, 0.17, 0.8, 2, 4), 0.7), (0, modal(2637, GLASS, 0.18, 5), 0.4), (0, E(whoosh(0.15, 6000, 2000)), 0.4)),
    Hit=lambda: run(lambda f: modal(f, GLASS, 0.14, 6), (2093, 2794, 3520), 0.03))
S["Autocannon_Ethereal"] = dict(  # a stab on a haunted pipe organ
    Fire=lambda: E(sum(osc(f, 0.2, "sin", 0.012, 7) * g for f, g in ((220, 1), (261.6, 0.8), (311, 0.7), (440, 0.5), (622, 0.3), (880, 0.2))), 0.006, 3) + 0.2 * E(noise(0.2, 1500, 5000), 0.004, 8),
    Hit=lambda: E(vowel(osc([420, 300], 0.22, "saw", 0.03, 9), "u"), 0.01, 3))
S["Autocannon_Infinite"] = dict(  # twin guns a beat apart, rising and falling at once
    Fire=lambda: mix((0, pew(1400, 350, 0.11, 3, 2.0, 4, "saw"), 0.6), (0.045, pew(2800, 700, 0.13, 2, 2.0, 4), 0.6), (0, thump(200, 60, 0.15), 1), (0, E(noise(0.03, 3000, 12000)), 0.4)),
    Hit=lambda: mix((0, pew(500, 3000, 0.12, 1), 0.4), (0, modal(1175, BELL, 0.2, 5), 0.8)))

# Missiles: a launch with character, and a burst to match.
def motor(d, *f, rough=0.4):
    x = whoosh(d, *f, width=0.9)
    return x * (1 - rough + rough * np.abs(flt(rng.standard_normal(n(d)), hi=40)) * 3) * np.minimum(1, t(d) / 0.03) * np.linspace(1, 0, n(d)) ** 0.8


S["Missiles_Common"] = dict(  # a firework: fizz, whistle, pop and crackle
    Fire=lambda: mix((0, motor(0.6, 3000, 7000), 0.6), (0.05, E(osc([900, 2600, 3300], 0.55, "sin", 0.02, 25), 0.05, 1.5), 0.45)),
    Hit=lambda: rev(mix((0, thump(260, 70, 0.3), 1), (0, E(noise(0.12, 500, 8000)), 0.8), (0.12, crackle(0.5, 90, 4200) * np.linspace(1, 0, n(0.5)), 0.6)), 0.7, 0.2))
S["Missiles_Uncommon"] = dict(  # a proper rocket
    Fire=lambda: mix((0, modal(500, METAL, 0.12), 0.5), (0.03, motor(0.75, 500, 1800, 900), 1), (0.03, thump(150, 50, 0.3), 0.7)),
    Hit=lambda: rev(sat(boom(0.8, 46), 2), 0.8, 0.2))
S["Missiles_Rare"] = dict(  # hoo-hooo, then feathers
    Fire=lambda: rev(mix((0, E(osc([340, 390, 370], 0.16), 0.03, 1.5), 0.8), (0.22, E(osc([390, 400, 330], 0.38, "sin", 0.012, 7), 0.04, 1.5), 1), (0.05, motor(0.5, 900, 2600), 0.45)), 0.4, 0.15),
    Hit=lambda: mix((0, boom(0.6, 60, 0.7), 1), (0.03, E(osc([1500, 950], 0.25, "saw", 0.08, 45), 0.01, 3), 0.18), (0.05, echo(E(whoosh(0.08, 1200, 700)), 0.07, 4, 0.7), 0.4)))
S["Missiles_Epic"] = dict(  # an angry buzz that dives
    Fire=lambda: flt(E(osc([170, 260, 330, 240], 0.7, "saw", 0.05, 32) + 0.7 * osc([176, 255, 345, 235], 0.7, "saw", 0.06, 27), 0.03, 2), 180, 5200),
    Hit=lambda: mix((0, boom(0.5, 65, 0.8), 1), (0, flt(E(osc([420, 120], 0.35, "saw", 0.1, 40), 0.002, 3), 200, 4000), 0.5)))
S["Missiles_Legendary"] = dict(  # a hiss, a rattle, a strike
    Fire=lambda: mix((0, noise(0.6, 4500, 12000) * swell(0.6, 0.6), 0.7), (0, crackle(0.45, 60, 6000) * (0.5 + 0.5 * np.sign(np.sin(tau * 24 * t(0.45)))), 0.4), (0.12, motor(0.45, 1500, 5000), 0.5)),
    Hit=lambda: mix((0, boom(0.55, 58), 1), (0.02, E(noise(0.5, 3500, 9000), 0.02, 4), 0.6)))
S["Missiles_Mythic"] = dict(  # underwater wobble
    Fire=lambda: mix((0, E(osc([180, 520, 420], 0.6, "sin", 0.12, 11, 2, 0.5), 0.02, 2), 1), (0.05, echo(E(osc([500, 1300], 0.06), 0.004, 3), 0.09, 5, 0.75), 0.35)),
    Hit=lambda: rev(mix((0, thump(200, 45, 0.5), 1), (0, E(osc([1200, 150], 0.4, "sin", 0.2, 18, 3), 0.002, 3), 0.6), (0.04, crackle(0.35, 200, 2800) * np.linspace(1, 0, n(0.35)), 0.5)), 0.6, 0.2))
S["Missiles_Exotic"] = dict(  # a blowgun through bamboo
    Fire=lambda: mix((0, E(noise(0.05, 500, 3000), 0.001, 4), 1), (0, E(osc([260, 290], 0.3) + 0.4 * osc([780, 870], 0.3), 0.004, 5), 0.6), (0.03, motor(0.45, 1800, 4200), 0.5)),
    Hit=lambda: mix((0, run(lambda f: modal(f, WOOD, 0.2, 5), (520, 390, 620, 460), 0.045), 0.9), (0, boom(0.4, 70, 0.6), 0.8)))
S["Missiles_Chromatic"] = dict(  # paper wings and a rising scale
    Fire=lambda: mix((0, echo(E(noise(0.06, 1500, 9000), 0.01, 3), 0.075, 6, 0.85), 0.5), (0.03, run(lambda f: modal(f, (1, 2, 3), 0.25, 5), (659, 784, 988, 1175, 1319), 0.06), 0.5)),
    Hit=lambda: rev(mix((0, run(lambda f: modal(f, (1, 2, 4), 0.35, 5), (1319, 1175, 988, 784, 659), 0.035), 0.7), (0, thump(180, 60, 0.3), 0.9), (0, E(noise(0.2, 2000, 9000)), 0.5)), 0.5, 0.2))
S["Missiles_DarkMatter"] = dict(  # something big opens its mouth in the deep
    Fire=lambda: rev(mix((0, E(vowel(osc([75, 58, 95], 0.7, "saw", 0.05, 9), "o"), 0.08, 1.5), 1), (0.1, E(osc([110, 45], 0.6), 0.02, 2), 0.8), (0, motor(0.6, 300, 900), 0.4)), 0.6, 0.25),
    Hit=lambda: rev(mix((0, whoosh(0.15, 200, 3000) * np.linspace(0, 1, n(0.15)) ** 2, 0.5), (0.14, boom(0.9, 32, 0.8, 1200), 1.2)), 0.9, 0.25))
S["Missiles_Godly"] = dict(  # a harp glissando, a spear of light
    Fire=lambda: mix((0, run(lambda f: E(pluck(f, 0.5, 0.996), p=3), (392, 494, 587, 784, 988, 1175), 0.035), 0.7), (0.12, motor(0.45, 2500, 7000), 0.4)),
    Hit=lambda: rev(mix((0, modal(523, BELL, 0.9, 4), 0.8), (0, modal(784, BELL, 0.7, 5), 0.4), (0, boom(0.5, 55, 0.6), 0.8)), 1.0, 0.25))
S["Missiles_Astral"] = dict(  # a comet passing close
    Fire=lambda: mix((0, whoosh(0.8, 700, 5000, 1500, width=0.7) * swell(0.8, 0.7), 0.9), (0, E(osc([1400, 2100, 700], 0.7, "sin", 0.01, 8), 0.05, 2), 0.3), (0.1, crackle(0.5, 60, 7000) * swell(0.5), 0.3)),
    Hit=lambda: rev(mix((0, boom(0.8, 40), 1), (0.02, run(lambda f: modal(f, GLASS, 0.3, 5), (3136, 2349, 2793, 1865), 0.05), 0.35)), 1.0, 0.25))
S["Missiles_Ethereal"] = dict(  # the lid creaks, a spirit wails
    Fire=lambda: rev(mix((0, flt(osc([95, 130, 110], 0.18, "pulse", 0.2, 17), 300, 3000), 0.4), (0.1, vowel(osc([330, 620, 480], 0.65, "saw", 0.03, 7), "u") * swell(0.65), 1)), 0.8, 0.35),
    Hit=lambda: rev(mix((0, vowel(osc([700, 180], 0.6, "saw", 0.05, 8), "a") * env(0.6, 0.01, 3), 0.8), (0, boom(0.6, 48, 0.6), 0.9)), 1.0, 0.35))
S["Missiles_Infinite"] = dict(  # time ticks, then runs out
    Fire=lambda: mix(*[(s, modal(2400 if i % 2 else 1800, WOOD, 0.05, 6), 0.7) for i, s in enumerate((0, 0.09, 0.16, 0.21, 0.245, 0.27))], (0.12, motor(0.55, 800, 6000), 0.6), (0.27, pew(400, 1800, 0.35, 1.5, 2, 3), 0.4)),
    Hit=lambda: rev(mix((0, whoosh(0.18, 6000, 400) * np.linspace(0.1, 1, n(0.18)), 0.5), (0.17, boom(0.9, 38), 1.1), (0.17, modal(294, BELL, 1.0, 4), 0.5)), 1.0, 0.25))


# Lasers: Start (ignition), Loop (while it burns), Stop.
def laser(start, loop, stop):
    return dict(Start=start, Loop=loop, Stop=stop)


S["Laser_Common"] = laser(  # an old desk lamp: click, mains hum, moth wings
    lambda: mix((0, modal(1600, METAL, 0.05, 6), 0.9), (0.03, E(osc(120, 0.3, "saw"), 0.05, 2), 0.3), (0.06, crackle(0.15, 60, 4500), 0.4)),
    lambda: 0.5 * lo(120, "saw", 0.15, 5) + 0.3 * lo(240, "sq") + 0.35 * ln(1200, 4000, 0.9, 27.5) + 0.1 * lo(3000, am=0.5, ar=5),
    lambda: mix((0, modal(1200, METAL, 0.06, 6), 1), (0, E(osc([120, 70], 0.2, "saw"), 0.002, 3), 0.3)))
S["Laser_Uncommon"] = laser(  # lub-dub, lub-dub
    lambda: mix((0, thump(120, 50, 0.2), 1), (0.05, pew(400, 1200, 0.3, 2, 1.5, 2.5), 0.6)),
    lambda: 0.35 * lo(330, "sin", 0.6, 1.25, fm=1.6, ratio=2) + 0.25 * lo(660, "sin", 0.6, 1.25) + lhits([thump(110, 48, 0.2), 0.7 * thump(90, 42, 0.2)], (0, 0.18, 0.8, 0.98), 1.0) + 0.08 * ln(2000, 7000),
    lambda: mix((0, pew(1000, 200, 0.3, 2, 1.5, 3), 0.7), (0.05, thump(90, 40, 0.25), 0.8)))
S["Laser_Rare"] = laser(  # a lance charge: bright, clean and driving
    lambda: mix((0, pew(300, 2200, 0.28, 2.5, 1, 2, "saw"), 0.6), (0.2, E(noise(0.12, 3000, 12000), 0.001), 0.6)),
    lambda: 0.4 * lo(220, "saw", 0.5, 10) + 0.4 * lo(880, "sin", 0.3, 10, fm=2.2, ratio=1.5) + 0.12 * ln(3000, 9000, 0.6, 10),
    lambda: mix((0, pew(1800, 250, 0.32, 2.5, 1, 3, "saw"), 0.6), (0, modal(1900, METAL, 0.25, 5), 0.3)))
S["Laser_Epic"] = laser(  # a tuning fork of ice, singing
    lambda: mix((0, modal(1760, (1, 2.76, 5.4), 0.5, 4), 0.9), (0.02, crackle(0.25, 80, 8000), 0.4), (0, whoosh(0.3, 2000, 9000) * swell(0.3), 0.4)),
    lambda: 0.5 * lo(1760, am=0.4, ar=3.1) + 0.35 * lo(1764.4) + 0.2 * lo(4858, am=0.7, ar=6) + 0.3 * lo(110, "saw") + 0.15 * ln(6000, 12000, 0.5, 2.5),
    lambda: mix((0, run(lambda f: modal(f, GLASS, 0.25, 5), (2637, 3520, 2217, 4186), 0.03), 0.9), (0, E(noise(0.1, 5000, 14000)), 0.4)))
S["Laser_Legendary"] = laser(  # the sun: a roaring furnace with a warm chord
    lambda: mix((0, whoosh(0.4, 200, 2500, width=0.9) * swell(0.4, 0.6), 1), (0.05, E(osc([110, 220], 0.4, "saw"), 0.05, 2), 0.5)),
    lambda: 0.75 * ln(90, 900, 0.35, 7) + 0.3 * lo(110, "saw", 0.2, 3) + 0.22 * lo(277.2, "saw", 0.3, 2) + 0.2 * lo(329.6, "saw", 0.3, 2.5) + 0.2 * ln(2000, 6000, 0.7, 13),
    lambda: mix((0, whoosh(0.45, 1800, 150, width=0.9) * np.linspace(1, 0, n(0.45)), 1), (0, E(osc([220, 90], 0.4, "saw")), 0.4)))
S["Laser_Mythic"] = laser(  # a plasma globe: lightning trapped in glass
    lambda: mix((0, E(crackle(0.3, 500, 3500), 0.001, 3), 1), (0, pew(200, 1500, 0.25, 4, 0.5, 2, "saw"), 0.5)),
    lambda: 0.45 * lo(75, "saw", 0.3, 15, fm=1.2, ratio=1.5) + 0.35 * lo(613, "sin", 0.5, 20, 0.04, 8, 2.8, 0.5) + lhits([E(crackle(0.16, 380, 4200), 0.001, 4), E(crackle(0.1, 500, 2600)), E(crackle(0.22, 300, 5400))], (0.05, 0.31, 0.44, 0.78, 0.9, 1.22, 1.4), 0.55),
    lambda: mix((0, E(crackle(0.3, 300, 3000), 0.001, 4), 1), (0, pew(900, 80, 0.3, 4, 0.5), 0.6)))
S["Laser_Exotic"] = laser(  # dragon breath: a roar with a voice in it
    lambda: mix((0, vowel(osc([90, 170, 140], 0.45, "saw", 0.08, 24), "a") * env(0.45, 0.04, 2), 1), (0.03, whoosh(0.4, 400, 3000, width=0.9) * swell(0.4), 0.7)),
    lambda: 0.6 * ln(150, 1600, 0.4, 22) + 0.5 * np.tanh(2 * (0.5 * lo(80, "saw", 0.4, 22) + 0.5 * lo(81.9, "saw"))) + 0.25 * lo(523, "sin", 0.4, 4, 0.02, 6, 1.5, 2) + 0.12 * ln(3000, 8000, 0.8, 11),
    lambda: mix((0, vowel(osc([150, 60], 0.5, "saw", 0.1, 20), "o") * env(0.5, 0.01, 3), 1), (0.05, whoosh(0.4, 2000, 300) * np.linspace(1, 0, n(0.4)), 0.5)))
S["Laser_Chromatic"] = laser(  # seven colours, one bright chord that sparkles upward
    lambda: run(lambda f: modal(f, (1, 2, 3), 0.3, 4), (523, 587, 659, 784, 880, 1047, 1175), 0.032),
    lambda: 0.22 * sum(lo(f, "saw", 0.5, r) for f, r in ((261.6, 2.5), (329.6, 3.1), (392, 3.8), (523.3, 4.4))) + lhits([E(osc(f, 0.18, "sin", 0, 0, 1.5, 2), 0.003, 5) for f in (1047, 1319, 1568, 2093, 1760, 1568, 1319, 1175)], [0.2 * i for i in range(8)], 0.4),
    lambda: run(lambda f: modal(f, (1, 2, 3), 0.25, 4), (1175, 1047, 880, 784, 659, 587, 523), 0.03))
S["Laser_DarkMatter"] = laser(  # gravity: a sub-bass throb you feel, light being dragged in
    lambda: mix((0, whoosh(0.4, 4000, 150) * np.linspace(0.2, 1, n(0.4)) ** 2, 0.8), (0.3, thump(110, 30, 0.35, 3), 1.2)),
    lambda: 0.8 * lo(49, "sin", 0.5, 2.5, fm=1.2, ratio=1) + 0.45 * lo(73.5, "saw", 0.6, 2.5) + 0.3 * lo(311, "sin", 0.6, 5, 0.12, 2.5, 3.5, 1.41) + 0.25 * ln(300, 1200, 0.8, 5),
    lambda: mix((0, osc([60, 900], 0.3) * np.linspace(0, 1, n(0.3)) ** 3, 0.6), (0.29, thump(120, 35, 0.35, 4), 1.1)))
S["Laser_Godly"] = laser(  # a choir holding one shining note
    lambda: rev(mix((0, modal(784, BELL, 0.6, 4), 0.6), (0, vowel(osc([392, 523], 0.5, "saw", 0.01, 6), "a") * swell(0.5, 0.5), 0.8)), 0.6, 0.3),
    lambda: 0.3 * sum(sum(lo(f * k, "sin", 0.1, 1.9, 0.006, 5.6) * g for k, g in ((1, 0.6), (2, 1), (3, 0.5), (4, 0.18), (7, 0.1))) for f in (261.6, 329.6, 392, 523.3)) + 0.14 * lo(2093, am=0.6, ar=5) + 0.1 * ln(4000, 10000, 0.4, 3),
    lambda: rev(mix((0, vowel(osc([523, 392], 0.4, "saw", 0.01, 6), "o") * env(0.4, 0.02, 3), 0.8), (0, modal(1046, BELL, 0.5, 5), 0.4)), 0.8, 0.35))
S["Laser_Astral"] = laser(  # moonlight on glass: slow, high and shimmering
    lambda: rev(mix((0, osc([600, 2400], 0.35, "sin", 0.01, 9) * swell(0.35), 0.7), (0.1, run(lambda f: modal(f, GLASS, 0.3, 5), (2093, 2637, 3136), 0.06), 0.5)), 0.6, 0.3),
    lambda: 0.35 * lo(1046.5, "sin", 0.3, 1.25, 0.008, 5) + 0.25 * lo(1568, "sin", 0.5, 1.9, 0.008, 4.4) + 0.2 * lo(2349, "sin", 0.7, 3.1) + 0.35 * lo(130.8, "saw", 0.2, 1.25) + lhits([modal(f, GLASS, 0.3, 5) for f in (4186, 3520, 4699)], (0.1, 0.62, 1.13), 0.22),
    lambda: rev(mix((0, osc([2400, 500], 0.35) * env(0.35, 0.005, 3), 0.7), (0, modal(3136, GLASS, 0.3, 5), 0.4)), 0.7, 0.35))
S["Laser_Ethereal"] = laser(  # a lantern ghost, moaning through the beam
    lambda: rev(vowel(osc([220, 466, 415], 0.5, "saw", 0.03, 6), "u") * swell(0.5), 0.8, 0.4),
    lambda: 0.6 * lo(415, "sin", 0.2, 1.25, 0.05, 1.9, 0.6, 2) + 0.4 * lo(440, "sin", 0.4, 0.625, 0.05, 2.5) + 0.35 * lo(103.8, "saw", 0.5, 1.9) + 0.45 * ln(500, 1500, 0.7, 1.25),
    lambda: rev(vowel(osc([466, 330, 175], 0.55, "saw", 0.04, 6), "o") * env(0.55, 0.01, 3), 0.9, 0.4))


def shepard():  # a pitch that climbs forever: the endless staircase
    x, out = lt() / LOOP, 0
    for k in range(7):
        p = k + x
        f = 55 * 2**p
        ph = tau * np.cumsum(f) / SR
        out = out + np.exp(-(((p - 3.4) / 1.5) ** 2)) * np.sin(ph - ph[0] + 0)
    return out


def endless():  # crossfaded so its end meets its beginning
    y = np.concatenate([shepard(), shepard()])
    N, F = n(LOOP), n(0.12)
    a = y[:N].copy()
    w = np.linspace(0, 1, F)
    ext = 0
    x = np.arange(F) / SR / LOOP
    for k in range(7):  # what the climb would do just before the loop starts
        p = k + 0 + (x - F / SR / LOOP)
        ph = tau * np.cumsum(55 * 2**p) / SR
        ext = ext + np.exp(-(((p - 3.4) / 1.5) ** 2)) * np.sin(ph - ph[-1])
    a[-F:] = a[-F:] * np.sqrt(1 - w) + ext * np.sqrt(w)
    return a


S["Laser_Infinite"] = laser(
    lambda: mix((0, pew(110, 3520, 0.4, 2, 2, 1.2), 0.7), (0.3, modal(1175, BELL, 0.5, 5), 0.5), (0.28, E(noise(0.1, 4000, 14000)), 0.4)),
    lambda: 0.55 * endless() + 0.35 * lo(110, "saw", 0.5, 7.5) + 0.25 * lo(1760, "sin", 0.6, 15, fm=1.5, ratio=1.5) + 0.08 * ln(5000, 12000, 0.5, 7.5),
    lambda: mix((0, pew(3520, 110, 0.4, 2, 2, 2.5), 0.8), (0, modal(880, BELL, 0.5, 5), 0.4)))

# Flak: a heavy launch, then the shell bursts.
S["Flak_Common"] = dict(  # POP goes the cork
    Fire=lambda: mix((0, E(osc([300, 900], 0.07), 0.001, 3), 1), (0, E(noise(0.04, 600, 5000), 0.0005, 4), 0.8), (0, thump(180, 90, 0.12), 0.6)),
    Hit=lambda: mix((0, E(osc([500, 1400], 0.06), 0.001, 3), 0.8), (0, boom(0.35, 80, 0.6), 0.8), (0.06, run(lambda f: E(osc(f, 0.06, "sq"), p=4), (880, 1175), 0.05), 0.15)))
S["Flak_Uncommon"] = dict(  # black powder
    Fire=lambda: rev(sat(mix((0, thump(150, 42, 0.45, 4), 1.1), (0, E(noise(0.35, 60, 3500), 0.001, 6), 1)), 2.5), 0.6, 0.15),
    Hit=lambda: rev(sat(boom(0.7, 50, 1.2), 2), 0.7, 0.2))
S["Flak_Rare"] = dict(  # a pufferfish: gulp, then a wet pop
    Fire=lambda: mix((0, E(osc([130, 380, 210], 0.22, "tri"), 0.01, 3), 1), (0.02, E(noise(0.12, 200, 1500)), 0.6), (0, thump(140, 60, 0.2), 0.7)),
    Hit=lambda: mix((0, E(osc([900, 120], 0.16), 0.001, 3), 0.9), (0, boom(0.45, 62, 0.8), 0.8), (0.04, echo(E(osc([400, 1100], 0.05), 0.003), 0.06, 4, 0.7), 0.4)))
S["Flak_Epic"] = dict(  # a shotgun full of nails
    Fire=lambda: sat(mix((0, thump(170, 55, 0.25), 1), (0, E(noise(0.18, 200, 7000), 0.0005, 5), 1), (0.08, modal(900, METAL, 0.12, 6), 0.3)), 2.5),
    Hit=lambda: mix((0, boom(0.4, 70), 0.9), *[(0.02 + 0.03 * i, modal(1900 + 370 * (i * 5 % 7), METAL, 0.16, 6), 0.3) for i in range(9)]))
S["Flak_Legendary"] = dict(  # a war drum; the hit is thunder
    Fire=lambda: rev(mix((0, modal(82, DRUM, 0.5, 4), 1.1), (0, thump(160, 62, 0.4), 0.9), (0, E(noise(0.04, 500, 4000)), 0.5)), 0.6, 0.2),
    Hit=lambda: rev(mix((0, E(noise(0.06, 1500, 12000), 0.0004, 4), 0.9), (0, E(noise(0.9, 40, 700), 0.003, 3) * (0.6 + 0.4 * flt(rng.standard_normal(n(0.9)), hi=12) * 8), 1.1), (0, thump(120, 40, 0.5), 0.8)), 1.0, 0.25))
S["Flak_Mythic"] = dict(  # a star going off
    Fire=lambda: mix((0, thump(190, 48, 0.35), 1), (0, pew(2200, 160, 0.35, 4, 0.5, 4, "saw"), 0.5), (0, E(noise(0.1, 500, 6000)), 0.6)),
    Hit=lambda: rev(mix((0, osc([3000, 200], 0.12) * np.linspace(0.2, 1, n(0.12)), 0.4), (0.11, sat(boom(0.9, 40, 1.2, 5000), 2.5), 1), (0.12, E(osc([90, 700], 0.5, "saw", 0.1, 20), 0.01, 3), 0.25)), 0.9, 0.25))
S["Flak_Exotic"] = dict(  # a temple gong and petals
    Fire=lambda: mix((0, modal(196, METAL, 0.5, 4), 0.8), (0, thump(150, 65, 0.25), 0.9)),
    Hit=lambda: rev(mix((0, run(lambda f: E(pluck(f, 0.4, 0.99), p=4), (587, 659, 880, 988, 1175), 0.04), 0.7), (0, boom(0.45, 60, 0.6), 0.8), (0.05, E(noise(0.4, 3000, 9000), 0.05, 3), 0.25)), 0.7, 0.25))
S["Flak_Chromatic"] = dict(  # disco: a kick, then a clap and a string stab
    Fire=lambda: mix((0, thump(190, 50, 0.3), 1.2), (0, E(noise(0.05, 5000, 14000), 0.001), 0.5), (0, E(flt(osc([110, 110], 0.18, "saw"), hi=1200), p=4), 0.4)),
    Hit=lambda: rev(mix((0, echo(E(noise(0.05, 900, 5000), 0.001, 3), 0.012, 4, 0.9), 0.8), (0.03, E(sum(osc(f, 0.35, "saw", 0.006, 6) for f in (440, 554, 659, 880)) / 4, 0.004, 3), 0.6), (0, thump(170, 55, 0.3), 0.8)), 0.7, 0.25))
S["Flak_DarkMatter"] = dict(  # iron chain, then the world caves in
    Fire=lambda: mix((0, thump(130, 36, 0.45, 4), 1.2), *[(0.02 * i, modal(640 + 90 * (i % 3), METAL, 0.12, 6), 0.25) for i in range(6)], (0, E(noise(0.15, 80, 1500)), 0.6)),
    Hit=lambda: rev(mix((0, whoosh(0.22, 5000, 120) * np.linspace(0.1, 1, n(0.22)) ** 2, 0.7), (0.21, boom(1.0, 30, 0.8, 900), 1.3)), 1.0, 0.25))
S["Flak_Godly"] = dict(  # Zeus throws
    Fire=lambda: mix((0, E(crackle(0.25, 700, 5000), 0.0005, 4), 0.8), (0, pew(4500, 90, 0.3, 5, 0.7, 4, "saw"), 0.5), (0, thump(170, 50, 0.3), 1)),
    Hit=lambda: rev(sat(mix((0, E(noise(0.1, 1000, 15000), 0.0003, 4), 1.1), (0.01, E(noise(1.0, 35, 900), 0.002, 3.5), 1), (0, thump(140, 38, 0.6), 1), (0.03, modal(392, BELL, 0.9, 4), 0.25)), 1.8), 1.2, 0.3))
S["Flak_Astral"] = dict(  # a falling rock, burning
    Fire=lambda: mix((0, thump(140, 45, 0.35), 1), (0, whoosh(0.45, 3000, 500, width=0.9) * np.linspace(1, 0, n(0.45)), 0.8), (0, E(osc([1300, 400], 0.4)), 0.25)),
    Hit=lambda: rev(sat(mix((0, boom(1.0, 36, 1.3, 1800), 1.1), (0.05, crackle(0.7, 45, 900, 2) * np.linspace(1, 0, n(0.7)), 0.7)), 2), 1.0, 0.25))
S["Flak_Ethereal"] = dict(  # the cauldron bubbles, the skull laughs
    Fire=lambda: mix((0, echo(E(osc([180, 520], 0.08), 0.004, 3), 0.055, 5, 0.85), 0.8), (0, thump(140, 58, 0.25), 0.9)),
    Hit=lambda: rev(mix((0, mix(*[(0.095 * i, vowel(osc([380 - 28 * i, 300 - 28 * i], 0.08, "saw"), "a") * env(0.08, 0.008, 2), 0.9) for i in range(6)]), 0.9), (0, boom(0.5, 52, 0.7), 0.9)), 0.9, 0.35))
S["Flak_Infinite"] = dict(  # a storm let out of its box
    Fire=lambda: mix((0, modal(1568, GLASS, 0.2, 6), 0.4), (0, thump(180, 44, 0.4), 1.1), (0, E(crackle(0.25, 400, 4500)), 0.5)),
    Hit=lambda: rev(mix((0, sat(boom(0.9, 38), 2), 0.9), *[(0.1 * i + 0.03 * (i % 2), E(crackle(0.12, 700, 3000 + 900 * i), 0.0005, 4), 0.6) for i in range(5)], (0.05, whoosh(0.8, 400, 1500, 300, width=0.8) * swell(0.8), 0.5)), 1.1, 0.3))

# Drones: small voices.
S["Drone_Common"] = dict(  # a toy dart gun: boing
    Fire=lambda: mix((0, E(osc([500, 300, 420, 340], 0.18, "tri", 0.05, 35), 0.001, 4), 0.8), (0, E(noise(0.02, 1000, 5000)), 0.7)),
    Hit=lambda: mix((0, E(osc([300, 1000], 0.05), 0.001, 2), 1), (0, modal(800, WOOD, 0.06), 0.4)))
S["Drone_Uncommon"] = dict(  # a blink
    Fire=lambda: mix((0, pew(1100, 2300, 0.07, 0.6, 2, 2), 0.7), (0.07, pew(2300, 900, 0.12, 0.8, 2, 4), 0.8)),
    Hit=lambda: pew(1500, 500, 0.12, 1.5, 3, 4))
S["Drone_Rare"] = dict(  # a claw snap and a bubble
    Fire=lambda: mix((0, modal(1500, WOOD, 0.06, 6), 0.9), (0, E(noise(0.02, 2000, 9000)), 0.6), (0.025, E(osc([350, 950], 0.09), 0.004, 3), 0.7)),
    Hit=lambda: mix((0, E(osc([600, 1500], 0.05), 0.002, 2), 0.8), (0, modal(2000, GLASS, 0.12, 6), 0.4)))
S["Drone_Epic"] = dict(  # a venomous flick
    Fire=lambda: mix((0, E(whoosh(0.1, 1500, 7000), 0.002, 3), 0.9), (0.04, pew(2600, 300, 0.14, 4, 0.5, 4, "saw"), 0.5)),
    Hit=lambda: mix((0, E(noise(0.2, 3500, 11000), 0.004, 4), 0.7), (0, thump(220, 90, 0.1), 0.8)))
S["Drone_Legendary"] = dict(  # a falcon's cry over a blade of a feather
    Fire=lambda: mix((0, E(osc([2700, 3300, 2100], 0.16, "saw", 0.04, 55), 0.008, 2.5), 0.4), (0, E(whoosh(0.16, 2500, 7000)), 0.8)),
    Hit=lambda: modal(2300, METAL, 0.16, 5))
S["Drone_Mythic"] = dict(  # a soft underwater zap
    Fire=lambda: flt(pew(900, 260, 0.2, 3, 1.5, 3, vib=0.15), hi=3500),
    Hit=lambda: mix((0, E(crackle(0.12, 350, 2200)), 0.8), (0, E(osc([300, 700], 0.1)), 0.6)))
S["Drone_Exotic"] = dict(  # a cricket's chirp
    Fire=lambda: E(osc([3900, 4300], 0.16) * (0.5 + 0.5 * np.sign(np.sin(tau * 45 * t(0.16)))), 0.004, 2.5) + 0.4 * E(osc([500, 900], 0.16), 0.004, 6),
    Hit=lambda: mix((0, modal(980, WOOD, 0.1), 0.9), (0, E(osc([1400, 600], 0.1)), 0.5)))
S["Drone_Chromatic"] = dict(  # a music-box flutter
    Fire=lambda: run(lambda f: modal(f, (1, 3.0, 6.1), 0.14, 5), (1568, 1976, 2349), 0.028),
    Hit=lambda: run(lambda f: modal(f, (1, 3.0), 0.12, 5), (2349, 1760), 0.03))
S["Drone_DarkMatter"] = dict(  # a bat's screech, dropped into hearing range
    Fire=lambda: mix((0, E(osc([5200, 2600, 3800], 0.16, "sin", 0.05, 60, 3, 0.5), 0.003, 2.5), 0.6), (0, thump(120, 50, 0.16), 0.8)),
    Hit=lambda: mix((0, E(osc([1200, 250], 0.13, "sin", 0, 0, 4, 1.41)), 0.8), (0, thump(110, 50, 0.12), 0.7)))
S["Drone_Godly"] = dict(  # Cupid's harp-bow
    Fire=lambda: mix((0, E(pluck(587, 0.3, 0.99), p=4), 0.8), (0.0, E(pluck(880, 0.3, 0.99), p=4), 0.6), (0.02, E(whoosh(0.12, 2000, 6000)), 0.5)),
    Hit=lambda: modal(1175, BELL, 0.25, 5))
S["Drone_Astral"] = dict(  # whale song in miniature, and a splash of stars
    Fire=lambda: mix((0, E(osc([420, 760, 560], 0.26, "sin", 0.02, 9, 0.5, 2), 0.03, 2), 0.9), (0.06, modal(3136, GLASS, 0.16, 6), 0.3)),
    Hit=lambda: mix((0, E(whoosh(0.14, 3000, 900)), 0.7), (0, modal(2637, GLASS, 0.18, 6), 0.5)))
S["Drone_Ethereal"] = dict(  # a scythe
    Fire=lambda: mix((0, whoosh(0.2, 900, 6000, 1800) * swell(0.2), 0.9), (0.04, modal(2700, METAL, 0.2, 5), 0.35)),
    Hit=lambda: mix((0, modal(1500, METAL, 0.16, 5), 0.7), (0, E(vowel(osc([300, 200], 0.15, "saw"), "o"), 0.01), 0.5)))
S["Drone_Infinite"] = dict(  # a small dragon with a large opinion
    Fire=lambda: mix((0, E(vowel(osc([260, 420, 240], 0.2, "saw", 0.06, 40), "a"), 0.006, 3), 0.7), (0, pew(1800, 450, 0.18, 2, 2, 4), 0.6)),
    Hit=lambda: mix((0, thump(200, 60, 0.18), 0.9), (0, modal(1175, BELL, 0.2, 5), 0.5)))

# Point defense: bright and quick; each one is good news.
S["PointDefense_Common"] = dict(Fire=lambda: mix((0, modal(620, METAL, 0.35, 5), 1), (0, thump(200, 110, 0.08), 0.5)))  # bonk
S["PointDefense_Uncommon"] = dict(Fire=lambda: mix((0, E(osc(740, 0.13), 0.01, 1.5) + 0.3 * E(noise(0.13, 700, 2000), 0.01, 3), 0.8), (0.16, E(osc(587, 0.2), 0.01, 2), 0.9), (0, modal(2200, WOOD, 0.04), 0.4)))  # cuckoo
S["PointDefense_Rare"] = dict(Fire=lambda: sat(echo(mix((0, E(noise(0.028, 200, 6000), 0.0005, 3), 1), (0, thump(240, 110, 0.03, 3), 0.8)), 0.024, 8, 0.95), 2))  # brrrt
S["PointDefense_Epic"] = dict(Fire=lambda: mix((0, E(vowel(osc([150, 210, 130], 0.18, "saw", 0.03, 20), "a"), 0.01, 2.5), 0.9), (0.05, E(whoosh(0.15, 900, 4000)), 0.6), (0.14, modal(1050, METAL, 0.25, 5), 0.6)))  # HOO, and bronze
S["PointDefense_Legendary"] = dict(Fire=lambda: mix((0, E(pluck(310, 0.18, 0.96), p=6), 0.9), (0, thump(260, 130, 0.08), 0.8), (0, E(noise(0.03, 800, 5000)), 0.6), (0, E(osc([700, 1400], 0.15)), 0.2)))  # an ace
S["PointDefense_Mythic"] = dict(Fire=lambda: mix((0, echo(modal(1900, WOOD, 0.04, 6), 0.016, 7, 0.95), 0.6), (0.09, E(whoosh(0.2, 1500, 5000, 1500)), 0.7), (0.09, pew(1200, 500, 0.2, 2.5, 1.5), 0.4)))  # the fan snaps open
S["PointDefense_Exotic"] = dict(Fire=lambda: mix((0, modal(330, WOOD, 0.18, 4), 1), (0, modal(1175, METAL, 0.35, 5), 0.35), (0.02, E(osc([260, 330], 0.2)), 0.4)))  # tok, off the shell
S["PointDefense_Chromatic"] = dict(Fire=lambda: rev(run(lambda f: modal(f, GLASS, 0.25, 5), (1047, 1319, 1568, 1976), 0.022), 0.5, 0.2))
S["PointDefense_DarkMatter"] = dict(Fire=lambda: mix((0, whoosh(0.1, 800, 5000) * np.linspace(0, 1, n(0.1)) ** 2, 0.5), (0.095, run(lambda f: modal(f, GLASS, 0.2, 6), (1480, 2217, 1109, 2960), 0.018), 0.8), (0.095, thump(120, 50, 0.2), 0.8)))
S["PointDefense_Godly"] = dict(Fire=lambda: rev(mix((0, modal(440, BELL, 0.5, 5), 0.8), (0, modal(880, METAL, 0.3, 5), 0.4), (0, thump(180, 80, 0.12), 0.6)), 0.6, 0.2))
S["PointDefense_Astral"] = dict(Fire=lambda: mix((0, echo(modal(2600, METAL, 0.03, 6), 0.03, 4, 0.9), 0.5), (0.1, modal(1760, GLASS, 0.3, 5), 0.8), (0.1, pew(2500, 1200, 0.18, 0.6), 0.3)))
S["PointDefense_Ethereal"] = dict(Fire=lambda: rev(mix((0, E(vowel(osc([520, 700, 390], 0.24, "saw", 0.03, 10), "i"), 0.02, 2), 0.9), (0, modal(900, WOOD, 0.08), 0.5)), 0.6, 0.35))
S["PointDefense_Infinite"] = dict(Fire=lambda: mix((0, pew(300, 2400, 0.12, 2, 2, 1.5), 0.5), (0.1, modal(1175, BELL, 0.35, 5), 0.8), (0.1, pew(2400, 600, 0.2, 2, 1.5), 0.4), (0.1, thump(180, 70, 0.15), 0.7)))

# Loudness each kind of slice aims for (loudest 80 ms, dBFS after a rough ear weighting).
LEVEL = dict(Fire=-15, Hit=-15, Start=-16, Loop=-21, Stop=-17)


def weight(x):
    return flt(x, 180, 9000, 1)


def level(x, target):
    w = max(1, n(0.08))
    p = np.sqrt(np.max(np.convolve(weight(x) ** 2, np.ones(w) / w, "same")))
    x = x * 10 ** (target / 20) / (p + 1e-9)
    over = np.abs(x).max() / 0.89
    return x / over if over > 1 else x


def slice_of(id, part):
    global rng
    rng = np.random.default_rng(zlib.crc32(f"{id}{part}".encode()))
    x = S[id][part]()
    x = np.asarray(x) - np.mean(x)
    if part != "Loop":
        x = flt(x, lo=28)
        quiet = np.flatnonzero(np.abs(x) > np.abs(x).max() * 0.004)
        x = x[: quiet[-1] + 1]
        f = min(len(x), n(0.012))
        x[-f:] *= np.linspace(1, 0, f)
    return level(x, LEVEL[part])


def write(path, x, *args):
    w = path.with_suffix(".tmp.wav")
    wavfile.write(w, SR, (np.clip(x, -1, 1) * 32767).astype(np.int16))
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(w), *args, str(path)], check=True)
    w.unlink()


if __name__ == "__main__":
    out = Path(sys.argv[1])
    (out / "previews").mkdir(parents=True, exist_ok=True)
    index, gap = {}, np.zeros(n(0.12))
    for kind in "Autocannon Missiles Laser Flak Drone PointDefense".split():
        parts, at = [gap], len(gap)
        for id in [i for i in S if i.startswith(kind + "_")]:
            index[id], demo = {}, []
            for part in S[id]:
                x = slice_of(id, part)
                pad = n(0.1) if part == "Loop" else 0
                body = np.concatenate([x[-pad:], x, x[:pad]]) if pad else x
                index[id][part] = [round((at + pad) / SR, 4), round((at + pad + len(x)) / SR, 4)]
                parts += [body, gap]
                at += len(body) + len(gap)
                demo += [x, x] if part == "Loop" else [x] if kind == "Laser" else [np.pad(x, (0, n(0.25)))] * (3 if part == "Fire" else 1)
            write(out / "previews" / f"{id}.mp3", np.concatenate(demo), "-b:a", "160k")
        write(out / f"Supports_{kind}.ogg", np.concatenate(parts), "-c:a", "libvorbis", "-q:a", "6")
        print(kind, len([i for i in index if i.startswith(kind + "_")]), "weapons", round(at / SR, 1), "s")
    Path(__file__).resolve().parents[2].joinpath("models/supportSounds.json").write_text(json.dumps(index, indent=1) + "\n")
