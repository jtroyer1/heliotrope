#!/usr/bin/env python3
"""Cuts Godot's COPYRIGHT.txt down to the parts that are inside the browser engine.

    licences.py /path/to/godot/source out.txt
"""
import re, sys
src, out = sys.argv[1:3]
WANT = ["*", "core/math/convex_hull", "scene/animation/easing_equations", "servers/audio/effects/audio_effect_pitch_shift",
        "thirdparty/amd-fsr2", "thirdparty/clipper2", "thirdparty/fonts/OpenSans", "thirdparty/freetype", "thirdparty/grisu2", "thirdparty/libpng",
        "thirdparty/mbedtls", "thirdparty/minizip", "thirdparty/misc/cubemap_coeffs", "thirdparty/misc/fastlz", "thirdparty/misc/mikktspace",
        "thirdparty/misc/ok_color", "thirdparty/misc/pcg", "thirdparty/misc/polypartition", "thirdparty/misc/qoa", "thirdparty/misc/r128",
        "thirdparty/misc/smaz", "thirdparty/misc/smolv", "thirdparty/misc/stb_rect_pack", "thirdparty/misc/yuv2rgb", "thirdparty/spirv-reflect",
        "thirdparty/zlib", "thirdparty/zstd"]
text = open(src + "/COPYRIGHT.txt", encoding="utf-8").read()
paras = [p.strip("\n") for p in re.split(r"\n\s*\n(?=(?:Files|License|Comment):)", text)]
files = [p for p in paras if re.search(r"(?m)^Files:", p)]
texts = {re.match(r"License:\s*(.+)", p).group(1).strip(): p for p in paras if re.match(r"License:", p)}
keep, need = [], []
for p in files:
    first = re.search(r"(?m)^Files:\s*(\S+)", p).group(1)
    if any(first == w if w == "*" else first.startswith(w) for w in WANT):
        keep.append(p)
        for n in re.split(r"\s+(?:and|or)\s+|,\s*", re.search(r"(?m)^License:\s*(.+)", p).group(1)):
            if n.strip() not in need: need.append(n.strip())
with open(out, "w", encoding="utf-8") as f:
    f.write("HELIOTROPE runs on Godot Engine (https://godotengine.org), under this licence:\n\n")
    f.write(open(src + "/LICENSE.txt", encoding="utf-8").read().strip() + "\n\n")
    f.write("Portions of this software are copyright (c) 2025 The FreeType Project\n(https://freetype.org). All rights reserved.\n\n")
    f.write("-" * 72 + "\nGodot contains the following work by others. This is the part of Godot's own\nCOPYRIGHT.txt that is about code inside this build.\n\n")
    f.write("\n\n".join(keep) + "\n\n" + "-" * 72 + "\n\n")
    f.write("\n\n".join(texts[n] for n in need if n in texts) + "\n")
print("kept", len(keep), "of", len(files), "| texts", [n for n in need if n in texts], "| without text", [n for n in need if n not in texts])
