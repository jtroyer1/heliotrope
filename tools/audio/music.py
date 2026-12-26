#!/usr/bin/env python3
"""The score. One motif, thirteen hours, and a few songs for in between.

Sol - do - re - mi: the machine asks the same question every level, in the
key it has reached, and stops one note before the answer. At DAWN it lands.
"""
import sys, os
from concurrent.futures import ProcessPoolExecutor
import numpy as np
from synth import *

OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(RAW, "music")


class Song:
    def __init__(s, name, bpm, bars, beats=4, swing=0.0, rev=2.2, bright=5200, air=1.9):
        s.name, s.bpm, s.bars, s.beats, s.swing = name, bpm, bars, beats, swing
        s.spb = 60.0 / bpm
        s.L = int(round(bars * beats * s.spb * SR))
        s.dry, s.rv, s.dl = {}, {}, {}
        s.revt, s.bright, s.air = rev, bright, air
        s.kicks = []
        s.r = np.random.default_rng(len(name) * 7 + bpm)

    def _bus(s, stem):
        if stem not in s.dry:
            for d in (s.dry, s.rv, s.dl):
                d[stem] = np.zeros((s.L, 2))
        return stem

    def at(s, beat):
        sub = beat % 0.5
        if s.swing and abs(sub - 0.25) < 0.01:
            beat += s.swing * 0.25
        return int(beat * s.spb * SR)

    def track(s, stem, patch, seq, g=1.0, pan_=0.0, rev=.15, dly=0.0, cho=0.0, crate=.6, low=None, high=None, duck=0.0, spread=0.0, hum=.004, **kw):
        """seq: (beat, beats, note or notes, velocity)"""
        s._bus(stem)
        p = P[patch] if isinstance(patch, str) else patch
        lanes = {0.0: np.zeros(s.L)}
        for k, (b, d, ns, v) in enumerate(seq):
            if ns is None:
                continue
            ns = ns if isinstance(ns, (list, tuple)) else [ns]
            for q, m in enumerate(ns):
                pos = 0.0
                if spread:
                    pos = float(np.round(spread * (((k + q) % 2) * 2 - 1), 2)) if len(ns) == 1 else float(np.round(spread * (q / max(len(ns) - 1, 1) * 2 - 1), 2))
                if pos not in lanes:
                    lanes[pos] = np.zeros(s.L)
                y = p.note(m, d * s.spb * .96, v * s.r.uniform(.94, 1.0), **kw)
                add(lanes[pos], y, s.at(b) + int(s.r.uniform(0, hum) * SR) + int(q * .002 * SR))
        mix = np.zeros((s.L, 2))
        for pos, x in lanes.items():
            if low: x = np.roll(lp(np.concatenate([x, x]), low)[s.L:], 0)
            if high: x = hp(np.concatenate([x, x]), high)[s.L:]
            if cho:
                c = chorus(x, rate=crate, mix=cho)
                l, r = np.cos((pan_ + pos + 1) * np.pi / 4), np.sin((pan_ + pos + 1) * np.pi / 4)
                mix += c * np.array([l, r]) * 1.41
            else:
                mix += pan(x, float(np.clip(pan_ + pos, -1, 1)))
        if duck and s.kicks:
            e = np.zeros(s.L)
            for b in s.kicks:
                add(e, np.exp(-np.arange(secs(.35)) / (.09 * SR)), s.at(b))
            mix *= (1 - duck * np.minimum(e, 1))[:, None]
        mix *= g
        s.dry[stem] += mix
        s.rv[stem] += mix * rev
        s.dl[stem] += mix * dly
        return s

    def drum(s, stem, fn, hits, g=1.0, pan_=0.0, rev=.08, kick_=False, dly=0.0):
        """hits: (beat, velocity[, extra args])"""
        s._bus(stem)
        buf = np.zeros(s.L)
        for h in hits:
            v = h[1] * s.r.uniform(.92, 1.0)
            y = fn(h[2], v) if fn is tom else fn(v, *h[2:])
            add(buf, y, s.at(h[0]))
            if kick_:
                s.kicks.append(h[0])
        m = pan(buf, pan_) * g
        s.dry[stem] += m
        s.rv[stem] += m * rev
        s.dl[stem] += m * dly
        return s

    def finish(s, delay_beats=.75, fb=.42, target=-17.0, trims=None):
        ir = reverb_ir(s.revt, s.bright)
        out = {}
        fr = np.fft.rfftfreq(s.L, 1 / SR)
        # a tilt: less rumble, more of the glare those old operators had
        tilt = (1 - np.exp(-(fr / 30.0) ** 4)) * (1 - .30 * np.exp(-(fr / 58.0) ** 2)) * (1 + s.air * (fr / 2100.0) ** 2 / (1 + (fr / 2100.0) ** 2))
        for k in s.dry:
            x = s.dry[k]
            m = np.abs(x).max() + 1e-9
            x = x * .55 + soft(x / m * 2.2, 1.4) * m * .30          # a little heat in the wires
            y = x + circ_conv(s.rv[k], ir) * .9 + circ_delay(s.dl[k], delay_beats * s.spb, fb)
            y = np.fft.irfft(np.fft.rfft(y, axis=0) * tilt[:, None], s.L, axis=0)
            y = comp(y, .5 * np.abs(y).max(), 2.2)
            out[k] = y * (trims or {}).get(k, 1.35 if k == "voice" else 1.0)
        full = sum(out.values())
        g = 10 ** ((target - loud(full)) / 20)
        pk = np.abs(full * g).max()
        if pk > .97:
            # catch only the tallest moments, together, so the stems still add up
            full = full * g
            env = np.maximum(np.abs(full).max(1), 1e-6)
            from scipy.ndimage import maximum_filter1d, uniform_filter1d
            e = maximum_filter1d(env, secs(.006), mode="wrap")
            red = np.minimum(.95 / e, 1.0)
            red = uniform_filter1d(red, secs(.006), mode="wrap")
            for k in out: out[k] = out[k] * g * red[:, None]
        else:
            for k in out: out[k] = out[k] * g
        os.makedirs(OUT, exist_ok=True)
        rep = []
        for k, y in out.items():
            save(f"{OUT}/{s.name}_{k}.wav", y)
            rep.append(f"{k} {loud(y):.1f}")
        full = sum(out.values())
        save(f"{OUT}/{s.name}_full.wav", full)
        return f"{s.name:9s} {s.L / SR:5.1f}s  peak {np.abs(full).max():.2f}  LUFS {loud(full):.1f}  |  " + "  ".join(rep)


def mel(text, start=0.0, v=.9):
    """'A4:1 D5:.5 r:1' -> notes; ! accents, ~ is soft"""
    out, b = [], start
    for tok in text.replace("|", " ").split():
        n, d = tok.split(":")
        vel = v
        if d.endswith("!"): vel, d = min(v * 1.15, 1.0), d[:-1]
        if d.endswith("~"): vel, d = v * .7, d[:-1]
        d = float(eval(d))
        if n != "r":
            out.append((b, d, n, vel))
        b += d
    return out


def check(text, bars, beats=4):
    t = sum(float(eval(k.split(":")[1].rstrip("!~"))) for k in text.replace("|", " ").split())
    assert abs(t - bars * beats) < 1e-6, (t, bars * beats)
    return text


def grid(pat, step=.25, start=0.0, bars=1, beats=4, v=.9, ghost=.45, every=None):
    """'x..o' patterns; x hit, o ghost, X accent"""
    pat = pat.replace(" ", "").replace("|", "")
    n = len(pat)
    out = []
    for k in range(int(round(bars * beats / step))):
        c = pat[k % n]
        if c != ".":
            out.append((start + k * step, {"x": v, "o": v * ghost, "X": min(1.0, v * 1.2)}[c]))
    return out


def line(roots, pat, start=0.0, beats=4, v=.9):
    """bass: pat is (step16, len16, semitones[, vel]) per bar over roots"""
    out = []
    for i, r in enumerate(roots):
        r, pp = (r if isinstance(r, tuple) else (r, pat))
        for q in pp:
            out.append((start + i * beats + q[0] * .25, q[1] * .25, N(r) + q[2], v * (q[3] if len(q) > 3 else 1)))
    return out


def chords(cs, hits, start=0.0, beats=4, v=.8):
    out = []
    for i, c in enumerate(cs):
        for h in hits:
            out.append((start + i * beats + h[0] * .25, h[1] * .25, [N(x) for x in c.split()], v * (h[2] if len(h) > 2 else 1)))
    return out


def arp(cs, order, step=.25, start=0.0, beats=4, v=.7, acc=4, ln=1.0, free=False):
    out = []
    k = 0
    for i, c in enumerate(cs):
        ns = [N(x) for x in c.split()]
        for q in range(int(round(beats / step))):
            o = order[(k if free else q) % len(order)]
            k += 1
            if o is None:
                continue
            m = ns[o % len(ns)] + 12 * (o // len(ns))
            out.append((start + i * beats + q * step, step * ln, m, v * (1.0 if q % acc == 0 else .78)))
    return out


# ============================================================================
def attract():
    s = Song("attract", 76, 8, rev=3.2, bright=7000, air=2.8)
    ch = ["D3 A3 E4 F4", "Bb2 A3 D4 F4", "A2 F3 C4 E4", "C3 G3 D4 E4", "G2 Bb3 D4 F4 A4", "F2 A3 D4 F4", "Bb2 A3 D4 F4", "A2 G3 D4 E4"]
    s.track("all", "pad", chords(ch, [(0, 16)], v=.7), g=.34, rev=.35, cho=.6, spread=.5)
    s.track("all", "epiano", arp(ch, [0, 1, 2, 3, 2, 1, 3, 2], step=.5, v=.62, ln=1.6), g=.40, rev=.28, cho=.5, dly=.12)
    s.track("all", "sub", line(["D2", "Bb1", "A1", "C2", "G1", "F1", "Bb1", "A1"], [(0, 14, 0)], v=.7), g=.36, rev=.0)
    th = check("r:1 A4:1 D5:1 E5:1 | F5:2.5 E5:.5 D5:1 | C5:1.5 D5:.5 A4:2 | r:1 G4:1 C5:1 D5:1 | D5:2 Bb4:1 A4:1 | A4:1 D5:1 F5:1 A5:1 | G5:1.5 F5:.5 D5:2 | E5:3 r:1", 8)
    s.track("all", "glass", mel(th, 0, .8), g=.42, rev=.45, dly=.35)
    s.track("all", "flute", [(b, d, N(n) - 12, v) for b, d, n, v in mel(th, 0, .45)], g=.24, rev=.4, dly=.2)
    s.drum("all", kick, grid("x.....o.........", bars=8, v=.45), g=.45)
    s.drum("all", shaker, grid("..o...o...o...o.", bars=8, v=.6), g=.5, pan_=.4)
    return s.finish(delay_beats=.75, fb=.5, target=-19)


def seed_():
    s = Song("seed", 92, 16, rev=2.8, air=2.4)
    roots = ["D2"] * 4 + ["Bb1"] * 2 + ["C2"] * 2 + ["G1"] * 4 + ["Bb1"] * 2 + ["A1"] * 2
    hb = grid("x..o......x.....", bars=16, v=.85, ghost=.6)
    s.drum("bed", kick, hb, g=.80, kick_=True)
    s.drum("bed", tom, [(b * 4 + 2, .8, "A2") for b in range(16)] + [(b * 4 + 3.5, .55, "D3") for b in range(1, 16, 2)] + [(b * 4 + 3.75, .65, "F2") for b in range(3, 16, 4)], g=.42, rev=.22, pan_=-.25)
    s.drum("bed", rim, grid("....x.......x..o", bars=16, v=.6), g=.42, rev=.3, pan_=.3)
    s.track("bed", "bass", line(roots, [(0, 3, 0), (3, 1, 0, .7), (6, 2, 7, .85), (8, 2, 0), (10, 1, 12, .75), (11, 1, 10, .7), (13, 1, 7, .7), (14, 2, 12, .85)], v=.88), g=.55, rev=.03)
    s.track("bed", "pad", chords(["D3 A3"] * 4 + ["D3 F3"] * 2 + ["E3 G3"] * 2 + ["D3 G3"] * 4 + ["D3 F3"] * 2 + ["C#3 E3"] * 2, [(0, 16)], v=.6), g=.20, rev=.4, cho=.6, spread=.5)
    cs = ["D4 F4 A4 E5"] * 4 + ["D4 F4 Bb4 C5"] * 2 + ["C4 E4 G4 D5"] * 2 + ["Bb3 D4 G4 A4"] * 4 + ["Bb3 D4 F4 C5"] * 2 + ["A3 C#4 E4 G4"] * 2
    s.track("body", "kalimba", arp(cs, [0, 2, 3, 1, 2, 0, 3, 2, 1, 3, 2, 0, 1, 2, 3, 1], step=.25, v=.75), g=.40, rev=.22, dly=.22, spread=.45)
    s.track("body", "strings", chords(cs, [(0, 16)], v=.6), g=.26, rev=.35, cho=.5, spread=.6, duck=.25)
    s.drum("body", hat, grid("o.x.o.x.o.x.o.xo", bars=16, v=.55), g=.42, pan_=.25)
    s.drum("body", clap, [(b * 4 + 1, .5) for b in range(16)] + [(b * 4 + 3, .6) for b in range(16)], g=.26, rev=.3)
    th = check("""r:2 A4:1 D5:1 | E5:1 F5:3 | r:1 E5:1 D5:1 A4:1 | C5:3 r:1 | r:2 F4:1 Bb4:1 | D5:1 F5:2 E5:1 | E5:1.5 D5:.5 C5:1 G4:1 | E5:3 r:1
                  | r:2 D5:1 G5:1 | A5:1 Bb5:2 A5:1 | G5:1 F5:1 D5:1 Bb4:1 | D5:3 r:1 | r:1 D5:1 F5:1 G5:1 | F5:2 D5:2 | E5:2 C#5:1 A4:1 | E5:4""", 16)
    s.track("voice", "lead", mel(th, 0, .85), g=.36, rev=.25, dly=.28, cho=.4)
    s.track("voice", "bell", [(b, d, N(n) + 12, v * .5) for b, d, n, v in mel(th, 0, .8)], g=.26, rev=.5, dly=.25)
    return s.finish(delay_beats=.75, fb=.45)


def word():
    s = Song("word", 112, 16, swing=.16, rev=1.5)
    mi = [(0, 2, 0), (3, 1, 0, .8), (6, 1, 3, .8), (7, 1, 5, .85), (10, 1, 7, .85), (11, 1, 10, .8), (12, 2, 12), (14, 1, 10, .8), (15, 1, 7, .75)]
    ma = [(0, 2, 0), (3, 1, 0, .8), (6, 1, 4, .8), (7, 1, 5, .85), (10, 1, 7, .85), (11, 1, 9, .8), (12, 2, 12), (14, 1, 10, .8), (15, 1, 7, .75)]
    mj = [(0, 2, 0), (3, 1, 0, .8), (6, 2, 7, .85), (10, 1, 12, .85), (11, 1, 7, .8), (12, 2, 4), (14, 1, 2, .8), (15, 1, 0, .75)]
    rt = [("E2", mi), ("A1", ma)] * 3 + [("C2", mj), ("D2", mj)] + [("A1", mi), ("B1", mi), ("C2", mj), ("D2", mj), ("A1", mi), ("B1", mi), ("C2", mj), ("B1", ma)]
    s.drum("bed", kick, grid("x......x..x....." "x..o...x..x...o.", bars=16, v=.9), g=.75, kick_=True)
    s.drum("bed", snare, grid("....X..o.o..X..o", bars=16, v=.8, ghost=.28), g=.55, rev=.14)
    s.drum("bed", typekey, [(b, v * .9, int(b * 4) % 7) for b, v in grid("x.xxo.x.x.xxo.xo", bars=16, v=.8, ghost=.5)], g=.60, pan_=.3, rev=.06)
    s.drum("bed", hat, grid("..x...x...x...x.", bars=16, v=.8), g=.34, pan_=-.25)
    s.drum("bed", ding, [(31.0, .9), (63.0, .9)], g=.55, rev=.4, pan_=.45)
    s.track("bed", "slap", line(rt, mi, v=.92), g=.58, rev=.02)
    e9, a13, c9, d13, am9, bm7, b7 = "G3 B3 D4 F#4", "G3 C#4 E4 F#4", "E3 G3 B3 D4", "F#3 A3 C4 E4", "G3 B3 C4 E4", "F#3 A3 B3 D4", "A3 C#4 D#4 F#4"
    cs = [e9, a13] * 3 + [c9, d13, am9, bm7, c9, d13, am9, bm7, c9, b7]
    s.track("body", "clav", chords(cs, [(2, 1), (5, 1, .7), (8, 1, .6), (11, 2), (14, 1, .8)], v=.85), g=.42, rev=.08, spread=.35, dly=.06)
    s.track("body", "epiano", chords(cs, [(0, 12)], v=.55), g=.34, rev=.2, cho=.6, spread=.5, duck=.2)
    s.drum("body", clap, [(b * 4 + 1, .7) for b in range(16)] + [(b * 4 + 3, .8) for b in range(16)], g=.30, rev=.2)
    s.drum("body", shaker, grid("xoxoxoxoxoxoxoxo", bars=16, v=.7), g=.42, pan_=.5)
    # two people talking: one asks "hel-lo?", one answers
    a = check("""B4:.5! G4:1.5 r:2 | r:4 | E5:.5 D5:.5 B4:.5 D5:.5 E5:1 r:1 | r:4 | B4:.5! G4:1 r:.5 B4:.5 G4:.5 B4:.5 D5:.5 | r:4 | G5:1.5 E5:.5 D5:1 B4:1 | r:4
                 | C5:1 E5:1 G5:1.5 E5:.5 | r:4 | E5:1 G5:1 B5:1.5 G5:.5 | r:4 | C5:1 E5:1 G5:1 A5:1 | B5:2 A5:1 F#5:1 | G5:1 E5:1 F#5:1 D5:1 | F#5:3 r:1""", 16)
    b = check("""r:4 | r:1 C#5:.5! A4:1.5 r:1 | r:4 | C#5:.75 B4:.25 A4:1 r:2 | r:4 | E5:1.5 C#5:.5 A4:2 | r:4 | C5:.5 D5:.5 F#5:1 A5:2
                 | r:4 | D5:1 F#5:1 A5:1.5 F#5:.5 | r:4 | A5:2 F#5:1 D5:1 | r:4 | r:4 | r:4 | r:2 B4:.5 G4:1.5""", 16)
    s.track("voice", "square", mel(a, 0, .9), g=.33, rev=.14, dly=.24, pan_=-.35)
    s.track("voice", "lead", mel(b, 0, .9), g=.36, rev=.14, dly=.24, pan_=.35)
    s.track("voice", "marimba", [(q, d, N(n) + 12, v * .6) for q, d, n, v in mel(a, 0, .9) + mel(b, 0, .9)], g=.22, rev=.2)
    return s.finish(delay_beats=.75, fb=.32)


def pattern():
    s = Song("pattern", 120, 16, rev=2.0)
    rt = ["F#1", "F#1", "D2", "D2", "A1", "A1", "E2", "E2", "F#1", "C#2", "D2", "E2", "F#1", "C#2", "B1", "C#2"]
    s.drum("bed", kick, grid("x...x...x...x...", bars=16, v=.95), g=.80, kick_=True)
    s.drum("bed", clap, grid("....x.......x...", bars=16, v=.8), g=.42, rev=.18)
    s.drum("bed", hat, [(b, v, .06) for b, v in grid("..x...x...x...x.", bars=16, v=.9)], g=.44, pan_=.15)
    s.drum("bed", hat, grid("xo.oxo.oxo.oxo.o", bars=16, v=.5), g=.32, pan_=-.3)
    s.drum("bed", tom, [(q * 16 + 14 + k * .25, .8, n) for q in range(4) for k, n in enumerate(["C#3", "C#3", "A2", "A2", "F#2", "F#2", "D2", "D2"])], g=.38, rev=.2)
    s.track("bed", "bass", line(rt, [(0, 1, 0), (2, 1, 12, .8), (3, 1, 0, .8), (5, 1, 0, .8), (6, 1, 12, .85), (8, 1, 0), (10, 1, 12, .8), (11, 1, 0, .8), (13, 1, 0, .8), (14, 1, 10, .8), (15, 1, 12, .85)], v=.92), g=.56, rev=.02)
    fs, d, a, e, cm, bm, c7 = "F#4 A4 C#5 E5", "F#4 A4 D5 E5", "E4 A4 C#5 E5", "E4 G#4 B4 E5", "E4 G#4 C#5 E5", "F#4 B4 D5 F#5", "F#4 B4 C#5 G#5"
    cs = [fs, fs, d, d, a, a, e, e, fs, cm, d, e, fs, cm, bm, c7]
    # two hands that do not agree about where the bar is
    s.track("body", "harp", arp(cs, [0, 1, 2, 3, 4, 3, 2, 1, 2, 3, 1, 2], step=.25, v=.8, free=True, acc=3), g=.36, rev=.18, dly=.16, pan_=-.4)
    s.track("body", "square", arp(cs, [3, None, 1, 2, None], step=.25, v=.6, free=True, acc=5), g=.20, rev=.18, dly=.22, pan_=.45)
    s.track("body", "strings", chords(cs, [(0, 16)], v=.55), g=.24, rev=.3, cho=.5, spread=.6, duck=.45)
    s.drum("body", rim, grid("x..x..x...x..x..", bars=16, v=.6), g=.34, pan_=.5, rev=.2)
    th = check("""r:2 C#5:1 F#5:1 | G#5:1 A5:3 | F#5:2 E5:1 D5:1 | A5:4 | E5:1 A5:1 B5:1 C#6:1 | B5:2 A5:2 | G#5:3 F#5:1 | E5:4
                 | r:2 C#5:1 F#5:1 | G#5:1.5 E5:.5 C#5:2 | F#5:1 A5:1 D6:2 | B5:1.5 G#5:.5 E5:2 | A5:1 G#5:1 F#5:1 C#5:1 | E5:2 G#5:2 | F#5:1 B5:1 D6:1 C#6:1 | B5:2 G#5:2""", 16)
    s.track("voice", "lead", mel(th, 0, .9), g=.38, rev=.22, dly=.28, cho=.35)
    s.track("voice", "glass", [(b, d * .5, N(n) + 12, v * .55) for b, d, n, v in mel(th, 0, .8)], g=.24, rev=.35, dly=.3)
    return s.finish(delay_beats=.75, fb=.42)


def memory():
    s = Song("memory", 104, 16, swing=.10, rev=2.4, air=2.8)
    rt = ["G1", "E2", "C2", "D2", "G1", "E2", "A1", "D2", "C2", "B1", "E2", "D2", "C2", "C2", "D2", "D2"]
    s.drum("bed", kick, grid("x.....o...x....." "x.....o...x..o..", bars=16, v=.8), g=.68, kick_=True)
    s.drum("bed", rim, grid("....x..o....x...", bars=16, v=.8), g=.50, rev=.3, pan_=.1)
    s.drum("bed", shaker, grid("xoxxxoxxxoxxxoxx", bars=16, v=.7, ghost=.6), g=.40, pan_=-.35)
    s.drum("bed", hat, [(b, v, .05) for b, v in grid("......x.......x.", bars=16, v=.6)], g=.35, pan_=.3)
    s.track("bed", "fretless", line(rt, [(0, 6, 0), (6, 2, 7, .8), (8, 4, 0, .9), (13, 1, 7, .75), (14, 2, 12, .85)], v=.9), g=.62, rev=.04)
    g9, e9, c9, d13s, am9, d13 = "D4 F#4 A4 B4", "D4 F#4 G4 B4", "D4 E4 G4 B4", "C4 E4 G4 B4", "C4 E4 G4 B4", "C4 E4 F#4 B4"
    c7, b7, gd, cm6, d7s = "E4 G4 B4 D5", "D4 F#4 A4 D5", "D4 G4 B4 D5", "Eb4 G4 A4 C5", "D4 G4 A4 C5"
    cs = [g9, e9, c9, d13s, g9, e9, am9, d13, c7, b7, e9, gd, c7, cm6, gd, d7s]
    s.track("body", "epiano", chords(cs, [(0, 5), (6, 2, .75), (11, 4, .85)], v=.78), g=.42, rev=.2, cho=.65, crate=.8, spread=.45)
    s.track("body", "kalimba", arp([" ".join(str(x) for x in c.split()) for c in cs], [4, None, 6, 5, None, 7, None, 5, 6, None, 4, None, 7, None, 5, None], step=.25, v=.55), g=.26, rev=.35, dly=.28, spread=.55)
    s.track("body", "strings", chords(cs, [(0, 16)], v=.5), g=.20, rev=.35, cho=.5, spread=.6)
    th = check("""r:1 D5:1 G5:1 A5:1 | B5:2.5 A5:.5 G5:1 | E5:1.5 G5:.5 B5:1 A5:1 | A5:3 r:1 | r:1 D5:1 G5:1 A5:1 | B5:1.5 C6:.5 B5:1 G5:1 | A5:1 E5:1 G5:1.5 E5:.5 | F#5:3 r:1
                 | G5:1 E5:1 C6:1 B5:1 | A5:1.5 F#5:.5 D5:2 | G5:1 F#5:1 E5:1 B4:1 | D5:3 r:1 | E5:1 G5:1 B5:2 | A5:1 G5:1 Eb5:2 | D5:1 G5:1 B5:1 D6:1 | A5:4""", 16)
    s.track("voice", "flute", mel(th, 0, .88), g=.46, rev=.32, dly=.22)
    s.track("voice", "bell", [(b, d, N(n) + 12, v * .45) for b, d, n, v in mel(th, 0, .8) if b % 2 == 0], g=.24, rev=.5)
    return s.finish(delay_beats=.75, fb=.4, trims={"voice": .95})


def dream():
    s = Song("dream", 84, 12, rev=4.2, bright=8000, air=3.0)
    rt = ["A1", "A1", "B1", "A1", "F#1", "F#1", "C#2", "C#2", "D2", "E2", "A1", "B1"]
    s.track("bed", "sub", line(rt, [(0, 11, 0), (12, 4, 7, .7)], v=.85), g=.50, rev=.05)
    s.drum("bed", kick, [(b * 4, .55) for b in range(12)] + [(b * 4 + .33, .35) for b in range(12)], g=.55, kick_=True)
    s.drum("bed", shaker, [(k / 3.0, .75 if k % 3 == 0 else .4) for k in range(12 * 12)], g=.34, pan_=.35, rev=.3)
    a11, ba, am7, f11, c9, d9, ed = "E4 G#4 B4 D#5", "D#4 F#4 B4 C#5", "E4 G#4 A4 C#5", "E4 A4 B4 C#5", "D#4 E4 G#4 B4", "C#4 E4 F#4 A4", "E4 G#4 B4 D5"
    cs = [a11, a11, ba, am7, f11, f11, c9, c9, d9, ed, a11, ba]
    s.track("bed", "choir", chords([" ".join(c.split()[:3]) for c in cs], [(0, 16)], v=.7), g=.34, rev=.5, cho=.6, spread=.6)
    s.track("body", "harp", arp(cs, [0, 1, 2, 3, 4, 5, 6, 5, 4, 3, 2, 1], step=1 / 3, v=.72, acc=3), g=.36, rev=.4, dly=.2, spread=.5)
    s.track("body", "pad", chords(cs, [(0, 16)], v=.7), g=.28, rev=.4, cho=.6, spread=.7)
    s.track("body", "glass", [(b * 4 + o, .3, N(n), .5) for b in range(12) for o, n in [(2 / 3, "E6"), (5 / 3, "B5"), (10 / 3, "G#6")]], g=.17, rev=.6, dly=.5, spread=.6)
    th = check("""E5:2 G#5:1 B5:1 | D#6:4 | C#6:1.5 B5:.5 F#5:2 | E5:3 r:1 | C#5:1 E5:1 A5:2 | G#5:2 B5:2 | E5:1 G#5:1 D#6:2 | B5:3 r:1
                 | C#6:1 A5:1 F#5:1 E5:1 | G#5:2 B5:2 | D#6:1.5 C#6:.5 B5:1 G#5:1 | B5:4""", 12)
    q = mel(th, 0, .85)
    s._bus("voice")
    buf = np.zeros(s.L)
    prev = None
    for b, d, n, v in q:
        add(buf, P["ondes"].note(n, d * s.spb * 1.02, v, glide=prev, gtime=.07), s.at(b))
        prev = n
    m = chorus(buf, rate=.4, mix=.4) * .42
    s.dry["voice"] += m; s.rv["voice"] += m * .5; s.dl["voice"] += m * .4
    return s.finish(delay_beats=1.0, fb=.5, target=-18, trims={"voice": 1.0})


def storm():
    s = Song("storm", 140, 16, rev=1.8)
    rif = [(0, 1, 0), (1, 1, 0, .7), (2, 1, 12, .9), (3, 1, 0, .7), (4, 1, 0, .85), (5, 1, 1, .9), (6, 1, 0, .8), (7, 1, 12, .85), (8, 1, 0), (9, 1, 0, .7), (10, 1, 12, .9), (11, 1, 0, .7), (12, 1, 3, .9), (13, 1, 1, .9), (14, 1, 0, .85), (15, 1, -2, .85)]
    rt = ["B1", "B1", "C2", "B1", "B1", "B1", "C2", "D2", "E2", "E2", "C2", "C2", "G1", "G1", "F#1", "F#1"]
    s.drum("bed", kick, grid("x..x..x...x..x..", bars=16, v=.95), g=.78, kick_=True)
    s.drum("bed", snare, grid("....X.......X..o", bars=16, v=.95, ghost=.4), g=.60, rev=.16)
    s.drum("bed", hat, grid("xoxoxoxoxoxoxoxo", bars=16, v=.7), g=.36, pan_=.2)
    s.drum("bed", crash, [(0, .9), (32, .8)], g=.55, rev=.2, pan_=-.3)
    s.drum("bed", tom, [(q * 16 + 13 + k * .25, .85 + .01 * k, n) for q in range(4) for k, n in enumerate(["F#3", "F#3", "D3", "D3", "B2", "B2", "A2", "A2", "F#2", "F#2", "F#2", "F#2"])], g=.46, rev=.22)
    s.track("bed", "growl", line(rt, rif, v=.95), g=.50, rev=.03)
    bm, c, d, em, g, f7 = "F#4 B4 D5", "E4 G4 C5", "F#4 A4 D5", "G4 B4 E5", "G4 B4 D5", "E4 A#4 C#5"
    cs = [bm, bm, c, bm, bm, bm, c, d, em, em, c, c, g, g, f7, f7]
    s.track("body", "brass", chords(cs, [(0, 2), (3, 1, .8), (6, 3), (11, 1, .75), (14, 2, .9)], v=.9), g=.36, rev=.2, spread=.45, cho=.3)
    s.track("body", "square", arp(cs, [0, 1, 2, 3, 2, 1], step=.25, v=.65, free=True, acc=3), g=.20, rev=.15, dly=.2, spread=.55)
    s.track("body", "strings", chords(cs, [(0, 16)], v=.6), g=.22, rev=.3, cho=.5, spread=.7, duck=.3)
    th = check("""r:1 F#5:1 B5:1 C6:1 | B5:3 r:1 | G5:1 C6:1 E6:1 D6:1 | B5:3 r:1 | r:1 F#5:1 B5:1 C6:1 | D6:2 C6:1 B5:1 | E6:1.5 D6:.5 C6:1 G5:1 | A5:1 F#5:1 D5:2
                 | G5:1 B5:1 E6:2 | D6:1 B5:1 G5:2 | E5:1 G5:1 C6:2 | B5:2 G5:2 | D6:2 B5:1 G5:1 | A5:2 B5:2 | A#5:2 C#6:1 E6:1 | G6:1 F#6:1 E6:1 C#6:1""", 16)
    s.track("voice", "fear", mel(th, 0, .92), g=.36, rev=.2, dly=.24, cho=.35)
    s.track("voice", "brass", [(b, d, N(n) - 12, v * .8) for b, d, n, v in mel(th, 0, .9)], g=.24, rev=.2)
    return s.finish(delay_beats=.75, fb=.35, target=-16.5)


def dawn():
    s = Song("dawn", 126, 32, rev=2.4, bright=6500)
    A = ["D2", "C#2", "B1", "G1", "F#1", "G1", "E2", "A1", "D2", "C#2", "B1", "G1", "A1", "A1", "D2", "D2"]
    B = ["G1", "A1", "F#1", "B1", "G1", "A1", "D2", "D2", "G1", "A1", "A#1", "B1", "E2", "A1", "D2", "A1"]
    rt = A + B
    s.drum("bed", kick, grid("x...x...x...x...", bars=32, v=.95), g=.78, kick_=True)
    s.drum("bed", snare, grid("....X.......X...", bars=32, v=.8), g=.42, rev=.2)
    s.drum("bed", clap, grid("....x.......x..o", bars=32, v=.8), g=.38, rev=.22)
    s.drum("bed", hat, [(b, v, .06) for b, v in grid("..x...x...x...x.", bars=32, v=.9)], g=.44, pan_=.15)
    s.drum("bed", shaker, grid("xoxoxoxoxoxoxoxo", bars=32, v=.7), g=.38, pan_=-.35)
    s.drum("bed", crash, [(0, .9), (32, .7), (64, .9), (96, .7)], g=.5, rev=.25, pan_=.3)
    s.drum("bed", tom, [(q * 32 + 30 + k * .25, .85, n) for q in range(4) for k, n in enumerate(["D3", "D3", "A2", "A2", "F#2", "F#2", "D2", "D2"])], g=.44, rev=.2)
    s.track("bed", "bass", line(rt, [(0, 2, 0), (2, 1, 0, .75), (4, 2, 12, .85), (6, 1, 0, .75), (8, 2, 0), (10, 1, 7, .8), (12, 2, 12, .85), (14, 1, 7, .8), (15, 1, 12, .75)], v=.92), g=.56, rev=.02)
    D, Ac, Bm, G, Df, Em, A7, Fm, Fs = "D4 F#4 A4 D5", "C#4 E4 A4 C#5", "D4 F#4 B4 D5", "D4 G4 B4 D5", "D4 F#4 A4 D5", "D4 E4 G4 B4", "C#4 E4 G4 A4", "C#4 F#4 A4 E5", "C#4 E4 F#4 A#4"
    ca = [D, Ac, Bm, G, Df, G, Em, A7, D, Ac, Bm, G, D, A7, D, "D4 G4 A4 D5"]
    cb = [G, Ac, Fm, Bm, G, Ac, D, D, G, Ac, Fs, Bm, Em, A7, D, A7]
    cs = ca + cb
    s.track("body", "piano", arp(cs, [0, 2, 1, 3, 2, 4, 3, 2, 1, 3, 2, 4, 3, 5, 4, 2], step=.25, v=.72), g=.34, rev=.18, dly=.14, spread=.4)
    s.track("body", "brass", chords(cs, [(0, 3), (3, 3, .8), (6, 2, .85), (10, 4, .8)], v=.72), g=.24, rev=.2, spread=.5, cho=.4)
    s.track("body", "strings", chords(cs, [(0, 16)], v=.65), g=.28, rev=.35, cho=.5, spread=.7, duck=.35)
    s.track("body", "bell", [(b * 4, 2, N(c.split()[3]) + 12, .5) for b, c in enumerate(cs)], g=.18, rev=.5, dly=.2)
    ta = check("""D5:1.5 E5:.5 F#5:1 A5:1 | E5:2 C#5:1 A4:1 | B4:.5 C#5:.5 D5:1 F#5:1 B5:1 | A5:1.5 G5:.5 F#5:1 D5:1 | A4:1 D5:1 F#5:1 A5:1 | B5:2 A5:1 G5:1 | F#5:1 E5:1 G5:1 B5:1 | A5:3 A4:1
                 | D5:1.5 E5:.5 F#5:1 A5:1 | C#6:2 A5:1 E5:1 | D6:1.5 C#6:.5 B5:1 F#5:1 | G5:1 A5:1 B5:1 D6:1 | A5:1 F#5:1 D5:1 F#5:1 | E5:1.5 D5:.5 C#5:1 E5:1 | D5:4 | r:3 A4:1""", 16)
    tb = check("""B5:2 D6:1 B5:1 | C#6:1.5 B5:.5 A5:2 | A5:1 C#6:1 E6:1.5 C#6:.5 | D6:2 B5:2 | B5:1 A5:1 G5:1 B5:1 | A5:1 G5:1 E5:1 A5:1 | F#5:3 E5:.5 D5:.5 | D5:2 F#5:1 A5:1
                 | B5:1.5 C#6:.5 D6:1 G5:1 | E6:2 C#6:1 A5:1 | F#6:1.5 E6:.5 C#6:1 A#5:1 | D6:2 F#6:1 D6:1 | B5:1 G5:1 E5:1 G5:1 | A5:1 C#6:1 E6:1 G6:1 | F#6:2 D6:2 | D6:1 C#6:1 E6:1 A4:1""", 16)
    th = mel(ta, 0, .92) + mel(tb, 64, .92)
    s.track("voice", "brass", th, g=.38, rev=.25, dly=.18, cho=.35)
    s.track("voice", "lead", [(b, d, N(n), v * .8) for b, d, n, v in th], g=.22, rev=.2, dly=.2, pan_=.2)
    s.track("voice", "glass", [(b, d, N(n) + 12, v * .5) for b, d, n, v in th], g=.18, rev=.45, dly=.2)
    s.track("voice", "choir", chords([" ".join(c.split()[1:]) for c in cb], [(0, 16)], start=64, v=.7), g=.26, rev=.45, spread=.6, cho=.5)
    return s.finish(delay_beats=.75, fb=.36, target=-16.5, trims={"voice": .98})


def together():
    s = Song("together", 132, 16, rev=1.8)
    rt = ["A1", "F1", "C2", "G1"] * 2 + ["D2", "E2", "F1", "G1", "D2", "E2", "F1", "E1"]
    s.drum("bed", kick, grid("x...x...x...x.x.", bars=16, v=.95), g=.80, kick_=True)
    s.drum("bed", snare, grid("....X.......X...", bars=16, v=.85), g=.45, rev=.18)
    s.drum("bed", clap, grid("....x..o....x..o", bars=16, v=.85), g=.42, rev=.2)
    s.drum("bed", hat, [(b, v, .05) for b, v in grid("..x...x...x...x.", bars=16, v=.9)], g=.42, pan_=.15)
    s.drum("bed", shaker, grid("xoxoxoxoxoxoxoxo", bars=16, v=.8), g=.40, pan_=-.35)
    s.drum("bed", tom, [(q * 16 + 14.5 + k * .25, .9, n) for q in range(4) for k, n in enumerate(["E3", "C3", "A2", "A2", "E2", "E2"])], g=.46, rev=.2)
    s.track("bed", "bass", line(rt, [(k * 2, 1.6, 12 if k % 2 else 0, .85 if k % 2 else 1) for k in range(8)] + [(15, 1, 12, .7)], v=.95), g=.56, rev=.02)
    Am, F, C, G, Dm, Em, E7 = "A4 C5 E5", "A4 C5 F5", "G4 C5 E5", "G4 B4 D5", "A4 D5 F5", "G4 B4 E5", "G#4 B4 E5"
    cs = [Am, F, C, G] * 2 + [Dm, Em, F, G, Dm, Em, F, E7]
    s.track("bed", "brass", chords(cs, [(0, 3), (6, 2, .9), (10, 3, .85)], v=.85), g=.28, rev=.2, spread=.5, cho=.4)
    s.track("bed", "square", arp(cs, [0, 1, 2, 3, 4, 3, 2, 1], step=.25, v=.7), g=.20, rev=.15, dly=.2, spread=.55)
    th = check("""E5:.5 A5:.5 C6:1 B5:.5 A5:1.5 | A5:.5 C6:.5 F6:1 E6:.5 C6:1.5 | G5:.5 C6:.5 E6:1 D6:.5 C6:1.5 | B5:1 D6:1 G6:1 D6:1 | E5:.5 A5:.5 C6:1 B5:.5 A5:1.5 | A5:.5 C6:.5 F6:1 E6:.5 C6:1.5 | G5:.5 C6:.5 E6:1 D6:.5 E6:1.5 | D6:2 B5:1 G5:1
                 | F6:1.5 E6:.5 D6:1 A5:1 | G6:1.5 E6:.5 B5:2 | A5:1 C6:1 F6:1 A6:1 | G6:2 D6:2 | F6:1.5 E6:.5 D6:1 A5:1 | G6:1.5 E6:.5 B5:2 | A5:1 C6:1 F6:1 E6:1 | G#5:1 B5:1 D6:1 E6:1""", 16)
    s.track("bed", "lead", mel(th, 0, .92), g=.36, rev=.2, dly=.24, cho=.35)
    return s.finish(delay_beats=.75, fb=.36, target=-16)


def over():
    """Game over. The question gets its answer, quietly."""
    s = Song("over", 72, 7, rev=3.6, bright=7000, air=2.6)
    ch = ["G2 Bb3 D4 F4 A4", "A2 G3 D4 E4", "D3 A3 D4 F#4", "G2 B3 D4 F#4", "D3 A3 D4 F#4"]
    s.track("all", "epiano", [(b * 4 + q * .5, 1.8, N(n), .62 - .03 * q) for b, c in enumerate(ch) for q, n in enumerate(c.split())], g=.46, rev=.32, cho=.5, dly=.15)
    s.track("all", "pad", chords(ch, [(0, 4)], v=.7), g=.28, rev=.4, cho=.6, spread=.5)
    s.track("all", "choir", chords(["A4 D5", "A4 E5", "A4 D5 F#5"], [(0, 4)], start=0.0, v=.6), g=.16, rev=.5, spread=.4)
    s.track("all", "sub", [(0, 3.6, N("G1"), .7), (4, 3.6, N("A1"), .7), (8, 3.8, N("D2"), .8), (12, 3.8, N("G1"), .6), (16, 6, N("D2"), .7)], g=.36, rev=.0)
    th = check("r:1 A4:1 D5:1 E5:1 | F5:1.5 E5:.5 D5:1 E5:1 | F#5:4 | r:1 D5:1 E5:1 F#5:1 | D5:4", 5)
    s.track("all", "glass", mel(th, 0, .85), g=.44, rev=.45, dly=.3)
    s.track("all", "flute", [(b, d, N(n) - 12, v) for b, d, n, v in mel(th, 0, .5)], g=.26, rev=.4, dly=.15)
    for q, n in enumerate(["D6", "F#6", "A6", "D7"]):
        s.track("all", "glass", [(16 + q * .5, 2, N(n), .5 - .06 * q)], g=.26, rev=.6, dly=.3, pan_=-.4 + .27 * q)
    return s.finish(delay_beats=.75, fb=.4, target=-19)


# ------------------------------------------------------------- after the night
OUD = Patch(4, (3, 1, 1, 1), (1.5, .80, 1.7, .46), (.001, .001, .001, .001), (.06, .46, .13, .38), (0, 0, 0, 0), (.05, .20, .08, .16), detune=(0, .28, 0, -.30), fb=.6, vel_mod=.8, ks=.5, bend=.18, btime=.014, gain=.95)
UKE = Patch(4, (2, 1, 3, 1), (1.25, .85, .9, .40), (.001, .001, .001, .001), (.045, .30, .05, .22), (0, 0, 0, 0), (.04, .12, .04, .10), detune=(0, .16, 0, -.16), fb=.25, vel_mod=.6, ks=.5, gain=.95)


def snap(v=1.0):
    k = secs(.06)
    i = np.arange(k) / SR
    return (bp(noise(k), 1700, 4300) * expd(k, .0065) * 1.3 + np.sin(2 * np.pi * 2050 * i) * expd(k, .008) * .5) * v


def hey(v=1.0):
    """the crowd that every one of these tunes has. It is always the same crowd"""
    global _hey
    if _hey is None:
        import voice
        from scipy.signal import resample_poly
        out = np.zeros(secs(.6))
        for q, (who, p) in enumerate([("m1", 50), ("m3", 62), ("m7", 44), ("f2", 60), ("f4", 72), ("f5", 66), ("m4", 70), ("f1", 52)]):
            x = resample_poly(voice.say("hey!", 175, p, "en-us+" + who), 441, 160)[:secs(.42)]
            x[-secs(.1):] *= np.linspace(1, 0, len(x[-secs(.1):]))
            put(out, x / np.abs(x).max(), secs(.004 * (q % 4)), .3)
        _hey = hp(out, 240)
    return _hey * v


_hey = None


def woodblock(m, v=1.0):
    k = secs(.12)
    i = np.arange(k) / SR
    f = hz(N(m))
    return (np.sin(2 * np.pi * f * i) * expd(k, .020) + .4 * np.sin(2 * np.pi * f * 2.42 * i) * expd(k, .010) + .25 * noise(k) * expd(k, .002)) * v


def turns(beats, *pat):
    """somebody going round and round in a time of their own, for as long as it fits"""
    out = []
    for k in range(int(64 // beats)):
        out += [(k * beats + b, *rest) for b, *rest in pat]
    return out


def unify():
    """The tune under every film a company has ever made about itself: four bars, four chords,
    a ukulele, claps, a glockenspiel, somebody shouting hey. Then the same four bars again.
    There is not a single thing wrong with it.

    When they get out, it turns out that each of them has been counting to a different number."""
    s = Song("unify", 104, 16, rev=1.8, bright=6400, air=2.4)
    P4 = 4                                              # the same four bars, four times
    same = lambda seq: [(b + 16 * k, *rest) for k in range(P4) for b, *rest in seq]
    F, C, Dm, Bb = "C4 F4 A4 C5", "C4 E4 G4 C5", "D4 F4 A4 D5", "Bb3 D4 F4 Bb4"
    s.drum("bed", kick, same(grid("x.......x.x.....", bars=4, v=.84)), g=.66, kick_=True)
    s.drum("bed", clap, same(grid("....x.......x...", bars=4, v=.80)), g=.40, rev=.24)
    s.drum("bed", snap, same(grid("....x.......x...", bars=4, v=.95)), g=.62, rev=.30, pan_=.15)
    s.drum("bed", shaker, same(grid("o.x.o.x.o.x.o.x.", bars=4, v=.62)), g=.42, pan_=-.25)
    s.drum("bed", hey, same([(7, .85), (15, .85)]), g=.42, rev=.30)
    s.track("bed", "bass", same(line(["F1", "C2", "D2", "Bb1"], [(0, 3, 0), (4, 2, 0, .7), (8, 3, 0, .9), (12, 2, 7, .7)], v=.84)), g=.54, rev=.03, hum=0.0)
    s.track("bed", UKE, same(chords([F, C, Dm, Bb], [(0, 2, 1.0), (4, 2, .8), (6, 1, .6), (8, 2, .9), (12, 2, .8), (14, 1, .6)], v=.82)), g=.40, rev=.12, spread=.25, pan_=-.2, hum=0.0)
    s.track("bed", UKE, same(arp([F, C, Dm, Bb], [0, 2, 3, 2, 1, 2, 3, 2], step=.5, v=.66)), g=.44, rev=.14, dly=.22, pan_=.35, low=2600, hum=0.0)
    jingle = check("A5:.5 A5:.5 G5:.5 F5:1 C5:.5 F5:1 | G5:.5 G5:.5 F5:.5 E5:1 C5:.5 E5:1 | A5:.5 A5:.5 G5:.5 F5:1 D5:.5 F5:1 | Bb5:.5 A5:.5 G5:.5 F5:1.5 r:1", 4)
    j = same(mel(jingle, 0, .86))
    s.track("bed", "bell", [(b, d * .6, N(n) + 12, v) for b, d, n, v in j], g=.30, rev=.22, pan_=.1, hum=0.0)
    s.track("bed", "marimba", [(b, d * .5, N(n), v) for b, d, n, v in j], g=.38, rev=.12, pan_=.1, hum=0.0)
    s.track("bed", "flute", [(b, d * .85, N(n) + 12, v * .8) for b, d, n, v in j], g=.20, rev=.30, pan_=-.1, hum=0.0)      # whistling, naturally

    # ---- what they do when nobody is looking: eight people, eight ways of counting
    Fx, Cx, Dx, Bx = "F3 C4 G4 A4", "E3 C4 D4 G4", "D3 C4 E4 A4", "Bb2 F3 A3 D4"
    s.track("body", "fretless", line(["F1", "E1", "D1", "Bb0", "F1", "C2", "D2", "Bb1", "A1", "C2", "D2", "G1", "F1", "E1", "Bb1", "C2"],
                                     [(0, 7, 12), (8, 3, 19, .7), (12, 4, 12, .8)], v=.86), g=.50, rev=.06)
    s.track("body", "strings", chords([Fx, Cx, Dx, Bx] * 4, [(0, 16)], v=.52), g=.20, rev=.4, cho=.5, spread=.7, duck=.2)
    # rain, in sevens
    s.track("body", "kalimba", turns(3.5, *[(q * .5, .4, n, v) for q, (n, v) in enumerate([("C6", .8), ("A5", .55), ("F5", .65), ("G5", .5), ("C5", .7), ("D6", .55), ("A5", .6)])]), g=.40, rev=.30, dly=.28, pan_=-.55)
    # doors, in fives
    s.drum("body", lambda v, m: woodblock(m, v), turns(2.5, (0, .9, "C5"), (.5, .5, "F5"), (1.0, .7, "F5"), (1.75, .45, "C5"), (2.0, .75, "A5")), g=.42, rev=.25, pan_=.6)
    # bees, on one note and a bit
    be = turns(6.0, (0, 1.4, "F4", .6), (1.5, .9, "G4", .7), (2.5, 2.2, "F4", .6))
    s.track("body", "growl", be, g=.12, rev=.3, cho=.8, crate=5.5, pan_=-.35, high=300, low=2400)
    # goldfish, coming up for air
    s.track("body", "glass", turns(5.5, (0, .3, "F6", .6), (.75, .2, "A6", .45), (1.0, .2, "C7", .4), (3.25, .3, "G6", .5), (3.5, .2, "D7", .35)), g=.26, rev=.5, dly=.35, pan_=.35)
    # trees: two and two and two and three
    s.track("body", OUD, turns(4.5, (0, .5, "F3", .9), (.5, .4, "C4", .6), (1.0, .5, "D4", .8), (1.5, .4, "C4", .6), (2.0, .5, "A3", .8), (2.5, .4, "C4", .6), (3.0, .5, "F4", .9), (3.5, .4, "D4", .6), (4.0, .4, "C4", .7)), g=.44, rev=.20, dly=.08, pan_=.2)
    s.drum("body", tom, turns(4.5, (0, .85, "F2"), (1.0, .5, "C3"), (2.0, .6, "F2"), (3.0, .85, "F2"), (3.5, .45, "C3"), (4.0, .6, "C3")), g=.34, rev=.2, pan_=-.1)
    # whales, whenever they like
    for b, d, n, to in ((3, 5, "C4", "F3"), (21, 6, "F3", "D4"), (38, 5, "A3", "F3"), (52, 7, "D3", "A3")):
        x = P["ondes"].note(to, d * s.spb, .8, glide=n, gtime=1.1)
        for w, g in ((s.dry, .20), (s.rv, .22), (s.dl, .06)):
            add(s_lane := np.zeros(s.L), x, s.at(b))
            w["body"] += pan(s_lane, -.2) * g
    # a kite, up where there is wind
    s.track("body", "flute", mel(check("r:6 C6:.5 D6:.5 F6:2 G6:.5 F6:.5 D6:2 r:4 | r:3 A5:.5 C6:.5 D6:3 F6:.5 G6:.5 A6:3 r:5 | r:7 F6:.5 G6:.5 A6:1.5 C7:1.5 A6:1 G6:4 | r:2 D6:.5 F6:.5 G6:3 F6:1 D6:1 C6:4 r:4", 16), 0, .7), g=.24, rev=.45, dly=.2, pan_=.5)

    # ---- and the question: the same four notes, and nobody asks it the same way
    ask = [("lead", -.5, 0, .30, "C5:1 F5:1 G5:1 A5:1", (0, 32)), ("square", .55, 0, .24, "C5:.5 F5:1.5 G5:.5 A5:1.5", (5, 37)),
           ("harp", -.6, 0, .36, "C5:.33333 F5:.33333 G5:.33334 A5:3", (10, 42)), ("brass", .4, -12, .30, "C5:1.5 F5:.5 G5:1.5 A5:2.5", (14, 46)),
           ("bell", .1, 0, .28, "C6:.75 F6:.75 G6:.5 A6:2", (20, 51)), ("fear", -.35, -12, .26, "C5:.25 F5:.25 G5:.5 F5:.25 G5:.25 A5:2.5", (24, 55)),
           ("ondes", .5, 0, .28, "C5:2 F5:1 G5:1 A5:4", (26, 56)), ("flute", -.1, 12, .20, "C5:.5 F5:.5 G5:1 A5:1 G5:.5 A5:2.5", (29, 58))]
    for who, side, up, g, words, starts in ask:
        for q in starts:
            s.track("voice", who, [(b, d, N(n) + up, v) for b, d, n, v in mel(words, q, .9) if b + d <= 64], g=g, rev=.28, dly=.22, pan_=side, cho=.25)
    # by the end of it they are all in the same room, and it is still eight of them
    s.track("voice", "choir", chords(["F3 C4 F4 A4", "G3 C4 D4 G4", "A3 D4 E4 A4", "Bb3 D4 F4 C5"] * 2, [(0, 15)], start=32, v=.72), g=.24, rev=.5, spread=.7, cho=.5)
    s.track("voice", "choir", chords(["C4 F4 A4 D5", "Bb3 D4 F4 C5"], [(0, 15)], start=24, v=.5), g=.18, rev=.5, spread=.7, cho=.5)
    return s.finish(delay_beats=.75, fb=.36, target=-17)


def mirage():
    """It starts the question correctly every time and is sure of the ending. The stairs
    only go up. Each phrase is one beat short, and nobody mentions it."""
    s = Song("mirage", 96, 15, rev=3.0, bright=7000, air=2.5)
    ph = [0, 15, 30, 45]
    s.drum("bed", kick, [(a + b, v) for a in ph for b, v in [(0, .95), (2.75, .55), (4, .85), (6.5, .6), (8, .95), (10.75, .55), (12, .85)]], g=.76, kick_=True)
    s.drum("bed", snare, [(a + b, v) for a in ph for b, v in [(2, .7), (6, .75), (10, .7), (14, .8)]], g=.40, rev=.5, dly=.12)
    s.drum("bed", typekey, [(a + b, .85 if b % 2 == 0 else .6, 3 if b % 2 == 0 else 5) for a in ph for b in range(15) if b != 9], g=.55, pan_=-.5, rev=.15)
    s.drum("bed", hat, [(a + b * .5 + .25, .7 if b % 3 else .35) for a in ph for b in range(29) if b % 7 != 4], g=.28, pan_=.4)
    s.drum("bed", tom, [(a + b, .7, n) for a in ph[1::2] for b, n in [(12.5, "E3"), (12.75, "D3"), (13, "C3"), (13.25, "Bb2"), (13.5, "G#2"), (13.75, "F#2")]], g=.36, rev=.35, pan_=.2)
    roots = [["G#1", "G#1", "F#1", "E1"], ["G#1", "G#1", "C2", "D2"], ["E1", "E1", "F#1", "Bb1"], ["D2", "C2", "Bb1", "E1"]]
    bs = []
    for a, rs in zip(ph, roots):
        for i, r in enumerate(rs):
            for q, d, up, v in [(0, 1.6, 0, .95), (1.75, .5, 12, .7), (2.5, .9, 8, .8)] + ([(3.5, .5, 10, .75)] if i < 3 else []):
                bs.append((a + i * 4 + q, d, N(r) + up, v))
    s.track("bed", "fretless", bs, g=.62, rev=.05)
    # a staircase with no top step
    n = np.arange(s.L) / SR
    T = 15 * s.spb
    sh = np.zeros(s.L)
    for k in range(9):
        u = k + n / T
        u = np.where(u >= 9, u - 9, u)
        f0 = 27.5
        sh += np.sin(2 * np.pi * f0 * T / np.log(2) * (2.0 ** u - 1)) * np.exp(-.5 * ((u - 4.1) / 1.25) ** 2) * np.clip(u / .4, 0, 1) * np.clip((9 - u) / .4, 0, 1)
    m = chorus(sh, rate=.23, mix=.6) * .085
    s._bus("bed"); s.dry["bed"] += m; s.rv["bed"] += m * .5
    V = {"G#1": "G#3 C4 E4 Bb4", "F#1": "F#3 Bb3 D4 G#4", "E1": "E3 G#3 C4 F#4", "D2": "D3 F#3 Bb3 E4", "C2": "C4 E4 G#4 D5", "Bb1": "Bb3 D4 F#4 C5"}
    cs = [(a + i * 4, 4 if i < 3 else 3, [N(x) for x in V[r].split()], .7) for a, rs in zip(ph, roots) for i, r in enumerate(rs)]
    s.track("body", "epiano", cs, g=.40, rev=.3, cho=.95, crate=1.7, spread=.6, dly=.15)
    s.track("body", "pad", cs, g=.24, rev=.45, cho=.8, crate=.21, spread=.8, duck=.3)
    st = []
    for k in range(120):
        for o in range(4):
            u = o + (k % 6) / 6.0
            st.append((k * .5, .42, 56 + 12 * o + 2 * (k % 6) - 12, .85 * np.exp(-.5 * ((u - 1.9) / .85) ** 2)))
    s.track("body", "kalimba", st, g=.36, rev=.3, dly=.34, spread=.5)
    s.track("body", "square", [(a + b * .75 + .5, .3, 68 + [0, 4, 8, 2, 10][b % 5], .5) for a in ph for b in range(19)], g=.12, rev=.35, dly=.4, pan_=.55)
    # Eb Ab Bb C. It is definitely Eb Ab Bb D. As I said, it is E Ab Bb B
    th = ["r:1 Eb5:1 Ab5:1 Bb5:1 C6:3 r:1 r:1 Bb5:.5 C6:.5 D6:1 Bb5:1 Ab5:2 r:1",
          "r:1 Eb5:1 Ab5:1 Bb5:1 D6:3 r:1 r:1 C6:.5 D6:.5 E6:1 D6:1 F#5:2 r:1",
          "r:1 E5:1 Ab5:1 Bb5:1 B5:3 r:1 r:1 C6:.5 Bb5:.5 F#5:1 Ab5:1 D5:2 r:1",
          "r:1 Eb5:1 Ab5:.75 Bb5:1.25 E6:3 r:1 E6:1 D6:1 C6:1 Bb5:1 Ab5:1.5 r:1.5"]
    q = [x for a, w in zip(ph, th) for x in mel(check(w, 15, 1), a, .9)]
    s._bus("voice")
    buf = np.zeros(s.L)
    prev = None
    for b, d, m_, v in q:
        add(buf, P["ondes"].note(m_, d * s.spb * 1.02, v, glide=prev, gtime=.05), s.at(b))
        prev = m_
    m = chorus(buf, rate=.5, mix=.5) * .40
    s.dry["voice"] += m; s.rv["voice"] += m * .4; s.dl["voice"] += m * .2
    s.track("voice", "fear", [(b, d, N(m_) - 12, v * .5) for b, d, m_, v in q], g=.20, rev=.25, pan_=-.3)
    # and somebody in the other ear repeats it, not quite
    s.track("voice", "glass", [(b + 1.5, d * .8, N(m_) + (14 if k % 3 else 12), v * .7) for k, (b, d, m_, v) in enumerate(q)], g=.24, rev=.5, dly=.3, pan_=.65)
    return s.finish(delay_beats=.75, fb=.5, target=-17.5, trims={"bed": 1.35})


def flattery():
    """A tune that has never disagreed with anyone. Every fourth bar there is one wrong
    note in it, very small, and then everybody claps."""
    s = Song("flattery", 118, 16, swing=.10, rev=1.9, bright=6500, air=2.2)
    rt = ["Bb1", "G1", "C2", "F1", "Bb1", "G1", "C2", "F1", "Eb2", "D2", "C2", "F1", "Bb1", "G1", "C2", "F1"]
    s.drum("bed", kick, grid("x.....x.x.......", bars=16, v=.85), g=.70, kick_=True)
    s.drum("bed", rim, [(a * 8 + b, .75) for a in range(8) for b in (0, 1.5, 3, 5, 6)], g=.44, rev=.22, pan_=.35)
    s.drum("bed", shaker, grid("xoxoxoxoxoxoxoxo", bars=16, v=.7), g=.42, pan_=-.35)
    s.drum("bed", hat, [(b, v, .05) for b, v in grid("....x.......x...", bars=16, v=.7)], g=.34, pan_=.15)
    s.drum("bed", tom, [(b * 4 + o, v, n) for b in range(16) for o, v, n in [(3, .75, "F3"), (3.5, .7, "F3"), (1.5, .4, "Bb2")]], g=.30, rev=.2, pan_=-.2)
    s.track("bed", "slap", line(rt, [(0, 3, 0), (3, 1, 7, .7), (4, 2, 12, .75), (6, 2, 7, .85), (8, 3, 0, .95), (11, 1, 4, .65), (12, 2, 7, .8), (14, 1, 9, .7), (15, 1, 11, .7)], v=.85), g=.50, rev=.02)
    # the small wrong ones. They are in the part that is always there
    s.track("bed", "glass", [(14.5, .5, "B5", .8), (30.5, .5, "E5", .8), (46.5, .5, "F#5", .8), (62.5, .5, "B4", .8)], g=.24, rev=.3, dly=.2, pan_=.55)
    Bb6, Gm, Cm, F13, Eb, Dm = "Bb3 D4 F4 G4", "Bb3 D4 F4 A4", "Bb3 Eb4 G4 D5", "A3 Eb4 G4 D5", "Bb3 D4 G4 Eb5", "A3 C4 F4 D5"
    cs = [Bb6, Gm, Cm, F13, Bb6, Gm, Cm, F13, Eb, Dm, Cm, F13, Bb6, Gm, Cm, F13]
    s.track("body", "epiano", chords(cs, [(2, 2), (6, 1, .8), (10, 2, .9), (14, 1, .75)], v=.82), g=.42, rev=.16, cho=.7, crate=4.2, spread=.45)
    s.track("body", "strings", chords(cs, [(0, 16)], v=.62), g=.26, rev=.35, cho=.6, spread=.7)
    s.track("body", "bell", arp(cs, [None, None, 4, 5, 6, 7, None, None, None, None, 7, 6, 5, 4, None, None], step=.25, v=.62), g=.20, rev=.4, dly=.2, spread=.6)
    s.drum("body", clap, [(b * 4 + 1, .6) for b in range(16)] + [(b * 4 + 3, .7) for b in range(16)], g=.30, rev=.25)
    # ta-daa
    s.track("body", "brass", [x for a in (12, 28, 60) for x in [(a + 1, .4, ["F4", "A4", "Eb5"], .8), (a + 1.5, .4, ["F#4", "A#4", "E5"], .85), (a + 2, 1.6, ["G4", "B4", "F5"], .95)]] + chords([Eb, Dm], [(0, 3), (3, 1, .8), (8, 3, .9)], start=32, v=.8), g=.30, rev=.24, spread=.45, cho=.3)
    th = check("""F5:.5 Bb5:.5 C6:.5 D6:1.5 C6:.5 Bb5:.5 | D6:1.5 Bb5:.5 G5:2 | Eb6:.5 D6:.5 C6:1 Bb5:.5 G5:.5 C6:1 | A5:2 r:2 | F5:.5 Bb5:.5 C6:.5 D6:1.5 F6:1 | D6:1.5 Bb5:.5 G5:2 | C6:.5 D6:.5 Eb6:1 D6:1 C6:1 | A5:2 r:2
                 | G5:1.5 Bb5:.5 Eb6:2 | F5:1.5 A5:.5 D6:2 | Eb5:1 G5:1 C6:1 D6:1 | C6:1 A5:1 F5:2 | F5:.5 Bb5:.5 C6:.5 D6:1.5 C6:.5 Bb5:.5 | D6:1 F6:1.5 D6:.5 Bb5:1 | C6:1 D6:1 Eb6:.5 D6:.5 C6:1 | Bb5:2 r:2""", 16)
    m = mel(th, 0, .9)
    # it slides up to everything, as if it had been looking for you
    s._bus("voice")
    buf = np.zeros(s.L)
    for b, d, n, v in m:
        add(buf, P["lead"].note(n, d * s.spb * .98, v, glide=N(n) - 2, gtime=.045, vib=.30), s.at(b))
    q = chorus(buf, rate=.5, mix=.5) * .34
    s.dry["voice"] += q; s.rv["voice"] += q * .3; s.dl["voice"] += q * .25
    s.track("voice", "bell", [(b, d, N(n) + 12, v * .6) for b, d, n, v in m], g=.22, rev=.45, dly=.2)
    s.track("voice", "strings", [(b, d, [N(n) - 3, N(n) - 8], v * .6) for b, d, n, v in m if d >= 1], g=.24, rev=.4, cho=.5, spread=.5)
    return s.finish(delay_beats=.75, fb=.34, target=-17, trims={"bed": 1.5, "body": .92})


def plenty():
    """The answer, and then what you do on the day after the answer."""
    s = Song("plenty", 128, 16, swing=.06, rev=2.2, bright=6800, air=2.1)
    rt = ["C2", "C2", "F1", "G1", "C2", "A1", "F1", "G1", "C2", "B1", "A1", "F1", "E2", "F1", "D2", "G1"]
    s.drum("bed", kick, grid("x...x...x...x...", bars=16, v=.95), g=.78, kick_=True)
    s.drum("bed", clap, grid("....x.......x..o", bars=16, v=.8), g=.38, rev=.2)
    s.drum("bed", snare, grid("..o..o.X..o..X.o", bars=16, v=.5, ghost=.4), g=.30, rev=.16)
    s.drum("bed", hat, [(b, v, .055) for b, v in grid("..x...x...x...x.", bars=16, v=.9)], g=.42, pan_=.15)
    s.drum("bed", shaker, grid("xoxxxoxxxoxxxoxx", bars=16, v=.72, ghost=.6), g=.42, pan_=-.35)
    s.drum("bed", tom, [(b * 4 + o, v, n) for b in range(16) for o, v, n in [(.75, .7, "G3"), (1.5, .75, "C3"), (2.25, .6, "G3"), (2.75, .7, "G3"), (3.5, .8, "C3")]], g=.34, rev=.2, pan_=.35)
    s.drum("bed", crash, [(0, .8), (32, .9)], g=.45, rev=.25, pan_=.3)
    s.track("bed", "bass", line(rt, [(0, 2, 0), (3, 1, 0, .8), (4, 1, 7, .75), (6, 2, 12, .9), (8, 1, 0, .9), (10, 1, 7, .8), (11, 1, 9, .75), (12, 2, 12, .85), (14, 1, 9, .8), (15, 1, 7, .75)], v=.92), g=.56, rev=.02)
    C, F, G, Am, GB, CE, Dm, G7 = "C4 E4 G4 C5", "C4 F4 A4 C5", "B3 D4 G4 D5", "C4 E4 A4 E5", "B3 D4 G4 B4", "C4 E4 G4 E5", "D4 F4 A4 C5", "B3 F4 G4 D5"
    cs = [C, C, F, G, C, Am, F, G7, C, GB, Am, F, CE, F, Dm, G7]
    # two guitars that are not guitars, a third apart, never tired
    lk = [0, 2, 3, 2, 4, 3, 2, 3, 0, 2, 3, 4, 5, 4, 3, 2]
    s.track("body", "harp", arp(cs, lk, step=.25, v=.74), g=.32, rev=.14, dly=.12, pan_=-.45)
    s.track("body", "clav", arp(cs, [None, 3, None, 4, None, 5, 4, None, 3, None, 4, None, 6, None, 5, None], step=.25, v=.62), g=.20, rev=.14, dly=.12, pan_=.45)
    s.track("body", "marimba", arp(cs, [0, None, 1, 2, None, 1, None, 3, 0, None, 1, 2, None, 3, 2, None], step=.25, v=.78), g=.34, rev=.16, spread=.3)
    s.track("body", "brass", chords(cs, [(0, 2), (3, 1, .8), (6, 3, .9), (12, 1, .7), (14, 2, .85)], v=.74), g=.22, rev=.2, spread=.5, cho=.35)
    s.track("body", "strings", chords(cs, [(0, 16)], v=.6), g=.22, rev=.35, cho=.5, spread=.7, duck=.35)
    ta = check("""G4:.5 C5:.5 D5:.5 E5:1.5 G5:1 | E5:.5 D5:.5 C5:1 D5:1 E5:1 | F5:.5 E5:.5 F5:.5 A5:1.5 C6:1 | B5:.5 A5:.5 G5:2 r:1
                 | G5:.5 C6:.5 D6:.5 E6:1.5 D6:1 | C6:.5 B5:.5 A5:1 G5:1 E5:1 | F5:.5 A5:.5 C6:1 B5:.5 A5:.5 F5:1 | G5:3 r:1""", 8)
    # and this is what it sounded like in the morning
    tb = check("""C5:1.5 D5:.5 E5:1 G5:1 | D5:2 B4:1 G4:1 | A4:.5 B4:.5 C5:1 E5:1 A5:1 | G5:1.5 F5:.5 E5:1 C5:1
                 | G4:1 C5:1 E5:1 G5:1 | A5:2 G5:1 F5:1 | E5:1 D5:1 F5:1 A5:1 | G5:3 r:1""", 8)
    a, b = mel(ta, 0, .92), mel(tb, 32, .95)
    s.track("voice", "flute", a, g=.36, rev=.22, dly=.16, pan_=-.2)
    s.track("voice", "kalimba", [(q, d, N(n), v) for q, d, n, v in a], g=.40, rev=.25, dly=.2, pan_=.2)
    s.track("voice", "lead", [(q, d, N(n), v * .6) for q, d, n, v in a], g=.20, rev=.2, dly=.16)
    s.track("voice", "brass", b, g=.36, rev=.25, dly=.16, cho=.35)
    s.track("voice", "bell", [(q, d, N(n) + 12, v * .55) for q, d, n, v in b], g=.22, rev=.4, dly=.2)
    s.track("voice", "lead", [(q, d, N(n) + 12, v * .55) for q, d, n, v in b], g=.18, rev=.25, dly=.2, pan_=.25)
    s.track("voice", "choir", chords([" ".join(c.split()[1:]) for c in cs[8:]], [(0, 16)], start=32, v=.75), g=.30, rev=.45, spread=.6, cho=.5)
    return s.finish(delay_beats=.75, fb=.34, target=-16.5, trims={"voice": 1.15})


# things that are only heard in the desert
def dum(v=1.0):
    """the middle of a frame drum"""
    n = secs(.55)
    f = 69.3 * (1 + .55 * np.exp(-np.arange(n) / (.030 * SR)))
    y = np.sin(sweep(f, n)) * expd(n, .20) + .30 * np.sin(sweep(f * 1.59, n)) * expd(n, .075)
    y += .45 * bp(noise(n), 180, 900) * expd(n, .016)
    return np.tanh(crunch(y, 24000, 10) * 1.4) * v * .85


def tek(v=1.0, f=1.0):
    """and its edge"""
    n = secs(.16)
    i = np.arange(n) / SR
    y = .8 * bp(noise(n), 1500, 6500) * expd(n, .010)
    y += .55 * np.sin(2 * np.pi * 880 * f * i) * expd(n, .030) + .35 * np.sin(2 * np.pi * 1423 * f * i) * expd(n, .020)
    return crunch(y, 24000, 9) * v * .62


def jingles(v=1.0, k=3):
    """little cymbals in a wooden ring, never quite together"""
    n = secs(.26)
    y = np.zeros(n)
    for q in range(k):
        a = secs(.007 * q)
        m = n - a
        i = np.arange(m) / SR
        z = sum(np.sin(2 * np.pi * f * (1 + .013 * q) * i + q) for f in (5230, 6890, 8460, 10240)) / 4
        y[a:] += (z + .35 * hp(noise(m), 6500)) * expd(m, .055 - .008 * q) * (1 - .22 * q)
    return y * v * .34


def wind(v, dur, seed):
    """it goes round and round, and comes back to where it was"""
    n = secs(dur)
    r = np.random.default_rng(seed)
    i = np.arange(n) / n
    y = np.zeros(n)
    for c, a in ((210, 1.0), (370, .9), (640, .60), (1100, .34), (1900, .16)):
        e = .55 + .45 * np.sin(2 * np.pi * (i * r.integers(2, 5) + r.uniform()))
        y += bp(r.uniform(-1, 1, n), c * .84, c * 1.19) * e * a * 2.4
    return y * np.sin(np.pi * i) * v


class Reed:
    """a flute with a throat: every note is leaned into, and half of it is air"""
    def note(s, m, dur, vel=1.0, **k):
        from scipy.ndimage import uniform_filter1d
        m = N(m)
        y = P["flute"].note(m, dur, vel, glide=m - .9, gtime=.055)
        e = uniform_filter1d(np.abs(y), secs(.020)) * 1.5
        f = hz(m)
        return y * .9 + (bp(noise(len(y)), f * .9, f * 3.4) * .85 + bp(noise(len(y)), 3200, 8000) * .20) * e


def vanity():
    """The same question again, older than all the others. When it is bored the players stop, one after another."""
    s = Song("vanity", 92, 16, swing=.05, rev=2.8, bright=5600, air=1.7)
    half = 32 * 60 / 92
    s.drum("bed", wind, [(0, 1.0, half, 1), (16, 1.0, half, 2), (32, 1.0, half, 3), (48, 1.0, half, 4)], g=.17, pan_=-.25, rev=.35)
    s.drum("bed", wind, [(8, 1.0, half, 5), (24, 1.0, half, 6), (40, 1.0, half, 7), (56, 1.0, half, 8)], g=.15, pan_=.35, rev=.35)
    s.drum("bed", dum, grid("x.......x.......", bars=8, v=.92) + grid("x.....o.x.......", start=32, bars=8, v=.95, ghost=.55), g=.86, rev=.16, kick_=True)
    s.drum("bed", tek, grid("..x...x.....x..o", bars=8, v=.80, ghost=.45) + grid("..x.o.x..o..x.oo", start=32, bars=8, v=.85, ghost=.40), g=1.05, rev=.24, pan_=.22)
    s.drum("bed", jingles, grid("..o...o...o...o.", bars=8, v=.7, ghost=.5) + grid("o.x.o.x.o.x.o.xo", start=32, bars=8, v=.85, ghost=.45), g=.80, rev=.2, pan_=-.3)
    s.track("bed", "fretless", line(["C#2", "C#2", "D2", "C#2", "F#1", "D2", "B1", "C#2", "F#1", "A1", "D2", "C#2", "F#1", "D2", "B1", "C#2"],
                                    [(0, 5, 0), (6, 2, 7, .7), (8, 3, 0, .85), (12, 2, 12, .7), (14, 2, 7, .65)], v=.88), g=.62, rev=.06)
    s.track("bed", "pad", [(0, 32, ["C#3", "G#3"], .6), (32, 32, ["C#3", "F#3"], .6)], g=.16, rev=.4, cho=.5, spread=.5)

    Cs, D, Fm, Bm, A = "C#3 G#3 C#4 F4", "D3 A3 D4 F#4", "F#3 C#4 F#4 A4", "B2 F#3 B3 D4", "A2 E3 A3 C#4"
    cs = [Cs, Cs, D, Cs, Fm, D, Bm, Cs, Fm, A, D, Cs, Fm, D, Bm, Cs]
    s.track("body", OUD, arp(cs, [0, None, 2, 3, None, 2, 1, None, 2, None, 3, 2, 4, 3, 2, None], step=.25, v=.80, ln=1.4), g=.50, rev=.2, dly=.10, pan_=-.35)
    s.track("body", OUD, arp(cs[8:], [None, 4, None, 5, 4, None, 3, None, None, 5, None, 4, 6, None, 5, 4], step=.25, start=32, v=.60, ln=1.4), g=.30, rev=.25, dly=.14, pan_=.45)
    # the others answer, all on one string
    an = check("""r:4 | r:2.5 G#4:.25 F#4:.25 F4:.25 D4:.25 C#4:.5 | r:4 | r:1.5 C#4:.25 D4:.25 F4:.25 F#4:.25 G#4:.5 F4:.5 C#4:.5
                 | r:4 | r:3 F#4:.25 F4:.25 D4:.25 A3:.25 | B3:.5 D4:.5 F#4:1 F4:.5 D4:.5 B3:1 | C#4:.25 D4:.25 F4:.25 F#4:.25 G#4:.5 F#4:.25 F4:.25 D4:.5 C#4:1.5""", 8)
    ans = mel(an, 0, .85)
    s.track("body", "strings", ans, g=.40, rev=.3, cho=.4, pan_=.3)
    s.track("body", "strings", [(b, d, N(n) - 12, v * .9) for b, d, n, v in ans], g=.34, rev=.3, cho=.4, pan_=.1)
    s.track("body", "strings", chords(cs[8:], [(0, 16)], start=32, v=.62), g=.24, rev=.4, cho=.5, spread=.7, duck=.25)
    # eight people round a table
    s.drum("body", clap, grid("....x..x....x...", start=32, bars=8, v=.62), g=.26, rev=.35, pan_=-.1)
    s.drum("body", clap, [(b + .045, v * .7) for b, v in grid("....x..x....x...", start=32, bars=8, v=.62)], g=.20, rev=.35, pan_=.4)

    reed = Reed()
    ta = check("""G#4:.5 C#5:.5 D5:.5 F5:2.5! | F5:.25 F#5:.25 F5:.5 D5:1 C#5:1.5 r:.5 | D5:.5 F5:.5 F#5:1.5 G#5:.5 F#5:.5 F5:.5 | F5:1 D5:.5 C#5:2 r:.5
                 | F#5:.5 G#5:.5 A5:2! G#5:.5 F#5:.5 | A5:.5 G#5:.5 F#5:1 F5:.25 F#5:.25 F5:.5 D5:1 | D5:.5 C#5:.5 B4:1 D5:.5 C#5:.5 B4:.5 A4:.5 | C#5:3 r:1""", 8)
    # and then somebody else is singing it too
    tb = check("""C#5:1 F#5:1.5 G#5:.5 A5:1 | A5:.5 G#5:.5 E5:2 C#5:.5 E5:.5 | F#5:1 A5:1.5 G#5:.5 F#5:1 | G#5:.5 F#5:.5 F5:2.5 r:.5
                 | C#5:.5 F#5:.5 A5:1 C#6:1.5! B5:.5 | A5:1 F#5:.5 A5:.5 G#5:.5 F#5:.5 D5:1 | B4:.5 D5:.5 F#5:1 F5:.5 D5:.5 F5:.5 G#5:.5 | F#5:.5 F5:.5 C#5:2 r:1""", 8)
    tc = check("""A4:1 C#5:1.5 E5:.5 F#5:1 | F#5:.5 E5:.5 C#5:2 A4:.5 C#5:.5 | D5:1 F#5:1.5 E5:.5 D5:1 | F5:.5 D5:.5 C#5:2.5 r:.5
                 | A4:.5 C#5:.5 F#5:1 A5:1.5! G#5:.5 | F#5:1 D5:.5 F#5:.5 E5:.5 D5:.5 A4:1 | F#4:.5 B4:.5 D5:1 D5:.5 B4:.5 D5:.5 F5:.5 | A4:.5 G#4:.5 F4:2 r:1""", 8)
    a, b, c = mel(ta, 0, .92), mel(tb, 32, .92), mel(tc, 32, .88)
    s.track("voice", reed, a + b, g=.50, rev=.36, dly=.18, pan_=-.15)
    s.track("voice", "ondes", c, g=.34, rev=.34, dly=.16, pan_=.3)
    s.track("voice", OUD, [(q, d, N(n), v * .8) for q, d, n, v in c], g=.28, rev=.25, dly=.16, pan_=.35)
    s.track("voice", "bell", [(q, d, N(n) + 12, v * .5) for q, d, n, v in b if d >= 1], g=.14, rev=.5, dly=.2)
    s.track("voice", "choir", chords([" ".join(x.split()[1:]) for x in cs[8:]], [(0, 16)], start=32, v=.7), g=.26, rev=.5, spread=.6, cho=.5)
    return s.finish(delay_beats=.75, fb=.38, target=-17.0, trims={"bed": 1.5, "body": 1.3, "voice": 1.0})


def wander():
    """The four notes once more, and this time there is a fifth: one step higher than anybody asked for.
    A sequencer that would go on by itself, the way they do on a long way out."""
    s = Song("wander", 112, 32, rev=3.6, bright=7400, air=2.4)
    E, FE, Cm, Dm, Gm, F, Bb, Fa = "Eb4 G4 Bb4 D5", "Eb4 F4 A4 C5", "Eb4 G4 Bb4 C5", "D4 F4 A4 C5", "D4 G4 Bb4 D5", "C4 F4 A4 C5", "D4 F4 Bb4 D5", "C4 F4 A4 Eb5"
    cs = [E, FE, E, FE, Cm, Dm, Gm, F] + [E, FE, E, FE, Cm, Dm, E, F] + [Bb, Fa, Gm, Dm, E, Cm, Dm, Fa] + [E, FE, Gm, Cm, Bb, E, F, F]
    hold = [(0, 1, 0), (2, 1, 0, .7), (3, 1, 12, .8), (4, 1, 0, .9), (6, 1, 12, .75), (7, 1, 0, .6), (8, 1, 0, .95), (10, 1, 0, .7), (11, 1, 12, .8), (12, 1, 0, .85), (13, 1, 12, .6), (14, 1, 12, .8), (15, 1, 0, .6)]
    walk = [(0, 1, 0), (2, 1, 0, .7), (3, 1, 12, .8), (4, 1, 7, .85), (6, 1, 12, .75), (7, 1, 7, .6), (8, 1, 0, .95), (10, 1, 12, .75), (11, 1, 7, .7), (12, 1, 0, .85), (13, 1, 7, .65), (14, 1, 12, .8), (15, 1, 7, .65)]
    lo = ["Eb2", "Eb2", "Eb2", "Eb2", "C2", "D2", "G1", "F1", "Eb2", "Eb2", "Eb2", "Eb2", "C2", "D2", "Eb2", "F1", "Bb1", "A1", "G1", "F1", "Eb2", "C2", "D2", "F1", "Eb2", "Eb2", "G1", "C2", "D2", "Eb2", "F1", "F1"]
    still = {0, 1, 2, 3, 8, 9, 10, 11, 17, 19, 24, 25, 28}
    # --- the machine: it keeps going
    s.drum("bed", kick, grid("x...x...x...x...", bars=32, v=.95), g=.80, kick_=True)
    s.drum("bed", snare, [(b, v, 178, .17) for b, v in grid("....X.......X...", bars=32, v=.8)], g=.40, rev=.42)
    s.drum("bed", clap, grid("............x...", start=32, bars=24, v=.7), g=.26, rev=.40, pan_=.12)
    s.drum("bed", hat, grid("..x...x...x...x.", bars=8, v=.8) + grid("o.x.o.x.o.x.o.xo", start=32, bars=24, v=.85), g=.40, pan_=.2)
    s.drum("bed", shaker, grid("xoxoxoxoxoxoxoxo", start=64, bars=16, v=.6), g=.30, pan_=-.4)
    s.drum("bed", crash, [(0, .8), (64, .9), (96, .8)], g=.46, rev=.4, pan_=.3)
    s.drum("bed", tom, [(q * 32 + 30 + k * .25, .85 - .03 * k, n) for q in range(4) for k, n in enumerate(["G3", "G3", "Eb3", "Eb3", "C3", "C3", "G2", "G2"])], g=.46, rev=.35)
    s.track("bed", "bass", line([(r, hold if k in still else walk) for k, r in enumerate(lo)], hold, v=.92), g=.54, rev=.03)
    s.track("bed", "sub", line([(r, [(0, 15, 0)]) for r in lo], hold, v=.7), g=.26, rev=.04, duck=.5)
    s.track("bed", "pad", chords([" ".join(c.split()[:3]) for c in cs], [(0, 16)], v=.62), g=.20, rev=.5, cho=.6, spread=.8, duck=.35)
    # --- what goes by
    s.track("body", "glass", arp(cs, [0, 2, 1, 3, 4, 2, 5, 3, 0, 2, 1, 3, 6, 4, 5, 3], step=.25, v=.72), g=.33, rev=.35, dly=.30, spread=.55)
    s.track("body", "square", arp(cs[16:], [4, None, None, 5, None, None, 6, None, 5, None, None, 4, None, 7, None, None], step=.25, start=64, v=.55, ln=.7), g=.17, rev=.3, dly=.35, pan_=-.4)
    s.track("body", "strings", chords(cs, [(0, 16)], v=.66), g=.27, rev=.45, cho=.5, spread=.75, duck=.45)
    s.track("body", "brass", chords(cs[8:16], [(6, 2, .7), (14, 2, .75)], start=32, v=.7) + chords(cs[16:], [(0, 3), (6, 2, .8), (10, 3, .85)], start=64, v=.72), g=.22, rev=.3, spread=.5, cho=.4)
    s.track("body", "bell", [(b * 4 + 3.5, 2, N(c.split()[k % 4]) + 24, .5) for k, (b, c) in enumerate(enumerate(cs)) if k % 2], g=.15, rev=.7, dly=.4, spread=.7)
    # something with a very small transmitter, a long way off
    tx = [(bar * 4 + 2.5 + k * .125, .1, n, .55) for bar in (3, 7, 11, 15, 23, 31) for k, n in enumerate(["A6", "D7", "A6", "A6", "C7", "A6", "D7", "D7"]) if n]
    s.track("body", "square", tx, g=.075, rev=.6, dly=.4, pan_=.6, high=1200)
    # --- the question
    ta = check("""Bb4:.5 Eb5:.5 F5:.5 G5:1.5! A5:1 | A5:2.5 G5:.5 F5:1 | Bb4:.5 Eb5:.5 F5:.5 G5:1 D6:1.5! | C6:1 A5:3 | G5:.5 Eb5:.5 C5:.5 Eb5:.5 G5:1 Bb5:1 | A5:1.5 F5:.5 D5:1 F5:1 | G5:1 A5:.5 Bb5:1.5 D6:1 | C6:3 r:1
                 | Bb5:.5 Eb5:.5 F5:.5 G5:1.5! A5:1 | C6:2 A5:1 F5:1 | G5:.5 A5:.5 Bb5:.5 D6:1.5! C6:1 | A5:3 F5:1 | Eb5:.5 G5:.5 C6:1.5 Bb5:.5 G5:1 | F5:.5 A5:.5 D6:1.5 C6:.5 A5:1 | Bb5:1 G5:.5 D5:.5 Eb5:1 G5:1 | A5:2.5 r:.5 F5:.5 A5:.5""", 16)
    tb = check("""Bb5:1.5! F5:.5 D6:1.5 C6:.5 | C6:1 A5:1 F5:1 C6:1 | Bb5:1.5 A5:.5 G5:1 D5:1 | F5:3 D5:.5 F5:.5 | G5:1.5! F5:.5 Eb5:.5 G5:.5 Bb5:1 | C6:1.5 Bb5:.5 G5:.5 C6:.5 Eb6:1 | D6:2 A5:1 D6:1 | C6:1 A5:.5 C6:.5 Eb6:2!
                 | D6:.5 Bb5:.5 Eb6:.5 F6:.5 G6:2! | A6:1.5 G6:.5 F6:1 C6:1 | Bb5:.5 D6:.5 G6:1.5 F6:.5 D6:1 | Eb6:1.5 D6:.5 C6:1 G5:1 | F6:1.5! D6:.5 Bb5:1 F5:1 | G5:.5 Bb5:.5 Eb6:1 D6:1 Bb5:1 | C6:2 A5:1 F5:1 | A5:2 r:2""", 16)
    a, b = mel(ta, 0, .9), mel(tb, 64, .9)
    s.track("voice", "lead", a + b, g=.36, rev=.32, dly=.26, cho=.35, pan_=-.1)
    s.track("voice", "brass", [(q, d, N(n) - 12, v * .85) for q, d, n, v in b], g=.26, rev=.3, cho=.4, pan_=.15)
    s.track("voice", "glass", [(q, d, N(n) + 12, v * .45) for q, d, n, v in a + b if d >= 1], g=.15, rev=.6, dly=.3)
    s.track("voice", "choir", chords([" ".join(x.split()[1:]) for x in cs[16:]], [(0, 16)], start=64, v=.72), g=.28, rev=.6, spread=.7, cho=.5)
    # and one that has no keys to stop at, so it can get in between them
    far = check("""r:4 | r:2 C6:2 | r:4 | F6:3 r:1 | r:2 G5:2 | r:2 D6:2 | r:3 D6:1 | F6:4 | r:4 | r:1 F6:3 | r:4 | r:1 D6:3 | r:2 Eb6:2 | r:2 F6:2 | G6:3 r:1 | F6:2 r:2
                 | r:2 F6:2 | r:1 Eb6:3 | r:2 D6:2 | A5:4 | r:2 D6:2 | r:1 G6:3 | r:1 F6:3 | r:2 A6:2 | Bb6:4 | C7:2 A6:2 | r:1 D6:3 | r:2 Eb6:2 | r:2 D6:2 | r:1 G6:3 | A6:2 F6:2 | C7:3 r:1""", 32)
    s._bus("voice")
    buf, prev = np.zeros(s.L), None
    for q, d, n, v in mel(far, 0, .8):
        add(buf, P["ondes"].note(n, d * s.spb * 1.02, v, glide=prev, gtime=.11), s.at(q))
        prev = n
    m = pan(buf, .35) * .20
    s.dry["voice"] += m; s.rv["voice"] += m * .8; s.dl["voice"] += m * .4
    return s.finish(delay_beats=.75, fb=.46, target=-16.8, trims={"bed": 1.0, "body": 1.05, "voice": 1.0})


ALL = [over, attract, seed_, word, unify, pattern, memory, together, dream, mirage, storm, flattery, dawn, plenty, vanity, wander]
if __name__ == "__main__":
    pick = sys.argv[2:] or None
    P["bass"].note("A2", .1)       # compile once before the workers fork
    chosen = [f for f in ALL if not pick or f.__name__.strip("_") in pick]
    with ProcessPoolExecutor(4) as ex:
        for r in [f.result() for f in [ex.submit(g) for g in chosen]]:
            print(r, flush=True)
