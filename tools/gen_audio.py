#!/usr/bin/env python3
"""Synthesises every sound in audio/. Run: python3 tools/gen_audio.py"""
import os, wave
import numpy as np

SR = 32000
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "audio")
rng = np.random.default_rng(7)
SEMI = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def midi(s):
    """'F#4' -> midi number"""
    return 12 * (int(s[-1]) + 1) + SEMI[s[0]] + s.count("#") - s[1:].count("b")


def hz(m): return 440.0 * 2 ** ((m - 69) / 12)


def T(d): return np.arange(int(d * SR)) / SR


def sweep(f):
    """phase (in cycles) of a frequency curve"""
    return np.cumsum(f) / SR


def noise(n, lo=0, hi=16000):
    """band-limited noise, peak 1"""
    s = np.fft.rfft(rng.standard_normal(n))
    f = np.fft.rfftfreq(n, 1 / SR)
    s *= 1 / (1 + (f / hi) ** 4) * (1 - 1 / (1 + (f / max(lo, 1)) ** 4))
    x = np.fft.irfft(s, n)
    return x / np.abs(x).max()


def harm(ph, f, kind="square", top=7000):
    """band-limited waveform from additive harmonics (f = highest frequency used)"""
    x = np.zeros(len(ph))
    n = 1
    while n * f < top and n < 30:
        if kind == "saw": a = 1 / n
        elif kind == "square": a = 1 / n if n % 2 else 0
        elif kind == "pulse": a = np.sin(np.pi * n * 0.25) / n
        else: a = (1 / n ** 2) * (-1) ** (n // 2) if n % 2 else 0  # tri
        if a: x += a * np.sin(2 * np.pi * n * ph)
        n += 1
    return x


def fade(x, a=0.002, r=0.01):
    x = x.copy()
    i, o = max(2, int(a * SR)), max(2, int(r * SR))
    x[:i] *= np.linspace(0, 1, i)
    x[-o:] *= np.linspace(1, 0, o)
    return x


def save(name, x, peak=0.8):
    assert np.isfinite(x).all(), name
    x = x / np.abs(x).max() * peak
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes(np.round(x * 32767).astype("<i2").tobytes())


# ---------------------------------------------------------------- effects
def tone(m, d, kind="square", dec=8.0):
    t = T(d)
    return fade(harm(hz(m) * t, hz(m), kind) * np.exp(-dec * t))


def seq(notes, step, d, kind="pulse", dec=8.0):
    x = np.zeros(int((step * (len(notes) - 1) + d) * SR) + 1)
    for i, m in enumerate(notes):
        y = tone(m, d, kind, dec)
        k = int(i * step * SR)
        x[k:k + len(y)] += y
    return x


def effects():
    t = T(.16)
    save("bump", fade(np.sin(2 * np.pi * sweep(70 + 150 * np.exp(-t * 40))) * np.exp(-t * 24)
                      + .35 * noise(len(t), 200, 2500) * np.exp(-t * 70)))
    t = T(.28)
    f = 260 + 900 * np.exp(-t * 14)
    save("pop", fade(harm(sweep(f), 1160, "tri") * np.exp(-t * 13) + .4 * noise(len(t), 500, 5000) * np.exp(-t * 60)))
    t = T(.5)
    e = np.minimum(1, t / .06) * np.exp(-t * 5)
    save("boost", fade((.7 * harm(sweep(180 + 700 * (t / .5) ** .7), 880, "saw", 5000)
                        + .7 * noise(len(t), 500, 4500)) * e, r=.05))
    t = T(.6)
    e = np.minimum(1, t / .02) * np.exp(-t * 4.5)
    save("rocket", fade((noise(len(t), 250, 3000) + .5 * np.sin(2 * np.pi * sweep(900 * np.exp(-t * 3) + 120))) * e, r=.08))
    t = T(.5)
    f = 950 - 280 * t / .5 + 45 * np.sin(2 * np.pi * 27 * t)
    e = np.minimum(1, t / .02) * np.minimum(1, (.5 - t) / .2)
    save("spin", fade((.6 * harm(sweep(f), 1000, "tri") + .3 * np.sin(2 * np.pi * sweep(f * 1.51))
                       + .5 * noise(len(t), 700, 3000)) * e, r=.05), .7)
    save("pick", seq([76, 81, 88], .055, .2, "pulse", 14))
    save("beep", tone(69, .17, "square", 9), .7)
    save("go", tone(81, .5, "square", 5) + .6 * tone(76, .5, "square", 5) + .5 * tone(69, .5, "square", 5))
    fan = [(0, 72, .16), (.13, 72, .16), (.26, 72, .16), (.39, 76, .3), (.65, 74, .2), (.8, 76, .2), (.95, 79, .9)]
    x = np.zeros(int(1.9 * SR))
    for s, m, d in fan:
        for iv, g in ((0, 1), (-12, .5), (-5 if m in (72, 76) else -3, .4)):
            y = tone(m + iv, d, "pulse", 2.5); k = int(s * SR); x[k:k + len(y)] += g * y
    save("win", x)
    t = T(.85)
    save("boom", fade((np.sin(2 * np.pi * sweep(38 + 120 * np.exp(-t * 14))) * 1.1
                       + np.tanh(2 * noise(len(t), 30, 900)) * .8) * np.exp(-t * 5)
                      + .4 * noise(len(t), 500, 5000) * np.exp(-t * 28), r=.1))
    t = T(.38)
    wob = .6 + .4 * np.sin(2 * np.pi * 26 * t)
    save("splat", fade(noise(len(t), 150, 1600) * np.exp(-t * 11) * wob
                       + .8 * np.sin(2 * np.pi * sweep(110 + 330 * np.exp(-t * 22))) * np.exp(-t * 16)))


# ---------------------------------------------------------------- music
class Song:
    """Notes are mixed into a circular buffer, so tails wrap round: a seamless loop."""
    def __init__(s, bpm, bars, swing=0.0):
        s.beat = SR * 60 // bpm
        s.n = s.beat * 4 * bars
        s.buf = np.zeros(s.n)
        s.swing = swing

    def put(s, beat, x, g):
        if s.swing and beat % 1 == .5: beat += s.swing
        i = (int(round(beat * s.beat)) + np.arange(len(x))) % s.n
        np.add.at(s.buf, i, x * g)

    def note(s, beat, m, beats, g, kind="pulse", dec=3.0, vib=0.0, top=6000):
        t = T(beats * s.beat / SR)
        f = hz(m)
        ph = f * t + vib * f * .0009 * np.sin(2 * np.pi * 5.5 * t) * np.minimum(1, t / .25)
        s.put(beat, fade(harm(ph, f, kind, top) * np.exp(-dec * t), .003, .015), g)

    def line(s, start, text, step, g, **k):
        """'E5 - . G5': '-' holds the previous note, '.' rests"""
        toks = text.replace("|", " ").split()
        i = 0
        while i < len(toks):
            j = i + 1
            if toks[i] not in ".-":
                while j < len(toks) and toks[j] == "-": j += 1
                s.note(start + i * step, midi(toks[i]), (j - i) * step * .94, g, **k)
            i = j

    def kick(s, b, g=1.0):
        t = T(.22); s.put(b, fade(np.sin(2 * np.pi * sweep(48 + 130 * np.exp(-t * 34))) * np.exp(-t * 13), .001), g)

    def snare(s, b, g=.5):
        t = T(.18); s.put(b, fade(noise(len(t), 900, 6500) * np.exp(-t * 22) + .5 * np.sin(2 * np.pi * 190 * t) * np.exp(-t * 28), .001), g)

    def clap(s, b, g=.5):
        t = T(.2); e = sum(np.where(t >= o, np.exp(-(t - o) * 90), 0) for o in (0, .012, .024)) + np.where(t > .03, np.exp(-(t - .03) * 24), 0)
        s.put(b, fade(noise(len(t), 800, 4500) * e, .001), g)

    def hat(s, b, g=.12, d=.05):
        t = T(d); s.put(b, fade(noise(len(t), 6000, 13000) * np.exp(-t * 3.5 / d), .001, .005), g)

    def save(s, name): save(name, np.tanh(s.buf / np.abs(s.buf).max() * 1.6))


CH = {"C": (48, 52, 55), "Dm": (50, 53, 57), "Em": (52, 55, 59), "E": (52, 56, 59), "F": (53, 57, 60),
      "G": (55, 59, 62), "Am": (57, 60, 64), "Am7": (57, 60, 64, 67), "D7": (54, 57, 60, 62),
      "Fmaj": (53, 57, 60, 64), "E7": (52, 56, 59, 62)}
ROOT = {"C": 36, "D": 38, "E": 40, "F": 41, "G": 43, "A": 45}


def race():
    s = Song(150, 24)
    ch = "Am F C G Am F G E Am F C G Am F G Am F G Am Am F G E E".split()
    a = ("A4 . C5 E5 - D5 C5 B4 | A4 - C5 - F5 - E5 C5 | E5 . G5 E5 - D5 C5 D5 | B4 - D5 - G5 - - . |"
         "A4 . C5 E5 - D5 C5 B4 | A4 - C5 - F5 - A5 - | G5 - F5 E5 D5 - B4 D5 | E5 - G#4 B4 E5 - - . |")
    a2 = ("A5 . E5 A5 - G5 E5 D5 | C5 - F5 - A5 - G5 F5 | E5 . G5 C6 - B5 G5 E5 | D5 - G5 - B5 - - . |"
          "A5 . E5 A5 - G5 E5 D5 | C5 - F5 - A5 - F5 A5 | B5 - A5 G5 D5 - G5 B5 | A5 - - - E5 A5 . . |")
    b = ("C5 - - A4 C5 - F5 - | D5 - - B4 D5 - G5 - | E5 - - C5 E5 - A5 - | G5 - E5 - C5 - A4 - |"
         "F5 - - C5 F5 - A5 - | G5 - - D5 G5 - B5 - | G#5 - E5 - B4 - E5 - | G#4 B4 E5 G#5 B5 - - . |")
    s.line(0, a + a2 + b, .5, .30, kind="pulse", dec=1.8, vib=1)
    for bar, c in enumerate(ch):
        b0, r, n = bar * 4, ROOT[c[0]], CH[c]
        for i in range(8):  # driving octave bass
            s.note(b0 + i * .5, r + (12 if i % 2 else 0), .42, .42, "tri", 3)
            s.note(b0 + i * .5, r + (12 if i % 2 else 0), .42, .09, "saw", 5, top=1500)
        for i in range(16):  # sixteenth arpeggio
            s.note(b0 + i * .25, (n + (n[0] + 12,))[(0, 1, 2, 3, 2, 1, 2, 3)[i % 8]] + 12, .22, .10, "square", 9, top=4500)
        for q in (0, 1.5, 2) if bar % 2 else (0, 2, 2.5): s.kick(b0 + q, .85)
        for q in (1, 3): s.snare(b0 + q, .5)
        for i in range(8): s.hat(b0 + i * .5, .15 if i % 2 else .09)
        if bar % 8 == 7:
            for i in range(4): s.snare(b0 + 3 + i * .25, .25 + .08 * i)
    s.save("race")


def menu():
    s = Song(100, 16, swing=.12)
    ch = "C Am F G C Am Dm G F G Em Am Dm G C G".split()
    mel = ("E5 - G5 - E5 D5 C5 - | E5 - - C5 A4 - - . | A4 - C5 - F5 E5 D5 C5 | D5 - - - . G4 A4 B4 |"
           "C5 - E5 - G5 - E5 C5 | A5 - G5 E5 C5 - - . | D5 E5 F5 - A5 - F5 D5 | G5 - - - . . G5 - |"
           "A5 - F5 - C5 - F5 A5 | G5 - D5 - B4 - D5 G5 | G5 - E5 - B4 - E5 - | C5 - B4 C5 E5 - - . |"
           "F5 - D5 - A4 - D5 F5 | E5 D5 B4 D5 G4 - B4 D5 | C5 - E5 - G5 - C6 - | B5 - G5 - D5 - . . |")
    s.line(0, mel, .5, .34, kind="tri", dec=1.6, vib=.8)
    s.line(0, mel, .5, .07, kind="pulse", dec=5)
    for bar, c in enumerate(ch):
        b0, r, n = bar * 4, ROOT[c[0]], CH[c]
        for q, m in ((0, r), (1.5, r + 7), (2, r + 12), (3, r + 7)): s.note(b0 + q, m, .8, .42, "tri", 3)
        for q in (.5, 1.5, 2.5, 3.5):  # off-beat plucks
            for m in n: s.note(b0 + q, m + 12, .35, .075, "pulse", 9, top=4000)
        s.kick(b0, .55); s.kick(b0 + 2, .5)
        for q in (1, 3): s.snare(b0 + q, .2)
        for i in range(8): s.hat(b0 + i * .5, .07 if i % 2 else .04)
    s.save("menu")


def dance():
    s = Song(120, 16)
    ch = ("Am7 D7 Am7 D7 Am7 D7 Fmaj E7 " * 2).split()
    root = {"Am7": 33, "D7": 38, "Fmaj": 29, "E7": 28}
    hook = ("A4 . C5 . D5 - . . D#5 D5 C5 . A4 . G4 . | A4 - . . . . C5 . D5 . C5 . A4 - - . |"
            "A4 . C5 . D5 - . . D#5 D5 C5 . E5 - G5 . | F#5 - . D5 . . C5 . A4 - - - . . . . |"
            "E5 . G5 . A5 - . . G5 E5 D5 . C5 . D5 . | F#5 - . . . . E5 . D5 . C5 . A4 - - . |"
            "C5 . C5 . . A4 C5 . E5 - . C5 . . D5 . | E5 - . B4 . . D5 . G#4 - B4 - E5 - . . |")
    s.line(0, hook, .25, .27, kind="pulse", dec=3, vib=.6)
    s.line(32, hook, .25, .27, kind="pulse", dec=3, vib=.6)
    s.line(32, hook.replace("5", "6").replace("4", "5"), .25, .08, kind="square", dec=5)
    for bar, c in enumerate(ch):
        b0, r, n = bar * 4, root[c], CH[c]
        for q, o, d in ((0, 0, .6), (.75, 12, .2), (1.5, 0, .3), (1.75, 12, .2), (2.5, 10, .3), (2.75, 12, .2), (3.25, 7, .2), (3.5, 10, .4)):
            s.note(b0 + q, r + o, d, .45, "tri", 4)
            s.note(b0 + q, r + o, d, .22, "saw", 7, top=1800)
        for q in (.5, 1.25, 2.25, 2.5, 3.5):  # clavinet stabs
            for m in n: s.note(b0 + q, m + 12, .16, .07, "saw", 10, top=5000)
        for q in range(4):  # four on the floor, very obvious
            s.kick(b0 + q, 1.05)
            s.hat(b0 + q + .5, .22, .11)
            for k in (.25, .75): s.hat(b0 + q + k, .07)
        for q in (1, 3): s.clap(b0 + q, .6)
        if bar % 8 == 7:
            for i in range(3): s.clap(b0 + 3.25 + i * .25, .35)
    s.save("dance")


def check():
    for f in sorted(os.listdir(OUT)):
        if not f.endswith(".wav"): continue
        with wave.open(os.path.join(OUT, f)) as w:
            assert (w.getnchannels(), w.getsampwidth(), w.getframerate()) == (1, 2, SR)
            x = np.frombuffer(w.readframes(w.getnframes()), "<i2") / 32767
        pk, msg = np.abs(x).max(), ""
        assert .3 < pk < .95, f
        if f[:-4] in ("race", "menu", "dance"):
            seam, typ = abs(x[0] - x[-1]), np.percentile(np.abs(np.diff(x)), 99.9)
            assert seam <= typ, (f, seam, typ)
            msg = f"seam {seam:.4f} (p99.9 step {typ:.4f})"
        else:
            assert abs(x[0]) < .01 and abs(x[-1]) < .01 and len(x) < 2.5 * SR, f
        print(f"{f:12} {len(x)/SR:6.2f}s peak {pk:.2f} rms {np.sqrt((x**2).mean()):.3f} dc {x.mean():+.4f} {msg}")


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    effects(); race(); menu(); dance(); check()
