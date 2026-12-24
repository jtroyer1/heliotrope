#!/bin/bash
# Builds the Godot that runs in the browser version: the stock 4.7.2 source with
# nothing changed, only the parts this game never touches left out (physics,
# navigation, XR, video, networking...). 22 MB instead of 38, and it needs no
# special server headers because it uses no threads.
#
#   tools/engine/build.sh /path/to/a/work/folder      needs curl, python3 and a few minutes
#
# Leaves engine.js, engine.wasm and the licences in tools/engine/web.
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"; WORK="${1:?give a folder to work in}"
mkdir -p "$WORK/src" "$WORK/emsdk"; cd "$WORK"
[ -f src/SConstruct ] || curl -sSL https://codeload.github.com/godotengine/godot/tar.gz/refs/tags/4.7.2-stable | tar xz -C src --strip-components=1
[ -f emsdk/emsdk ] || curl -sSL https://codeload.github.com/emscripten-core/emsdk/tar.gz/refs/heads/main | tar xz -C emsdk --strip-components=1
[ -d venv ] || { python3 -m venv venv; venv/bin/pip install -q scons; }
emsdk/emsdk install 4.0.20 >/dev/null; emsdk/emsdk activate 4.0.20 >/dev/null; source emsdk/emsdk_env.sh >/dev/null 2>&1
cd src
../venv/bin/scons platform=web target=template_release threads=no optimize=size lto="${LTO:-none}" scu_build=yes progress=no \
  modules_enabled_by_default=no module_gdscript_enabled=yes module_freetype_enabled=yes module_text_server_fb_enabled=yes \
  disable_physics_2d=yes disable_physics_3d=yes disable_navigation_2d=yes disable_navigation_3d=yes disable_xr=yes \
  disable_advanced_gui=yes minizip=no brotli=no graphite=no accesskit=no deprecated=no engine_update_check=no extra_suffix=helio
B=bin/godot.web.template_release.wasm32.nothreads.helio
mkdir -p "$HERE/web/licences"
cp $B.wrapped.js "$HERE/web/engine.js"; cp $B.wasm "$HERE/web/engine.wasm"; chmod 644 "$HERE"/web/engine.*
python3 -I "$HERE/licences.py" . "$HERE/web/licences/GODOT.txt"
ls -la "$HERE/web"
