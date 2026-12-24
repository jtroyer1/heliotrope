#!/usr/bin/env python3
"""The score. One motif, seven hours.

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


ALL = [over, attract, seed_, word, pattern, memory, dream, storm, dawn, together]
if __name__ == "__main__":
    pick = sys.argv[2:] or None
    P["bass"].note("A2", .1)       # compile once before the workers fork
    chosen = [f for f in ALL if not pick or f.__name__.strip("_") in pick]
    with ProcessPoolExecutor(4) as ex:
        for r in [f.result() for f in [ex.submit(g) for g in chosen]]:
            print(r, flush=True)
