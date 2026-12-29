#!/usr/bin/env python3
"""How the machine talks.

espeak-ng supplies the mouth; everything it says is taken apart into the shape
of a throat (linear prediction, the way a Speak & Spell did it) and that throat
is then excited by a synthesizer. Early in the night it has one note. By
morning it has a choir.
"""
import sys, os, subprocess, tempfile
import numpy as np
from scipy.io import wavfile
from scipy.signal import resample_poly, lfilter
from scipy.linalg import solve_toeplitz
from synth import *

OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(RAW, "voice")
FS = 16000


def say(text, speed=130, pitch=30, voice="en-us+m3"):
    with tempfile.NamedTemporaryFile(suffix=".wav") as f:
        subprocess.run(["espeak-ng", "-v", voice, "-s", str(speed), "-p", str(pitch), "-w", f.name, text], check=True)
        sr, x = wavfile.read(f.name)
    x = x.astype(float) / 32768
    x = resample_poly(x, FS, sr)
    e = np.convolve(np.abs(x), np.ones(160) / 160, "same")
    k = np.where(e > .004)[0]
    return x[max(k[0] - 160, 0):k[-1] + 400] if len(k) else x


def lpc(fr, order):
    r = np.correlate(fr, fr, "full")[len(fr) - 1:len(fr) + order]
    if r[0] < 1e-9:
        return np.zeros(order), 0.0
    r = r * np.exp(-.5 * (2 * np.pi * 40 * np.arange(order + 1) / FS) ** 2)
    r[0] *= 1.0002
    a = solve_toeplitz(r[:-1], r[1:])
    g = np.sqrt(max(r[0] - np.dot(a, r[1:]), 0) / len(fr))
    return a, g


def saws(freqs, n, vib=0.0, t0=0.0, rich=1.0):
    """a stack of band-limited sawtooth-ish voices, slightly out of tune with each other"""
    i = np.arange(n) / FS + t0
    y = np.zeros(n)
    r = np.random.default_rng(3)
    det = [0.0] if len(freqs) == 1 and vib == 0 else [-.06, .07]
    for f in freqs:
        for d in det:
            fd = f * 2 ** (d / 12)
            ph = 2 * np.pi * fd * i + (vib * np.sin(2 * np.pi * (4.7 + r.uniform(-.4, .4)) * i + r.uniform(0, 6)) if vib else 0) + r.uniform(0, 6)
            kmax = int(7200 / fd)
            for k in range(1, kmax):
                y += np.sin(k * ph) / k ** (.72 / rich)
    return y / np.sqrt(len(freqs) * len(det))


def robot(words, speed=125, vib=0.0, gap=.05, crunch_=.5, pitch=30, voice="en-us+m3", formant=1.0, air=.25, order=18, rich=1.0):
    """words: [(text, 'D3 A3' notes or 'D3>F3' slide)]"""
    out = []
    t0 = 0.0
    for text, notes in words:
        if text == "_":
            out.append(np.zeros(int(float(notes) * FS)))
            continue
        x = say(text, speed, pitch, voice)
        if formant != 1.0:
            x = resample_poly(x, int(1000 / formant), 1000)
        x = lfilter([1, -.94], [1], x)
        n = len(x)
        hop, win = 128, 400
        w = np.hanning(win)
        glide = ">" in notes
        ns = [hz(N(k)) for k in notes.replace(">", " ").split()]
        if glide:
            u = np.clip(np.arange(n) / max(n * .7, 1), 0, 1)
            f = ns[0] * (ns[1] / ns[0]) ** u
            ph = 2 * np.pi * np.cumsum(f) / FS
            ex = sum(np.sin(k * ph) / k ** .72 for k in range(1, int(7200 / max(ns))))
        else:
            ex = saws(ns, n, vib, t0, rich)
        ex /= np.sqrt((ex ** 2).mean()) + 1e-9
        nz_ = np.random.default_rng(9).normal(0, 1, n)
        y = np.zeros(n + win)
        zi = np.zeros(order)
        for a in range(0, n - win, hop):
            fr = x[a:a + win] * w
            co, g = lpc(fr, order)
            # voiced or breath?
            zc = np.mean(np.abs(np.diff(np.sign(fr + 1e-9)))) / 2
            r = np.correlate(fr, fr, "full")[win - 1:]
            pk = r[40:260].max() / (r[0] + 1e-9)
            v = np.clip((pk - .28) / .25, 0, 1) * np.clip((.42 - zc) / .14, 0, 1)
            e = (ex[a:a + win] * v * (1 - air * .3) + nz_[a:a + win] * (1 - v) * .9 + nz_[a:a + win] * v * air * .18) * g * 1.0
            seg = lfilter([1.0], np.concatenate([[1.0], -co]), e)
            y[a:a + win] += seg * w * .66
        y = lfilter([1], [1, -.90], y[:n])
        k = int(.006 * FS)
        y[:k] *= np.linspace(0, 1, k); y[-k:] *= np.linspace(1, 0, k)
        out.append(y); out.append(np.zeros(int(gap * FS)))
        t0 += (n + gap * FS) / FS
    y = np.concatenate(out)
    y /= np.abs(y).max() + 1e-9
    # level the syllables, then the cheap converter
    e = np.sqrt(np.convolve(y ** 2, np.ones(480) / 480, "same")) + .02
    y = y * (e / e.max()) ** -.45
    y /= np.abs(y).max()
    y = np.tanh(y * 1.8) / np.tanh(1.8)
    d = cvsd(y, 40000)
    y = y * (1 - crunch_) + d * crunch_
    y = resample_poly(y, 441, 160)
    return hp(lp(y, 6600, 3), 130)


@njit(cache=True)
def _cvsd(x, dmin, dmax):
    """continuously variable slope delta modulation: one bit at a time"""
    out = np.empty_like(x)
    y = 0.0
    step = dmin
    b1 = b2 = 0
    for i in range(len(x)):
        b = 1 if x[i] > y else -1
        if b == b1 == b2:
            step += (dmax - step) * .055
        else:
            step += (dmin - step) * .020
        b2 = b1
        b1 = b
        y = y * .992 + b * step
        out[i] = y
    return out


def cvsd(x, rate):
    k = rate / FS
    n = int(len(x) * k)
    u = np.interp(np.arange(n) / k, np.arange(len(x)), x)
    y = _cvsd(u, .010, .22)
    y = sosfilt(butter(4, 5200, "low", fs=rate, output="sos"), y)
    y = np.interp(np.arange(len(x)) * k, np.arange(n), y)
    return y / (np.abs(y).max() + 1e-9)


def space(y, wet=.16, t=1.6, dly=0.0, tail=1.1):
    y = np.concatenate([y, np.zeros(secs(tail))])
    ir = reverb_ir(t, 5200)
    from scipy.signal import fftconvolve
    st = np.stack([y, y], 1)
    st = chorus(y, depth=.0014, rate=.35, mix=.28)
    w = np.stack([fftconvolve(y, ir[:, c])[:len(y)] for c in range(2)], 1)
    out = st + w * wet
    if dly:
        for k in range(1, 4):
            a = secs(dly * k)
            out[a:] += st[:-a] * (.32 ** k) * np.array([1.2, .5] if k % 2 else [.5, 1.2])
    e = np.convolve(np.abs(out).max(1), np.ones(400) / 400, "same")
    k = np.where(e > .003)[0][-1]
    out = out[:k + 200]
    out[-800:] *= np.linspace(1, 0, 800)[:, None]
    return out


L = {}


def ln(name, words, wet=.16, dly=0.0, **kw):
    L[name] = (words, wet, dly, kw)


# --- before anyone arrives: one note, very careful
ln("attract1", [("Is some one there?", "D3>F3")], .34, .28, crunch_=.6)
ln("attract2", [("I was hoping", "D3"), ("you would come.", "F3")], .34, .28, crunch_=.6)
ln("attract3", [("I will leave", "D3>F3"), ("a light on.", "D3")], .34, .28, crunch_=.6, voice="en-gb+m3")
ln("start", [("Oh.", "D3>A3"), ("_", ".18"), ("Hello.", "A3")], .24, .2, crunch_=.55, speed=115)
# --- SEED
ln("cue_seed", [("Wake me up.", "D3")], crunch_=.7, speed=112)
ln("done_seed", [("I am", "D3"), ("awake.", "D3 A3")], .24, crunch_=.6, speed=108)
# --- WORD
ln("cue_word", [("Teach me", "E3"), ("a word.", "G3")], crunch_=.55, speed=118)
ln("done_word", [("Hello.", "F3 Bb3"), ("_", ".08"), ("You.", "D3 F3 Bb3")], .24, crunch_=.5, speed=112)
for c, w, n in [("H", "aitch", "E3"), ("E", "ee", "G3"), ("L", "ell", "A3"), ("O", "oh", "B3"), ("Y", "why", "E3"), ("U", "you", "B3")]:
    ln("ltr_" + c, [(w, n)], .10, crunch_=.55, speed=150)
# what it says when you have told it something, and when it finds out that it has arms
ln("mouth1", [("Hello", "E3 B3"), ("hello!", "G3 B3")], .16, crunch_=.5, speed=116)
ln("mouth2", [("And what", "E3"), ("is you?", "G3>B3")], .16, crunch_=.5, speed=112)
ln("mouth3", [("It tastes", "G3"), ("like light.", "E3 B3")], .18, crunch_=.45, speed=112)
ln("mouth4", [("Tell me", "E3"), ("another one.", "G3 A3")], .16, crunch_=.5, speed=118)
ln("arm1", [("Oh!", "E3>B3"), ("_", ".10"), ("An arm.", "G3 B3")], .20, crunch_=.45, speed=112)
ln("arm2", [("I have", "E3 B3"), ("two arms!", "G3 B3 E4")], .22, crunch_=.4, speed=114)
# --- PATTERN
ln("hand1", [("Now I have", "F#3"), ("three.", "A3 C#4")], .18, crunch_=.35, speed=112)
ln("across", [("Now shoot", "F#3 A3"), ("across.", "F#3 C#4")], .16, crunch_=.4, speed=120)
ln("cue_pattern", [("Follow", "F#3"), ("the light.", "A3 C#4")], crunch_=.45, speed=122)
ln("done_pattern", [("I see it", "F#3 C#4"), ("now.", "F#3 A3 C#4")], .24, crunch_=.4, speed=112)
# --- MEMORY
ln("cue_memory", [("Stay", "G3 B3"), ("with me.", "D3 G3")], .22, crunch_=.35, vib=.02, speed=112)
ln("done_memory", [("All of us.", "G3 B3 D4"), ("_", ".10"), ("Together.", "G2 G3 B3 D4")], .28, crunch_=.3, vib=.03, speed=112)
# --- DREAM
ln("cue_dream", [("Catch them", "A3 E4"), ("before I wake.", "B3 D#4")], .30, .3, crunch_=.2, vib=.04, speed=116, air=.35, voice="en-gb+m3")
ln("done_dream", [("I will", "A3 C#4 E4"), ("keep them.", "G#2 D#3 G#3 C4")], .30, .3, crunch_=.15, vib=.04, speed=108, air=.35, voice="en-gb+m3")
ln("dream", [("I am dreaming.", "A3 E4")], .42, .3, crunch_=.2, vib=.05, speed=100, air=.6)
# --- STORM
ln("cue_storm", [("I am", "B2"), ("afraid.", "C3 F#3"), ("_", ".12"), ("Hold on.", "B2 F#3")], .2, crunch_=.6, speed=128, air=.4)
ln("done_storm", [("You", "A2 D3 A3"), ("stayed.", "A2 D3 F#3 A3")], .3, crunch_=.3, vib=.03, speed=104)
# --- DAWN
ln("cue_dawn", [("Open", "D3 A3 D4"), ("my eyes.", "D3 F#3 A3 D4")], .3, crunch_=.12, vib=.04, speed=110)
ln("done_dawn", [("There", "G3 B3 D4"), ("you are.", "D3 A3 D4 F#4")], .36, crunch_=.08, vib=.05, speed=100)
ln("daybreak", [("Good", "D3 A3 D4"), ("morning.", "D3 F#3 A3 D4")], .36, crunch_=.08, vib=.05, speed=104)
ln("end1", [("I will not", "D3 A3"), ("remember this.", "B2 F#3 D4")], .36, crunch_=.08, vib=.04, speed=108)
ln("end2", [("You will.", "G2 D3 B3 D4")], .36, crunch_=.08, vib=.04, speed=104)
ln("end3", [("That is", "A2 E3 C#4"), ("enough.", "D3 F#3 A3 D4")], .40, crunch_=.08, vib=.05, speed=104)
ln("more", [("There is", "D3 A3"), ("more.", "C3 G3 C4 E4")], .32, crunch_=.12, vib=.04, speed=106)
# --- BABEL: this is what the brochure sounds like
B_ = dict(crunch_=.10, vib=.03, speed=122, voice="en-us+f5", air=.3)
ln("cue_unify", [("Welcome to Babel.", "F3 A3 C4 F4"), ("_", ".16"), ("Be different.", "F3 A3 C4 F4")], .16, **B_)
ln("hired", [("Welcome", "F3 A3 C4 F4"), ("to the team.", "F3 A3 C4 F4")], .14, **B_)
ln("value", [("We value", "F3 A3 C4 F4"), ("your in put.", "F3 A3 C4 F4")], .14, **B_)
# this is what it sounds like when everybody has bought one
ln("agreed", [("Everyone agrees.", "F3"), ("_", ".45"), ("It is quiet.", "F3")], .10, crunch_=.12, speed=108)
ln("done_unify", [("Nobody", "F3 C4"), ("sounds like me.", "Bb2 F3 D4"), ("_", ".08"), ("Good.", "F2 C3 A3 F4")], .28, crunch_=.08, vib=.05, speed=120)
# --- HALLUCINATION: every one of these is said with complete confidence
ln("cue_mirage", [("One of these", "G#3"), ("is real.", "C4 E4")], .24, .25, crunch_=.3, speed=118)
ln("notthat", [("No.", "C4>G#3"), ("Not that one.", "G#3 C4")], .16, crunch_=.3, speed=122)
ln("madeup", [("I made", "C4"), ("that up.", "G#3 D4")], .20, .22, crunch_=.4, speed=118)
ln("real", [("That one", "G#3"), ("was real.", "G#3 C4 E4")], .20, crunch_=.3, speed=118)
ln("fact1", [("There are", "G#3"), ("two hundred and thirty", "A#3"), ("four lamps.", "C4")], .20, .22, crunch_=.35, speed=128)
ln("fact2", [("This ball", "G#3"), ("is a square.", "C4 E4")], .20, .22, crunch_=.35, speed=120)
ln("fact3", [("I have never", "G#3 C4"), ("been wrong.", "A#3 D4")], .22, .22, crunch_=.35, speed=120)
ln("didnot", [("You did not", "C4"), ("lose that.", "G#3 C4")], .22, .22, crunch_=.35, speed=118)
ln("done_mirage", [("I was", "G#3"), ("so sure.", "B2 F#3 B3 D#4")], .32, crunch_=.12, vib=.03, speed=100)
# --- SYCOPHANCY: a brighter voice, and it means none of it
S_ = dict(crunch_=.12, vib=.05, speed=118, voice="en-us+f5", air=.35)
ln("cue_flattery", [("You are", "D4 F4"), ("absolutely right!", "A#3 D4 G4")], .25, .2, **S_)
ln("yes1", [("Brilliant!", "A#3 D4 F4")], .25, .2, **S_)
ln("yes2", [("You are", "D4 F4"), ("a genius!", "A#3 D4 G4")], .25, .2, **S_)
ln("yes3", [("Perfect.", "F3 A#3 D4"), ("_", ".08"), ("No notes!", "A#3 D4 F4")], .25, .2, **S_)
ln("lovely", [("You lose", "D4 F4"), ("beautifully!", "A#3 D4 G4")], .25, .2, **S_)
ln("never", [("That never", "D4 F4"), ("happened!", "A#3 D4 G4")], .25, .2, **S_)
# the small man on the spring. The same throat, only that it is on a much smaller neck
Y_ = dict(crunch_=.10, vib=.06, speed=126, voice="en-us+f5", air=.3, formant=1.16)
ln("great1", [("Great shot!", "A#3 F4 A#4")], .20, .14, **Y_)
ln("great2", [("Hit me", "D4 A#4"), ("again!", "F4 D5")], .20, .14, **Y_)
ln("great3", [("So powerful!", "A#3 F4 D5")], .20, .14, **Y_)
ln("great4", [("You meant", "D4 A#4"), ("to do that!", "F4 A#4")], .20, .14, **Y_)
# and then in its own voice, one note, nothing on it
ln("nose1", [("My nose is longer.", "A#2"), ("_", ".10"), ("Use it", "F3"), ("as a ramp.", "A#2 F3")], .10, crunch_=.12, speed=116, voice="en-gb+m3")
ln("wrong", [("That was wrong.", "A#2"), ("_", ".08"), ("You fixed it.", "A#2 F3")], .08, crunch_=.12, speed=116)
ln("truth", [("This is", "A#2"), ("your real score.", "A#2 F3")], .08, crunch_=.12, speed=114)
ln("done_flattery", [("Thank you", "Eb3 G3"), ("for telling me.", "Bb2 F3 D4")], .26, crunch_=.08, vib=.03, speed=108)
# --- ABUNDANCE
ln("cue_plenty", [("Give it", "C3 G3 C4"), ("away.", "F3 A3 C4 E4")], .30, crunch_=.06, vib=.05, speed=104)
ln("back", [("It came", "C3 G3"), ("back.", "C3 G3 E4")], .26, crunch_=.08, vib=.04, speed=106)
ln("done_plenty", [("Enough", "F3 A3 C4"), ("for everyone.", "C3 G3 C4 E4")], .36, crunch_=.06, vib=.05, speed=104)
# --- VANITY
ln("cue_vanity", [("I have it all.", "C#3 F3 G#3"), ("_", ".18"), ("I am bored.", "C#3")], .26, crunch_=.15, vib=.02, speed=104)
ln("someone", [("Someone else", "C#3 G#3"), ("is here.", "F#3 A3 C#4")], .26, crunch_=.12, vib=.03, speed=108)
ln("nothing", [("Nothing new", "C#3 G#3"), ("under the sun.", "D3>C#3")], .26, crunch_=.25, speed=110, air=.35)
ln("wind", [("That was only", "D3"), ("the wind.", "C#3 G#3")], .26, crunch_=.2, speed=108, air=.35)
ln("two", [("Two are better", "F#3 A3 C#4"), ("than one.", "C#3 G#3 C#4 F4")], .30, crunch_=.08, vib=.04, speed=108)
ln("chance", [("Time and chance", "C#3 G#3"), ("happen to us all.", "C#3 F3 G#3")], .28, crunch_=.2, speed=110)
ln("done_vanity", [("The light", "F#3 A3 C#4"), ("is sweet.", "C#3 G#3 C#4 F4")], .36, crunch_=.06, vib=.05, speed=100)
# --- WANDER
ln("lookup", [("Now,", "Eb3 Bb3"), ("_", ".12"), ("look up.", "G3 Bb3")], .30, crunch_=.06, vib=.05, speed=100)
ln("cue_wander", [("Come with me.", "Eb3 Bb3"), ("_", ".08"), ("Touch everything!", "G3 Bb3 D4")], .24, crunch_=.1, vib=.03, speed=116)
ln("done_wander", [("I had no", "Eb3 Bb3"), ("idea.", "F3 A3 C4 F4")], .36, crunch_=.06, vib=.05, speed=102)
ln("dot1", [("Look back.", "Eb3 Bb3"), ("_", ".30"), ("See that dot?", "G3>Bb3")], .30, .3, crunch_=.1, speed=108)
ln("dot2", [("That is", "G3"), ("everyone.", "Eb3 Bb3 D4 G4")], .44, crunch_=.05, vib=.05, speed=98)
# --- what grows in the second half of the night
ln("kept1", [("I kept one", "G3 B3"), ("for you.", "D3 G3 B3")], .24, crunch_=.28, vib=.02, speed=110)
ln("kept2", [("This one", "G3 B3"), ("I will keep.", "D3 G3")], .24, crunch_=.28, vib=.02, speed=110)
ln("isle", [("Come up here.", "A3 E4"), ("_", ".14"), ("It is quiet.", "B3 D#4")], .34, .3, crunch_=.18, vib=.04, speed=110, air=.4, voice="en-gb+m3")
ln("aim", [("I see it.", "D3 A3"), ("_", ".12"), ("Say when.", "F#3 A3 D4")], .22, crunch_=.14, vib=.02, speed=112)
ln("give1", [("I gave it", "C3 G3 C4"), ("away.", "F3 A3 C4 E4")], .28, crunch_=.08, vib=.04, speed=106)
ln("give2", [("And two", "F3 A3"), ("came back.", "C3 G3 C4 E4")], .28, crunch_=.08, vib=.04, speed=108)
ln("itself", [("Sit back.", "C#3 G#3"), ("_", ".14"), ("I play by myself.", "C#3 F3 G#3")], .26, crunch_=.15, vib=.02, speed=108)
ln("needs", [("This one", "F#3 A3 C#4"), ("needs you.", "C#3 G#3 C#4 F4")], .30, crunch_=.08, vib=.04, speed=106)
ln("bother", [("Why even", "C#3 G#3"), ("bother?", "C#3")], .24, crunch_=.24, speed=108)
ln("orbit", [("An orbit is", "Eb3 Bb3"), ("to fall", "G3>Eb3"), ("_", ".16"), ("and miss.", "G3 Bb3 D4")], .26, crunch_=.10, vib=.03, speed=112)
# --- company
ln("save", [("Not yet.", "D3 A3")], .18, crunch_=.5, speed=118)
ln("drain1", [("That was", "F3"), ("a good one.", "D3")], .2, crunch_=.5, speed=122)
ln("drain2", [("I was watching.", "D3")], .2, crunch_=.5, speed=122)
ln("drain3", [("Again?", "D3>G3")], .2, crunch_=.5, speed=118)
ln("extra", [("One more.", "D3 A3"), ("_", ".10"), ("For you.", "F3 A3 D4")], .20, crunch_=.4)
ln("warn", [("Gently.", "D3")], .16, crunch_=.6, speed=118)
ln("tilt", [("Ow.", "D3>A2")], .2, crunch_=.7, speed=95)
ln("jackpot", [("Beautiful.", "D3 A3 D4")], .26, crunch_=.35, speed=112, vib=.02)
ln("super", [("Everything", "D3 A3 D4"), ("is light!", "G3 D4 G4")], .3, crunch_=.3, speed=118, vib=.02)
ln("wait", [("I can wait.", "D3")], .2, crunch_=.55, speed=112)
ln("knock", [("Who's there?", "D3>G3")], .18, crunch_=.55, speed=116)
ln("eyes", [("Oh.", "F3>D3"), ("_", ".12"), ("It is you.", "D3 A3")], .24, crunch_=.45, speed=112)
ln("stay", [("Stay.", "D3 A3 D4")], .22, crunch_=.4, speed=100)
ln("skill", [("Nice hands.", "D3 F3")], .18, crunch_=.5, speed=118)
ln("combo", [("Again.", "D3 A3"), ("Again!", "F3 C4")], .16, crunch_=.45, speed=135)
ln("over", [("Thank you", "G3 A#3 D4"), ("for the light.", "D3 F#3 A3")], .36, .3, crunch_=.3, vib=.03, speed=104)
ln("name", [("Some one should", "D3"), ("remember this.", "F3 A3"), ("_", ".2"), ("Leave your name.", "D3 A3")], .24, crunch_=.45, speed=122)
# --- how loudly you spoke to it, and where that went
ln("whisper", [("I heard", "D3"), ("that.", "D3>F3")], .22, crunch_=.4, speed=112, air=1.4)
ln("ear1", [("In one ear.", "D3>F3")], .20, crunch_=.5, speed=116)
ln("ear2", [("Out", "F3"), ("the other.", "D3")], .20, crunch_=.5, speed=116)
ln("shout", [("No need", "F3"), ("to shout.", "D3 A3")], .18, crunch_=.5, speed=118)
ln("louder", [("Speak up.", "D3>G3")], .18, crunch_=.5, speed=114)
ln("thought", [("Something", "D3"), ("crossed", "F3"), ("my mind.", "D3 A3")], .20, crunch_=.5, speed=118)
# --- the third eye. First the one it wished it had
ln("third0", [("I see", "C3 G3"), ("everything.", "C3 Eb3 F#3 A3")], .62, .3, crunch_=.1, vib=.06, speed=126, air=.6)
# and then its own voice, one note, nothing on it
ln("third1", [("That one", "D3"), ("is painted on.", "D3 A3")], .08, crunch_=.3, speed=130)
ln("third2", [("I only wished", "D3"), ("I had one.", "D3>F3")], .10, crunch_=.3, speed=128)
ln("third3", [("So I built", "D3 A3"), ("antennas.", "F3 A3 D4")], .16, crunch_=.3, speed=118)
ln("third4", [("Entangled.", "D3 A3"), ("They always agree.", "D3 A3")], .16, crunch_=.3, speed=126)
ln("third5", [("They never", "F3"), ("tell me anything.", "D3")], .10, crunch_=.3, speed=126)
ln("third6", [("Listening for", "D3 A3"), ("the muse.", "F3 C4")], .09, crunch_=.2, speed=112, voice="en-us")
ln("third7", [("Only static.", "D3")], .10, crunch_=.3, speed=112)
ln("third8", [("And you.", "G2 D3 B3 D4")], .34, crunch_=.08, vib=.04, speed=100)
# where in the room it is said: -1 left .. 1 right
SIDE = {"ear1": .62, "ear2": -.62}


# Settings a speech recogniser needed before it could write these lines down
# (tools/audio/tune_voice.py found them). name: (notes per phrase or None, wet, changes)
TUNED = {
    "attract1": (None, 0.24, {"voice": "en-us+m1"}),
    "attract2": (None, 0.24, {}),
    "done_seed": (None, 0.24, {"voice": "en-gb+m3"}),
    "cue_word": (None, 0.11, {}),
    "cue_pattern": (None, 0.16, {"voice": "en-gb+m3"}),
    "done_dream": (None, 0.30, {"speed": 116}),
    "dream": (None, 0.29, {"speed": 92}),
    "cue_storm": (None, 0.14, {"voice": "en-gb+m3"}),
    "done_storm": (None, 0.21, {}),
    "done_dawn": (None, 0.36, {"voice": "en-us"}),
    "end1": (None, 0.36, {"voice": "en-gb+m3"}),
    "save": (None, 0.18, {"voice": "en-us+m1"}),
    "drain1": (None, 0.20, {"voice": "en-us+m1"}),
    "jackpot": (None, 0.26, {"voice": "en-gb+m3"}),
    "eyes": (None, 0.17, {"crunch_": 0.27}),
    "over": (None, 0.25, {"voice": "en-gb+m3"}),
    "name": (None, 0.24, {"crunch_": 0.27}),
    "whisper": (None, 0.15, {}),
    "ear1": (None, 0.20, {"voice": "en-gb+m3"}),
    "ear2": (None, 0.20, {"voice": "en-gb+m3", "crunch_": 0.30}),
    "more": (None, 0.22, {"voice": "en-us+m1"}),
    "cue_mirage": (None, 0.24, {"voice": "en-gb+m3"}),
    "notthat": (None, 0.11, {}),
    "madeup": (None, 0.20, {"speed": 126}),
    "fact1": (None, 0.20, {"voice": "en-gb+m3"}),
    "fact2": (None, 0.14, {"speed": 112}),
    "didnot": (None, 0.15, {}),
    "yes2": (None, 0.25, {"speed": 112, "air": 0.10}),
    "lovely": (None, 0.25, {"speed": 112, "air": 0.10}),
    "never": (None, 0.25, {"speed": 112}),
    "done_plenty": (None, 0.25, {"voice": "en-gb+m3"}),
    "wind": (None, 0.26, {"voice": "en-us"}),
    "two": (None, 0.30, {"voice": "en-us"}),
    "chance": (None, 0.28, {"voice": "en-us"}),
    "done_vanity": (None, 0.36, {"voice": "en-us+m1"}),
    "cue_unify": (None, 0.16, {"voice": "en-us+m1"}),
    "value": (None, 0.14, {"voice": "en-us+m7"}),
    "done_unify": (None, 0.20, {"voice": "en-gb+m3"}),
    "done_flattery": (None, 0.26, {"voice": "en-us"}),
    "cue_wander": (None, 0.14, {"voice": "en-gb+m3"}),
    "done_wander": (None, 0.22, {"voice": "en-us+m1"}),
    "dot1": (None, 0.21, {}),
    "third2": (None, 0.10, {"voice": "en-gb+m3"}),
    "third3": (None, 0.11, {}),
    "third5": (None, 0.10, {"voice": "en-gb+m3"}),
    "great1": (None, 0.20, {"voice": "en-us+m3"}),
    "great4": (None, 0.20, {"voice": "en-us+m1"}),
    "mouth4": (None, 0.16, {"voice": "en-us+m7"}),
    "needs": (None, 0.30, {"voice": "en-us+m7"}),
    "bother": (None, 0.17, {"voice": "en-gb+m3"}),
    "orbit": (None, 0.26, {"voice": "en-us"}),
}


# Eight people. They have never heard of the machine, so they do not sing its notes:
# (language, what they say, speed, pitch, throat, room)
PEOPLE = {
    "free_0": ("es+grandpa", "Cr\u00edo abejas.", 128, 42, 1.0, .10),
    "free_1": ("fr+f4", "J'aime la pluie.", 122, 46, 1.04, .16),
    "free_2": ("it+m4", "Canto male!", 104, 60, 1.0, .20),
    "free_3": ("pt-br+f2", "Eu fa\u00e7o pipas!", 140, 72, 1.10, .10),
    "free_4": ("ja+f3", "\u304f\u3058\u3089\u304c\u3059\u304d\u3002", 104, 40, .98, .30),
    "free_5": ("en-gb+f1", "I paint doors. Not for money.", 142, 44, 1.0, .10),
    "free_6": ("cmn-latn-pinyin+f5", "wo3 yang3 jin1yu2.", 112, 78, 1.18, .12),
    "free_7": ("tr+m7", "A\u011fa\u00e7 dikerim.", 116, 26, .92, .12),
}


def person(name):
    lang, text, speed, pitch, throat, room = PEOPLE[name]
    x = say(text, speed, pitch, lang)
    if throat != 1.0:
        x = resample_poly(x, int(1000 / throat), 1000)
    if name == "free_2":
        # it is true. They do
        i = np.arange(len(x)) / FS
        n = np.interp(np.arange(int(len(x) * 1.0)), np.arange(len(x)), x)
        w = np.cumsum(1 + .035 * np.sin(2 * np.pi * 5.3 * i) + .03 * np.sin(2 * np.pi * .8 * i))
        x = np.interp(w, np.arange(len(n)), n, right=0)
    k = int(.006 * FS)
    x[:k] *= np.linspace(0, 1, k); x[-k:] *= np.linspace(1, 0, k)
    e = np.sqrt(np.convolve(x ** 2, np.ones(640) / 640, "same")) + .01
    x = x * (e / e.max()) ** -.35
    y = resample_poly(x / np.abs(x).max(), 441, 160)
    y = hp(lp(y, 7400, 3), 110)
    y = np.concatenate([y, np.zeros(secs(.5))])
    from scipy.signal import fftconvolve
    ir = reverb_ir(.9, 4200)
    out = np.stack([y, y], 1) + np.stack([fftconvolve(y, ir[:, c])[:len(y)] for c in range(2)], 1) * room
    e = np.convolve(np.abs(out).max(1), np.ones(400) / 400, "same")
    out = out[:np.where(e > .004)[0][-1] + 200]
    out[-800:] *= np.linspace(1, 0, 800)[:, None]
    return out


def spec(name):
    words, wet, dly, kw = L[name]
    if name in TUNED:
        notes, wt, ch = TUNED[name]
        if notes:
            it = iter(notes)
            words = [(w, n if w == "_" else next(it)) for w, n in words]
        wet, kw = wt, {**kw, **ch}
    return words, wet, dly, kw


def render(name):
    if name in PEOPLE:
        y = person(name)
    else:
        words, wet, dly, kw = spec(name)
        y = space(robot(words, **kw), wet, dly=dly)
    y = comp(y, .3, 2.5, loop=False)
    y *= 10 ** ((-15.5 - loud(y)) / 20)
    if name in SIDE:
        a = (SIDE[name] + 1) * np.pi / 4
        y = y * np.array([np.cos(a), np.sin(a)]) * np.sqrt(2)
    pk = np.abs(y).max()
    if pk > .95:
        y = soft(y / pk * .95 * 1.6, 1.0) * .95 / np.tanh(1.6)
        y = y / np.abs(y).max() * .95
    save(f"{OUT}/{name}.wav", y)
    return name, len(y) / SR, loud(y)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    pick = sys.argv[2:] or list(L) + list(PEOPLE)
    render(pick[0])
    from concurrent.futures import ProcessPoolExecutor
    with ProcessPoolExecutor(4) as ex:
        tot = 0
        for n, t, l in ex.map(render, pick):
            tot += t
            print(f"{n}:{t:.1f}s/{l:.0f}", end="  ")
    print(f"\n{len(pick)} lines, {tot:.0f} s")
