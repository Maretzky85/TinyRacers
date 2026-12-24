#!/usr/bin/env python3
"""Seamless one-second loops for the cars: audio/engine.wav, audio/skid.wav, and the horn. Run: python3 tools/gen_engine.py"""
import os, wave
import numpy as np
SR = 32000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio")
t = np.arange(SR) / SR
rng = np.random.default_rng(3)

def save(name, x, peak):
    x = x / np.abs(x).max() * peak
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())

def loop_noise(lo, hi):
    """noise built from whole-numbered frequencies, so one second loops without a click"""
    f = np.arange(SR // 2 + 1)
    spec = np.where((f >= lo) & (f <= hi), np.exp(2j * np.pi * rng.random(len(f))), 0)
    x = np.fft.irfft(spec, SR)
    return x / np.abs(x).max()

# little four-stroke: 60 Hz firing with an uneven 30 Hz and 15 Hz beat, all whole numbers
eng = sum(np.sin(2 * np.pi * 60 * n * t + 0.4 * n) / n ** 1.1 for n in range(1, 14))
eng += 0.55 * sum(np.sin(2 * np.pi * 30 * n * t + n) / n for n in range(1, 9))
eng *= 1 + 0.22 * np.sin(2 * np.pi * 15 * t)
eng = np.tanh(eng * 0.9) + 0.10 * loop_noise(300, 2600) * (1 + np.sin(2 * np.pi * 60 * t))
save("engine", eng, 0.7)
save("skid", loop_noise(1500, 3600) * (1 + 0.35 * np.sin(2 * np.pi * 37 * t)) + 0.35 * np.sin(2 * np.pi * 1180 * t + 1.5 * np.sin(2 * np.pi * 23 * t)), 0.6)
h = np.arange(int(0.32 * SR)) / SR
env = np.minimum(1, h / 0.012) * np.minimum(1, (0.32 - h) / 0.05)
save("horn", env * sum((np.sin(2 * np.pi * 415 * n * h) + np.sin(2 * np.pi * 523 * n * h)) / n for n in (1, 2, 3, 5)), 0.6)
