#!/usr/bin/env python3
"""Synthesises the original soundtrack in music/. Run: python3 tools/gen_music.py [id ...]
Everything is mixed into circular buffers, so note tails, echo and reverb wrap round and the loops are seamless."""
import json, os, re, subprocess, sys, tempfile
os.environ.setdefault("OPENBLAS_NUM_THREADS", "1")
from functools import lru_cache
from multiprocessing import Pool
import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "music")
MINOR, DORIAN, PHRYG, MAJOR = [0, 2, 3, 5, 7, 8, 10], [0, 2, 3, 5, 7, 9, 10], [0, 1, 3, 5, 7, 8, 10], [0, 2, 4, 5, 7, 9, 11]
TAU = 2 * np.pi

# Melodies: "degree:length in 16ths", one bar per |; 8 = octave above 1; + sharpens; r = rest.
# Chords are scale degrees ("5M" = major dominant).
TRACKS = [
    dict(id="redline_sunrise", name="Redline Sunrise", bpm=140, key=52, scale=MINOR, swing=0,
         A="1 1 6 7 1 3 4 5", B="6 7 1 1 6 7 3 7", form="I4 A8 B8 D8 V8 W8 O4",
         mA="5:3 5:1 8:4 7:2 5:4 r:2|3:3 4:1 5:6 3:2 1:4|6:3 6:1 8:4 10:4 9:2 8:2|9:6 7:2 4:4 5:2 7:2|"
            "8:3 8:1 10:4 9:2 8:4 r:2|7:3 8:1 7:4 5:6 3:2|6:3 5:1 6:4 8:4 6:4|9:8 7:4 5:4",
         mB="10:6 8:6 10:4|11:6 9:6 7:4|12:8 10:4 8:4|8:2 9:2 10:4 8:4 5:4|10:6 8:6 6:4|9:6 11:6 9:4|12:6 14:6 12:4|11:4 9:4 7:4 4:4",
         bass="0.0o0.0o0.0o0.5o", bv="synth", lead="saw", kick="x.....x.x.....x.", snare="....x.......x...",
         hat="x.xxx.xox.xxx.xo", stab="x..x..x...x..x..", arp="0121321201213212", pad=.7),
    dict(id="rubber_shoulder", name="Rubber Shoulder", bpm=118, key=50, scale=DORIAN, swing=.16,
         A="1 1 4 4 1 1 7 4", B="3 4 1 1 3 4 5 5", form="I4 A8 B8 D4 V8 W8",
         mA="1:2 r:1 3:1 4:2 5:4 r:2 7:2 5:2|8:3 7:3 5:2 r:8|6:2 r:1 5:1 6:2 8:4 r:2 6:2 4:2|4:3 6:3 8:2 r:8|"
            "10:2 r:1 9:1 8:2 7:4 r:2 5:2 7:2|8:3 5:3 3:2 r:8|9:2 r:1 8:1 9:2 11:4 9:2 7:4|8:6 6:6 4:4",
         mB="7:6 5:6 3:4|8:6 6:6 4:4|5:3 7:3 8:4 10:6|8:2 7:2 5:4 3:4 1:4|7:6 10:6 7:4|11:6 8:6 6:4|9:3 9:3 11:4 9:6|7:4 5:4 9:4 7:4",
         bass="0..o.0.o0.7o.05o", bv="slap", lead="square", kick="x..x..x...x..x..", snare="....x..g.g..x..g",
         hat="xxx.xxx.xxxoxxx.", stab="..x..x....x..x..", arp="0.2.1.3.0.2.3.1.", pad=.5),
    dict(id="tunnel_nine", name="Tunnel Nine", bpm=135, key=54, scale=PHRYG, swing=0,
         A="1 1 6 2 1 1 7 2", B="6 7 1 1 6 2 1 1", form="I4 A8 B8 D8 V8 W8 O4",
         mA="1:2 1:1 r:1 3:2 1:2 5:2 r:2 3:2 1:2|1:2 1:1 r:1 3:2 1:2 8:4 5:4|6:2 6:1 r:1 8:2 6:2 3:4 6:4|6:4 4:4 2:4 4:4|"
            "8:2 8:1 r:1 10:2 8:2 12:2 r:2 10:2 8:2|8:2 8:1 r:1 10:2 8:2 5:4 3:4|7:2 7:1 r:1 9:2 7:2 4:4 7:4|9:8 6:4 4:4",
         mB="10:12 8:4|11:12 9:4|12:8 10:8|8:4 10:4 12:4 8:4|13:8 10:8|9:8 11:8|12:12 10:4|8:16",
         bass=".000.000.000.00o", bv="acid", lead="square", kick="x...x...x...x...", snare="....x.......x..g",
         hat="..o...o...o...ox", stab="x..x..x..x..x...", arp="0123012301230123", pad=.9),
    dict(id="sodium_lights", name="Sodium Lights", bpm=105, key=57, scale=MAJOR, swing=0,
         A="4 1 5 6 4 1 2 5", B="6 3 4 1 6 3 4 5", form="I4 A8 B8 D4 V8 O4",
         mA="6:6 8:6 10:4|10:8 9:2 8:2 5:4|9:6 7:6 5:4|8:10 r:2 6:2 7:2|8:6 11:6 10:4|12:8 10:4 8:4|11:6 9:6 6:4|9:12 r:4",
         mB="13:6 12:2 10:8|12:6 10:2 7:8|11:6 10:2 8:8|10:4 8:4 5:8|8:4 10:4 13:8|12:6 14:6 12:4|13:8 11:4 8:4|9:4 11:4 12:8",
         bass="0..0..0.5.0...o.", bv="synth", lead="saw", kick="x.......x.x.....", snare="....x.......x...",
         hat="x.x.x.x.x.x.x.xo", stab="......x.........", arp="0123213201232132", pad=1.6),
    dict(id="panic_gearbox", name="Panic Gearbox", bpm=160, key=48, scale=MINOR, swing=0,
         A="1 6 1 7 1 6 4 5M", B="4 1 6 3 4 1 5M 5M", form="I4 A8 B8 D8 V8 S8 W8 O4",
         mA="1:1 2:1 3:2 5:2 3:2 8:2 7:2 5:4|6:1 7:1 8:2 10:2 8:2 6:4 3:4|5:2 5:1 5:1 8:2 5:2 10:2 9:2 8:4|9:2 9:1 9:1 11:2 9:2 7:4 4:4|"
            "1:1 2:1 3:2 5:2 3:2 8:2 10:2 12:4|13:2 12:2 10:4 8:4 6:4|8:2 6:2 4:2 6:2 8:2 11:2 8:4|9:4 7+:4 5:4 7+:4",
         mB="11:8 8:4 11:4|12:8 10:4 8:4|13:6 12:2 10:4 8:4|12:8 10:4 7:4|11:4 13:4 11:4 8:4|12:4 10:4 8:4 5:4|7+:4 9:4 12:4 9:4|14+:12 12:4",
         bass="00o000o000o00o5o", bv="slap", lead="saw", kick="x.x.......xx....", snare="....x..g.g..x..g",
         hat="x.x.x.x.x.x.x.xo", stab="x.....x.....x...", arp="0213021302130213", pad=.5),
]


def hz(m): return 440.0 * 2 ** ((m - 69) / 12)
def T(d): return np.arange(int(d * SR)) / SR


def env(n, a=.004, r=.02):
    e = np.ones(n)
    i, o = min(n // 2, max(2, int(a * SR))), min(n // 2, max(2, int(r * SR)))
    e[:i] = np.linspace(0, 1, i)
    e[-o:] *= np.linspace(1, 0, o)
    return e


def osc(f, t, kind, cut, vib=0.0, ph=0.0):
    """additive saw/square/pulse through a moving low-pass; cut may be a curve"""
    phase = f * t + ph
    if vib: phase = phase + vib * f * np.clip((t - .18) * 5, 0, 1) * np.sin(TAU * 5.6 * t) / (TAU * 5.6)
    z = np.exp(1j * TAU * phase)
    p = np.ones_like(z)
    x = np.zeros(len(t))
    for k in range(1, max(2, min(40, int(11000 / f)))):
        p = p * z
        a = 1 / k if kind == "saw" else (k % 2) * 1.2 / k if kind == "square" else 1.4 * np.sin(np.pi * k * .22) / k
        if a: x += a / (1 + (k * f / cut) ** 4) ** .5 * p.imag
    return x


def spread(f, t, kind, cut, cents, vib=0.0):
    d = 2 ** (cents / 1200)
    c = osc(f, t, kind, cut, vib)
    return np.stack([c * .7 + osc(f / d, t, kind, cut, vib, .31), c * .7 + osc(f * d, t, kind, cut, vib, .67)])


@lru_cache(None)
def voice(kind, m, d):
    f = hz(m)
    if kind in ("saw", "square"):
        t = T(d + .05)
        return spread(f, t, kind, 2200 + 4500 * np.exp(-t * 7), 9, .011) * (.72 + .28 * np.exp(-t * 6)) * env(len(t), .006, .05)
    if kind == "slap":  # two-operator FM with a bright knock at the front
        t = T(d + .03)
        mod = (3.8 * np.exp(-t * 16) + .9) * np.sin(TAU * f * t) + 1.6 * np.exp(-t * 45) * np.sin(TAU * 3 * f * t)
        x = np.sin(TAU * f * t + mod) * np.exp(-t * 3.2) + .3 * np.sin(TAU * f * t)
        return np.stack([x, x]) * env(len(t), .002, .02)
    if kind in ("synth", "acid"):
        t = T(d + .03)
        cut = 260 + (2600 if kind == "acid" else 1700) * np.exp(-t * (16 if kind == "acid" else 11))
        x = osc(f, t, "saw", cut) + .5 * osc(f * 1.006, t, "square", cut) + .5 * np.sin(TAU * f * t)
        return np.stack([x, x]) * np.exp(-t * 1.5) * env(len(t), .003, .02)
    if kind == "arp":
        t = T(.2)
        x = osc(f, t, "pulse", 5000.0) * np.exp(-t * 15) * env(len(t), .002, .03)
        return np.stack([x, x])
    if kind == "stab":
        t = T(d)
        return spread(f, t, "saw", 700 + 5000 * np.exp(-t * 12), 14) * np.exp(-t * 5) * env(len(t), .002, .04)
    if kind == "pad":
        t = T(d + .3)
        return spread(f, t, "saw", 1100.0, 12) * env(len(t), .25, .35)
    if kind == "bell":
        t = T(d + .7)
        x = np.sin(TAU * f * t + 2.2 * np.exp(-t * 5) * np.sin(TAU * 3.5 * f * t)) * np.exp(-t * 3)
        return np.stack([x, x]) * env(len(t), .002, .2)


def noise(rng, n, lo, hi):
    s = np.fft.rfft(rng.standard_normal(n))
    f = np.fft.rfftfreq(n, 1 / SR)
    x = np.fft.irfft(s / (1 + (f / hi) ** 4) * (1 - 1 / (1 + (f / lo) ** 4)), n)
    return x / np.abs(x).max()


def drumkit(rng):
    k, st = {}, lambda x, w=0: np.stack([x, x])
    t = T(.28)
    k["kick"] = st(np.tanh(2.2 * np.sin(TAU * np.cumsum(47 + 190 * np.exp(-t * 34)) / SR) * np.exp(-t * 9)) * env(len(t), .001, .05)
                   + .35 * noise(rng, len(t), 1500, 7000) * np.exp(-t * 220))
    t = T(.23)  # gated: the room holds nearly flat, then is cut off
    gate = (.5 * np.exp(-t * 3)) * (t < .19) * np.clip((.19 - t) * 90, 0, 1)
    body = np.sin(TAU * np.cumsum(185 + 90 * np.exp(-t * 50)) / SR) * np.exp(-t * 17)
    k["snare"] = np.stack([body * .8 + noise(rng, len(t), 700, 9500) * (.7 * np.exp(-t * 26) + gate) for _ in "LR"])
    t = T(.07)
    k["ghost"] = st((noise(rng, len(t), 1200, 8000) * .5 + .3 * np.sin(TAU * 200 * t)) * np.exp(-t * 55)) * .45
    k["hat"] = st(noise(rng, len(t), 7500, 17000) * np.exp(-t * 75) * env(len(t), .0005, .01)) * .3
    t = T(.22)
    k["ohat"] = st(noise(rng, len(t), 6500, 17000) * np.exp(-t * 14) * env(len(t), .0005, .03)) * .3
    t = T(1.6)
    k["crash"] = np.stack([noise(rng, len(t), 3500, 15000) * np.exp(-t * 3) * env(len(t), .001, .2) for _ in "LR"]) * .5
    t = T(.3)
    for i, f in enumerate((210, 160, 120, 88)):
        x = np.tanh(1.8 * np.sin(TAU * np.cumsum(f * (1 + .7 * np.exp(-t * 22))) / SR) * np.exp(-t * 8)) * env(len(t), .001, .05)
        p = .25 + i * .17
        k["tom%d" % i] = np.stack([x * (1 - p), x * p]) * 1.5
    return k


class Song:
    def __init__(s, c):
        s.c, s.step = c, 15.0 / c["bpm"]
        s.form = [(p[0], int(p[1:])) for p in c["form"].split()]
        s.bars = sum(n for _, n in s.form)
        s.n = round(s.bars * 16 * s.step * SR)
        s.bus = {b: np.zeros((2, s.n)) for b in ("drums", "bass", "lead", "harm", "bell", "arp", "stab", "pad")}
        s.log, s.kicks = [], []

    def add(s, bus, st, y, g=1.0, pan=0.0):
        if st % 2 == 1: st += s.c["swing"]  # swung 16ths
        i = np.arange(y.shape[1]) + round(st * s.step * SR)
        s.bus[bus][:, i % s.n] += y * np.array([[g * min(1, 1 - pan)], [g * min(1, 1 + pan)]])

    def note(s, deg, sharp=0, octave=0):
        return s.c["key"] + s.c["scale"][(deg - 1) % 7] + 12 * ((deg - 1) // 7 + octave) + sharp

    def chord(s, name):
        r = int(name[0])
        return [s.note(r), s.note(r + 2, "M" in name), s.note(r + 4)]

    def melody(s, text, bar0, ch, bus, kind, octave, harm=False, only=None):
        for b, bar in enumerate(text.split("|")):
            pos = 0
            for tok in bar.split():
                d, ln = tok.split(":"); ln = int(ln)
                if d != "r" and (only is None or b in only):
                    m = s.note(int(d.strip("+")), "+" in d, octave)
                    st = (bar0 + b) * 16 + pos
                    s.add(bus, st, voice(kind, m, round(ln * s.step * .93, 4)))
                    s.log.append((bus, st, m, ch[b]))
                    if harm:  # nearest chord tone at least a third below
                        h = max(p + 12 * o for p in s.chord(ch[b]) for o in range(-3, 4) if p + 12 * o <= m - 3)
                        s.add("harm", st, voice("square", h, round(ln * s.step * .93, 4)))
                        s.log.append(("harm", st, h, ch[b]))
                pos += ln
            assert pos == 16, (s.c["id"], b, pos)

    def compose(s, kit):
        c, bar = s.c, 0
        for idx, (sec, nb) in enumerate(s.form):
            kind = {"V": "A", "W": "B", "S": "A", "I": "A", "O": "A", "D": "A"}.get(sec, sec)
            ch = c[kind].split()[:nb] if sec not in "O" else c["A"].split()[4:4 + nb]
            if sec in "AV": s.melody(c["mA"], bar, ch, "lead", c["lead"], 1, sec == "V")
            if sec in "BW": s.melody(c["mB"], bar, ch, "lead", c["lead"], 0 if c["key"] > 55 else 1, sec == "W")
            if sec == "D": s.melody("|".join(c["mA"].split("|")[:nb]), bar, ch, "bell", "bell", 1, only=range(0, nb, 1 if nb == 4 else 2))
            for b in range(nb):
                s.bar(kit, sec, bar + b, b, nb, ch[b], idx)
            bar += nb

    def bar(s, kit, sec, bar, b, nb, cn, idx):
        c, st0, tri, r = s.c, bar * 16, s.chord(cn), int(cn[0])
        last = b == nb - 1
        full = sec in "ABVWSO" or (sec == "I" and b >= 2)
        # --- drums
        fill = last or (full and b % 8 == 3 and nb == 8)
        for i in range(16):
            tomfill = last and i >= 8 or fill and i >= 12
            k = c["kick"][i] == "x" and full or sec == "I" and i % 4 == 0 or sec == "D" and i == 0
            if k and not (last and i > 12):
                s.add("drums", st0 + i, kit["kick"], .95); s.kicks.append(st0 + i)
            if full and not tomfill:
                if c["snare"][i] == "x": s.add("drums", st0 + i, kit["snare"], .8)
                if c["snare"][i] == "g": s.add("drums", st0 + i, kit["ghost"], .6)
            if full or sec == "D" and i % 4 == 2 or sec == "I":
                h = c["hat"][i]
                if h != "." and not tomfill:
                    s.add("drums", st0 + i, kit["ohat" if h == "o" else "hat"], 1.0 if i % 4 == 0 else .7, .25)
            if tomfill:
                if last and sec == "D": s.add("drums", st0 + i, kit["snare"], .3 + .06 * (i - 8))
                elif i % 4 != 3 or last: s.add("drums", st0 + i, kit["tom%d" % (((i - 8) // 2) if last else i - 12)], .6)
        if b == 0 and sec not in "ID": s.add("drums", st0, kit["crash"], .7)
        # --- bass
        pat = c["bass"] if sec != "D" else "0.......0......."
        if sec != "I" or b >= 1 or c["bv"] == "slap":
            for i, p in enumerate(pat):
                if p == ".": continue
                ln = 1
                while i + ln < 16 and pat[i + ln] == "." and ln < (6 if sec == "D" or c["bpm"] < 110 else 2): ln += 1
                low = -1 if s.note(r) - 12 < 50 else -2
                m = {"0": s.note(r, 0, low), "o": s.note(r, 0, low + 1), "5": s.note(r + 4, 0, low), "7": s.note(r + 6, 0, low)}[p]
                s.add("bass", st0 + i, voice(c["bv"], m, round(ln * s.step * .9, 4)), 1.0 if i % 4 == 0 else .82)
                s.log.append(("bass", st0 + i, m, cn))
        # --- stabs, arps, pads (voiced into fixed registers so chords move smoothly)
        stab = [54 + (m - 54) % 12 for m in tri]
        if sec in "AVWO" or sec == "I" and b >= 2:
            for i, p in enumerate(c["stab"]):
                if p == "x":
                    for m in stab: s.add("stab", st0 + i, voice("stab", m, .3))
        arp = sorted(72 + (m - 72) % 12 for m in tri); arp.append(arp[0] + 12)
        if sec in "IDBWOVS":
            for i, p in enumerate(c["arp"]):
                if p != ".": s.add("arp", st0 + i, voice("arp", arp[int(p)], 0), .9 if i % 4 == 0 else .65, .5 * (-1) ** (i // 2))
        if sec == "S":  # solo: broken chords climbing and falling in 16ths
            for i in range(16):
                j = [0, 1, 2, 1, 2, 3, 2, 3, 4, 3, 4, 5, 4, 3, 2, 1][i if b % 2 == 0 else 15 - i]
                t2 = sorted(60 + (m - 60) % 12 for m in tri); m = t2[j % 3] + 12 * (j // 3)
                s.add("lead", st0 + i, voice(c["lead"], m, round(s.step * .9, 4)), 1.0 if i % 4 == 0 else .75)
                s.log.append(("lead", st0 + i, m, cn))
        if sec in "BWD" or c["pad"] > 1 or sec == "I":
            ext = [57 + (m - 57) % 12 for m in tri + ([s.note(r + 6)] if c["scale"] is MAJOR else [])]
            for m in ext: s.add("pad", st0, voice("pad", m, round(16 * s.step, 4)))

    def mix(s, rng):
        beat = 4 * s.step * SR
        # level each part by its loudness while it is playing (dB)
        want = dict(drums=-14, bass=-17, lead=-17.5, harm=-25, bell=-20, arp=-28, stab=-23, pad=-27 + 6 * np.log2(s.c["pad"]) / 2)
        for k, x in s.bus.items():
            w = x[:, :s.n // 4096 * 4096].reshape(2, -1, 4096)
            p = (w ** 2).mean((0, 2))
            if p.max() > 0: x *= 10 ** (want[k] / 20) / np.sqrt(p[p > p.max() * .01].mean())
        duck = np.ones(s.n)
        t = T(.2); dip = 1 - .45 * np.exp(-t * 14) * env(len(t), .004, .02)
        for k in set(s.kicks):
            i = (np.arange(len(t)) + round(k * s.step * SR)) % s.n
            duck[i] = np.minimum(duck[i], dip)
        for k in ("bass", "stab", "pad", "arp"): s.bus[k] *= duck
        def echo(x, d, fb, g):  # ping-pong, wrapped round the loop
            y = x.copy()
            for i in range(1, 6):
                e = np.roll(x, round(i * d), axis=1) * g * fb ** (i - 1)
                y += np.stack([e[0] * (1.3 if i % 2 else .5), e[1] * (.5 if i % 2 else 1.3)])
            return y
        b = s.bus
        b["lead"] = echo(b["lead"], .75 * beat, .45, .3)
        b["bell"] = echo(b["bell"], .75 * beat, .55, .45)
        b["arp"] = echo(b["arp"], .5 * beat, .4, .3)
        send = b["lead"] * .5 + b["harm"] * .6 + b["bell"] * .8 + b["stab"] * .6 + b["pad"] * .6 + b["arp"] * .6 + b["drums"] * .12
        t = T(1.8)
        f = np.fft.rfftfreq(s.n, 1 / SR)
        ir = np.stack([noise(rng, len(t), 300, 5500) * np.exp(-t * 3.8) * np.clip(t * 60, 0, 1) for _ in "LR"])
        ir /= np.sqrt((ir ** 2).sum(1, keepdims=True))
        full = np.fft.rfft(sum(b.values())) + .33 * np.fft.rfft(send) * np.fft.rfft(ir, s.n)
        hp = f ** 4 / (f ** 4 + 32.0 ** 4)
        hp = hp * (1 + .6 * f ** 2 / (f ** 2 + 3500.0 ** 2))  # +4 dB treble shelf
        return np.fft.irfft(full * hp, s.n)


def loud(path):
    r = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", path, "-af", "ebur128=peak=true", "-f", "null", "-"],
                       stdin=subprocess.DEVNULL, capture_output=True, text=True, timeout=60).stderr
    r = r[r.rindex("Summary:"):]
    return float(re.search(r"I:\s+(-?[\d.]+) LUFS", r)[1]), float(re.search(r"Peak:\s+(-?[\d.]+) dBFS", r)[1])


def limit(x):  # soft knee from 0.6 to a 0.8 ceiling
    a = np.abs(x)
    return np.where(a > .6, np.sign(x) * (.6 + .2 * np.tanh((a - .6) / .2)), x)


def encode(x, src, dst):
    pcm = (np.round(x.T * 32767)).astype("<i2").tobytes()
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "s16le", "-ar", str(SR), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "5", dst],
                   input=pcm, check=True, timeout=90)


def render(c):
    rng = np.random.default_rng(sum(map(ord, c["id"])))
    s = Song(c)
    s.compose(drumkit(rng))
    x = s.mix(rng)
    assert np.isfinite(x).all()
    x *= .13 / np.sqrt((x ** 2).mean())
    tmp = os.path.join(tempfile.gettempdir(), c["id"] + ".ogg")
    for _ in range(3):
        y = limit(x)
        encode(y, None, tmp)
        lufs, peak = loud(tmp)
        if abs(lufs + 16) < .15: break
        x *= 10 ** ((-16 - lufs) / 20)
    dst = os.path.join(OUT, c["id"] + ".ogg")
    subprocess.run(["cp", tmp, dst + ".part"], check=True); os.replace(dst + ".part", dst)
    # note check: everything in scale (or the chord), and share of on-beat notes that are chord tones
    scale = {(c["key"] + i) % 12 for i in c["scale"]}
    rep = []
    for bus in ("lead", "harm", "bell", "bass"):
        n = [(st, m, {p % 12 for p in s.chord(cn)}) for b, st, m, cn in s.log if b == bus]
        if not n: continue
        bad = sum(m % 12 not in scale | t for _, m, t in n)
        on = [m % 12 in t for st, m, t in n if st % 8 == 0]
        rep.append("%s %d notes %d out-of-scale %.0f%% chord on 1&3, midi %d-%d" % (bus, len(n), bad, 100 * np.mean(on), min(m for _, m, _ in n), max(m for _, m, _ in n)))
    return "%-16s %.2fs %d bars %.1f LUFS peak %.1f dB | %s" % (c["id"], s.n / SR, s.bars, lufs, peak, "; ".join(rep))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    todo = [c for c in TRACKS if len(sys.argv) < 2 or c["id"] in sys.argv[1:]]
    with Pool(min(5, len(todo))) as p:
        for line in p.imap_unordered(render, todo): print(line, flush=True)
    done = [dict(id=c["id"], name=c["name"], bpm=c["bpm"]) for c in TRACKS if os.path.exists(os.path.join(OUT, c["id"] + ".ogg"))]
    json.dump(done, open(os.path.join(OUT, "list.json"), "w"), indent=1)
