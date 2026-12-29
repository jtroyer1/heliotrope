#!/usr/bin/env python3
"""Can a stranger make out what the machine just said?

Every line is played to a speech recogniser the way the game plays it: alone,
and over the music of its hour, stepped back as far as the game steps it back.
The line that ends an hour is also played over the fanfare it has to share.
Lines that do not get through are given a slightly different throat until they do.

  python3 tune_voice.py <whisper dir> check [names]     how often each line gets through
  python3 tune_voice.py <whisper dir> tune  [names]     look for a better setting
"""
import sys, os, re, itertools
import numpy as np, sherpa_onnx
from scipy.io import wavfile
from scipy.signal import resample_poly
WHISPER, JOB, ONLY = sys.argv[1].rstrip("/") + "/base.en-", sys.argv[2], sys.argv[3:]
sys.argv = sys.argv[:1]
import voice as V
from synth import *

THREADS = int(os.environ.get("THREADS", 2))
R = sherpa_onnx.OfflineRecognizer.from_whisper(encoder=WHISPER + "encoder.onnx", decoder=WHISPER + "decoder.onnx", tokens=WHISPER + "tokens.txt", num_threads=THREADS, language="en", task="transcribe")
HOURS = ["seed", "word", "flattery", "unify", "pattern", "memory", "dream", "mirage", "storm", "dawn", "plenty", "vanity", "wander"]
VOICE, MUSIC, FX = 10 ** (3 / 20), 10 ** (-1 / 20) * .48, .55      # what src/sound.gd does while it speaks
KEYS = [2, 4, -2, 5, 6, -5, -3, -4, -1, 2, 0, 1, 3]                    # roots in src/levels.gd, as src/sound.gd tunes to them
_beds = {}


def bed(song):
    if song not in _beds:
        x = 0
        for s in ("bed", "body", "voice", "all"):
            p = f"{RAW}/music/{song}_{s}.wav"
            if os.path.exists(p):
                sr, y = wavfile.read(p)
                y = y.astype(float).mean(1) / 32768
                x = y if isinstance(x, int) else x + y
        _beds[song] = resample_poly(x, 160, 441)
    return _beds[song]


def number(name):
    return HOURS.index(name.split("_")[1])


def swell(name):
    """the level-up, in the key of the hour that is coming"""
    if "up" not in _beds:
        sr, y = wavfile.read(f"{RAW}/sfx/levelup.wav")
        _beds["up"] = resample_poly(y.astype(float).mean(1) / 32768, 160, 441)
    x, r = _beds["up"], 2 ** (KEYS[number(name) if name in ("done_flattery", "done_dawn", "done_vanity", "done_wander") else number(name) + 1] / 12)
    return np.interp(np.arange(int(len(x) / r)) * r, np.arange(len(x)), x)


def songs(name):
    if name.startswith("attract"): return ["attract"]
    if name == "start": return ["seed"]
    if name.split("_")[0] in ("cue", "done"): return [name.split("_")[1]]
    if name.startswith("end") or name in ("daybreak", "more"): return ["dawn"]
    if name in ("value", "agreed", "free_5", "hired"): return ["unify"]
    if name[:4] == "fact" or name in ("notthat", "madeup", "real", "didnot"): return ["mirage"]
    if name[:3] == "yes" or name[:5] == "great" or name in ("wrong", "lovely", "never", "truth", "nose1"): return ["flattery"]
    if name[:5] == "mouth" or name in ("arm1", "arm2"): return ["word"]
    if name in ("hand1", "across"): return ["pattern"]
    if name == "lookup": return ["vanity"]
    if name[:3] == "dot": return []                       # nothing else can be heard out there
    if name == "back": return ["plenty"]
    if name in ("someone", "nothing", "wind", "two", "chance"): return ["vanity"]
    if name in ("dream", "isle"): return ["dream"]
    if name[:4] == "kept": return ["memory"]
    if name == "aim": return ["dawn"]
    if name[:4] == "give": return ["plenty"]
    if name in ("itself", "needs", "bother"): return ["vanity"]
    if name == "orbit": return ["wander"]
    return ["seed", "storm"]


def hear(x):
    s = R.create_stream()
    s.accept_waveform(16000, (x / np.abs(x).max() * .7).astype(np.float32))
    R.decode_stream(s)
    return s.result.text.strip()


def norm(s):
    s = s.lower()
    for a, b in (("some one", "someone"), ("it's", "it is"), ("i'm", "i am"), ("who's", "whos"), ("that's", "that is"), ("234", "two hundred and thirty four"), ("aaah", "a"), ("ooh", "oh"), ("babble", "babel"), ("and tangled", "entangled"), ("in put", "input")):
        s = s.replace(a, b)
    return re.sub(r"[^a-z]", "", s)


def listen(name, y):
    """the finished line in every setting; returns what was heard"""
    v = resample_poly(y.mean(1), 160, 441) * VOICE
    out = [hear(np.concatenate([np.zeros(a), v, np.zeros(9000)])) for a in (4000, 8000)]
    for song in songs(name):
        b = bed(song)
        for at in ((3.1, 11.7) if len(songs(name)) == 1 else (5.3,)):
            a = int(at * 16000)
            m = b[a:a + len(v) + 13000] * MUSIC
            m[6000:6000 + len(v)] += v
            out.append(hear(m))
    if name[:4] == "done":
        up, b = swell(name), bed(songs(name)[0])
        for late, at in ((.4, 5.3), (.4, 9.1), (.8, 7.7)):      # it waits for its last sentence to end
            a, k = int(late * 16000), int((late + .1) * 16000)
            n = min(a + len(v) + 6000, len(up))
            g = np.full(n, FX); g[:k] = np.linspace(1, FX, k)
            fall = np.clip(1 - np.arange(n) / 16000 / 1.4, 0, 1)
            m = up[:n] * g + b[int(at * 16000):][:n] * fall * MUSIC
            m[a:a + len(v)] += v[:n - a]
            out.append(hear(m[:int((late + 2.4) * 16000)] if len(v) < 45000 else m))
    return out


def finished(words, wet, dly, kw):
    y = V.space(V.robot(words, **kw), wet, dly=dly)
    y = comp(y, .3, 2.5, loop=False)
    return y * 10 ** ((-15.5 - loud(y)) / 20)


def score(name, words, heard):
    want = norm(" ".join(w for w, _ in words if w != "_"))
    return sum(norm(h) == want for h in heard)


names = ONLY or [k for k in V.L if not k.startswith("ltr")]
for name in [n for n in names if n in V.PEOPLE]:
    # they are not the machine, so there is nothing to tune. This one is in English
    names.remove(name)
    y = V.person(name)
    heard = listen(name, y * 10 ** ((-15.5 - loud(y)) / 20))
    print(sum(norm(h) == norm(V.PEOPLE[name][1]) for h in heard), "of", len(heard), name, heard, flush=True)
for name in names:
    words, wet, dly, kw = V.spec(name)
    if JOB == "check":
        heard = listen(name, finished(words, wet, dly, kw))
        k = score(name, words, heard)
        print(f"{k}/{len(heard)} {name:9s}", "" if k == len(heard) else heard, flush=True)
        continue
    _, w0, _, k0 = V.L[name]
    base, best, tried = k0.get("speed", 125), (-1,), 0
    # nearest to the way it was written first
    grid = itertools.product((0, -8, 8, -16), (k0.get("air", .25), .08), (1.0, .6, .3), (1.0, .7), ("en-us+m3", "en-gb+m3", "en-us+m1", "en-us+m7", "en-us", "en-gb"))
    grid = sorted(grid, key=lambda g: (g[0] != 0) * (1 + abs(g[0]) / 16) + (g[1] != k0.get("air", .25)) * .8 + (1 - g[2]) * 2 + (1 - g[3]) * 1.5 + (g[4] != k0.get("voice", "en-us+m3")) * .9)
    for sp, air, cr, wm, voice in grid[:int(os.environ.get("TRIES", 60))]:
        ch = {"speed": base + sp, "air": air, "voice": voice, "crunch_": round(k0.get("crunch_", .5) * cr, 2)}
        wt = round(w0 * wm, 2)
        heard = listen(name, finished(words, wt, dly, {**k0, **ch}))
        s = score(name, words, heard)
        tried += 1
        if s > best[0]:
            best = (s, wt, ch, heard)
        if s == len(heard):
            break
    ch = {k: v for k, v in best[2].items() if v != {"speed": 125, "air": .25, "voice": "en-us+m3", "crunch_": .5, **k0}[k]}
    print(f'    "{name}": (None, {best[1]}, {ch}),    # {best[0]}/{len(best[3])} after {tried}  {best[3] if best[0] < len(best[3]) else ""}', flush=True)
