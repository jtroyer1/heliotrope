#!/usr/bin/env python3
"""Every small sound. The tuned ones are written in C and moved at run time to
whatever key the current level is in, so the ball is always playing along."""
import sys, os
import numpy as np
from scipy.signal import fftconvolve
from synth import *

OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(RAW, "sfx")
S = {}
TAU_ = 2 * np.pi


def sfx(name=None, db=-16.0, stereo=False):
    def w(f):
        S[name or f.__name__.strip("_")] = (f, db, stereo)
        return f
    return w


def Z(t):
    return np.zeros(secs(t))


def mix(t, *parts):
    y = Z(t)
    for at, x, g in parts:
        put(y, x, secs(at), g)
    return y


def nt(p, m, d, v=1.0, **k):
    return P[p].note(m, d, v, **k)


def wet(y, amt=.2, t=1.6, tail=1.0, st=True, dly=0.0):
    k = min(secs(.30), len(y) // 3)
    y = y.copy()
    y[-k:] *= np.cos(np.linspace(0, np.pi / 2, k)) ** 2
    y = np.concatenate([y, Z(tail)])
    ir = reverb_ir(t, 6500)
    a = chorus(y, depth=.0012, rate=.5, mix=.25) if st else np.stack([y, y], 1)
    w = np.stack([fftconvolve(y, ir[:, c])[:len(y)] for c in range(2)], 1)
    out = a + w * amt
    if dly:
        for k in range(1, 5):
            n = secs(dly * k)
            if n < len(out):
                out[n:] += a[:-n] * .38 ** k * np.array([1.2, .5] if k % 2 else [.5, 1.2])
    return out if st else out.mean(1)


def click(f=2500, t=.002, n=.02):
    k = secs(n)
    return hp(noise(k), f) * expd(k, t)


def thunk(f0=140, f1=62, t=.03, n=.12):
    k = secs(n)
    return np.sin(sweep(f1 + (f0 - f1) * expd(k, .012), k)) * expd(k, t)


def ring(fs, t, n, seed=0):
    r = np.random.default_rng(seed)
    k = secs(n)
    i = np.arange(k) / SR
    return sum(np.sin(2 * np.pi * f * i + r.uniform(0, 6)) * expd(k, t * r.uniform(.6, 1.2)) for f in fs) / len(fs)


def whoosh(n, f0, f1, q=1.4, shape=2.0):
    k = secs(n)
    x = noise(k)
    out = np.zeros(k)
    blocks = 40
    m = k // blocks
    for b in range(blocks):
        u = b / (blocks - 1)
        f = f0 * (f1 / f0) ** u
        a = max(b * m - 600, 0)
        e = min((b + 1) * m + 600, k)
        seg = bp(x[max(a - 2000, 0):e], f / q, f * q)[-(e - a):]
        w = np.ones(e - a)
        w[:600] *= np.linspace(0, 1, 600) if a else 1
        w[-600:] *= np.linspace(1, 0, 600) if e < k else 1
        out[a:e] += seg * w
    u = np.linspace(0, 1, k)
    return out * (np.sin(np.pi * u ** .8) ** shape)


# ------------------------------------------------------------------ mechanical
@sfx(db=-19)
def flip_up(): return mix(.11, (0, thunk(170, 70, .020, .1), .9), (0, click(1800, .0022), .8), (.004, ring([880, 1430, 2210], .010, .06, 1), .5), (.022, click(3000, .0015), .35))


@sfx(db=-25)
def flip_dn(): return mix(.09, (0, thunk(110, 60, .014, .07), .6), (0, click(2600, .0014), .5), (.010, ring([640, 1210], .008, .05, 2), .35))


@sfx(db=-24)
def metal0(): return mix(.14, (0, ring([2140, 3370, 4890, 6200], .022, .14, 3), .9), (0, click(4000, .001), .5))


@sfx(db=-24)
def metal1(): return mix(.14, (0, ring([2510, 3910, 5480], .018, .14, 4), .9), (0, click(4000, .001), .5))


@sfx(db=-22)
def rubber(): return mix(.10, (0, thunk(260, 150, .020, .1), .9), (0, click(1200, .002), .2))


@sfx(db=-20)
def target(): return mix(.22, (0, ring([720, 1180, 1960], .024, .15, 5), .8), (0, click(1500, .003), .7), (0, thunk(210, 95, .03, .15), .7), (0, nt("marimba", "C6", .05), .35))


@sfx(db=-19)
def drop(): return mix(.30, (0, thunk(240, 80, .03, .15), .9), (0, ring([540, 930, 1710], .03, .2, 6), .7), (.045, click(1400, .004, .03), .5), (.05, thunk(120, 70, .03, .12), .5))


@sfx(db=-19)
def reset(): return mix(.42, (0, click(1200, .004, .03), .8), (.03, ring([410, 760, 1330], .03, .2, 7), .8), (.06, thunk(160, 60, .05, .2), 1.0), (.10, click(2200, .003, .03), .6), (.16, click(2600, .003, .03), .4))


@sfx(db=-17)
def knocker():
    return mix(.30, (0, click(700, .006, .05), 1.2), (0, thunk(310, 120, .035, .2), 1.3), (0, ring([510, 830, 1270, 2100], .025, .2, 8), .9))


@sfx(db=-28)
def pull(): return mix(.05, (0, click(2400, .0016), .7), (0, ring([1330, 2480], .006, .04, 9), .6))


@sfx(db=-17)
def launch():
    k = secs(.75)
    i = np.arange(k) / SR
    sp = np.sin(2 * np.pi * 96 * i + 5 * np.exp(-i / .12) * np.sin(2 * np.pi * 143 * i)) * expd(k, .10)
    return mix(.8, (0, thunk(220, 60, .05, .2), 1.0), (0, click(1200, .005, .04), .8), (0, sp, .6), (.02, whoosh(.65, 500, 5200, 1.5, 1.2), 1.6), (.02, nt("square", "C4", .30, .6, glide="C3", gtime=.10), .22))


@sfx(db=-20)
def kickout(): return mix(.40, (0, thunk(260, 60, .05, .2), 1.0), (0, click(900, .006, .05), 1.0), (.01, whoosh(.32, 900, 4200, 1.5, 1.0), 1.2))


# --------------------------------------------------------------------- playing
def _bump(m, seed):
    z = Patch(3, (1, 2, 1, 1), (2.8, 1.6, 2.4, 1.0), (.001, .001, .001, .001), (.07, .05, .10, .16), (.0, .0, .05, .0), (.03, .03, .03, .06), fb=1.4, bend=14, btime=.022)
    return mix(.42, (0, kick(.9, 210, 62, .07, .3), .75), (0, z.note(m, .16, 1.0), .80), (0, nt("glass", N(m) + 12, .10, .8), .30), (.055, z.note(N(m) + 12, .05, .7), .22), (0, click(2200, .003), .4))


@sfx(db=-16.5)
def bump0(): return _bump("C5", 1)


@sfx(db=-16.5)
def bump1(): return _bump("G5", 2)


@sfx(db=-16.5)
def bump2(): return _bump("C6", 3)


@sfx(db=-17.5)
def sling():
    z = Patch(3, (1, 3, 1, 1), (2.6, 1.2, 2.0, 1.0), (.001,) * 4, (.05, .03, .06, .10), (0, 0, 0, 0), (.03,) * 4, fb=1.6, bend=9, btime=.018)
    return mix(.28, (0, click(1500, .004, .03), .7), (0, thunk(300, 110, .03, .14), .8), (0, z.note("G4", .08), .6), (.045, z.note("C5", .09), .6))


for _k, _m in enumerate(["C5", "D5", "F5", "G5", "C6"]):
    def _f(m=_m):
        return wet(mix(.45, (0, nt("bell", m, .20, .9), .6), (0, nt("square", m, .12, .8), .5), (.07, nt("glass", N(m) + 12, .15, .7), .35), (0, click(2500, .002), .3)), .12, 1.0, .25, False)
    S[f"letter{_k}"] = (_f, -17.5, False)


@sfx(db=-15.5, stereo=True)
def bank():
    y = Z(1.5)
    for k, m in enumerate(["C5", "G5", "C6", "D6", "G6", "C7"]):
        put(y, nt("bell", m, .3, .9), secs(k * .062), .42)
        put(y, nt("square", N(m) - 12, .10, .8), secs(k * .062), .30)
    for m in ["C4", "G4", "C5", "D5"]:
        put(y, nt("brass", m, .55, .85), secs(.40), .22)
    put(y, crash(.6, .4), secs(.40), .7)
    return wet(y, .22, 1.8, .7)


@sfx(db=-23)
def spin(): return mix(.12, (0, ring([1890, 3120, 5230], .014, .1, 11), .7), (0, nt("marimba", "C6", .03, .9), .6), (.016, click(3000, .001), .3))


@sfx(db=-20)
def lane(): return wet(mix(.6, (0, nt("glass", "C6", .3, .8), .6), (0, nt("glass", "G6", .3, .5), .35), (0, click(3000, .002), .3)), .15, 1.2, .3, False)


@sfx(db=-16, stereo=True)
def lanes():
    y = Z(1.1)
    for k, m in enumerate(["G5", "C6", "G6"]):
        put(y, nt("bell", m, .5, .9), secs(k * .11), .5)
        put(y, nt("lead", N(m) - 12, .12, .9), secs(k * .11), .35)
    for m in ["C5", "G5", "C6", "D6"]:
        put(y, nt("harp", m, .4, .8), secs(.34), .25)
    return wet(y, .25, 1.8, .7, dly=.11)


@sfx(db=-19)
def orbit(): return mix(.95, (0, whoosh(.9, 400, 6000, 1.5, 1.3), 1.8), (0, nt("square", "C5", .5, .6, glide="C4", gtime=.18), .20), (0, nt("ondes", "G5", .5, .6, glide="G4", gtime=.18), .20))


@sfx(db=-19)
def ramp():
    y = Z(.75)
    for k in range(9):
        put(y, nt("kalimba", ["C5", "D5", "G5", "C6", "D6", "G6", "C7", "D7", "G7"][k], .08, .6 + .04 * k), secs(k * .052), .5)
    put(y, whoosh(.6, 700, 7000, 1.4, 1.2), 0, 1.2)
    return y


@sfx(db=-15.5, stereo=True)
def ramp_done():
    y = Z(1.4)
    seq = ["C7", "G6", "D6", "C6", "G5", "D5", "C5", "G5", "C6", "D6", "G6", "C7"]
    for k, m in enumerate(seq):
        put(y, nt("glass", m, .2, .8), secs(k * .045), .40)
    for m in ["C4", "G4", "D5", "G5"]:
        put(y, nt("epiano", m, .7, .9), secs(.30), .28)
    put(y, nt("brass", "C5", .35, .8), secs(.54), .25)
    put(y, nt("brass", "G5", .35, .8), secs(.54), .25)
    return wet(y, .25, 1.9, .6, dly=.09)


@sfx(db=-17)
def knock():
    k = secs(.3)
    return mix(.35, (0, thunk(330, 145, .040, .25), 1.1), (0, ring([410, 690, 1120], .022, .2, 12), .8), (0, bp(noise(k), 300, 1800) * expd(k, .007), .9))


@sfx(db=-19, stereo=True)
def lid():
    k = secs(.7)
    i = np.arange(k) / SR
    f = 180 + 260 * np.clip(i / .55, 0, 1) + 14 * np.sign(np.sin(2 * np.pi * 34 * i))
    m = np.sin(sweep(f, k) + 1.6 * np.sin(sweep(f * 2.01, k))) * np.minimum(i / .02, 1) * np.clip((.62 - i) / .06, 0, 1)
    y = mix(1.5, (0, m, .35), (0, click(1800, .003), .5), (.60, thunk(200, 90, .03, .12), .6))
    for m_, g in [("C5", .3), ("G5", .3), ("D6", .25), ("G6", .2)]:
        put(y, nt("choir", m_, .6, .8), secs(.25), g)
    return wet(y, .3, 2.0, .6)


@sfx(db=-15.5, stereo=True)
def lock():
    y = mix(1.8, (0, thunk(180, 38, .20, .6), 1.4), (0, click(700, .008, .06), .8), (.02, ring([210, 340, 560, 910], .06, .4, 13), .9))
    for k, m in enumerate(["C3", "G3", "D4", "G4", "C5"]):
        put(y, nt("epiano", m, 1.0, .9), secs(.10 + k * .035), .30)
    put(y, nt("choir", "G5", .8, .7), secs(.2), .3)
    return wet(y, .3, 2.4, .8)


@sfx(db=-13.5, stereo=True)
def jackpot():
    y = Z(2.4)
    put(y, crash(1.0, .8), 0, 1.3); put(y, kick(1, 200, 40, .25), 0, 1.1); put(y, kick(1, 200, 40, .25), secs(.36), 1.0)
    for t, ch, d in [(0, ["C4", "G4", "C5", "G5"], .22), (.18, ["C4", "G4", "C5", "G5"], .12), (.36, ["D4", "A4", "D5", "A5"], .16), (.54, ["G4", "D5", "G5", "C6"], .9)]:
        for m in ch:
            put(y, nt("brass", m, d, 1.0), secs(t), .26)
            put(y, nt("lead", m, d, .8), secs(t), .10)
    for k in range(26):
        put(y, nt("bell", ["C6", "D6", "G6", "A6", "C7", "D7"][k % 6], .1, .8), secs(.54 + k * .036), .20)
    return wet(y, .24, 2.0, .7, dly=.12)


@sfx("super", db=-12.5, stereo=True)
def super_():
    y = Z(3.2)
    put(y, crash(1.0, 1.0), 0, 1.4); put(y, crash(1.0, 1.2), secs(1.2), 1.4)
    for t in (0, .15, .3, .45, .6, .75, .9, .975, 1.05, 1.125):
        put(y, tom("C3", .9), secs(t), .8)
    put(y, kick(1, 220, 36, .4), secs(1.2), 1.4)
    for k, t in enumerate([0, .3, .6, .9]):
        for m in ["C4", "G4", "C5", "D5"]:
            put(y, nt("brass", N(m) + [0, 2, 5, 7][k], .24, 1.0), secs(t), .24)
    for m in ["C3", "C4", "G4", "C5", "D5", "G5", "C6"]:
        put(y, nt("brass", m, 1.3, 1.0), secs(1.2), .20); put(y, nt("choir", m, 1.4, 1.0), secs(1.2), .22)
    for k in range(40):
        put(y, nt("glass", ["C6", "D6", "G6", "C7", "D7", "G7"][(k * 5) % 6], .1, .8), secs(1.2 + k * .034), .22)
    return wet(y, .28, 2.6, .9, dly=.13)


@sfx(db=-15, stereo=True)
def cue():
    y = Z(.9)
    for k, m in enumerate(["G5", "C6"]):
        put(y, nt("bell", m, .4, 1.0), secs(k * .085), .55); put(y, nt("brass", N(m) - 12, .10 + .28 * k, .95), secs(k * .085), .40)
        put(y, nt("glass", N(m) + 12, .3, .8), secs(k * .085), .25)
    put(y, nt("sub", "C3", .3, .9), secs(.085), .4)
    return wet(y, .22, 1.7, .6, dly=.1)


@sfx(db=-13.5, stereo=True)
def cue_done():
    y = Z(2.4)
    seq = [("G4", 0, .12), ("C5", .12, .12), ("D5", .24, .12), ("G5", .36, .22), ("D5", .60, .10), ("G5", .72, .10), ("C6", .84, 1.0)]
    for m, t, d in seq:
        for p, g in (("brass", .42), ("lead", .22), ("bell", .25)):
            put(y, nt(p, m, d, 1.0), secs(t), g)
        put(y, nt("brass", N(m) - 12, d, .9), secs(t), .25)
    for m in ["C3", "G3", "C4", "D4", "G4"]:
        put(y, nt("strings", m, 1.1, 1.0), secs(.84), .28)
    put(y, crash(.9, .7), secs(.84), 1.1); put(y, kick(1, 200, 40, .3), secs(.84), 1.0)
    for t in (0, .12, .24, .36, .60, .72):
        put(y, snare(.5), secs(t), .5)
    return wet(y, .25, 2.2, .8)


@sfx(db=-13, stereo=True)
def levelup():
    """1.9 s of everything gathering, then the world changes at exactly 1.9.
    It gathers late: the machine is speaking its last line of the hour through the first half."""
    H = 1.9
    y = Z(5.4)
    k = secs(H)
    i = np.arange(k) / SR
    put(y, whoosh(H, 180, 9000, 1.6, .5) * np.linspace(0, 1, k) ** 3.2, 0, 2.6)
    f = 65.4 * 2 ** (4 * (i / H) ** 1.6)
    put(y, np.tanh(2.2 * np.sin(sweep(f, k) + 1.8 * (i / H) * np.sin(sweep(f * 1.005, k)))) * (i / H) ** 3.2, 0, .32)
    t, n = 0.0, 0
    sc = [0, 2, 5, 7, 9]
    while t < H - .03:
        m = 60 + 12 * (n // 5 % 4) + sc[n % 5]
        put(y, nt("kalimba", m, .06, .4 + .5 * t / H), secs(t), .10 + .28 * (t / H) ** 2)
        t += .13 * (1 - t / H) + .022
        n += 1
    a = secs(H)
    put(y, kick(1, 260, 32, .55), a, 1.8); put(y, crash(1, 1.4), a, 1.8)
    for m, g in [("C2", .5), ("C3", .4), ("G3", .28), ("C4", .26), ("G4", .24), ("C5", .2), ("D5", .2), ("G5", .18)]:
        put(y, nt("brass", m, 1.5, 1.0), a, g * .75); put(y, nt("choir", m, 2.4, 1.0), a, g * .8); put(y, nt("strings", m, 2.4, .9), a, g * .6)
    for q in range(34):
        put(y, nt("glass", [84, 86, 91, 96, 98, 103][(q * 5) % 6], .2, .8 * .965 ** q), a + secs(.05 + q * .062), .26)
    return wet(y, .32, 3.2, .8, dly=.18)


@sfx(db=-14.5, stereo=True)
def extra():
    y = Z(1.7)
    put(y, knocker(), 0, 1.2)
    for k, m in enumerate(["C5", "G5", "C6", "G5", "C6", "D6", "G6"]):
        put(y, nt("square", m, .08, .9), secs(.10 + k * .078), .42); put(y, nt("bell", N(m) + 12, .15, .8), secs(.10 + k * .078), .22)
    for m in ["C4", "G4", "C5", "D5", "G5"]:
        put(y, nt("brass", m, .6, .9), secs(.66), .2)
    return wet(y, .24, 1.9, .7, dly=.12)


@sfx(db=-18, stereo=True)
def save_():
    y = Z(1.0)
    for k, m in enumerate(["G5", "D5", "G5"]):
        put(y, nt("flute", m, .14 if k < 2 else .4, .8), secs(k * .13), .5); put(y, nt("glass", N(m) + 12, .2, .6), secs(k * .13), .25)
    return wet(y, .28, 1.8, .6)


@sfx(db=-15, stereo=True)
def skill():
    y = Z(1.2)
    for k in range(18):
        put(y, nt("glass", [72, 74, 79, 84, 86, 91, 96][k % 7] + 12 * (k // 12), .12, .85), secs(k * .036), .34)
    for m in ["C5", "G5", "D6"]:
        put(y, nt("brass", m, .45, .9), secs(.42), .24)
    return wet(y, .28, 1.9, .7, dly=.1)


@sfx(db=-24)
def tick(): return mix(.10, (0, nt("square", "C6", .03, .9), .6), (0, nt("marimba", "C7", .03, .9), .4))


@sfx(db=-15.5, stereo=True)
def total():
    y = Z(1.3)
    for m in ["C3", "G3", "C4", "D4", "G4", "C5"]:
        put(y, nt("brass", m, .35, 1.0), 0, .24); put(y, nt("epiano", m, .9, .9), 0, .24)
    put(y, kick(1), 0, .9); put(y, crash(.6, .4), 0, .8)
    return wet(y, .22, 1.8, .6)


@sfx(db=-15, stereo=True)
def start():
    """relays, a coil, a held breath, a chord"""
    y = Z(3.0)
    r = np.random.default_rng(4)
    for q in range(16):
        put(y, click(r.uniform(800, 2600), .003, .03), secs(q * .055 + r.uniform(0, .02)), .6 * (.6 + .4 * r.random()))
        put(y, ring([r.uniform(500, 1600), r.uniform(1600, 3000)], .008, .05, q), secs(q * .055), .4)
    k = secs(1.3)
    i = np.arange(k) / SR
    f = 55 * 2 ** (3.0 * (i / 1.3) ** 1.3)
    put(y, np.sin(sweep(f, k) + 2.0 * np.sin(sweep(f * 2, k)) * (i / 1.3)) * np.minimum(i / .1, 1) * np.clip((1.3 - i) / .03, 0, 1), secs(.1), .32)
    put(y, whoosh(1.3, 200, 6000, 1.6, .7), secs(.1), 1.3)
    a = secs(1.42)
    put(y, kick(1, 220, 40, .3), a, 1.2); put(y, crash(.8, .8), a, 1.0)
    for m in ["C3", "G3", "C4", "G4", "D5", "G5"]:
        put(y, nt("brass", m, .5, .95), a, .20); put(y, nt("choir", m, 1.2, .9), a, .26); put(y, nt("epiano", m, 1.2, .8), a, .16)
    for q, m in enumerate(["G5", "C6", "D6", "G6"]):
        put(y, nt("glass", m, .5, .8), a + secs(.12 * q), .3)
    return wet(y, .28, 2.2, .8, dly=.14)


@sfx(db=-16.5, stereo=True)
def coin():
    y = mix(1.4, (0, click(900, .004, .04), 1.0), (.012, ring([1230, 2060, 3300], .02, .12, 21), .7), (.06, click(1600, .003, .03), .5))
    for q, m in enumerate(["G5", "C6"]):
        put(y, nt("glass", m, .7, .9), secs(.08 + .10 * q), .55); put(y, nt("bell", N(m) + 12, .5, .6), secs(.08 + .10 * q), .2)
    return wet(y, .35, 2.4, 1.0, dly=.16)


@sfx(db=-23)
def move(): return mix(.12, (0, nt("marimba", "G5", .04, .8), .7), (0, click(2600, .0015), .3))


@sfx(db=-19)
def ok(): return mix(.40, (0, nt("bell", "C6", .12, .8), .5), (.07, nt("bell", "G6", .2, .9), .5))


@sfx(db=-25)
def petal(): return mix(.50, (0, nt("kalimba", "C6", .10, .9), .7), (0, nt("glass", "C7", .08, .5), .2))


@sfx(db=-16.5, stereo=True)
def drain():
    y = Z(1.8)
    put(y, nt("ondes", "C4", 1.0, .9, glide="G5", gtime=.35), 0, .55)
    put(y, nt("choir", "G3", .9, .8), secs(.1), .45); put(y, nt("choir", "C4", .9, .8), secs(.1), .40)
    put(y, thunk(130, 36, .30, .9), secs(.05), 1.1); put(y, whoosh(1.0, 2600, 220, 1.6, 1.0), 0, 1.2)
    return wet(y, .35, 2.6, .9)


@sfx(db=-17)
def warn(): return mix(.55, (0, nt("growl", "C3", .14, 1), .6), (.18, nt("growl", "C3", .22, 1), .6), (0, nt("growl", "C#3", .14, 1), .4), (.18, nt("growl", "C#3", .22, 1), .4))


@sfx(db=-15, stereo=True)
def tilt():
    k = secs(1.7)
    i = np.arange(k) / SR
    f = 330 * 2 ** (-2.6 * i / 1.7)
    y = np.tanh(3 * np.sin(sweep(f, k) + 2.4 * np.sin(sweep(f * 1.5, k)))) * np.clip((1.7 - i) / .4, 0, 1) * .5
    put(y, thunk(150, 30, .4, 1.2), 0, 1.4); put(y, click(300, .02, .2), 0, 1.0)
    return wet(y, .25, 2.0, .7)


@sfx(db=-15, stereo=True)
def thunder():
    k = secs(3.2)
    i = np.arange(k) / SR
    r = np.random.default_rng(6)
    e = np.zeros(k)
    for _ in range(26):
        a = int(r.uniform(0, 1.3) ** 1.5 * SR)
        e[a:] += expd(k - a, r.uniform(.05, .5)) * r.uniform(.2, 1) * np.exp(-a / SR * 1.0)
    y = lp(noise(k), 420) * e * 3.0 + lp(noise(k), 90, 2) * e * 6
    y += hp(noise(k), 1500) * expd(k, .05) * .9 + bp(noise(k), 400, 2400) * expd(k, .12) * .8
    return wet(np.tanh(y * 1.2), .25, 3.0, .6)


@sfx(db=-14, stereo=True)
def push():
    y = Z(1.6)
    put(y, whoosh(.9, 250, 7000, 1.7, .8), 0, 2.4); put(y, kick(1, 260, 38, .35), 0, 1.4); put(y, crash(1, .7), secs(.02), 1.1)
    for m in ["C3", "G3", "C4", "G4", "C5", "D5", "G5"]:
        put(y, nt("brass", m, .55, 1.0, glide=N(m) - 5, gtime=.05), 0, .22)
    for q in range(10):
        put(y, nt("glass", [84, 86, 91, 96, 98][q % 5], .2, .8), secs(.15 + q * .05), .24)
    return wet(y, .28, 2.2, .7)


@sfx(db=-15.5, stereo=True)
def moon():
    y = Z(1.5)
    for q, m in enumerate([60, 62, 67, 72, 74, 79, 84, 86, 91]):
        put(y, nt("harp", m, .4, .8), secs(q * .042), .42)
    put(y, nt("bell", "C6", .8, 1.0), secs(.38), .5); put(y, nt("choir", "G5", .8, .9), secs(.30), .4); put(y, nt("choir", "D6", .8, .8), secs(.34), .3)
    return wet(y, .42, 3.2, 1.0, dly=.2)


@sfx(db=-17)
def combo(): return mix(.42, (0, nt("square", "C5", .06, .9), .5), (.06, nt("square", "G5", .06, .9), .5), (.12, nt("bell", "C6", .2, 1.0), .6))


@sfx(db=-14.5, stereo=True)
def fade():
    """the lights going out, one bank at a time"""
    y = Z(3.4)
    k = secs(2.6)
    i = np.arange(k) / SR
    f = 440 * 2 ** (-3.2 * (i / 2.6) ** 1.4)
    put(y, np.sin(sweep(f, k) + 1.5 * np.sin(sweep(f * 1.003, k))) * np.clip((2.6 - i) / 1.4, 0, 1), 0, .35)
    for q in range(7):
        put(y, click(700, .006, .05), secs(q * .30), .9); put(y, thunk(150 - 10 * q, 50, .06, .25), secs(q * .30), .8)
        put(y, nt("epiano", [79, 74, 72, 67, 62, 60, 55][q], .7, .8 - .06 * q), secs(q * .30), .4)
    return wet(y, .35, 3.0, 1.0)


@sfx(db=-20)
def heart(): return mix(.62, (0, thunk(95, 44, .07, .3), 1.2), (.24, thunk(80, 40, .06, .3), .8))


# ------------------------------------------------- doors, ears, springs, stairs
@sfx(db=-20)
def flap(): return mix(.40, (0, ring([760, 1390, 2280, 3570], .030, .22, 15), .9), (0, thunk(230, 105, .025, .12), .8), (0, click(1700, .003, .03), .5), (.085, ring([830, 1510, 2420], .018, .12, 16), .42), (.150, ring([800, 1450, 2350], .014, .10, 17), .22), (.200, ring([810, 1470], .010, .08, 18), .10))


@sfx(db=-20)
def twang():
    """a long spring let go: its high notes arrive before its low ones, over and over"""
    k = secs(1.1)
    i = np.arange(k) / SR
    y = np.zeros(k)
    for q in range(9):
        u = np.clip(i - .010 - .062 * q - .004 * q * q, 0, None)
        f = 105 + 4600 * np.exp(-u / (.016 + .009 * q))
        y += np.sin(sweep(f, k)) * (u > 0) * np.minimum(u / .002, 1) * np.exp(-u / (.035 + .016 * q)) * .72 ** q
    y += .55 * np.sin(2 * np.pi * 98 * i + 3.2 * np.exp(-i / .16) * np.sin(2 * np.pi * 147 * i)) * expd(k, .17)
    return y


def _round(T, f0, f1, notes, gain):
    """something going round in a bowl: quicker as it gets nearer the middle"""
    n = secs(T)
    i = np.arange(n) / SR
    f = f0 * (f1 / f0) ** (i / T)
    a = 2 * np.pi * np.cumsum(f) / SR
    side = .5 + .42 * np.cos(a)
    e = np.minimum(i / .05, 1) * np.clip((T - i) / .06, 0, 1)
    hush = bp(noise(n), 420, 2600) * (.35 + .65 * np.sin(a * .5) ** 2) * e * .55
    hush += .10 * np.sin(sweep(f * 62, n)) * e
    y = np.stack([hush * side, hush * (1 - side)], 1)
    y = np.concatenate([y, np.zeros((secs(.5), 2))])
    turn = np.searchsorted(a, np.arange(1, 60) * np.pi * .5)
    turn = turn[turn < n]
    for k, at in enumerate(turn):
        m = notes[min(int(k * len(notes) / len(turn)), len(notes) - 1)]
        x = nt("kalimba", m, .06, .8) * .6
        g = nt("glass", N(m) + 12, .06, .7) * .3
        for c, w in ((0, side[at]), (1, 1 - side[at])):
            put(y[:, c], x, at, gain(k / len(turn)) * w * .9)
            put(y[:, c], g, at, gain(k / len(turn)) * w * .9)
    k = secs(.48)
    y[-k:] *= (np.linspace(1, 0, k) ** 2)[:, None]            # it does not stop, it goes further away
    return y


@sfx(db=-19, stereo=True)
def swirl(): return _round(1.0, 1.8, 7.5, ["C5", "D5", "G5", "C6", "D6", "G6", "C7", "D7", "G7"], lambda u: .35 + .65 * u)


@sfx(db=-20, stereo=True)
def unwind(): return _round(.85, 7.5, 1.6, ["G6", "D6", "C6", "G5", "D5", "C5"], lambda u: 1.0 - .45 * u)


@sfx(db=-19, stereo=True)
def think():
    """in at one side and out at the other, and something in between was moved by it"""
    r = np.random.default_rng(23)
    y = np.zeros((secs(1.5), 2))
    k = secs(.16)
    gulp = np.sin(sweep(70 + 330 * expd(k, .035), k)) * np.minimum(np.arange(k) / 200, 1) * expd(k, .05)
    put(y[:, 1], gulp, 0, 1.0); put(y[:, 0], gulp, 0, .4)
    seq = [91, 84, 98, 86, 79, 96, 91, 103, 84, 98, 86, 91, 96, 79]
    for q, m in enumerate(seq):
        u = q / (len(seq) - 1)
        x = nt("square", m, .022, .9) * .5
        g = nt("marimba", m, .03, .9) * .7
        for c, w in ((0, .14 + .86 * u), (1, 1 - .86 * u)):
            put(y[:, c], x, secs(.03 + q * .043), w * (.5 + .3 * r.random())); put(y[:, c], g, secs(.03 + q * .043), w * .7)
    hum = nt("choir", "G4", .45, .8)
    put(y[:, 0], hum, secs(.12), .28); put(y[:, 1], hum, secs(.08), .28)
    ir = reverb_ir(1.3, 5200)
    w = np.stack([fftconvolve(y[:, c], ir[:, c])[:len(y)] for c in range(2)], 1)
    return y + .22 * w


# ---------------------------------------------------------------------- loops
def _loop(n, f):
    x = f(n * 2)
    m = n // 4
    y = x[m:m + n].copy()
    w = np.linspace(0, 1, m)
    y[-m:] = y[-m:] * np.sqrt(1 - w) + x[:m] * np.sqrt(w)
    return y


@sfx(db=-26)
def roll():
    def g(n):
        r = bp(noise(n), 140, 900) + .35 * bp(noise(n), 1800, 4200)
        i = np.arange(n) / SR
        return r * (1 + .35 * np.sin(2 * np.pi * 13 * i) * np.sin(2 * np.pi * 5 * i))
    return _loop(secs(1.0), g)


@sfx(db=-24)
def rail():
    def g(n):
        i = np.arange(n) / SR
        return bp(noise(n), 1100, 5200) * (1 + .6 * np.sin(2 * np.pi * 41 * i)) + .5 * bp(noise(n), 300, 700)
    return _loop(secs(1.0), g)


@sfx(db=-24)
def lift():
    """the screw. Its little tune only ever goes up, and never gets any higher"""
    n, step = secs(1.5), .125
    y = np.zeros(n * 2)
    d = secs(.5)
    i = np.arange(d) / SR
    for q in range(12):
        x = np.zeros(d)
        for o in range(8):
            f = 32.703 * 2 ** (o + [0, 2, 7][q % 3] / 12)
            w = np.exp(-.5 * ((np.log2(f / 420)) / 1.05) ** 2)
            x += w * np.sin(2 * np.pi * f * i + .9 * np.sin(2 * np.pi * f * 4 * i) * np.exp(-i / .02)) * np.exp(-i / (.10 + .03 * (q % 3 == 0)))
        put(y, x * np.minimum(i / .0015, 1), secs(q * step), .50)
    for q in range(6):                          # the blade goes round four times a second
        put(y, ring([620, 1130, 1870], .012, .08, 30 + q % 2), secs(q * .25), .20)
        put(y, thunk(150, 80, .018, .08), secs(q * .25), .32)
    y = y[:n] + y[n:]                           # whatever still rings at the end rings on at the start
    i = np.arange(n) / SR
    whirr = _loop(n, lambda m: bp(noise(m), 260, 1500))
    return y + whirr * .22 * (.6 + .4 * np.cos(2 * np.pi * 4 * i)) + .05 * np.sin(2 * np.pi * 58 * i)


@sfx(db=-27, stereo=True)
def rain():
    def g(n):
        return hp(noise(n), 900) * .5 + bp(noise(n), 200, 700) * .5
    n = secs(4.0)
    return np.stack([_loop(n, g), _loop(n, g)], 1)


# ------------------------------------------------------------------- what grows
def _stick(T, f, rate, seed):
    """something that slips, sticks and slips again: wood that is being asked to move. f and rate: from, to"""
    n = secs(T)
    r = np.random.default_rng(seed)
    y = np.zeros(n + secs(.08))
    t = 0.0
    while t < T:
        u = t / T
        c = f[0] * (f[1] / f[0]) ** u
        k = secs(.05)
        i = np.arange(k) / SR
        x = sum(g * np.sin(2 * np.pi * c * m * i * (1 + .02 * r.uniform(-1, 1))) * np.exp(-i / q) for m, g, q in ((1, 1, .010), (2.31, .7, .006), (3.94, .45, .004), (6.2, .25, .002)))
        put(y, x, secs(t), r.uniform(.45, 1) * np.sin(np.pi * min(u * .92 + .06, 1)) ** .6)
        t += 1 / (rate[0] * (rate[1] / rate[0]) ** u) * r.uniform(.75, 1.25)
    return y[:n]


def _slide(T, f, **k):
    """one voice that goes where it is told: f = [(when, how high)]"""
    n = secs(T)
    i = np.arange(n) / SR
    t, h = zip(*f)
    return np.sin(sweep(np.exp(np.interp(i, t, np.log(h))), n))


@sfx(db=-18)
def sprout():
    """a letter, from underneath: the wood does not want to, and then it does"""
    k = secs(.09)
    pop = np.sin(sweep(310 + 900 * np.linspace(0, 1, k) ** 1.6, k)) * expd(k, .020)
    y = mix(.75, (0, _stick(.30, (240, 620), (22, 95), 71), .8), (.285, pop, 1.3), (.285, thunk(190, 80, .03, .15), .9), (.30, ring([905, 1630, 2540], .016, .12, 72), .45),
            (.30, nt("kalimba", "C6", .10, .8), .5))
    for q, t in enumerate((.36, .41, .43, .50, .57)): put(y, click(2100 + 420 * q, .0016), secs(t), .34 - .05 * q)       # splinters
    return y


@sfx(db=-17.5)
def latch():
    """and it is all there, and holds"""
    return mix(.42, (0, click(2500, .002), .7), (0, ring([1310, 2260], .010, .08, 73), .5), (.050, thunk(205, 72, .040, .2), 1.4), (.050, ring([540, 905, 1490, 2630, 4120], .040, .3, 74), 1.1),
               (.050, click(1300, .004, .03), .7), (.135, ring([880, 1940], .012, .08, 75), .25))


@sfx(db=-17.5, stereo=True)
def unroll():
    """a ramp that has been wound up all this time. It turns quicker the less of it there is left,
    and each of its posts is there just before it is needed"""
    T = 2.8
    n = secs(T)
    i = np.arange(n) / SR
    u = i / T
    go = np.minimum(i / .25, 1) * np.clip((T - i) / .25, 0, 1)
    turn = np.cumsum(3.0 + 13.0 * u ** 1.4) / SR
    y = bp(noise(n), 260, 1700) * (.45 + .55 * np.maximum(np.sin(2 * np.pi * turn), 0) ** 2) * go * .8
    whirr = sweep(82 * 2 ** (1.9 * u), n)
    y += (np.sin(whirr) + .5 * np.sin(2 * whirr + .4) + .3 * np.sin(5 * whirr)) * go * .11
    # it was sheet metal that got wound up, and it sings a little when it is let go
    y += np.sin(sweep(620 * 2 ** (1.1 * u) * (1 + .012 * np.sin(2 * np.pi * turn)), n)) * go * .05
    y = np.stack([y * np.sqrt(1 - .75 * u), y * np.sqrt(.25 + .75 * u)], 1)
    for q, t in enumerate((.42, .80, 1.14, 1.44, 1.72, 1.97, 2.20, 2.42)):
        x = mix(.3, (0, ring([700 + 60 * q, 1240 + 90 * q, 2110 + 130 * q, 3480], .022, .2, 80 + q), .9), (0, thunk(210, 95, .02, .1), .6), (0, click(2600, .0014), .4))
        y[secs(t):secs(t) + len(x)] += pan(x, -.6 + q * .17) * (.35 + .05 * q)
    return y


@sfx(db=-20)
def spring():
    """it is still wound up tight, and you have just run into it"""
    k = secs(.55)
    i = np.arange(k) / SR
    f = 176 * (1 + .32 * np.exp(-i / .16) * np.cos(2 * np.pi * 15 * i))
    a = sweep(f, k)
    return mix(.6, (0, thunk(260, 140, .02, .1), .8), (0, (np.sin(a) + .5 * np.sin(2.76 * a) * np.exp(-i / .06) + .25 * np.sin(5.4 * a) * np.exp(-i / .03)) * expd(k, .13), .9), (0, click(1700, .002), .3))


@sfx(db=-16.5)
def boing():
    """a small man on a big spring, and then his hat"""
    k = secs(1.15)
    i = np.arange(k) / SR
    f = 148 * (1 + .75 * np.exp(-i / .30) * np.abs(np.sin(np.pi * (2.2 + 7.5 * i) * i * 1.9)))
    a = sweep(f, k)
    y = (np.sin(a) + .6 * np.sin(2.0 * a + 1.3 * np.sin(a)) * np.exp(-i / .35) + .3 * np.sin(5.4 * a) * np.exp(-i / .08)) * expd(k, .33) * .9
    knock = mix(.2, (0, ring([610, 1420, 2350], .020, .15, 91), 1.0), (0, thunk(420, 210, .02, .12), 1.0), (0, click(1500, .003), .7))
    return mix(1.3, (0, knock, 1.3), (.015, y, .95), (.93, thunk(300, 170, .02, .1), .55), (.93, ring([1100, 1890], .010, .08, 92), .22), (1.03, thunk(290, 170, .015, .08), .28))


@sfx(db=-18)
def squeak():
    """rubber"""
    k = secs(.17)
    i = np.arange(k) / SR
    a = sweep(np.interp(i, [0, .03, .09, .17], [820, 1750, 1480, 980]) * (1 + .02 * np.sin(2 * np.pi * 63 * i)), k)
    y = (np.sin(a) + .45 * np.sin(2 * a) + .25 * np.sin(3 * a)) * np.minimum(i / .006, 1) * np.clip((.17 - i) / .05, 0, 1)
    return mix(.24, (0, y, .55), (0, bp(noise(k), 1500, 6000) * np.exp(-i / .03), .12), (0, thunk(230, 130, .015, .08), .5))


@sfx(db=-16.5)
def gulp():
    """down it goes"""
    y = Z(.95)
    put(y, _slide(.10, [(0, 520), (.10, 150)]) * np.sin(np.pi * np.linspace(0, 1, secs(.10))) ** .5, 0, 1.0)
    put(y, thunk(130, 52, .045, .25), secs(.06), 1.2)
    put(y, _slide(.13, [(0, 135), (.05, 170), (.13, 390)]) * np.sin(np.pi * np.linspace(0, 1, secs(.13))) ** .7, secs(.155), .95)
    k = secs(.20)
    put(y, bp(noise(k), 280, 900) * np.sin(np.pi * np.linspace(0, 1, k)) ** 2, secs(.10), .35)
    for q, (t, f) in enumerate(((.40, 300), (.53, 236), (.65, 190), (.76, 156))):       # a long way down
        x = _slide(.05, [(0, f), (.05, f * 2.1)]) * np.sin(np.pi * np.linspace(0, 1, secs(.05))) ** .6
        put(y, x, secs(t), .42 * .68 ** q)
    return y


@sfx(db=-16)
def spit():
    """and out again, at speed"""
    k = secs(.10)
    return mix(.60, (0, thunk(300, 90, .025, .12), 1.1), (0, bp(noise(k), 420, 2600) * expd(k, .018), 1.2), (0, _slide(.06, [(0, 260), (.06, 980)]) * expd(secs(.06), .030), .9),
               (.02, whoosh(.38, 700, 5200, 1.4, 1.1), 1.3), (.03, hp(noise(secs(.16)), 3800) * expd(secs(.16), .045), .22))


@sfx(db=-16.5)
def stamp():
    """one of us now"""
    k = secs(.12)
    y = mix(.55, (0, thunk(165, 58, .050, .3), 1.5), (0, bp(noise(k), 320, 2400) * expd(k, .013), 1.0), (.006, ring([318, 545, 890, 1470], .030, .22, 95), .5))
    n = secs(.17)
    put(y, bp(noise(n), 1700, 5200) * np.sin(np.pi * np.linspace(0, 1, n)) ** 2 * (.5 + .5 * np.sin(2 * np.pi * 34 * np.arange(n) / SR)), secs(.16), .30)      # next form, please
    return y


@sfx(db=-18.5)
def points():
    """a lever at one end, and at the other end the rails"""
    return mix(.50, (0, ring([760, 1490, 2310], .012, .1, 96), .6), (0, click(2200, .002), .6), (.085, thunk(240, 105, .030, .15), 1.1), (.085, ring([505, 1045, 1730, 2890, 4300], .042, .32, 97), 1.1),
               (.085, click(1600, .003, .03), .6), (.150, ring([1045, 2890], .014, .1, 98), .30))


@sfx(db=-15.5, stereo=True)
def bloom():
    """two buds at the sides of its head, and now it hears you"""
    y = Z(2.3)
    for q, m in enumerate(["C4", "G4", "C5", "D5", "G5", "C6", "D6", "G6", "C7"]):
        t = .05 + .92 * (q / 8) ** .82
        put(y, nt("kalimba", m, .5, .75 + .02 * q), secs(t), .42)
        put(y, nt("glass", N(m) + 12, .3, .6), secs(t + .02), .14)
    for m, g in (("C3", .26), ("G3", .26), ("C4", .24), ("G4", .22), ("D5", .16)): put(y, nt("choir", m, 1.5, .85), secs(.25), g)
    put(y, whoosh(1.1, 300, 3800, 1.5, 1.4), 0, .9)
    put(y, nt("bell", "C6", .8, .9), secs(1.02), .26)
    return wet(y, .32, 2.4, .8, dly=.18)


@sfx(db=-27)
def belt():
    """the floor, going to work"""
    n = secs(1.6)
    y = _loop(n, lambda m: bp(noise(m), 90, 480)) * .8
    i = np.arange(n) / SR
    y *= .75 + .25 * np.sin(2 * np.pi * 10 * i)
    y += .16 * np.sin(2 * np.pi * 50 * i) + .10 * np.sin(2 * np.pi * 100 * i + .5) + .05 * np.sin(2 * np.pi * 150 * i)
    x = np.zeros(n * 2)
    for q in range(16): put(x, mix(.08, (0, thunk(170 + 24 * (q % 2), 95, .014, .07), .8), (0, ring([530, 1180], .006, .05, 99 + q % 4), .4)), secs(q * .1), .42 if q % 4 else .75)
    return y + x[:n] + x[n:]


# ------------------------------------------------------------------ the company
def _paper(T, seed, many=40, late=.15):
    """what was on the desks, coming down"""
    r = np.random.default_rng(seed)
    y = np.zeros((secs(T), 2))
    for _ in range(many):
        a = min(late * r.random() + r.beta(1.4, 2.2) * (T - .3), T - .22)
        k = secs(r.uniform(.05, .17))
        i = np.arange(k) / k
        f = r.uniform(1300, 3600)
        x = bp(r.uniform(-1, 1, k), f, f * 2.7) * np.sin(np.pi * i) ** 2 * (.5 + .5 * np.sin(2 * np.pi * r.uniform(2, 7) * i + r.uniform(0, 6)))
        y[secs(a):secs(a) + k] += pan(x, r.uniform(-.9, .9)) * r.uniform(.25, .8) * (1 - .6 * a / T)
    return y


def _rubble(T, seed, many, f0=1.0, fast=2.4):
    r = np.random.default_rng(seed)
    y = np.zeros((secs(T), 2))
    for q in range(many):
        a = r.beta(1.0, fast) * (T - .35)
        big = r.random() ** 2
        x = mix(.34, (0, thunk(r.uniform(150, 420) * f0, r.uniform(60, 130) * f0, .02 + .05 * big, .3), .4 + 1.1 * big),
                (0, ring(r.uniform(300, 2600, 4) * (1.4 - big), .018 + .02 * big, .2, seed * 97 + q), .5))
        y[secs(a):secs(a) + len(x)] += pan(x, r.uniform(-.8, .8)) * (1 - .55 * a / T)
    return y


@sfx(db=-15.5, stereo=True)
def floor():
    """one storey, out through the side of the building, and everybody's paperwork"""
    T = 1.9
    y = _paper(T, 5, 52, .25) * .60 + _rubble(T, 6, 12, 1.5, 4.0) * .26
    k = secs(.30)
    hit = mix(.9, (0, thunk(230, 47, .075, .45), 1.5), (0, bp(noise(k), 220, 3400) * expd(k, .040), 1.2), (0, ring([283, 497, 811, 1330, 2270], .045, .4, 51), .8),
              (.055, bp(noise(k), 160, 1300) * expd(k, .085), .7), (.10, thunk(140, 56, .05, .3), .6))
    put(y[:, 0], hit, 0, .85); put(y[:, 1], hit, 0, .85)
    w = whoosh(.42, 700, 5200, 1.3, 1.6)
    put(y[:, 0], w, secs(.02), .9); put(y[:, 1], w, secs(.05), .6)
    return y


@sfx(db=-19.5)
def stack():
    """the next one goes on top. It fits exactly: they are all the same"""
    k = secs(.12)
    return mix(.46, (0, thunk(185, 78, .040, .25), 1.3), (0, ring([392, 655, 1048], .030, .22, 52), .55), (0, bp(noise(k), 300, 2600) * expd(k, .014), .7),
               (.075, hp(noise(secs(.26)), 4200) * np.sin(np.pi * np.linspace(0, 1, secs(.26))) ** .5 * expd(secs(.26), .07), .30))


@sfx(db=-16.5)
def thud():
    """whatever was above it"""
    k = secs(.35)
    return mix(.8, (0, thunk(118, 39, .10, .6), 1.7), (0, bp(noise(k), 70, 620) * expd(k, .065), 1.0), (.012, ring([223, 371, 613, 970], .040, .3, 53), .5),
               (.085, thunk(170, 70, .03, .2), .45), (.15, ring([410, 760, 1290], .02, .15, 54), .28))


@sfx(db=-20)
def stone():
    """you, against a building"""
    return mix(.24, (0, thunk(320, 150, .020, .12), .9), (0, ring([1170, 1960, 3240, 5150], .020, .16, 55), .8), (0, click(1700, .0022), .7), (.004, ring([640, 1030], .030, .2, 56), .35))


@sfx(db=-15.5, stereo=True)
def logo():
    """a snap, a whoosh, four notes everybody can hum, and the exact feeling of having been
    looked after. It cost four million"""
    y = Z(1.9)
    k = secs(.05)
    put(y, bp(noise(k), 1700, 4600) * expd(k, .007) + .5 * ring([1900, 2750], .010, .05, 57), 0, .9)
    put(y, whoosh(.22, 900, 7000, 1.6, 1.0), secs(.02), .55)
    for t, m, v in ((.10, "F5", .80), (.225, "A5", .85), (.35, "C6", .9), (.50, "F6", 1.0)):
        put(y, nt("bell", m, .5, v), secs(t), .38); put(y, nt("marimba", m, .2, v), secs(t), .42); put(y, nt("kalimba", N(m) - 12, .3, v), secs(t), .30)
    for m, g in (("F3", .30), ("C4", .30), ("F4", .30), ("A4", .32), ("C5", .28)):
        put(y, nt("choir", m, .85, .95), secs(.40), g)
    put(y, thunk(130, 62, .06, .3), secs(.50), .7)
    return wet(y, .26, 1.9, .8)


@sfx(db=-16.5, stereo=True)
def founded():
    """a rubber stamp, and then it goes up: seven floors in as many quarters of a second"""
    y = Z(3.0)
    k = secs(.10)
    put(y, thunk(170, 66, .035, .2), 0, 1.2)
    put(y, bp(noise(k), 350, 2600) * expd(k, .012), 0, .9)
    for m, g in (("F2", .42), ("C3", .34), ("F3", .26)):
        put(y, nt("brass", m, 2.05, .75), secs(.18), g)
    for q, m in enumerate(["F3", "A3", "C4", "F4", "A4", "C5", "F5"]):
        put(y, nt("brass", m, .20, .7 + .04 * q), secs(.25 + .25 * q), .26); put(y, nt("marimba", N(m) + 12, .1, .8), secs(.25 + .25 * q), .20)
    n = secs(1.8)
    put(y, bp(noise(n), 200, 1100) * np.linspace(0, 1, n) ** 2.2, secs(.20), .22)
    for m, g in (("F3", .30), ("C4", .30), ("F4", .28), ("A4", .28), ("C5", .24)):
        put(y, nt("brass", m, .75, .95), secs(2.0), g); put(y, nt("choir", m, .8, .9), secs(1.95), g * .8)
    put(y, nt("bell", "F6", .5, 1.0), secs(2.0), .30); put(y, thunk(110, 45, .10, .5), secs(2.0), 1.1)
    return wet(y, .24, 2.2, .7)


@sfx(db=-13, stereo=True)
def collapse():
    """what is left of it"""
    T = 3.1
    n = secs(T)
    i = np.arange(n) / SR
    e = np.minimum(i / .015, 1) * (np.exp(-i / .62) + .35 * np.exp(-np.maximum(i - .55, 0) / .5) * (i > .4))
    y = np.stack([bp(noise(n), 45, 420) * e for _ in range(2)], 1) * 1.7
    y += _rubble(T, 7, 54, .85, 2.9) * .75 + np.concatenate([np.zeros((secs(.35), 2)), _paper(T - .34, 8, 90, .3)])[:n] * .60
    for t, g in ((0, 1.5), (.16, 1.0), (.33, 1.2), (.61, 1.3), (1.05, .6)):
        x = thunk(130 - 40 * t, 36, .13, .7)
        for c in range(2): put(y[:, c], x, secs(t), g)
    k = secs(.4)
    x = bp(noise(k), 240, 3800) * expd(k, .06)
    for c in range(2): put(y[:, c], x, 0, 1.1); put(y[:, c], x, secs(.61), .5)
    ir = reverb_ir(2.0, 3600)
    y += np.stack([fftconvolve(y[:, c], ir[:, c])[:n] for c in range(2)], 1) * .22
    # and through the dust, daylight
    air = Z(T)
    for q, m in enumerate(["F4", "C5", "F5", "A5", "C6"]):
        put(air, nt("choir", m, 1.2, .7), secs(.95 + .07 * q), .14)
        put(air, nt("glass", N(m) + 12, .5, .6), secs(1.0 + .09 * q), .10)
    return (y + air[:n, None]) * np.minimum((T - i) / .5, 1)[:, None]


# ----------------------------------------------------------------- the third eye
@sfx(db=-20)
def nose():
    """up the bridge of it"""
    k = secs(.42)
    i = np.arange(k) / SR
    f = 392.0 * 2 ** ((12 * (i / .42) ** .8 + .25 * np.sin(2 * np.pi * 17 * i)) / 12)
    y = (np.sin(sweep(f, k)) + .35 * np.sin(sweep(f * 2.01, k))) * np.sin(np.pi * np.clip(i / .42, 0, 1) ** .55) * .8
    return mix(.55, (0, thunk(210, 120, .02, .1), .6), (0, y, .55), (.35, nt("glass", "G6", .1, .7), .35), (.0, whoosh(.4, 700, 3200, 1.6, 1.4), .7))


@sfx(db=-15, stereo=True)
def omen():
    """everything a mystery is supposed to sound like. Nobody will hear the end of it"""
    T = 3.0
    n = secs(T)
    i = np.arange(n) / SR
    y = Z(T)
    gong = sum(g * np.sin(2 * np.pi * f * i * (1 + .002 * np.exp(-i / .2)) + p) * np.exp(-i / t) for f, g, t, p in
               [(65.4, 1.0, 1.9, 0), (98.7, .7, 1.6, 1), (131.6, .6, 1.4, 2), (177, .5, 1.1, .5), (233, .42, .9, 3), (311, .34, .7, 1.4), (418, .26, .5, 2.2), (562, .2, .4, .3)])
    put(y, gong * np.minimum(i / .02, 1), 0, .42)
    # a theremin. There is always a theremin
    m = np.interp(i, [0, .25, .75, 1.05, 1.35, 1.8, 3.0], [67, 67, 79, 78, 84, 85.5, 86])
    m = m + .55 * np.minimum(i / .8, 1) * np.sin(2 * np.pi * 6.1 * i)
    th = np.sin(sweep(hz(m), n)) + .22 * np.sin(sweep(hz(m) * 2, n)) + .06 * np.sin(sweep(hz(m) * 3, n))
    put(y, th * np.clip((i - .12) / .4, 0, 1) * (.45 + .55 * np.minimum(i / 1.6, 1)), 0, .34)
    for q, c in enumerate(["C3", "Eb3", "F#3", "A3", "C4", "Eb4"]):
        put(y, nt("choir", c, 2.6, .9), secs(.05 + .11 * q), .24)
    for q in range(46):
        put(y, nt("glass", 84 + [0, 3, 6, 9, 12, 15][(q * 5) % 6], .1, .3 + .012 * q), secs(.35 + 2.4 * (q / 46) ** .8), .09)
    y *= .45 + .55 * np.minimum(i / 1.6, 1) ** 1.3
    return wet(y, .40, 3.2, .2, dly=.21)


@sfx(db=-15.5)
def plank():
    """nine millimetres of plywood, on a hinge"""
    k = secs(.03)
    slap = mix(.2, (0, thunk(520, 235, .016, .12), 1.0), (0, ring([415, 902, 1490, 2240, 3310], .020, .15, 61), 1.1), (0, bp(noise(k), 900, 5200) * expd(k, .004), .9))
    y = Z(.72)
    for t, g in ((0, 1.0), (.105, .42), (.180, .30), (.238, .20), (.284, .13), (.320, .08), (.348, .05)): put(y, slap, secs(t), g)
    n = secs(.10)
    put(y, np.sin(sweep(np.linspace(1250, 760, n), n)) * np.sin(np.pi * np.linspace(0, 1, n)), secs(.008), .10)
    return y


@sfx(db=-19)
def ratchet():
    """two antennas, wound up by hand. They always agree"""
    y = Z(1.55)
    t, q = 0.0, 0
    while t < .98:
        put(y, ring([1480 + 34 * q, 2630 + 50 * q, 4100], .007, .05, 62), secs(t), .8); put(y, thunk(300 + 9 * q, 190, .008, .05), secs(t), .5)
        t += .098 - .0032 * q
        q += 1
    n = secs(1.02)
    i = np.arange(n) / SR
    motor = np.sin(sweep(150 + 190 * i, n) + .8 * np.sin(sweep(300 + 380 * i, n)))
    put(y, motor * np.minimum(i / .05, 1) * np.minimum((1.02 - i) / .06, 1), 0, .12)
    for a in (1.05, 1.13): put(y, ring([1865, 2790, 4980], .11, .4, 63), secs(a), .75)
    return y


@sfx(db=-19, stereo=True)
def static():
    """somebody going up and down the dial for a muse. There is a football match, and a taxi"""
    T = 3.9
    n = secs(T)
    i = np.arange(n) / SR
    r = np.random.default_rng(64)
    out = []
    for c in range(2):
        w = r.uniform(-1, 1, n)
        crack = np.zeros(n)
        for a in r.integers(0, n - 300, 210): crack[a:a + 60] += r.uniform(-1, 1) * expd(60, .0004)
        out.append(bp(w, 700, 5200) * (.62 + .38 * np.sin(2 * np.pi * .9 * i + c) * np.sin(2 * np.pi * 2.3 * i)) + hp(w, 5000) * .25 + crack * 1.6)
    y = np.stack(out, 1) * .55
    # the whistle between two stations
    d = np.interp(i, [0, .35, .7, 1.2, 1.5, 2.1, 2.5, 3.0, 3.9], [2600, 240, 1700, 1500, 90, 1150, 3000, 800, 700])
    wh = np.sin(sweep(d, n)) * np.interp(i, [0, .1, .6, .8, 1.3, 1.6, 2.3, 2.6, 3.0, 3.9], [0, .8, .7, .1, .1, .8, .6, .1, 0, 0])
    # somebody far away, talking about something else
    at = np.arange(0, T + .1, .1)
    f0 = 118.0 * 2 ** (np.interp(i, at, r.uniform(-3, 4, len(at))) / 12)
    f = sum(np.sin(sweep(f0 * k, n)) / k for k in range(1, 16))
    at = np.arange(0, T + .07, .07)
    f = bp(f * np.interp(i, at, r.random(len(at)) ** 1.6), 500, 1900) * np.interp(i, [0, .75, .9, 1.35, 1.45, 2.5, 2.6, 2.95, 3.0, 3.9], [0, 0, 1, 1, 0, 0, .8, .8, 0, 0])
    # and somebody else, in a hurry
    mo = np.zeros(n)
    t = 1.72
    for ch in "-.. --- -":
        if ch == " ":
            t += .09
            continue
        w = .036 if ch == "." else .108
        a, k = secs(t), secs(w)
        if a + k < n: mo[a:a + k] += np.sin(2 * np.pi * 880 * np.arange(k) / SR) * np.minimum(np.minimum(np.arange(k), np.arange(k)[::-1]) / 90, 1)
        t += w + .036
    y += (wh * .17 + f * .22 + mo * .20)[:, None]
    return y * np.interp(i, [0, .05, 3.0, 3.75, 3.9], [0, 1, 1, 0, 0])[:, None]


# ------------------------------------------------------------------- the others
@sfx(db=-18.5)
def glitch():
    """the sound of being right, three times, and then not"""
    k = secs(.085)
    a = (nt("glass", "C6", .3, .9) * .6)[:k] + (nt("square", "C5", .2, .8) * .4)[:k]
    y = Z(.62)
    for q, t in enumerate([0, .062, .124, .172, .206]):
        put(y, a[:secs([.055, .055, .042, .030, .030][q])], secs(t), .9)
    b = nt("square", "F#5", .22, .9, glide="C6", gtime=.05) * .5 + nt("fear", "F#4", .22, .8) * .35
    put(y, b, secs(.245), .9)
    return crunch(y, 9000, 6)


@sfx(db=-21)
def waver():
    """lamps changing places while you look at the ball"""
    k = secs(.75)
    i = np.arange(k) / SR
    f = 523.25 * 2 ** ((1.6 * np.sin(2 * np.pi * 5.2 * i) * np.exp(-i / .5) + 2 * i) / 12)
    y = np.sin(sweep(f, k) + .7 * np.sin(sweep(f * 2.003, k))) * (.6 + .4 * np.sin(2 * np.pi * 13 * i)) + .5 * np.sin(sweep(f * 1.4983, k))
    return y * np.sin(np.pi * np.clip(i / .75, 0, 1) ** .7) ** 1.4


@sfx(db=-24)
def slip():
    """something small goes wrong, politely"""
    y = mix(.42, (0, nt("kalimba", "E6", .06, .8), .6), (.085, nt("kalimba", "D#6", .16, .7), .6), (.085, nt("glass", "D6", .12, .4), .25), (0, click(3200, .001), .3))
    return y


@sfx(db=-16.5)
def honest():
    """no echo, no glitter: one plain interval"""
    k = secs(1.05)
    i = np.arange(k) / SR
    y = sum(g * np.sin(2 * np.pi * f * i) * np.exp(-i / t) for f, g, t in [(523.25, .7, .36), (784.0, .42, .30), (1046.5, .22, .18), (1568.0, .07, .10)])
    y[:secs(.003)] *= np.linspace(0, 1, secs(.003))
    return mix(1.05, (0, y, .8), (0, thunk(240, 130, .02, .1), .25))


@sfx(db=-15.5, stereo=True)
def fanfare():
    """for you! for that!"""
    y = Z(1.7)
    for t, ch, d in [(0, ["C4", "E4", "G4", "C5"], .07), (.10, ["C4", "E4", "G4", "C5"], .07), (.20, ["C4", "E4", "G4", "C5"], .07), (.30, ["F4", "A4", "C5", "F5"], .16), (.50, ["G4", "C5", "E5", "G5"], .75)]:
        for m in ch:
            put(y, nt("brass", m, d, 1.0), secs(t), .24); put(y, nt("square", N(m) + 12, d, .8), secs(t), .10)
    for k in range(16):
        put(y, nt("bell", ["C6", "E6", "G6", "A6", "C7", "E7"][k % 6], .1, .8), secs(.50 + k * .042), .22)
    n = secs(.42)
    i = np.arange(n) / SR
    toot = np.tanh(3 * np.sin(sweep(420 + 260 * np.sin(np.pi * i / .42) ** .6 + 16 * np.sin(2 * np.pi * 31 * i), n))) * np.sin(np.pi * i / .42) ** .5
    put(y, lp(toot, 2600), secs(.62), .22)
    put(y, crash(.8, .5), secs(.50), .9)
    return wet(y, .24, 1.7, .6)


@sfx(db=-18.5, stereo=True)
def applause():
    """thirty-six pairs of the same hands"""
    r = np.random.default_rng(36)
    T = 2.7
    n = secs(T)
    y = np.zeros((n, 2))
    for who in range(36):
        p = r.uniform(-.95, .95)
        rate = r.uniform(4.6, 7.4)
        t = r.uniform(0, .16)
        f = r.uniform(900, 2100)
        while t < T - .1:
            u = t / T
            g = min(1, t / .18) * (1 if u < .5 else ((1 - u) / .5) ** 1.4) * r.uniform(.5, 1)
            k = secs(.035)
            c = bp(noise(k), f * .7, f * 1.9) * expd(k, .0065) + .5 * hp(noise(k), 3500) * expd(k, .002)
            a = secs(t)
            m = min(k, n - a)
            y[a:a + m] += pan(c[:m], p) * g * .5
            t += 1 / rate * r.uniform(.86, 1.14)
    for at, f0, f1, p in [(.35, 1500, 2600, -.5), (.95, 1900, 2900, .6)]:
        k = secs(.34)
        i = np.arange(k) / SR
        w = np.sin(sweep(f0 + (f1 - f0) * np.sin(np.pi * i / .34) ** 1.5, k)) * np.sin(np.pi * i / .34) ** .7
        a = secs(at)
        y[a:a + k] += pan(w, p) * .035
    ir = reverb_ir(1.5, 6000)
    return y + np.stack([fftconvolve(y[:, c], ir[:, c])[:n] for c in range(2)], 1) * .22


@sfx(db=-17.5)
def home():
    """a light goes on in a house"""
    y = Z(1.15)
    put(y, click(2600, .0016), 0, .4)
    for k, m in enumerate(["C5", "E5", "G5", "C6"]):
        put(y, nt("kalimba", m, .3, .85), secs(.012 + .045 * k), .42); put(y, nt("epiano", N(m) - 12, .5, .7), secs(.012 + .045 * k), .26)
    put(y, nt("glass", "G6", .5, .5), secs(.20), .22)
    return y


@sfx(db=-17.5)
def give():
    """thirty-three of them, leaving"""
    y = Z(1.1)
    for k in range(17):
        put(y, nt("harp", 72 + 12 * (k // 5) + [0, 2, 4, 7, 9][k % 5], .12, .5 + .028 * k), secs(.030 * k), .34)
    put(y, whoosh(.95, 500, 6800, 1.5, 1.2), 0, 1.3)
    put(y, nt("choir", "C5", .5, .6), secs(.06), .22); put(y, nt("choir", "G5", .5, .6), secs(.06), .20)
    return y


@sfx(db=-15.5)
def gold():
    """heavy, and lovely, the first time"""
    y = Z(1.25)
    for k, (t, p) in enumerate([(0, "C6"), (.045, "E6"), (.090, "G6"), (.150, "C7")]):
        put(y, nt("bell", p, .30, .95 - .06 * k), secs(t), .40)
        put(y, nt("glass", p, .22, .8), secs(t + .004), .22)
    put(y, nt("brass", "C4", .26, .9), 0, .26); put(y, nt("brass", "G4", .26, .9), 0, .22)
    for k in range(9):
        t = .10 + .055 * k + .018 * ((k * 7) % 5)
        put(y, ring([2950 + 310 * ((k * 5) % 7), 4720 + 270 * ((k * 3) % 5), 7300], .055, .20, 40 + k), secs(t), .30 * .88 ** k)
    return y


@sfx(db=-21.5, stereo=True)
def sand():
    """and this is it going through your fingers"""
    n = secs(1.7)
    r = np.random.default_rng(12)
    i = np.arange(n) / SR
    e = np.minimum(i / .09, 1) * np.exp(-np.maximum(i - .25, 0) / .42)
    out = []
    for c in range(2):
        w = r.uniform(-1, 1, n)
        body = bp(w, 900, 3200) * .55 + bp(w, 3200, 9000) * .8
        grain = np.zeros(n)
        for _ in range(900):
            a = int(r.beta(1.5, 2.6) * (n - 400))
            m = int(r.integers(20, 90))
            grain[a:a + m] += r.uniform(-1, 1, m) * np.hanning(m) * r.uniform(.3, 1.6)
        out.append((body * .55 + bp(grain, 1500, 11000) * .9) * e)
    return np.stack(out, 1)


@sfx(db=-17, stereo=True)
def welcome():
    """somebody has walked a long way, and here is a chair"""
    y = Z(1.9)
    for t, p, v in ((0, "G4", .75), (.17, "C5", .95), (.34, "E5", .85)):
        put(y, nt("kalimba", p, .5, v), secs(t), .55)
        put(y, nt("harp", p, .6, v), secs(t + .006), .26)
    put(y, nt("bell", "C6", .5, .55), secs(.34), .20)
    for p, g in (("C4", .30), ("G4", .30), ("E5", .22)):
        put(y, nt("choir", p, .75, .75), secs(.10), g)
    return wet(y, .34, 2.6, 1.0, dly=.17)


def _people():
    """what each of the eight has to say, as voice.py left it"""
    from scipy.io import wavfile
    out = []
    for i in range(8):
        x = wavfile.read(os.path.join(RAW, "voice", f"free_{i}.wav"))[1].astype(float) / 32768
        out.append(x.mean(1) if x.ndim == 2 else x)
    return out


@sfx(db=-15.5, stereo=True)
def everyone():
    """everybody talks at once, and none of it is the same"""
    T = 3.2
    y = np.zeros((secs(T), 2))
    r = np.random.default_rng(8)
    for lap, g in ((0, .60), (1, .30), (2, .22)):
        for k, x in enumerate(_people()):
            if lap:                                 # and their neighbours
                q = r.uniform(.84, 1.2)
                x = np.interp(np.arange(int(len(x) / q)) * q, np.arange(len(x)), x)
            a = secs(r.uniform(0, .10) if lap == 0 else r.uniform(.05, 1.5))
            x = pan(x, np.sin(k * 2.4 + lap) * .95) * g
            m = min(len(x), len(y) - a)
            y[a:a + m] += x[:m]
    for m, g in [("F3", .5), ("C4", .45), ("F4", .45), ("A4", .4), ("C5", .4), ("F5", .3), ("A5", .2)]:      # the only place it is used is in F
        c = nt("choir", m, 1.9, .9)
        k = min(len(c), len(y))
        y[:k] += pan(c, 0)[:k] * g * .42
    ir = reverb_ir(2.4, 6000)
    y += np.stack([fftconvolve(y[:, c], ir[:, c])[:len(y)] for c in range(2)], 1) * .26
    return y * np.minimum((T - np.arange(len(y)) / SR) / .8, 1)[:, None]


# ---- what it sounds like out there. (It does not sound like anything out there)
def _pass(T, at):
    """how high something sounds that goes by at that moment, and how loud, and on which side"""
    i = np.arange(secs(T)) / SR
    x = (i - at) / .22
    return i, 1.0 - .13 * x / np.sqrt(1 + x * x), 1.0 / (1 + .62 * x * x) ** .8, np.tanh(x * .55)


@sfx(db=-17, stereo=True)
def flyby():
    """something the size of a world, and not very far away"""
    T, at = 2.7, .92
    i, f, a, side = _pass(T, at)
    n = len(i)
    r = np.random.default_rng(5)
    y = np.zeros((n, 2))
    low = sum(g * np.sin(sweep(65.4 * h * f, n) + p) for h, g, p in [(1, 1.0, 0), (1.5, .55, 1), (2, .6, 2), (2.01, .4, 0), (3, .30, 3), (4, .20, 1), (6, .11, 2)])
    air = np.stack([lp(r.uniform(-1, 1, n), 900) * 2.6 + bp(r.uniform(-1, 1, n), 900, 3800) * a * 1.5 for _ in range(2)], 1)
    lr = np.stack([np.cos((side + 1) * np.pi / 4), np.sin((side + 1) * np.pi / 4)], 1) * 1.3
    y += (low * a * .55)[:, None] * lr
    y += air * (a ** 1.3)[:, None] * lr * .50
    for m, g in (("C4", .28), ("G4", .24), ("D5", .17)):
        c = nt("choir", m, T - .7, .85)
        k = min(len(c), n)
        y[:k] += pan(c[:k] * a[:k], .1) * g
    ir = reverb_ir(3.4, 5200)
    y += np.stack([fftconvolve(y[:, c], ir[:, c])[:n] for c in range(2)], 1) * .34
    return y * np.minimum(i / .10, 1)[:, None] * np.minimum((T - i) / .8, 1)[:, None]


@sfx(db=-16, stereo=True)
def flare():
    """and this one is on fire"""
    T = 2.0
    n = secs(T)
    i = np.arange(n) / SR
    e = np.minimum(i / .16, 1) ** 1.5 * np.exp(-np.maximum(i - .3, 0) / .62)
    y = Z(T)
    for k, (m, g) in enumerate([("C3", .42), ("G3", .34), ("C4", .30), ("E4", .28), ("B4", .22), ("F#5", .15)]):     # with that one note that has no business being there
        put(y, nt("brass", m, 1.1 - .06 * k, .92), secs(.012 * k), g)
    fire = bp(np.random.default_rng(3).uniform(-1, 1, n), 260, 5200) * (.6 + .4 * np.sin(2 * np.pi * 17 * i + 3 * np.sin(2 * np.pi * 2.3 * i)))
    y = y * (.35 + .65 * e) + fire * e * .55
    put(y, thunk(150, 42, .22, .7), 0, .9)
    for k in range(12):
        put(y, nt("glass", 84 + [0, 4, 7, 11, 14, 18][(k * 5) % 6], .15, .7), secs(.08 + .07 * k), .10)
    return wet(y, .32, 2.8, .6, dly=.19)


@sfx(db=-18.5, stereo=True)
def comet():
    """ice, coming undone"""
    y = Z(2.3)
    for k in range(38):
        t = .02 + 1.9 * (k / 38) ** 1.25
        m = 103 - 26 * (k / 38) ** .8
        m = min([84 + o + q for o in (-24, -12, 0, 12, 24) for q in (0, 2, 4, 6, 7, 9, 11)], key=lambda q: abs(q - m))
        put(y, nt("glass" if k % 3 else "bell", m + 12 * (k % 5 == 2), .16, .95 - .016 * k), secs(t), .22 * (1 - .55 * k / 38))
    put(y, whoosh(2.2, 7800, 700, 1.2, 1.3), 0, 1.1)
    return wet(y, .42, 3.0, .5, dly=.14)


@sfx(db=-14.5, stereo=True)
def hole():
    """everything there is goes in, and that includes the sound"""
    T = 2.5
    n = secs(T)
    i = np.arange(n) / SR
    y = np.zeros((n, 2))
    inn = np.clip(i / 1.15, 0, 1) ** 3.2 * (i < 1.15)
    r = np.random.default_rng(9)
    for c in range(2):
        w = r.uniform(-1, 1, n)
        y[:, c] += (bp(w, 300, 2200) * .9 + bp(w, 2200, 9000) * .6 * np.clip(i / 1.15, 0, 1)) * inn * .55
    up = sum(g * np.sin(sweep(130.8 * h * 2 ** (np.clip(i, 0, 1.15) * 1.6), n)) for h, g in ((1, .6), (1.5, .4), (2.02, .3)))
    y += (up * inn * .35)[:, None]
    after = np.maximum(i - 1.17, 0)
    fall = np.sin(sweep(26 + 130 * np.exp(-after / .16), n)) * np.exp(-after / .55) * (i > 1.17)
    y += (soft(fall * 1.6, 1.3) * .95)[:, None]
    ir = reverb_ir(3.8, 3600)
    y += np.stack([fftconvolve((fall * .8), ir[:, c])[:n] for c in range(2)], 1) * .45
    return y * np.minimum((T - i) / .5, 1)[:, None]


@sfx(db=-21)
def signal():
    """twenty-three watts, from a light day away. It is still saying where it is"""
    T = 1.05
    n = secs(T)
    i = np.arange(n) / SR
    bits = [1, 0, 1, 1, 0, 1, 0, 0, 1, 1, 1, 0, 1, 0, 1, 1, 0, 0, 1, 0]
    k = np.minimum((i / .043).astype(int), len(bits) - 1)
    f = np.where(np.array(bits)[k] > 0, hz(96), hz(91))
    on = (i < len(bits) * .043) & (((k // 5) % 2 == 0) | (k % 2 == 0))
    e = lp(on.astype(float), 220)
    y = np.sin(sweep(f, n)) * e * .6 + .2 * np.sign(np.sin(sweep(f, n))) * e
    hiss = bp(np.random.default_rng(77).uniform(-1, 1, n), 1300, 5200) * np.exp(-((i - .45) / .42) ** 2)
    return crunch(y, 11025, 6) * .7 + hiss * .16


@sfx(db=-15.5, stereo=True)
def faraway():
    """turning round, and it all getting smaller"""
    T = 7.0
    n = secs(T)
    i = np.arange(n) / SR
    y = Z(T)
    for k, (m, g) in enumerate([("C3", .40), ("G3", .36), ("C4", .30), ("D4", .26), ("G4", .24), ("B4", .16), ("D5", .13)]):
        put(y, nt("strings", m, 5.4 - .45 * k, .8), secs(.05 * k), g)
        put(y, nt("choir", m, 4.6 - .40 * k, .7), secs(.05 * k + .1), g * .7)
    # the further away, the less of it gets here
    dull = [lp(y, c) for c in (7000, 2600, 1000, 420)]
    q = np.clip((i - .5) / 1.35, 0, 2.999)
    a, fr = q.astype(int), q - q.astype(int)
    y = np.stack(dull)[a, np.arange(n)] * (1 - fr) + np.stack(dull)[a + 1, np.arange(n)] * fr
    y *= np.exp(-np.maximum(i - 1.0, 0) / 2.2)
    put(y, whoosh(3.2, 2600, 90, 1.4, 1.1), 0, 1.0)
    put(y, np.sin(sweep(32.7 * (1 + .5 * np.exp(-i / .5)), n)) * np.exp(-i / 2.0) * np.minimum(i / .05, 1), 0, .55)
    return wet(y, .5, 4.4, .8)


@sfx(db=-20, stereo=True)
def dot():
    """one pixel"""
    y = Z(1.2)
    k = secs(.9)
    i = np.arange(k) / SR
    put(y, (np.sin(2 * np.pi * hz(84) * i) + .12 * np.sin(2 * np.pi * hz(96) * i)) * np.minimum(i / .004, 1) * np.exp(-i / .20), 0, .8)
    return wet(y, .55, 5.0, 2.4, dly=.36)


# ------------------------------------------------------ what grows in the second half of the night
@sfx(db=-20)
def clink():
    """steel, coming to rest against glass. It takes a few tries"""
    y = Z(.62)
    ting = mix(.34, (0, ring([2790, 4180, 6320, 8460], .060, .32, 71), .9), (0, ring([1240, 1905], .024, .12, 72), .5), (0, click(5200, .0010), .6))
    for t, g in ((0, 1.0), (.112, .50), (.186, .33), (.236, .22), (.270, .14), (.294, .09)): put(y, ting, secs(t), g)
    n = secs(.30)
    put(y, np.sin(2 * np.pi * 618 * np.arange(n) / SR) * expd(n, .045), 0, .22)        # and the tube round it
    return y


@sfx("whoosh", db=-18)
def tube():
    """over the top of its head, through glass"""
    T = 1.12
    n = secs(T)
    i = np.arange(n) / SR
    u = i / T
    y = np.zeros(n)
    put(y, thunk(330, 120, .020, .10), 0, 1.0)                                         # in
    k = secs(.10)
    put(y, bp(noise(k), 500, 3800) * expd(k, .022), 0, .9)
    # a pipe with something in it sounds the higher the less of it is left
    f = 170 * (5.2 ** u)
    air = noise(n)
    pipe = sum(g * np.sin(sweep(f * m, n) + 1.6 * bp(air, 20, 220)) for m, g in ((1, .8), (2.02, .5), (3.05, .32), (4.1, .18)))
    e = np.minimum(i / .10, 1) * np.clip((T - .03 - i) / .10, 0, 1)
    put(y, pipe * e * (.5 + .5 * u), 0, .26)
    put(y, bp(noise(n), 900, 5200) * e * (.35 + .65 * np.sin(np.pi * u) ** 2), 0, .42)
    roll_ = bp(noise(n), 1900, 3300) * (.5 + .5 * np.sin(sweep(26 + 30 * u, n)))      # and it rolls while it flies
    put(y, roll_ * e, 0, .30)
    return y


@sfx(db=-16.5, stereo=True)
def magnet():
    """a switch, a hum, and then the ball is no longer interested in the floor"""
    T = 1.9
    n = secs(T)
    i = np.arange(n) / SR
    y = Z(T)
    put(y, thunk(190, 58, .045, .25), 0, 1.3); put(y, ring([610, 1130, 1720], .018, .12, 73), 0, .6); put(y, click(1400, .004, .03), 0, .8)
    f = 65.4 * 2 ** (1.0 * np.clip((i - .12) / 1.2, 0, 1) ** 1.6)
    hum = sum(g * np.sin(sweep(f * m, n)) for m, g in ((1, 1.0), (2, .7), (3, .5), (4, .22), (5, .28), (7, .12)))
    hum *= np.minimum(i / .10, 1) * np.clip((1.45 - i) / .35, 0, 1) * (.78 + .22 * np.sin(sweep(9 + 16 * np.clip(i / 1.3, 0, 1), n)))
    put(y, np.tanh(hum * .8), 0, .34)
    for q in range(17):
        # up it goes
        put(y, nt("glass", [72, 74, 79, 81, 84][q % 5] + 12 * (q // 5), .07, .45 + .03 * q), secs(.16 + 1.12 * (q / 17) ** .82), .20)
    for q, m in enumerate(["C4", "G4", "D5", "A5"]): put(y, nt("choir", m, .85, .7), secs(.55 + .10 * q), .20)
    return wet(y, .34, 2.4, .8, dly=.18)


@sfx(db=-18)
def stool():
    """toadstools are softer than they look"""
    n = secs(.16)
    i = np.arange(n) / SR
    boing_ = np.sin(sweep(150 + 330 * np.minimum(i / .05, 1) ** .7 + 26 * np.sin(2 * np.pi * 31 * i), n)) * np.minimum(i / .003, 1) * np.exp(-i / .045)
    return mix(.52, (0, boing_, .75), (.004, nt("kalimba", "C5", .16, .95), .85), (.012, nt("glass", "C6", .10, .6), .32), (.055, nt("kalimba", "G5", .10, .55), .22), (0, thunk(170, 90, .02, .1), .5))


@sfx(db=-18, stereo=True)
def feather():
    """down again. It takes its time"""
    T = 1.7
    n = secs(T)
    i = np.arange(n) / SR
    a = 2 * np.pi * 1.35 * i + .6
    side = .5 + .40 * np.sin(a)
    e = np.minimum(i / .10, 1) * np.clip((1.45 - i) / .5, 0, 1)
    x = bp(noise(n), 380, 1900) * (.25 + .75 * np.abs(np.cos(a)) ** 1.4) * e * .55
    y = np.stack([x * (1 - side), x * side], 1)
    for q, (t, m) in enumerate(((.02, "D6"), (.24, "A5"), (.44, "B5"), (.66, "G5"), (.86, "A5"), (1.06, "E5"), (1.26, "D5"))):
        g, k = nt("glass", m, .14, .75) * .5, nt("kalimba", N(m) - 12, .12, .7) * .5
        w = .5 + .34 * (-1) ** q
        for c, v in ((0, 1 - w), (1, w)): put(y[:, c], g, secs(t), v); put(y[:, c], k, secs(t), v)
    for c in range(2): put(y[:, c], thunk(120, 70, .03, .15), secs(1.30), .55)
    ir = reverb_ir(2.0, 5200)
    return y + .30 * np.stack([fftconvolve(y[:, c], ir[:, c])[:n] for c in range(2)], 1)


@sfx(db=-18.5)
def creak():
    """an island that has thought about it and would like to be alone"""
    y = Z(1.15)
    put(y, _stick(.92, (205, 128), (46, 19), 74), 0, .95); put(y, _stick(.80, (410, 300), (31, 15), 75), secs(.07), .38)
    n = secs(1.0)
    i = np.arange(n) / SR
    put(y, np.sin(sweep(74 - 22 * i, n) + .9 * np.sin(sweep(148 - 40 * i, n))) * np.sin(np.pi * np.clip(i, 0, 1)) ** 1.4, 0, .26)
    return y


@sfx(db=-15.5)
def slap():
    """an arm that never was one, falling flat"""
    y = Z(.62)
    put(y, _stick(.07, (520, 760), (70, 130), 76), 0, .5)
    k = secs(.07)
    whack = mix(.34, (0, thunk(330, 78, .036, .26), 1.3), (0, bp(noise(k), 480, 4600) * expd(k, .010), 1.2), (0, ring([266, 548, 910, 1420, 2380], .030, .22, 77), .9))
    for t, g in ((.075, 1.0), (.176, .26), (.236, .13), (.274, .06)): put(y, whack, secs(t), g)
    return y


@sfx(db=-16.5)
def trap():
    """there was a floor here"""
    y = Z(.95)
    put(y, click(2100, .0022, .03), 0, 1.0); put(y, ring([1520, 2610, 3880], .010, .07, 78), 0, .7)
    leaf = mix(.26, (0, thunk(270, 92, .026, .18), 1.1), (0, ring([348, 742, 1240, 1980], .022, .16, 79), .8), (0, click(1300, .003), .5))
    for t, g in ((.030, 1.0), (.062, .8), (.160, .30), (.232, .16)): put(y, leaf, secs(t), g)
    n = secs(.80)
    i = np.arange(n) / SR
    # whatever stood on it can be heard for a while
    fall = np.sin(sweep(930 * np.exp(-i / .46), n) + 5.0 * i * np.sin(2 * np.pi * 7 * i)) * np.minimum(i / .02, 1) * np.exp(-i / .30)
    put(y, fall, secs(.05), .34); put(y, bp(noise(n), 90, 460) * np.minimum(i / .05, 1) * np.exp(-i / .20), secs(.04), .9)
    return y


@sfx(db=-17)
def pop():
    """and there it is again"""
    n = secs(.09)
    i = np.arange(n) / SR
    cork = np.sin(sweep(170 + 1150 * (i / .09) ** 1.7, n)) * np.minimum(i / .002, 1) * np.exp(-i / .030)
    return mix(.40, (0, cork, 1.1), (0, thunk(240, 105, .018, .1), .8), (.004, whoosh(.22, 700, 3600, 1.7, 1.2), .8), (.018, ring([1190, 2070, 3350], .020, .14, 80), .35))


@sfx(db=-17.5)
def barrel():
    """its eye, but further out. Three pieces, one inside the other"""
    y = Z(.98)
    n = secs(.70)
    i = np.arange(n) / SR
    put(y, bp(noise(n), 700, 3000) * (.4 + .6 * np.sin(sweep(52 + 40 * i, n)) ** 2) * np.sin(np.pi * np.clip(i / .70, 0, 1)) ** .6, 0, .32)
    put(y, np.sin(sweep(170 + 230 * i, n) + .7 * np.sin(sweep(340 + 460 * i, n))) * np.minimum(i / .04, 1) * np.minimum((.70 - i) / .05, 1), 0, .14)
    for q, t in enumerate((.10, .32, .56)):
        put(y, ring([520 + 90 * q, 1010 + 180 * q, 1830 + 260 * q, 3090], .040, .26, 81 + q), secs(t), .8); put(y, thunk(210 + 30 * q, 90, .024, .14), secs(t), .8); put(y, click(1800, .002), secs(t), .4)
    put(y, ring([870, 1630, 2790, 4210], .10, .3, 84), secs(.70), .9); put(y, thunk(150, 60, .04, .2), secs(.70), 1.0)
    return y


@sfx(db=-21)
def look():
    """from one thing to the next"""
    n = secs(.055)
    i = np.arange(n) / SR
    servo = np.sin(sweep(420 + 9000 * i, n) + 1.1 * np.sin(sweep(840 + 18000 * i, n))) * np.sin(np.pi * i / .055)
    return mix(.34, (0, servo, .30), (.034, nt("marimba", "C5", .06, .95), .80), (.034, nt("square", "C5", .05, .8), .22), (.034, nt("bell", "C6", .06, .6), .20), (.034, click(2600, .0012), .3))


@sfx(db=-13, stereo=True)
def cannon():
    """it has seen something, and wants you to have it"""
    T = 1.7
    n = secs(T)
    i = np.arange(n) / SR
    y = Z(T)
    put(y, np.sin(sweep(34 + 150 * np.exp(-i / .040), n)) * np.minimum(i / .001, 1) * np.exp(-i / .21), 0, 1.5)
    put(y, lp(noise(n), 1500) * np.exp(-i / .075), 0, 1.7)
    put(y, bp(noise(n), 1200, 7000) * np.exp(-i / .018), 0, 1.0)
    put(y, ring([214, 397, 655, 1010, 1490, 2260], .16, .8, 85), 0, .8)         # the barrel
    k = secs(.62)
    j = np.arange(k) / SR
    put(y, np.sin(sweep(1900 * np.exp(-j / .75) + 260, k)) * np.sin(np.pi * np.clip(j / .62, 0, 1)) ** 1.5, secs(.10), .10)      # and there it goes
    for t, g in ((.34, .22), (.61, .10)): put(y, lp(noise(secs(.3)), 700) * expd(secs(.3), .07), secs(t), g)
    return np.tanh(wet(y, .20, 1.6, .3) * .8)


@sfx(db=-20)
def iris():
    """nine blades that make room for each other"""
    y = Z(.58)
    n = secs(.34)
    i = np.arange(n) / SR
    put(y, bp(noise(n), 1500, 6500) * np.sin(np.pi * i / .34) ** 1.2 * (.55 + .45 * np.sin(sweep(70 - 60 * i, n))), 0, .55)
    for q in range(9): put(y, ring([1710 + 130 * q, 2960 + 170 * q, 4720 + 90 * q], .010, .07, 86 + q), secs(.015 + .034 * q), .34 + .03 * q)
    put(y, ring([930, 1690, 2550], .035, .2, 95), secs(.335), .7); put(y, thunk(180, 90, .02, .1), secs(.335), .7)
    return y


@sfx(db=-18)
def palm():
    """five fingers, one after the other"""
    y = Z(.62)
    for q, t in enumerate((0, .046, .090, .132, .185)):
        f = [640, 560, 500, 455, 360][q]
        put(y, thunk(f, f * .62, .016, .1), secs(t), .75); put(y, ring([f * 1.02, f * 2.71, f * 5.3], .022, .14, 96 + q), secs(t), .60); put(y, click(1500, .0018), secs(t), .25)
    put(y, thunk(150, 84, .05, .25), secs(.20), .9); put(y, nt("marimba", "C4", .18, .9), secs(.20), .40)
    return y


@sfx(db=-17.5)
def throw():
    """underarm, and as far as it can"""
    y = Z(.86)
    put(y, _stick(.16, (300, 430), (60, 95), 101), 0, .45)
    put(y, whoosh(.52, 380, 3400, 1.5, 1.6), secs(.06), 1.5)
    put(y, thunk(290, 130, .02, .12), secs(.20), .8); put(y, ring([430, 1160, 2270], .024, .16, 102), secs(.20), .5)
    n = secs(.50)
    i = np.arange(n) / SR
    put(y, np.sin(sweep(520 + 900 * (i / .5) ** .7, n)) * np.sin(np.pi * i / .5) ** 1.3, secs(.24), .13)
    return y


@sfx(db=-16.5, stereo=True)
def hoop():
    """two rails that were lying there all the time. Now they would rather not"""
    T = 1.7
    n = secs(T)
    i = np.arange(n) / SR
    y = Z(T)
    put(y, ring([830, 1610, 2540, 3870], .030, .2, 103), 0, 1.0); put(y, thunk(170, 80, .03, .15), 0, .8)
    e = np.minimum(i / .22, 1) ** 1.5 * np.exp(-np.maximum(i - .30, 0) / .42)
    bend = 2 ** (.36 * np.minimum(i / .45, 1) ** .7)
    steel = sum(g * np.sin(sweep(261.6 * m * bend, n) + p) * (1 + .4 * np.sin(2 * np.pi * b * i + p)) for m, g, b, p in ((1, .55, 3.1, 0), (2.76, .50, 4.3, 1), (5.40, .36, 5.9, 2), (8.93, .20, 7.4, 3), (13.3, .10, 9.1, 4)))
    put(y, steel * e, 0, .46)
    put(y, bp(noise(n), 2200, 7800) * np.sin(np.pi * np.clip(i / .50, 0, 1)) ** 1.6, 0, .42)
    for q, m in enumerate(["C5", "G5", "D6", "A6"]): put(y, nt("glass", m, .22, .7), secs(.10 + .085 * q), .24)
    return wet(y, .30, 2.4, .6)


@sfx(db=-16.5)
def fling():
    """let go"""
    y = Z(.92)
    n = secs(.75)
    i = np.arange(n) / SR
    put(y, ring([392, 1082, 2117, 3500, 5200], .085, .5, 104), 0, 1.0); put(y, click(2400, .0020), 0, .7); put(y, thunk(220, 100, .02, .1), 0, .8)
    # it comes past, and it is gone
    f = 940 * 2 ** (-1.15 / (1 + np.exp(-(i - .13) / .035)))
    put(y, (np.sin(sweep(f, n)) + .4 * np.sin(sweep(f * 2.01, n))) * np.exp(-((i - .11) / .11) ** 2), 0, .24)
    put(y, whoosh(.62, 2600, 420, 1.4, 1.2), secs(.01), 1.5)
    return y


@sfx(db=-20)
def settle():
    """like a coin: the lower it lies, the faster it goes round, and then it is over"""
    T = 1.18                                    # what src/rings.gd needs for it
    y = Z(T + .30)
    t, q = 0.0, 0
    rap = [ring([1180, 2050, 3390, 5230], .016, .10, 105 + k) for k in range(3)]
    while t < T:
        left = 1 - t / T
        # (one of its sleepers after the other comes down on the wood)
        put(y, rap[q % 3], secs(t), (.30 + .70 * left) * [1.0, .45, .7, .5][q % 4])
        if left > .15: put(y, thunk(150 + 90 * (1 - left), 90, .010, .05), secs(t), .5 * left)
        t += max(TAU_ / 7.5 * np.sqrt(left * .98 + .02) / 8, .007)
        q += 1
    n = secs(T)
    i = np.arange(n) / SR
    # the wood under it hums along, higher and higher
    put(y, np.sin(sweep(np.minimum(86 / np.sqrt(np.maximum(1 - i / T, 0) + .02), 620), n)) * (i / T) ** .7 * np.minimum((T - i) / .012, 1), 0, .30)
    put(y, ring([612, 1140, 2210], .030, .2, 108), secs(T), .75); put(y, thunk(190, 95, .02, .1), secs(T), .9)
    return y


@sfx(db=-25)
def whirl():
    """three discs in the floor that have somewhere else to be"""
    n = secs(1.0)
    i = np.arange(n) / SR
    air = _loop(n, lambda m: bp(noise(m), 180, 1300)) * (.35 + .65 * (.5 + .5 * np.cos(2 * np.pi * 6 * i)) ** 2)
    high = _loop(n, lambda m: bp(noise(m), 1700, 4200)) * (.5 + .5 * np.cos(2 * np.pi * 6 * i + .7)) ** 4
    motor = np.sin(2 * np.pi * 66 * i + .9 * np.sin(2 * np.pi * 132 * i)) + .45 * np.sin(2 * np.pi * 199 * i) + .22 * np.sin(2 * np.pi * 401 * i + .6 * np.sin(2 * np.pi * 6 * i))
    return air * 1.1 + high * .35 + motor * .20 * (.8 + .2 * np.cos(2 * np.pi * 6 * i))


@sfx(db=-24)
def bowl():
    """a finger round the rim of a glass. It is in C, like everything else"""
    n = secs(2.0)
    i = np.arange(n) / SR
    y = np.zeros(n)
    # (everything here goes round a whole number of times, so that it never begins and never ends)
    for m, g, b in ((1, 1.0, 1), (2.0, .50, 3), (2.76, .30, 2), (3.0, .16, 4), (5.42, .16, 5), (8.94, .05, 7)):
        f = round(523.25 * m * 2.0) / 2.0
        for d, w in ((0, .62), (b * .5, .38)): y += g * w * np.sin(2 * np.pi * (f + d) * i + 1.7 * m + d)
    rub = _loop(n, lambda m: bp(noise(m), 1000, 4400)) * (.4 + .6 * np.sin(np.pi * i) ** 2)
    return y * (.86 + .14 * np.cos(np.pi * 2 * i)) + rub * .10


def main():
    os.makedirs(OUT, exist_ok=True)
    rep, size = [], 0
    only = sys.argv[2:]
    for name, (f, db, st) in S.items():
        if only and name not in only: continue
        y = f()
        if y.ndim == 1 and st: y = np.stack([y, y], 1)
        if y.ndim == 2 and not st: y = y.mean(1)
        # brighten a touch, trim the silence behind it
        if name not in ("roll", "rail", "rain", "lift", "belt", "whirl", "bowl"):
            e = np.abs(y).max(1) if y.ndim == 2 else np.abs(y)
            pk = e.max()
            last = np.where(e > pk * .004)[0][-1]
            y = y[:last + 1]
            k = min(secs(.012), len(y) // 4)
            fd = np.linspace(1, 0, k)
            y[-k:] *= fd[:, None] if y.ndim == 2 else fd
        # short sounds are balanced on their loudest 50 ms, long ones on loudness
        w = secs(.05)
        p = (y ** 2).mean(1) if y.ndim == 2 else y ** 2
        r = np.sqrt(np.convolve(p, np.ones(w) / w, "same").max())
        g = 10 ** ((db + 5) / 20) / (r + 1e-9)
        y = y * g
        pk = np.abs(y).max()
        if pk > .92:
            y = np.tanh(y / pk * 1.5) / np.tanh(1.5) * .92
        save(f"{OUT}/{name}.wav", y)
        size += os.path.getsize(f"{OUT}/{name}.wav")
        rep.append(f"{name} {len(y) / SR:.2f}s pk{np.abs(y).max():.2f}")
    print("  ".join(rep))
    print(len(only or S), "sounds", size // 1024, "KB")


if __name__ == "__main__":
    main()
