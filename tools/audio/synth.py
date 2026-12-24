"""A four-operator FM synthesizer, a drum chip, and a few honest effects.

The 1986 machines spoke through a YM2151: eight voices, each four sine waves
bending one another. This is that idea, written again from nothing.
"""
import os, tempfile
import numpy as np
from numba import njit
from scipy.signal import butter, sosfilt, sosfiltfilt

SR = 44100
RAW = os.environ.get("RAW", os.path.join(tempfile.gettempdir(), "heliotrope-audio"))   # unencoded renders go here
rng = np.random.default_rng(1986)

NAMES = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def N(s):
    """'F#4' -> midi number"""
    if not isinstance(s, str):
        return s
    k = NAMES[s[0]]
    i = 1
    while s[i] in "#b":
        k += 1 if s[i] == "#" else -1
        i += 1
    return k + 12 * (int(s[i:]) + 1)


def hz(m):
    return 440.0 * 2 ** ((m - 69) / 12.0)


@njit(cache=True, fastmath=True)
def _fm(freq, n_on, n_tot, ratio, detune, level, A, D, S, R, D2, alg, fb, vib, vrate, vdelay, bend, btime, glide_from, gtime, sr):
    out = np.zeros(n_tot)
    ph = np.zeros(4)
    env = np.zeros(4)
    stage = np.zeros(4, np.int64)
    ka = np.exp(-1.0 / (np.maximum(A, 1e-4) * sr * 0.35))
    kd = np.exp(-1.0 / (np.maximum(D, 1e-4) * sr))
    kr = np.exp(-1.0 / (np.maximum(R, 1e-4) * sr))
    kd2 = np.exp(-1.0 / (np.maximum(D2, 1e-4) * sr))
    f1 = 0.0
    f2 = 0.0
    o = np.zeros(4)
    two = 2 * np.pi
    for i in range(n_tot):
        t = i / sr
        f = freq
        if glide_from > 0.0:
            g = np.exp(-t / max(gtime, 1e-4))
            f = freq * (glide_from / freq) ** g
        if bend != 0.0:
            f *= 2.0 ** (bend / 12.0 * np.exp(-t / btime))
        if vib > 0.0:
            v = min(max((t - vdelay) / 0.25, 0.0), 1.0)
            f *= 2.0 ** (vib * v * np.sin(two * vrate * t) / 12.0)
        for k in range(4):
            if i < n_on:
                if stage[k] == 0:
                    env[k] = 1.15 + (env[k] - 1.15) * ka[k]
                    if env[k] >= 1.0:
                        env[k] = 1.0
                        stage[k] = 1
                elif stage[k] == 1:
                    env[k] = S[k] + (env[k] - S[k]) * kd[k]
                    if env[k] - S[k] < 0.004:
                        stage[k] = 2
                else:
                    env[k] *= kd2[k]
            else:
                env[k] *= kr[k]
            ph[k] += two * (f * ratio[k] + detune[k]) / sr
        e = env * level
        fbk = fb * (f1 + f2) * 0.5
        o1 = np.sin(ph[0] + fbk)
        f2 = f1
        f1 = o1
        m1 = o1 * e[0]
        if alg == 0:      # 1>2>3>4
            m2 = np.sin(ph[1] + m1) * e[1]
            m3 = np.sin(ph[2] + m2) * e[2]
            y = np.sin(ph[3] + m3) * e[3]
        elif alg == 1:    # (1+2)>3>4
            m2 = np.sin(ph[1]) * e[1]
            m3 = np.sin(ph[2] + m1 + m2) * e[2]
            y = np.sin(ph[3] + m3) * e[3]
        elif alg == 2:    # (1 + 2>3)>4
            m2 = np.sin(ph[1]) * e[1]
            m3 = np.sin(ph[2] + m2) * e[2]
            y = np.sin(ph[3] + m1 + m3) * e[3]
        elif alg == 3:    # (1>2 + 3)>4
            m2 = np.sin(ph[1] + m1) * e[1]
            m3 = np.sin(ph[2]) * e[2]
            y = np.sin(ph[3] + m2 + m3) * e[3]
        elif alg == 4:    # 1>2 + 3>4
            y = np.sin(ph[1] + m1) * e[1]
            m3 = np.sin(ph[2]) * e[2]
            y += np.sin(ph[3] + m3) * e[3]
        elif alg == 5:    # 1>(2,3,4)
            y = np.sin(ph[1] + m1) * e[1] + np.sin(ph[2] + m1) * e[2] + np.sin(ph[3] + m1) * e[3]
        elif alg == 6:    # 1>2 + 3 + 4
            y = np.sin(ph[1] + m1) * e[1] + np.sin(ph[2]) * e[2] + np.sin(ph[3]) * e[3]
        else:
            y = m1 + np.sin(ph[1]) * e[1] + np.sin(ph[2]) * e[2] + np.sin(ph[3]) * e[3]
        out[i] = y
    return out


class Patch:
    def __init__(s, alg, ratio, level, A, D, S, R, D2=(9, 9, 9, 9), detune=(0, 0, 0, 0), fb=0.0, vib=0.0, vrate=5.5, vdelay=0.25,
                 bend=0.0, btime=0.03, carriers=None, vel_mod=0.6, ks=0.35, gain=1.0):
        f = lambda x: np.array(x, float)
        s.alg, s.ratio, s.level, s.A, s.D, s.S, s.R, s.D2, s.detune = alg, f(ratio), f(level), f(A), f(D), f(S), f(R), f(D2), f(detune)
        s.fb, s.vib, s.vrate, s.vdelay, s.bend, s.btime = fb, vib, vrate, vdelay, bend, btime
        s.vel_mod, s.ks, s.gain = vel_mod, ks, gain
        s.carriers = carriers if carriers is not None else {0: [3], 1: [3], 2: [3], 3: [3], 4: [1, 3], 5: [1, 2, 3], 6: [1, 2, 3], 7: [0, 1, 2, 3]}[alg]

    def note(s, m, dur, vel=1.0, tail=None, glide=None, gtime=0.05, vib=None):
        m = N(m)
        f = hz(m)
        if tail is None:
            tail = float(np.clip(max(s.R[c] for c in s.carriers) * 6.5, 0.03, 4.0))
        n_on = max(int(dur * SR), 8)
        n_tot = n_on + int(tail * SR)
        lv = s.level.copy()
        for k in range(4):
            if k not in s.carriers:
                # high notes get darker, soft notes get rounder: the way real things do
                lv[k] *= (1.0 - s.vel_mod * (1.0 - vel)) * 2 ** (-(m - 60) / 12.0 * s.ks)
            else:
                lv[k] *= vel
        rate = 2 ** (-(m - 60) / 12.0 * 0.35)
        y = _fm(f, n_on, n_tot, s.ratio, s.detune, lv, s.A, s.D * rate, s.S, s.R, s.D2 * rate, s.alg, s.fb,
                s.vib if vib is None else vib, s.vrate, s.vdelay, s.bend, s.btime, hz(N(glide)) if glide is not None else -1.0, gtime, SR)
        k = min(int(0.004 * SR), n_tot)
        y[-k:] *= np.linspace(1, 0, k)
        return y * s.gain


P = {
    # low things
    "bass": Patch(3, (1, 1, 3, 1), (2.4, 2.3, 1.4, 1.0), (.001, .001, .001, .002), (.16, .22, .05, .5), (.18, .25, .0, .75), (.04, .05, .04, .05), fb=0.9, vel_mod=.7, gain=.95),
    "slap": Patch(2, (1, 5, 2, 1), (2.6, 1.2, 1.0, 1.0), (.001, .001, .001, .001), (.09, .03, .07, .35), (.12, .0, .06, .5), (.03, .02, .03, .04), fb=1.6, vel_mod=.85, gain=.95),
    "sub": Patch(4, (1, 1, 2, 1), (.9, .8, 1.0, .5), (.01, .01, .01, .008), (.4, .9, .12, .8), (.4, .8, .05, .7), (.08, .10, .05, .09), gain=1.0),
    "fretless": Patch(3, (1, 2, 1, 1), (.9, 1.0, 1.4, 1.0), (.03, .01, .012, .008), (.5, .15, .5, 1.2), (.4, .1, .35, .7), (.08, .06, .08, .10), fb=.4, vib=.12, vrate=4.6, vdelay=.3, bend=-.35, btime=.035, gain=.95),
    "growl": Patch(1, (1, 1.0, 2, 1), (1.6, 1.1, 1.5, 1.0), (.001, .001, .002, .001), (.12, .12, .16, .3), (.4, .3, .35, .8), (.03, .03, .03, .035), fb=1.9, detune=(0, .7, 0, 0), gain=.85),
    # keys
    "epiano": Patch(4, (14, 1, 1, 1), (.80, .62, 1.15, .60), (.001, .002, .001, .002), (.12, 1.6, .55, 1.9), (0, .0, .08, .0), (.12, .16, .12, .16), detune=(0, .35, 0, -.35), vel_mod=.9, ks=.5, gain=.8),
    "clav": Patch(1, (3, 7, 1, 1), (1.2, .5, 1.5, 1.0), (.001, .001, .001, .001), (.05, .02, .12, .22), (.05, 0, .08, .12), (.02, .02, .03, .03), fb=1.2, vel_mod=.8, gain=.75),
    "piano": Patch(4, (1, 1, 3, 1), (2.0, .7, 1.0, .55), (.001, .001, .001, .001), (.25, .9, .08, 1.0), (.1, .0, .0, .0), (.08, .12, .05, .12), detune=(0, .25, 0, -.25), fb=.8, vel_mod=.8, ks=.6, gain=.85),
    # struck and plucked
    "bell": Patch(4, (3.5, 1, 1.41, 2.0), (1.6, .7, 1.2, .30), (.001, .001, .001, .001), (.9, 1.5, .7, 1.1), (0, 0, 0, 0), (.5, .7, .4, .5), ks=.6, vel_mod=.7, gain=.7),
    "glass": Patch(4, (4, 1, 7.02, 3), (1.1, .75, .6, .26), (.001, .002, .001, .001), (.35, 1.1, .18, .6), (0, 0, 0, 0), (.3, .55, .2, .4), detune=(0, .4, 0, -.5), ks=.6, gain=.75),
    "kalimba": Patch(4, (5.0, 1, 1, 2.01), (1.25, .8, .5, .22), (.001, .001, .001, .001), (.05, .42, .1, .2), (0, 0, 0, 0), (.06, .22, .05, .1), ks=.5, vel_mod=.8, gain=.9),
    "marimba": Patch(4, (3.93, 1, 9.2, 4), (.9, .85, .3, .14), (.001, .001, .001, .001), (.035, .26, .02, .08), (0, 0, 0, 0), (.04, .14, .02, .05), ks=.5, gain=.9),
    "harp": Patch(4, (2, 1, 3, 1), (1.7, .7, 1.1, .4), (.001, .001, .001, .001), (.22, .8, .12, .7), (0, 0, 0, 0), (.15, .35, .1, .3), detune=(0, .3, 0, -.3), ks=.6, gain=.85),
    # sustained
    "strings": Patch(4, (1, 1, 1, 1), (1.7, .55, 1.7, .55), (.28, .22, .30, .24), (1, 1, 1, 1), (.8, .9, .8, .9), (.35, .38, .35, .38), detune=(0, .9, 0, -.8), fb=.7, vib=.06, vrate=5.0, ks=.6, gain=.6),
    "choir": Patch(5, (1, 1, 5, 7), (.55, .62, .20, .10), (.20, .16, .20, .22), (1, 1, 1, 1), (.7, .9, .85, .8), (.30, .36, .32, .30), detune=(0, .6, -.7, .4), vib=.10, vrate=5.2, vdelay=.2, ks=.5, gain=.65),
    "pad": Patch(4, (2, 1, 1, 1), (.75, .6, 1.0, .55), (.5, .35, .6, .4), (2, 2, 2, 2), (.6, .9, .7, .9), (.6, .6, .6, .6), detune=(0, .5, 0, -.6), ks=.5, gain=.6),
    "brass": Patch(3, (1, 1, 1, 1), (1.3, 1.7, 2.1, 1.0), (.03, .045, .05, .018), (.3, .35, .4, .4), (.65, .55, .6, .85), (.05, .06, .06, .07), detune=(0, .5, -.4, 0), fb=1.1, vib=.10, vrate=5.3, vdelay=.28, bend=-.25, btime=.03, ks=.45, vel_mod=.75, gain=.8),
    "lead": Patch(4, (2, 1, 1, 1), (1.6, .62, 1.9, .52), (.004, .006, .004, .006), (.3, .5, .3, .5), (.6, .8, .5, .8), (.05, .07, .05, .07), detune=(0, 1.0, 0, -.9), fb=.6, vib=.16, vrate=5.6, vdelay=.18, ks=.5, gain=.75),
    "square": Patch(4, (2, 1, 2, 2), (1.25, .75, .7, .14), (.002, .002, .002, .002), (.2, .5, .2, .3), (.7, .75, .4, .4), (.03, .05, .03, .04), fb=.0, vib=.14, vrate=6.0, vdelay=.14, ks=.55, gain=.75),
    "flute": Patch(4, (1, 1, 2, 1), (.62, .80, .55, .18), (.03, .045, .02, .05), (.3, .6, .3, .4), (.7, .9, .5, .8), (.06, .09, .06, .08), vib=.18, vrate=5.0, vdelay=.22, bend=-.18, btime=.05, ks=.3, gain=.85),
    "ondes": Patch(4, (1, 1, 2, 1), (.8, .75, .4, .24), (.05, .06, .05, .08), (.6, .9, .6, .9), (.8, .95, .7, .9), (.18, .20, .18, .20), detune=(0, 0, .3, .5), vib=.24, vrate=5.4, vdelay=.25, ks=.3, gain=.85),
    "fear": Patch(3, (1, 1.5, 1, 1), (1.1, .8, 1.3, 1.0), (.002, .003, .003, .003), (.4, .4, .4, .5), (.7, .6, .6, .85), (.04, .05, .05, .05), detune=(0, 1.6, -1.2, 0), fb=1.1, vib=.14, vrate=6.4, vdelay=.1, ks=.55, gain=.7),
}


# -------------------------------------------------------------------- filters
def lp(x, f, order=2):
    return sosfilt(butter(order, min(f, SR * .49), "low", fs=SR, output="sos"), x, axis=0)


def hp(x, f, order=2):
    return sosfilt(butter(order, f, "high", fs=SR, output="sos"), x, axis=0)


def bp(x, lo, hi, order=2):
    return sosfilt(butter(order, (lo, min(hi, SR * .49)), "band", fs=SR, output="sos"), x, axis=0)


def noise(n):
    return rng.uniform(-1, 1, n)


def expd(n, t):
    return np.exp(-np.arange(n) / (t * SR))


def secs(t):
    return int(t * SR)


def sweep(f, n):
    """phase of an oscillator whose frequency follows f (array of hz)"""
    return 2 * np.pi * np.cumsum(f) / SR


def crunch(x, rate=20000, bits=9):
    """hold and quantise, like a one-dollar DAC"""
    k = SR / rate
    idx = (np.floor(np.arange(len(x)) / k) * k).astype(int)
    y = x[np.clip(idx, 0, len(x) - 1)]
    q = 2 ** (bits - 1)
    return np.round(y * q) / q


# ---------------------------------------------------------------------- drums
def kick(v=1.0, f0=150, f1=46, t=.16, click=.35):
    n = secs(.38)
    f = f1 + (f0 - f1) * np.exp(-np.arange(n) / (.022 * SR))
    y = np.sin(sweep(f, n)) * expd(n, t)
    y += click * hp(noise(n), 2500) * expd(n, .003)
    return np.tanh(crunch(y, 26000, 10) * 1.5) * v * .9


def snare(v=1.0, tone=190, t=.10, bright=1.0):
    n = secs(.32)
    y = .55 * np.sin(sweep(tone * (1 + .5 * expd(n, .01)), n)) * expd(n, .055)
    y += .35 * np.sin(sweep(tone * 1.62 * (1 + .3 * expd(n, .01)), n)) * expd(n, .035)
    y += .8 * bp(noise(n), 1200, 9000) * expd(n, t) * bright
    return np.tanh(crunch(y, 22000, 9) * 1.6) * v * .75


def clap(v=1.0):
    n = secs(.30)
    e = np.zeros(n)
    for k, d in enumerate([0, .011, .021, .031]):
        a = secs(d)
        e[a:] = np.maximum(e[a:], expd(n - a, .006 if k < 3 else .07))
    return crunch(bp(noise(n), 800, 5200) * e, 22000, 9) * v * 1.1


METAL = np.array([2.0, 3.0, 4.16, 5.43, 6.79, 8.21]) * 215


def hat(v=1.0, t=.028):
    n = secs(max(t * 6, .05))
    i = np.arange(n) / SR
    y = sum(np.sign(np.sin(2 * np.pi * f * 1.9 * i + k)) for k, f in enumerate(METAL)) / 6
    y = hp(y + .5 * noise(n), 7000, 4) * expd(n, t)
    return y * v * .85


def shaker(v=1.0):
    n = secs(.09)
    e = np.minimum(np.arange(n) / (.018 * SR), 1) * expd(n, .025)
    return hp(noise(n), 6000) * e * v * .62


def tom(m, v=1.0, t=.16):
    n = secs(.45)
    f = hz(N(m))
    y = np.sin(sweep(f * (1 + .75 * expd(n, .025)), n)) * expd(n, t)
    y += .22 * bp(noise(n), 300, 2500) * expd(n, .02)
    return np.tanh(crunch(y, 18000, 9) * 1.7) * v * .75


def rim(v=1.0):
    n = secs(.08)
    i = np.arange(n) / SR
    y = np.sin(2 * np.pi * 1720 * i) * expd(n, .009) + .7 * np.sin(2 * np.pi * 820 * i) * expd(n, .014) + .3 * noise(n) * expd(n, .002)
    return crunch(y, 22000, 9) * v * .5


def crash(v=1.0, t=.7):
    n = secs(2.2)
    i = np.arange(n) / SR
    y = sum(np.sin(2 * np.pi * f * 2.37 * i + 3 * np.sin(2 * np.pi * f * 1.41 * i)) for f in METAL) / 6
    y = hp(y * .6 + noise(n), 3500) * expd(n, t)
    return y * v * .32


def typekey(v=1.0, seed=0):
    r = np.random.default_rng(seed)
    n = secs(.07)
    f = r.uniform(1600, 2600)
    i = np.arange(n) / SR
    y = hp(noise(n), 1800) * expd(n, .004) + .5 * np.sin(2 * np.pi * f * i) * expd(n, .008) + .4 * np.sin(2 * np.pi * 240 * i) * expd(n, .012)
    a = secs(.024)
    y[a:] += .35 * hp(noise(n - a), 2500) * expd(n - a, .003)
    return crunch(y, 24000, 9) * v * .42


def ding(v=1.0):
    n = secs(1.6)
    i = np.arange(n) / SR
    y = sum(a * np.sin(2 * np.pi * f * i) * expd(n, t) for f, a, t in [(2093, .6, .5), (2093 * 2.76, .25, .22), (2093 * 5.4, .12, .09), (2101, .4, .45)])
    return y * v * .30


# -------------------------------------------------------------------- effects
def chorus(x, depth=.0022, rate=.6, base=.012, mix=.5):
    """mono in, stereo out: two slow tape machines that disagree"""
    n = len(x)
    i = np.arange(n)
    out = []
    for ph in (0, np.pi * .5):
        d = (base + depth * np.sin(2 * np.pi * rate * i / SR + ph)) * SR
        p = i - d
        a = np.floor(p).astype(int)
        f = p - a
        y = x[a % n] * (1 - f) + x[(a + 1) % n] * f
        out.append(x * (1 - mix * .5) + y * mix)
    return np.stack(out, 1)


_ir = {}


def reverb_ir(t=2.2, bright=5200, pre=.018, width=1.0):
    key = (t, bright, pre, width)
    if key in _ir:
        return _ir[key]
    n = secs(t * 1.25)
    r = np.random.default_rng(233)
    y = np.zeros((n, 2))
    for c in range(2):
        w = r.normal(0, 1, n)
        lowb = sosfilt(butter(2, 900, "low", fs=SR, output="sos"), w)
        mid = sosfilt(butter(2, (900, 3200), "band", fs=SR, output="sos"), w)
        top = sosfilt(butter(2, (3200, bright), "band", fs=SR, output="sos"), w)
        i = np.arange(n) / SR
        y[:, c] = lowb * 10 ** (-3 * i / t) + mid * 10 ** (-3 * i / (t * .75)) + top * 10 ** (-3 * i / (t * .42))
    y *= np.minimum(np.arange(n) / (.012 * SR), 1)[:, None]
    # a few early walls
    for d, g in [(.011, .5), (.017, .42), (.023, .36), (.031, .3), (.041, .22)]:
        y[secs(d), r.integers(0, 2)] += g * 14
    y = np.vstack([np.zeros((secs(pre), 2)), y])
    y = hp(y, 180)
    y /= np.sqrt((y ** 2).sum(0)).mean()
    _ir[key] = y
    return y


def circ_conv(x, ir):
    """convolve on a circle, so a loop's tail lands on its own beginning"""
    n = len(x)
    k = np.zeros((n, 2))
    for a in range(0, len(ir), n):
        seg = ir[a:a + n]
        k[:len(seg)] += seg
    if x.ndim == 1:
        x = np.stack([x, x], 1)
    return np.fft.irfft(np.fft.rfft(x, axis=0) * np.fft.rfft(k, axis=0), n, axis=0)


def circ_delay(x, t, fb=.4, n=7, damp=4200, cross=True):
    if x.ndim == 1:
        x = np.stack([x, x], 1)
    X = np.fft.rfft(x, axis=0)
    f = np.fft.rfftfreq(len(x), 1 / SR)
    H = 1 / (1 + (f / damp) ** 2)
    H *= (f / 160) ** 2 / (1 + (f / 160) ** 2)
    out = np.zeros_like(x)
    cur = X
    g = 1.0
    for k in range(1, n + 1):
        cur = cur * H[:, None]
        g *= fb
        y = np.roll(np.fft.irfft(cur, len(x), axis=0), int(t * SR * k), axis=0) * g
        out += y[:, ::-1] if (cross and k % 2) else y
    return out


def pan(x, p):
    """p: -1 left .. 1 right, constant power"""
    a = (p + 1) * np.pi / 4
    return np.stack([x * np.cos(a), x * np.sin(a)], 1) * 1.2


def add(buf, x, at, g=1.0):
    """mix x into a circular buffer"""
    n = len(buf)
    at %= n
    k = 0
    while k < len(x):
        m = min(n - at, len(x) - k)
        buf[at:at + m] += x[k:k + m] * g
        k += m
        at = 0


def put(buf, x, at, g=1.0):
    """mix x into a straight buffer, growing never"""
    m = min(len(buf) - at, len(x))
    if m > 0:
        buf[at:at + m] += x[:m] * g


def loud(x):
    """integrated loudness, roughly LUFS (K-weighting by two shelves)"""
    y = x if x.ndim == 2 else np.stack([x, x], 1)
    # ITU-R BS.1770 at 48k is close enough at 44.1k for balancing
    from scipy.signal import lfilter
    b1, a1 = [1.53512485958697, -2.69169618940638, 1.19839281085285], [1.0, -1.69065929318241, 0.73248077421585]
    b2, a2 = [1.0, -2.0, 1.0], [1.0, -1.99004745483398, 0.99007225036621]
    y = lfilter(b2, a2, lfilter(b1, a1, y, axis=0), axis=0)
    bl = secs(.4)
    hop = secs(.1)
    if len(y) < bl:
        y = np.vstack([y, np.zeros((bl - len(y) + 1, 2))])
    z = np.array([(y[a:a + bl] ** 2).mean(0).sum() for a in range(0, len(y) - bl, hop)])
    L = -.691 + 10 * np.log10(z + 1e-12)
    g = z[L > -70]
    if len(g) == 0:
        return -70.0
    rel = -.691 + 10 * np.log10(g.mean()) - 10
    g = z[L > max(rel, -70)]
    return float(-.691 + 10 * np.log10(g.mean() + 1e-12))


def soft(x, drive=1.0):
    return np.tanh(x * drive) / np.tanh(drive)


@njit(cache=True)
def _comp(x, thr, ratio, att, rel, warm):
    n = len(x)
    out = np.empty_like(x)
    e = 0.0
    g = 1.0
    for ps in range(2 if warm else 1):       # one silent lap, so the loop point agrees with itself
        for i in range(n):
            p = max(abs(x[i, 0]), abs(x[i, 1]))
            k = att if p > e else rel
            e = p + (e - p) * k
            g = 1.0 if e < thr else (e / thr) ** (1.0 / ratio - 1.0)
            out[i, 0] = x[i, 0] * g
            out[i, 1] = x[i, 1] * g
    return out


def comp(x, thr=.35, ratio=2.5, att=.006, rel=.14, loop=True):
    return _comp(x, thr, ratio, np.exp(-1 / (att * SR)), np.exp(-1 / (rel * SR)), loop)


def save(path, x, peak=None):
    from scipy.io import wavfile
    if peak:
        x = x / (np.abs(x).max() + 1e-9) * peak
    wavfile.write(path, SR, (np.clip(x, -1, 1) * 32767).astype(np.int16))
