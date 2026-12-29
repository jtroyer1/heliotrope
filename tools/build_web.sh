#!/bin/bash
# Makes dist/web: a folder of plain files that any web server can hand out.
#
#   engine.wasm   Godot itself, built with only what this game uses (tools/engine/build.sh)
#   game.json     the game: every script, shader and setting as readable text
#   art/ fonts/ audio/   pictures, letters and sound as ordinary files
#   worlds/       the photographs behind the table, which the page unpacks for the engine
#   parts/        what was modelled (tools/parts)
set -e
cd "$(dirname "$0")/.."
ENGINE=${ENGINE:-tools/engine/web}          # where tools/engine/build.sh leaves engine.js and engine.wasm
[ -f "$ENGINE/engine.wasm" ] || { echo "no engine in $ENGINE: run tools/engine/build.sh first"; exit 1; }
godot --headless --path . --import 2>&1 | grep -E "SCRIPT ERROR|Parse Error" && exit 1    # refreshes the list of classes
rm -rf dist/web && mkdir -p dist/web/art dist/web/fonts dist/web/licences dist/web/worlds dist/web/parts && touch dist/.gdignore
cp "$ENGINE/engine.js" "$ENGINE/engine.wasm" dist/web/
cp "$ENGINE"/licences/* assets/fonts/OFL-Limelight.txt assets/fonts/OFL-Jost.txt dist/web/licences/
cp tools/sky/LICENCES.txt dist/web/licences/SKY.txt
cp web/index.html web/boot.js web/unpack.js web/audio.js dist/web/
cp -r web/audio dist/web/
cp assets/art/{pf_base,pf_ids,pf_motif_a,pf_motif_b,pf_motif_c,pf_motif_d,noise,hello,we,signs,galaxy,planets}.png dist/web/art/
cp assets/fonts/{Limelight,Jost}.ttf dist/web/fonts/
cp assets/worlds/*.webp dist/web/worlds/
python3 - <<'P'
import base64, glob, json, os, re, wave
for p in glob.glob("assets/parts/*.res"):
    json.dump({"file": p, "base64": base64.b64encode(open(p, "rb").read()).decode()}, open("dist/web/parts/%s.json" % os.path.basename(p)[:-4], "w"))
files = {}
for p in ["project.godot", "main.tscn", ".godot/global_script_class_cache.cfg", *sorted(glob.glob("src/*.gd")),
          *sorted(p for p in glob.glob("shaders/**/*", recursive=True) if p.endswith((".gdshader", ".gdshaderinc")))]:
    files[p] = open(p, encoding="utf-8").read()
# a browser tab has its own icon, and this engine reads no SVG
files["project.godot"] = re.sub(r'(?m)^config/icon=.*\n', "", files["project.godot"])
json.dump(files, open("dist/web/game.json", "w", encoding="utf-8"), ensure_ascii=False, indent=0)
size = os.path.getsize
# The short sounds are many and small. They go one behind the other onto a reel, one long WAV for each sampling
# rate, and web/audio.js cuts them apart again: a page may only have so many files, and every file is an errand
man = json.load(open("dist/web/audio/manifest.json"))
reels = {}
for p in sorted(glob.glob("dist/web/audio/sfx/*.wav")):
    with wave.open(p) as w:
        assert (w.getnchannels(), w.getsampwidth()) == (1, 2), p
        reels.setdefault(w.getframerate(), []).append((os.path.basename(p)[:-4], w.readframes(w.getnframes())))
    os.remove(p)
man["reels"] = {}
for rate, sounds in reels.items():
    name, at, cuts = "reel_%d.wav" % rate, 44, {}                      # (44 bytes say what kind of WAV it is)
    for n, pcm in sounds:
        cuts[n] = [at, len(pcm)]
        man["sfx"][n] = "reel"
        at += len(pcm)
    with wave.open("dist/web/audio/" + name, "wb") as w:
        w.setparams((1, 2, rate, 0, "NONE", None))
        w.writeframes(b"".join(pcm for _, pcm in sounds))
    assert size("dist/web/audio/" + name) == at
    man["reels"][name] = cuts
json.dump(man, open("dist/web/audio/manifest.json", "w"), separators=(",", ":"))
art = {p[len("dist/web/"):]: size(p) for p in sorted(glob.glob("dist/web/art/*") + glob.glob("dist/web/fonts/*.ttf") + glob.glob("dist/web/parts/*.json"))}
worlds = {p[len("dist/web/"):]: size(p) for p in sorted(glob.glob("dist/web/worlds/*.webp"))}
sound = sum(size(p) for d in ("*.*", "sfx/*", "voice/*") for p in glob.glob("dist/web/audio/" + d))
with open("dist/web/sizes.js", "w") as f:
    f.write("// bytes on the way, so the sunflower knows how fast to light up (written by tools/build_web.sh)\n")
    f.write("window.HELIO_SIZES = " + json.dumps({"engine": size("dist/web/engine.wasm"), "game": size("dist/web/game.json"), "sound": sound, "art": art, "worlds": worlds}, indent=1) + ";\n")
P
du -sh dist/web; find dist/web -type f | wc -l; ls -la dist/web; cat dist/web/sizes.js
