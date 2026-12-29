#!/usr/bin/env python3
"""Render everything and encode it twice: Ogg for the desktop, MP3/WAV for browsers.

  python3 tools/audio/build.py [music] [voice] [sfx]
  python3 tools/audio/build.py sfx=flap,lift voice=ear1      only these. The rest stays as it is
"""
import os, subprocess, sys, json, glob, tempfile
from concurrent.futures import ThreadPoolExecutor
import numpy as np
from scipy.io import wavfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(HERE, "..", "..")
RAW = os.environ.get("RAW", os.path.join(tempfile.gettempdir(), "heliotrope-audio"))
NAT = os.path.join(ROOT, "assets", "audio")
WEB = os.path.join(ROOT, "web", "audio")
PRE, POST = .20, .40          # a loop is wrapped in itself, so decoder delay cannot make a gap
want = sys.argv[1:] or ["music", "voice", "sfx"]
for w in want:
    kind, _, names = w.partition("=")
    subprocess.run([sys.executable, os.path.join(HERE, kind + ".py"), os.path.join(RAW, kind), *[n for n in names.split(",") if n]], check=True)
for d in ("music", "voice", "sfx"):
    os.makedirs(os.path.join(NAT, d), exist_ok=True)
    os.makedirs(os.path.join(WEB, d), exist_ok=True)


def ff(*a):
    subprocess.run(["ffmpeg", "-y", "-v", "error", *a], check=True)


def old(out, f):
    """what has not changed since it was last encoded stays as it is"""
    return not os.path.exists(out) or os.path.getmtime(out) < os.path.getmtime(f)


jobs, man = [], {"pre": PRE, "music": {}, "sfx": {}, "voice": []}
LONG = 1.25
LOOPS = ("roll", "rail", "lift", "belt", "whirl", "bowl")
if os.path.exists(WEB + "/manifest.json"):                  # whatever is not in RAW is as it was
    was = json.load(open(WEB + "/manifest.json"))
    man["music"].update(was["music"]); man["sfx"].update(was["sfx"]); man["voice"] += was["voice"]
for f in sorted(glob.glob(RAW + "/music/*.wav")):
    n = os.path.basename(f)[:-4]
    if n.endswith("_full"):
        continue
    sr, x = wavfile.read(f, mmap=True)
    a, b = int(PRE * sr), int(POST * sr)
    e = RAW + "/music/ext_" + n + ".wav"
    if not n.startswith("ext_"):
        if old(f"{NAT}/music/{n}.ogg", f):
            jobs.append(("-i", f, "-c:a", "libvorbis", "-q:a", "3.2", f"{NAT}/music/{n}.ogg"))
        if old(f"{WEB}/music/{n}.mp3", f):
            wavfile.write(e, sr, np.vstack([x[-a:], x, x[:b]]))
            jobs.append(("-i", e, "-c:a", "libmp3lame", "-q:a", "5", f"{WEB}/music/{n}.mp3"))
        man["music"][n] = round(len(x) / sr, 6)
for f in sorted(glob.glob(RAW + "/voice/*.wav")):
    n = os.path.basename(f)[:-4]
    if old(f"{NAT}/voice/{n}.ogg", f) or old(f"{WEB}/voice/{n}.mp3", f):
        jobs.append(("-i", f, "-c:a", "libvorbis", "-q:a", "3", f"{NAT}/voice/{n}.ogg"))
        jobs.append(("-i", f, "-c:a", "libmp3lame", "-q:a", "6", f"{WEB}/voice/{n}.mp3"))
    if n not in man["voice"]: man["voice"].append(n)
for f in sorted(glob.glob(RAW + "/sfx/*.wav")):
    n = os.path.basename(f)[:-4]
    sr, x = wavfile.read(f)
    long_ = n not in LOOPS and (x.ndim == 2 or len(x) / sr > LONG)
    man["sfx"][n] = "mp3" if long_ else "wav"
    if not old(f"{NAT}/sfx/{n}.{'ogg' if long_ else 'wav'}", f) and not old(f"{WEB}/sfx/{n}.{man['sfx'][n]}", f):
        continue
    if long_:
        jobs.append(("-i", f, "-c:a", "libvorbis", "-q:a", "4", f"{NAT}/sfx/{n}.ogg"))
        if n == "rain":
            wavfile.write(RAW + "/sfx_ext.wav", sr, np.vstack([x[-int(PRE * sr):], x, x[:int(POST * sr)]]))
            jobs.append(("-i", RAW + "/sfx_ext.wav", "-c:a", "libmp3lame", "-q:a", "6", f"{WEB}/sfx/{n}.mp3"))
        else:
            jobs.append(("-i", f, "-c:a", "libmp3lame", "-q:a", "4", f"{WEB}/sfx/{n}.mp3"))
    else:
        rate = "44100" if n in LOOPS else "32000"
        jobs.append(("-i", f, "-ar", "44100", "-c:a", "pcm_s16le", f"{NAT}/sfx/{n}.wav"))
        jobs.append(("-i", f, "-ar", rate, "-c:a", "pcm_s16le", f"{WEB}/sfx/{n}.wav"))
print(len(jobs), "files to encode")
with ThreadPoolExecutor(4) as ex:
    list(ex.map(lambda j: ff(*j), jobs))
json.dump(man, open(WEB + "/manifest.json", "w"), separators=(",", ":"))
for d in (NAT, WEB):
    print(os.path.relpath(d, ROOT), {k: f"{sum(os.path.getsize(p) for p in glob.glob(d + '/' + k + '/*')) / 1e6:.1f} MB" for k in ("music", "voice", "sfx")})
