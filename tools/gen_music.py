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
        s.log, s.kicks, s.keys = [], [], {}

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
        want = dict(drums=-14, bass=-17, lead=-17.5, harm=-25, bell=-20, arp=-28, stab=-23, pad=-27 + 6 * np.log2(s.c.get("pad", 1)) / 2)
        want.update(s.c.get("want", {}))
        for k, x in s.bus.items():
            w = x[:, :s.n // 4096 * 4096].reshape(2, -1, 4096)
            p = (w ** 2).mean((0, 2))
            if p.max() > 0: x *= 10 ** (want[k] / 20) / np.sqrt(p[p > p.max() * .01].mean())
        duck = np.ones(s.n)
        t = T(.2); dip = 1 - s.c.get("duck", .45) * np.exp(-t * 14) * env(len(t), .004, .02)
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
        send = b["lead"] * .5 + b["harm"] * .6 + b["bell"] * .8 + b["stab"] * .6 + b["pad"] * .6 + b["arp"] * .6 + b["drums"] * s.c.get("room", .12)
        t = T(1.8)
        f = np.fft.rfftfreq(s.n, 1 / SR)
        ir = np.stack([noise(rng, len(t), 300, 5500) * np.exp(-t * s.c.get("decay", 3.8)) * np.clip(t * 60, 0, 1) for _ in "LR"])
        ir /= np.sqrt((ir ** 2).sum(1, keepdims=True))
        full = np.fft.rfft(sum(b.values())) + .33 * np.fft.rfft(send) * np.fft.rfft(ir, s.n)
        hp = f ** 4 / (f ** 4 + 32.0 ** 4)
        hp = hp * (1 + .6 * f ** 2 / (f ** 2 + 3500.0 ** 2))  # +4 dB treble shelf
        return np.fft.irfft(full * hp, s.n)


# ---------------------------------------------------------------- the second set: every song has its own arrangement
# Chords are written by name here ("Gm6"). Melodies keep the degree notation from above.
QUAL = {"": (0, 4, 7), "m": (0, 3, 7), "7": (0, 4, 7, 10), "m7": (0, 3, 7, 10), "maj7": (0, 4, 7, 11), "m6": (0, 3, 7, 9)}
NOTE = dict(C=0, D=2, E=4, F=5, G=7, A=9, B=11)


def partials(f, t, amps, decays, ratios=None, trem=0.0):
    x = np.zeros(len(t))
    for i, (a, d) in enumerate(zip(amps, decays)):
        r = ratios[i] if ratios else i + 1
        if f * r < 12000: x += a * np.sin(TAU * f * r * t) * np.exp(-t * d)
    return x


@lru_cache(None)
def band_voice(kind, m, d):
    f = hz(m)
    if kind in ("twang", "chop", "pizz", "pluck"):  # plucked string: pick position combs the harmonics, high ones die first
        t = T({"twang": max(d, .2) + .12, "chop": .11, "pizz": .3, "pluck": d + .15}[kind])
        pos, fall, rise = {"twang": (.13, 2.0, .35), "chop": (.21, 9, 1.2), "pizz": (.31, 9, 1.6), "pluck": (.17, 5, 1.0)}[kind]
        n = np.arange(1, max(3, min(28, int(9000 / f))))
        bend = 1 + (.012 * np.exp(-t * 30) + .004 * np.clip((t - .15) * 5, 0, 1) * np.sin(TAU * 5.2 * t) if kind == "twang" else 0)
        ph = TAU * f * np.cumsum(bend * np.ones(len(t))) / SR
        x = sum(np.sin(np.pi * k * pos) / k ** .8 * np.sin(k * ph) * np.exp(-t * (fall + rise * k)) for k in n)
        if kind == "twang": x = np.tanh(1.5 * x)
        return np.stack([x, x]) * env(len(t), .0015, .04)
    if kind in ("brass", "mute"):
        t = T(d + .06)
        top = 2600 if kind == "brass" else 1500
        cut = 350 + top * np.clip(t / .05, 0, 1) * (.55 + .45 * np.exp(-t * 5))
        x = spread(f, t, "saw" if kind == "brass" else "pulse", cut, 6, .009)
        return x * env(len(t), .018, .06)
    if kind == "vibes":
        t = T(d + 1.1)
        x = partials(f, t, (1, .28, .09), (1.7, 5, 14), (1, 4, 10)) * env(len(t), .002, .3)
        w = .22 * np.sin(TAU * 5.4 * t)
        return np.stack([x * (1 + w), x * (1 - w)])
    if kind == "glock":
        t = T(1.3)
        x = partials(f, t, (1, .45, .22, .1), (3.2, 5, 9, 14), (1, 2.76, 5.4, 8.93)) * env(len(t), .001, .3)
        return np.stack([x, x])
    if kind == "upright":
        t = T(d + .08)
        ph = f * np.cumsum(1 - .025 * np.exp(-t * 45)) / SR
        x = sum(a * np.sin(TAU * k * ph) * np.exp(-t * r) for k, a, r in ((1, 1, 1.8), (2, .55, 3.2), (3, .28, 5), (4, .16, 8), (5, .1, 11)))
        x += .25 * noise(np.random.default_rng(m), len(t), 200, 1800) * np.exp(-t * 70)
        return np.stack([x, x]) * env(len(t), .004, .06)
    if kind == "organ":
        t = T(d + .02)
        x = partials(f, t, (.8, 1, .5, .35, 0, .2), (0,) * 6) * (1 + .12 * np.sin(TAU * 6.4 * t))
        return np.stack([x, x]) * env(len(t), .004, .02)
    if kind == "strings":
        t = T(d + .4)
        return (spread(f, t, "saw", 2400.0, 13, .007) + .5 * spread(f, t, "saw", 1500.0, 22)) * env(len(t), .11, .45)
    if kind == "warm":  # long synthwave pad, the filter opens over the bar
        t = T(d + .7)
        return spread(f, t, "saw", 500 + 1500 * np.sin(np.pi * np.clip(t / (d + .7), 0, 1)), 15) * env(len(t), .35, .8)
    if kind == "soft":  # rounded lead that slides up into its note
        t = T(d + .16)
        ph = f * np.cumsum(2 ** (-1.2 * np.exp(-t * 28) / 12) * (1 + .007 * np.clip((t - .25) * 3, 0, 1) * np.sin(TAU * 5 * t))) / SR
        tri = [sum(np.sin(TAU * k * ph * c) / k ** 1.35 * (1 if k % 2 else .55) for k in range(1, 10)) for c in (.9985, 1.0015)]
        return np.stack(tri) * env(len(t), .012, .16)
    if kind == "piano":
        t = T(d + .12)
        n = range(1, max(3, min(16, int(9000 / f))))
        ch = [sum(k ** -1.1 * np.sin(TAU * f * c * k * (1 + .0004 * k * k) * t) * np.exp(-t * (2.5 + 1.1 * k)) for k in n) for c in (.9988, 1.0012)]
        return np.tanh(1.4 * np.stack(ch)) * env(len(t), .0015, .08)
    if kind in ("sub", "reese"):
        t = T(d + .03)
        x = np.tanh(1.5 * np.sin(TAU * f * t) + .25 * np.sin(TAU * 2 * f * t)) * env(len(t), .008, .04)
        y = np.stack([x, x])
        if kind == "reese": y = y + .3 * spread(2 * f, t, "saw", 420 + 250 * np.sin(TAU * 1.4 * t), 18) * env(len(t), .01, .04)
        return y
    return voice(kind, m, d)


def percussion(rng):
    k = {}
    two = lambda x: np.stack([x, x])
    t = T(.16)  # sleigh bells: a cluster of little jingles shaken twice
    x = np.zeros(len(t))
    for at, g in ((0, 1), (.021, .55), (.047, .35)):
        u = np.clip(t - at, 0, None)
        x += g * (t >= at) * np.exp(-u * 38) * sum(np.sin(TAU * f * u + i) for i, f in enumerate(rng.uniform(5200, 11500, 14))) / 6
    k["sleigh"] = two((x + .25 * noise(rng, len(t), 6000, 14000) * np.exp(-t * 40)) * env(len(t), .001, .03)) * .35
    t = T(.2)
    k["brush"] = two(noise(rng, len(t), 1300, 7000) * np.exp(-t * 17) * env(len(t), .006, .05)) * .55
    t = T(.34)
    k["swish"] = two(noise(rng, len(t), 2500, 9000) * np.sin(np.pi * t / .34) ** 2) * .22
    t = T(.7)
    x = sum(np.sin(TAU * f * t + i) for i, f in enumerate((3120, 4270, 5230, 6410, 7770, 9340))) / 6
    k["ride"] = two((x * .5 * np.exp(-t * 7) + noise(rng, len(t), 5000, 14000) * (.5 * np.exp(-t * 60) + .12 * np.exp(-t * 7))) * env(len(t), .001, .15)) * .3
    t = T(.12)
    k["snap"] = two((noise(rng, len(t), 1400, 4200) + .4 * np.sin(TAU * 2300 * t)) * np.exp(-t * 60) * env(len(t), .001, .02)) * .8
    k["rim"] = two((np.sin(TAU * 1720 * t) + .6 * np.sin(TAU * 830 * t)) * np.exp(-t * 85)) * .5
    t = T(.44)  # the big gated one
    gate = np.clip((.36 - t) * 60, 0, 1)
    body = np.sin(TAU * np.cumsum(168 + 80 * np.exp(-t * 40)) / SR) * np.exp(-t * 13)
    k["gated"] = np.stack([body + noise(rng, len(t), 450, 7500) * (.6 * np.exp(-t * 22) + .5 * np.exp(-t * 2.2)) * gate for _ in "LR"])
    t = T(.17)
    k["crack"] = two(np.sin(TAU * np.cumsum(245 + 110 * np.exp(-t * 60)) / SR) * np.exp(-t * 24) * .8 + noise(rng, len(t), 1200, 10000) * np.exp(-t * 24) * .8) * env(170 * SR // 1000, .001, .03)
    t = T(1.5)
    k["rise"] = np.stack([noise(rng, len(t), 1500, 9000) * (t / 1.5) ** 2 for _ in "LR"]) * .5 * env(len(t), .01, .02)
    return k


class Band(Song):
    def warp(s, st):
        if s.c.get("swing8"):  # long-short 8ths, 2:1
            beat, p = divmod(st, 4)
            return beat * 4 + (p * 4 / 3 if p <= 2 else 8 / 3 + (p - 2) * 2 / 3)
        return st + s.c.get("swing", 0) * (st % 2 == 1)

    def add(s, bus, st, y, g=1.0, pan=0.0, late=0.0):
        i = np.arange(y.shape[1]) + round((s.warp(st) * s.step + late) * SR)
        s.bus[bus][:, i % s.n] += y * np.array([[g * min(1, 1 - pan)], [g * min(1, 1 + pan)]])

    def chord(s, name):
        r = NOTE[name[0]] + (name[1:2] == "#") - (name[1:2] == "b")
        return [r + i for i in QUAL[name[1:].lstrip("#b")]]

    def voicing(s, cn, lo): return sorted(lo + (m - lo) % 12 for m in s.chord(cn))

    def play(s, bus, kind, st, m, ln, cn, g=1.0, pan=0.0, late=0.0, log=None):
        s.add(bus, st, band_voice(kind, int(m), round(ln * s.step * .93, 4)), g, pan, late)
        s.log.append((log or bus, st, int(m), cn))

    def hits(s, bus, kind, st0, pat, cn, lo, ln, g=1.0, strum=0.0, pan=0.0):
        for i, p in enumerate(pat):
            if p == ".": continue
            for j, m in enumerate(s.voicing(cn, lo)): s.play(bus, kind, st0 + i, m, ln, cn, g * (1 if p == "x" else .6), pan, j * strum)

    def beat(s, st0, upto=16, **parts):  # X loud, x normal, - soft
        for name, pat in parts.items():
            for i, p in enumerate(pat[:upto]):
                if p == ".": continue
                s.add("drums", st0 + i, s.kit[name], {"X": 1, "x": .75, "-": .35}[p], {"hat": .2, "ohat": .2, "ride": -.3, "sleigh": .15}.get(name, 0))
                if name == "kick": s.kicks.append(s.warp(st0 + i))

    def tune(s, text, bar0, ch, bus, kind, octave=0, g=1.0, harm=None, shift=0, trem=False, bars=None):
        for b, bar in enumerate(text.split("|")):
            pos = 0
            for tok in bar.split():
                d, ln = tok.split(":"); ln = int(ln)
                if d != "r" and (bars is None or b in bars):
                    m, st = s.note(int(d.strip("+")), "+" in d, octave) + shift, (bar0 + b) * 16 + pos
                    for i in range(ln if trem else 1):
                        s.play(bus, kind, st + i, m, 1 if trem else ln, ch[b], g * (1 if i % 2 == 0 else .7))
                    if harm:
                        h = max(p + 12 * o for p in s.chord(ch[b]) for o in range(9) if p + 12 * o <= m - 3)
                        s.play("harm", harm, st, h, ln, ch[b])
                pos += ln
            assert pos == 16, (s.c["id"], b, bar, pos)

    def walk(s, st0, cn, nxt, up, lo, kind="upright"):  # quarter notes ending a semitone from the next root
        t = [lo + (s.chord(cn)[0] - lo) % 12]
        t += [t[0] + i for i in QUAL[cn[1:].lstrip("#b")][1:]]
        goal = lo + (s.chord(nxt)[0] - lo) % 12
        line = [t[0], t[1], t[2]] if up else [t[0], t[2], t[1]]
        if len(t) > 3 and nxt == cn: line = [t[0], t[2], t[3]] if up else [t[0] + 12, t[3], t[2]]
        for i, m in enumerate(line): s.play("bass", kind, st0 + i * 4, m, 3.8, cn)
        s.play("bass", kind, st0 + 12, goal + (1 if line[-1] > goal else -1), 3.6, cn, log="approach")
        if up: s.play("bass", kind, st0 + 10, line[2], 1.2, cn, .5)

    def compose(s, kit):
        s.kit = dict(kit, **percussion(np.random.default_rng(len(s.c["id"]))))
        bar = 0
        for i, (sec, nb) in enumerate(s.form):
            ch = s.c["ch"][sec].split()
            assert len(ch) == nb, (s.c["id"], sec)
            s.c["play"](s, sec, bar, nb, ch, i)
            bar += nb


def ska(s, sec, bar, nb, ch, idx):
    c, late = s.c, idx > 3
    if sec == "A": s.tune(c["mA"], bar, ch, "lead", "twang", 0)
    if sec == "B":
        s.tune(c["mB"], bar, ch, "lead", "brass", 0, harm="brass")
        s.tune(c["mB"], bar, ch, "bell", "twang", 0)
    if sec == "C": s.tune(c["mC"], bar, ch, "lead", "twang", 0, trem=True)
    if sec in "IT": s.tune(c["riff"], bar, ch, "lead", "brass", 0, harm="brass", bars=range(2, 4) if sec == "I" else None)
    if sec == "A" and late:
        for b in (1, 3, 5, 7): s.hits("harm", "brass", (bar + b) * 16, "........x..x....", ch[b], 57, 1.5)
    for b, cn in enumerate(ch):
        st = (bar + b) * 16
        s.hits("stab", "chop", st, "..x...x...x...x.", cn, 62, 1, strum=.004, pan=-.35)
        if sec == "B" or late or sec == "T": s.hits("arp", "organ", st, "..xo..xo..xo..xo", cn, 57, .8, pan=.35)
        lo, t = 33, None
        r = lo + (s.chord(cn)[0] - lo) % 12
        t = [r + i for i in QUAL[cn[1:].lstrip("#b")][:3]] + [r + 12]
        for i, j, ln in (((0, 0, 3), (4, 1, 3), (8, 2, 2), (10, 3, 2), (12, 2, 2), (14, 1, 2)) if b % 2 == 0 else ((0, 3, 3), (4, 2, 3), (8, 1, 3), (12, 0, 2), (14, 0, 2))):
            if sec != "I" or b >= 1: s.play("bass", "upright", st + i, t[j], ln, cn)
        fill = b == nb - 1
        if sec == "C": s.beat(st, 8 if fill else 16, kick="X.......X.......", tom3="x.x...x.x.x...x.", tom2="..............-.", crack="....X..x....X...", ride="x...x...x...x...")
        else: s.beat(st, 8 if fill else 16, kick="X.......X.-....." if sec != "I" else "X...X...X...X...", crack="....X.......X..-" if sec != "I" or b > 1 else "." * 16, hat="x...x...x...x...", ohat="..x...x...x...x.")
        if fill:
            for i, d in enumerate("crack crack tom0 crack tom1 tom1 tom2 tom3".split()): s.add("drums", st + 8 + i, s.kit[d], .5 + .05 * i)
        if b == 0 and sec != "I": s.add("drums", st, s.kit["crash"], .6)


def winter(s, sec, bar, nb, ch, idx):
    c, up = s.c, 0
    if sec == "K":  # the last chorus climbs a whole tone
        up = 2
        for b in range(nb): s.keys[bar + b] = c["key"] + 2
    if sec == "A": s.tune(c["mA"], bar, ch, "lead", "glock", 1); s.tune(c["mA"], bar, ch, "bell", "pizz", 0)
    if sec in "BK":
        s.tune(c["mB"], bar, ch, "lead", "strings", 0, harm="strings", shift=up)
        s.tune(c["mB"], bar, ch, "bell", "glock", 1, shift=up)
        if up: s.tune(c["mB"], bar, ch, "lead", "brass", 0, .4, shift=up)
    if sec == "C": s.tune(c["mC"], bar, ch, "lead", "strings", 0)
    if sec in "IT": s.tune(c["riff"], bar, ch, "lead", "glock", 1)
    for b, cn in enumerate(ch):
        st, v = (bar + b) * 16, s.voicing(cn, 67)
        v = v[:3] + [v[0] + 12]
        r = 34 + (s.chord(cn)[0] - 34) % 12
        fifth = r + 7 if r < 40 else r - 5
        full = sec in "ABK" or sec == "T" or sec == "I" and b >= 2
        for i, m, ln in ((0, r, 3), (6, r, 1.5), (8, fifth, 3), (12, r + 12 if r < 42 else r, 2), (14, fifth, 1.5)) if full else ((0, r, 7), (8, fifth, 7)):
            s.play("bass", "upright", st + i, m, ln, cn)
        for i in range(16):
            if sec == "C" and i % 4 == 0 or full and i % 4 == 2 or full and i % 8 == 7:
                s.play("arp", "pizz", st + i, v[(i // 2 + b) % 4], 1, cn, 1, .5 * (-1) ** (i // 4))
        if full: s.hits("stab", "piano", st, "....x.......x...", cn, 58, 1.6)
        if sec in "BCKT":
            for m in s.voicing(cn, 55): s.play("pad", "strings", st, m, 16, cn)
        s.beat(st, sleigh="X.x.X.x.X.x.X.x." if sec != "C" else "X...x...X...x...")
        fill = b == nb - 1
        if full: s.beat(st, 12 if fill else 16, kick="X.....x.X.......", brush="....X.......X..-", hat="x-x-x-x-x-x-x-x-")
        if fill:
            for i in range(4): s.add("drums", st + 12 + i, s.kit["snare"], .3 + .1 * i)
        if b == 0 and sec in "BKC": s.add("drums", st, s.kit["crash"], .5)


def wave(s, sec, bar, nb, ch, idx):
    c, late = s.c, idx > 3
    if sec == "A": s.tune(c["mA"], bar, ch, "lead", "soft", 1)
    if sec == "B":
        s.tune(c["mB"], bar, ch, "lead", "soft", 1, harm="soft" if late else None)
        if late: s.tune(c["mB"], bar, ch, "bell", "bell", 1)
    if sec == "C": s.tune(c["mC"], bar, ch, "bell", "bell", 1)
    for b, cn in enumerate(ch):
        st, t = (bar + b) * 16, s.voicing(cn, 61)
        for m in s.voicing(cn, 54): s.play("pad", "warm", st, m, 16, cn)
        r = 33 + (s.chord(cn)[0] - 33) % 12
        for i in range(0, 16, 1 if sec == "B" else 2):
            if sec == "C": break
            s.play("bass", "synth", st + i, r + (12 if i % 4 == 2 or i % 8 == 7 else 0), 1 if sec == "B" else 1.6, cn, 1 if i % 4 == 0 else .75)
        if sec == "C": s.play("bass", "sub", st, r, 15, cn)
        seq = t[:3] + [x + 12 for x in t[:3]]
        if sec != "A" or b >= 4:
            for i in range(16): s.play("arp", "pluck", st + i, seq[(0, 2, 4, 1, 3, 5, 4, 2)[i % 8]], 1, cn, 1 if i % 4 == 0 else .7, .6 * (-1) ** i)
        fill = b == nb - 1
        if sec != "C" and not (sec == "I" and b < 2):
            s.beat(st, 8 if fill else 16, kick="X.....x.X......." if b % 2 == 0 else "X.......X.x.....", gated="....X.......X...", hat="x.x.x.x.x.x.x.x." if sec != "B" else "x-x-x-x-x-x-x-x-")
        if fill and sec != "C":
            for i, d in ((8, 0), (10, 0), (11, 1), (12, 1), (13, 2), (14, 3), (15, 3)): s.add("drums", st + i, s.kit["tom%d" % d], .9)
        if fill and sec == "C": s.add("drums", st + 16 - 1.5 / s.step, s.kit["rise"], .8)
        if b == 0 and sec != "I": s.add("drums", st, s.kit["crash"], .7)


def spy(s, sec, bar, nb, ch, idx):
    c, late = s.c, idx > 3
    nxt = ch[1:] + [{0: "Gm6", 1: "Eb7", 2: "Gm6", 3: "Gm6", 4: "Gm6", 5: "Gm6"}[idx]]
    if sec == "A": s.tune(c["mA"], bar, ch, "lead", "vibes", 1, harm="mute" if late else None)
    if sec == "B": s.tune(c["mB"], bar, ch, "lead", "mute", 0); s.tune(c["mB"], bar, ch, "bell", "vibes", 1, bars=(1, 3, 5, 7))
    if sec in "IT": s.tune(c["riff"], bar, ch, "bell", "twang", -1, bars=None if sec == "T" else (2, 3))
    for b, cn in enumerate(ch):
        st = (bar + b) * 16
        s.walk(st, cn, nxt[b], b % 2 == 0, 31)
        if sec == "C":  # vibraphone solo: swung lines over the chord tones, with rests to breathe
            v = s.voicing(cn, 67); v += [m + 12 for m in v]
            for i, j in enumerate(((0, 2, 3, 4, 5, None, 3, None), (6, 5, 4, None, 2, 3, None, None), (None, 3, 4, 5, 7, 6, 5, 3), (4, None, 2, None, 1, 2, 0, None))[b % 4]):
                if j is not None: s.play("lead", "vibes", st + 2 * i, v[(j + b // 4) % len(v)], 2, cn)
        s.hits("stab", "chop", st, "......x........." if b % 2 == 0 else "..x.......x.....", cn, 58, 1, strum=.006, pan=.4)
        if sec == "C" and b % 4 == 3 or sec == "A" and b in (3, 7) or sec == "T" and b == 3: s.hits("harm", "brass", st, "............x.o.", cn, 60, 1.4)
        s.beat(st, snap="....X.......X...")
        if sec != "I" or b >= 2: s.beat(st, ride="x...x.-.x...x.-.", brush="....x..-....x...", swish="x.......x.......", kick="-.......-.....-.")
        if b == nb - 1 and sec != "I": s.beat(st, brush="........x.-.x.x.", tom1="..........x.....", tom2="............x.x.")
        if b == 0 and sec in "BC": s.add("drums", st, s.kit["crash"], .3)


def jungle(s, sec, bar, nb, ch, idx):
    c, late = s.c, idx > 3
    if sec == "A": s.tune(c["mA"], bar, ch, "lead", "pluck", 1)
    if sec == "B": s.tune(c["mB"], bar, ch, "lead", "saw", 0, harm="square" if late else None); s.tune(c["mB"], bar, ch, "bell", "bell", 1)
    if sec == "D": s.tune(c["mB"], bar, ch, "bell", "bell", 1, bars=(0, 1, 2, 3, 6, 7))
    K = ("X.x.......x.....", "X.....x...x.....", "X.........x..x..", "X.x...x....x....")
    S = ("....X..-.-..X..-", "....X..-.-....X.", "-...X..-.x..-.X.", "..x.X..-..x.X.xx")
    for b, cn in enumerate(ch):
        st = (bar + b) * 16
        r = 29 + (s.chord(cn)[0] - 29) % 12
        if sec in "ABT" and not (sec == "T" and b >= 6):
            for i, m, ln in (((0, r, 5), (6, r, 1.5), (10, r + 12, 1.5), (12, r + 7, 3)) if b % 2 == 0 else ((0, r, 7), (10, r, 1.5), (12, r, 1), (14, r + 12, 1.5))):
                s.play("bass", "reese", st + i, m, ln, cn)
        elif sec == "D" or sec == "I" and b >= 4: s.play("bass", "sub", st, r, 14, cn)
        if sec == "B" or sec == "D" and b >= 4 or sec == "T" or sec == "A" and late: s.hits("stab", "piano", st, "x..x..x...x..x.." if b % 2 == 0 else "..x..x..x..x....", cn, 60, 1.6)
        if sec in "IDT" or sec == "A" and not late or sec == "B":
            for m in s.voicing(cn, 56): s.play("pad", "warm", st, m, 16, cn)
        v = s.voicing(cn, 72)
        if sec in "IDT":
            for i in range(0, 16, 1 if b >= 4 else 2): s.play("arp", "pluck", st + i, v[(0, 1, 2, 1, 2, 0, 1, 2)[i // (1 if b >= 4 else 2) % 8]], 1, cn, .8, .6 * (-1) ** (i // 2))
        if sec in "ABT" or sec == "I" and b >= 4:
            q = 3 if b == nb - 1 else b % 3 if b % 4 < 3 else 1
            s.beat(st, kick=K[q], crack=S[q], ghost="..-...x...-..-..", ride="x...x...x...x..." if sec == "B" else "." * 16, hat="x.x.x.x.x.x.x.x.", ohat="..............x.")
        else: s.beat(st, hat="x.-.x.-.x.-.x.--", rim="...x..x....x..x." if b >= 2 else "." * 16)
        if sec == "D" and b == nb - 1:
            for i in range(16): s.add("drums", st + i, s.kit["crack"], .2 + .03 * i)
            s.add("drums", st + 16 - 1.5 / s.step, s.kit["rise"], .8)
        if b == 0 and sec != "I": s.add("drums", st, s.kit["crash"], .7)


A_SPY = "Gm6 Gm6 Cm7 Gm6 Eb7 D7 Gm6 D7"
TRACKS += [
    dict(id="flip_flop_pitstop", name="Flip-Flop Pitstop", bpm=150, key=57, scale=MAJOR, play=ska, form="I4 A8 B8 C8 A8 B8 T4",
         ch=dict(I="A D A E", A="A A D E A F#m D E", B="D E C#m F#m D E A A", C="Bm F#m Bm F#m D A E E", T="D E A E"),
         want=dict(drums=-15, bass=-17, lead=-17, harm=-23, bell=-24, stab=-21, arp=-28), duck=.15, decay=5,
         mA="5:2 5:2 r:2 6:2 8:2 r:2 6:2 5:2|3:4 r:2 2:2 1:4 r:4|4:2 4:2 r:2 6:2 8:2 r:2 9:2 8:2|7:3 5:3 2:4 r:6|"
            "5:2 5:2 r:2 6:2 8:2 r:2 10:2 9:2|8:4 r:2 6:2 10:4 r:4|11:2 10:2 9:2 8:2 6:2 r:2 8:2 r:2|9:3 7:3 5:2 r:8",
         mB="6:6 8:2 11:6 10:2|9:6 7:2 5:6 r:2|10:6 9:2 7:6 5:2|6:4 8:4 10:6 r:2|11:6 10:2 8:6 6:2|9:2 9:2 r:2 9:2 11:2 10:2 9:2 7:2|8:4 10:4 12:6 r:2|r:2 12:2 r:2 12:2 10:2 9:2 8:2 r:2",
         mC="9:8 11:4 9:4|10:8 8:8|11:8 13:4 11:4|10:12 8:4|6:8 8:4 11:4|12:8 10:8|9:8 11:4 9:4|7:8 5:8",
         riff="8:2 r:4 8:2 6:2 r:2 8:4|9:2 r:4 9:2 7:2 r:2 9:4|10:2 r:2 10:2 9:2 r:2 8:2 r:4|9:2 r:2 9:2 7:2 5:2 r:6"),
    dict(id="frosty_hairpin", name="Frosty Hairpin", bpm=128, key=51, scale=MAJOR, swing=.12, play=winter, form="I4 A8 B8 C8 K8 T4",
         ch=dict(I="Ab Bb Ab Bb", A="Eb Cm Ab Bb Eb G7 Ab Abm", B="Ab Bb Gm Cm Fm Bb Eb Bb7", C="Cm Gm Ab Eb Fm Cm Db Bb", K="Bb C Am Dm Gm C F C7", T="Ab Abm Eb Bb7"),
         want=dict(drums=-17, bass=-18, lead=-17.5, harm=-25, bell=-23, stab=-25, arp=-25, pad=-28), duck=.15, decay=3,
         mA="5:4 8:2 9:2 10:6 8:2|10:2 9:2 8:4 6:6 r:2|6:4 8:2 9:2 11:6 10:2|9:4 7:4 9:6 r:2|12:4 10:2 8:2 10:6 8:2|9:2 10:2 9:2 7:2 5+:6 r:2|6:4 8:4 11:4 10:4|8:4 9:2 8:2 5+:6 r:2",
         mB="11:3 10:3 8:2 11:4 13:4|12:3 11:3 9:2 7:6 r:2|10:3 9:3 7:2 10:4 12:4|13:3 12:3 10:2 8:6 r:2|9:4 11:4 13:4 11:4|12:4 14:4 16:6 r:2|15:6 12:2 10:4 12:4|11:4 9:4 7:4 9:4",
         mC="8:8 10:8|12:12 10:4|11:8 8:8|10:12 5:4|6:8 9:8|10:8 13:8|11:8 9:8|9:4 11:4 12:4 14:4",
         riff="13:2 11:2 8:2 11:2 13:4 r:4|12:2 9:2 7:2 9:2 12:4 r:4|13:2 11:2 8:2 11:2 15:4 r:4|14:2 12:2 11:2 9:2 7:4 r:4"),
    dict(id="midnight_mileage", name="Midnight Mileage", bpm=96, key=49, scale=MINOR, play=wave, form="I4 A8 B8 C4 B8 T4",
         ch=dict(I="C#m A F#m B", A="C#m C#m A A B B F#m G#m", B="A B C#m E A B G#m C#m", C="F#m C#m A B", T="F#m F#m A B"),
         want=dict(drums=-14.5, bass=-18, lead=-18, harm=-25, bell=-23, arp=-28, pad=-22), decay=2.4, room=.4,
         mA="5:6 3:2 5:8|r:4 7:4 5:2 4:2 3:4|3:6 1:2 3:8|r:4 5:4 3:2 2:2 1:4|2:6 4:2 7:8|r:4 9:4 7:4 4:4|6:6 8:2 4:8|7:6 9:2 5:8",
         mB="r:2 8:2 10:4 12:2 10:6|r:2 9:2 11:4 12:2 11:6|r:2 10:2 12:4 14:2 12:6|r:2 10:2 12:4 10:2 7:6|r:2 8:2 10:4 12:2 13:6|r:2 9:2 11:4 14:2 11:6|r:2 9:2 12:4 11:2 9:6|10:4 9:4 8:8",
         mC="8:8 11:8|10:8 5:8|6:8 10:8|9:8 11:8"),
    dict(id="borrowed_keys", name="Borrowed Keys", bpm=125, key=55, scale=DORIAN, swing8=True, play=spy, form="I4 A8 B8 C8 A8 T4",
         ch=dict(I="Gm6 Gm6 Gm6 D7", A=A_SPY, B="Eb7 Eb7 Gm6 Gm6 Cm7 F7 Bbmaj7 D7", C=A_SPY, T="Gm6 Eb7 Gm6 D7"),
         want=dict(drums=-20, bass=-15, lead=-17, harm=-23, bell=-21, stab=-25), duck=0, decay=4.5,
         mA="5:2 r:2 3:2 5:2 r:2 6:2 r:4|5:2 4+:2 4:2 3:2 1:4 r:4|4:2 r:2 3:2 4:2 r:2 8:2 r:4|7:2 6:2 5:2 3:2 5:4 r:4|8:2 r:2 10:2 8:2 r:2 5+:2 r:4|9:2 8:2 7+:2 9:2 5:4 r:4|8:3 r:1 5:2 3:2 r:2 6:2 5:4|r:4 5:2 7+:2 9:4 r:4",
         mB="10:6 8:2 5+:4 r:4|r:4 8:2 10:2 11+:4 10:4|12:6 10:2 8:4 r:4|r:4 13:2 12:2 10:4 8:4|11:4 10:2 8:2 11:4 8:4|9:4 11:2 9:2 7:4 r:4|10:3 r:1 12:2 10:2 9:4 r:4|7+:2 9:2 11:2 12:2 r:8",
         riff="8:4 r:2 10:2 r:2 12:2 r:4|10:4 r:2 8:2 r:2 5+:2 r:4|8:4 r:2 10:2 r:2 13:2 12:4|11:4 9:2 7+:2 5:4 r:4"),
    dict(id="sixth_gear_sky", name="Sixth Gear Sky", bpm=165, key=53, scale=MINOR, play=jungle, form="I8 A8 B8 D8 A8 B8 T8",
         ch=dict(I="Fm Fm Dbmaj7 Dbmaj7 Fm Fm Dbmaj7 Eb", A="Fm Fm Dbmaj7 Dbmaj7 Ab Ab Eb Eb", B="Db Ab Eb Fm Db Ab Eb C7", D="Db Ab Eb Fm Db Ab Eb C7", T="Bbm Bbm Fm Fm Dbmaj7 Dbmaj7 Eb Eb"),
         want=dict(drums=-15, bass=-16, lead=-19, harm=-26, bell=-25, stab=-20, arp=-27, pad=-26), decay=3,
         mA="1:1 r:2 3:1 r:2 5:2 r:2 8:2 7:2 5:2|5:3 4:3 3:2 1:4 r:4|1:1 r:2 3:1 r:2 6:2 r:2 8:2 10:2 8:2|8:3 7:3 5:2 3:4 r:4|3:1 r:2 5:1 r:2 7:2 r:2 10:2 9:2 7:2|7:3 5:3 4:2 3:4 r:4|2:1 r:2 4:1 r:2 7:2 r:2 9:2 11:2 9:2|11:3 9:3 7:2 4:4 r:4",
         mB="13:3 12:3 10:4 8:2 10:4|12:6 10:2 7:8|11:3 10:3 9:4 7:2 9:4|10:6 8:2 5:8|13:3 12:3 13:4 15:2 13:4|12:3 14:3 12:10|14:3 13:3 11:4 9:2 11:4|9:6 11:2 12:8"),
]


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
    s = Band(c) if "play" in c else Song(c)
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
    scale = lambda st: {(s.keys.get(int(st // 16), c["key"]) + i) % 12 for i in c["scale"]}
    rep = []
    for bus in ("lead", "harm", "bell", "bass"):
        n = [(st, m, {p % 12 for p in s.chord(cn)}) for b, st, m, cn in s.log if b == bus]
        if not n: continue
        bad = sum(m % 12 not in scale(st) | t for st, m, t in n)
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
