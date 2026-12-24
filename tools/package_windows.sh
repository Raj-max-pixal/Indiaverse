#!/bin/bash
# Builds the Windows game and the optional webcam add-on on Linux.
# Usage: tools/package_windows.sh [cache dir]   Needs: godot 4.7.2 + export templates, python3 with pip, curl, unzip, zip
set -euo pipefail
R=$(cd "$(dirname "$0")/.." && pwd); C=${1:-$R/build/cache}; O=$R/build/MAZINDI; PY=3.12.10
mkdir -p "$C/wheels" "$O"; touch "$R/build/.gdignore"
godot --headless --path "$R/game" --import >/dev/null 2>&1 || true
godot --headless --path "$R/game" --export-release Windows "$O/MAZINDI.exe" >"$C/export.log" 2>&1
cp "$R/docs/PLAY.txt" "$O/PLAY.txt"; printf '@echo off\r\ncd /d "%%~dp0"\r\nstart "" MAZINDI.exe --rendering-method forward_plus -- --premium\r\n' >"$O/Play PREMIUM (graphics card).bat"; cp "$R/LICENSE" "$R/THIRD_PARTY.md" "$O/"
# --- webcam add-on: a private Python that touches nothing else on the PC
[ -f "$C/python.zip" ] || curl -fsSL -o "$C/python.zip" "https://api.nuget.org/v3-flatcontainer/python/$PY/python.$PY.nupkg"
python3 -m pip download -q --only-binary=:all: --platform win_amd64 --python-version 3.12 -d "$C/wheels" -r "$R/vision-ai/requirements.txt"
V=$O/vision-ai; mkdir -p "$V"; T=$(mktemp -d); unzip -q "$C/python.zip" 'tools/*' -d "$T"
for d in Lib/test Lib/idlelib Lib/tkinter Lib/turtledemo Lib/ensurepip Lib/lib2to3 Lib/site-packages include libs Scripts; do rm -rf "${T:?}/tools/$d"; done
mkdir -p "$T/tools/Lib/site-packages"
for w in "$C"/wheels/*.whl; do unzip -q -o "$w" -d "$T/tools/Lib/site-packages"; done
mkdir -p "$V/runtime"; cp -r "$T/tools/." "$V/runtime/"
(cd "$R/vision-ai" && cp -r main.py README.md requirements.txt camera tracking gestures calibration communication models "$V/"); find "$V" -name __pycache__ -type d -prune -exec rm -r {} +
# --- World Maker add-on: its own private Python with the map tools
mkdir -p "$C/wheels_wm"; python3 -m pip download -q --only-binary=:all: --platform win_amd64 --python-version 3.12 -d "$C/wheels_wm" numpy scipy shapely pillow pyarrow
M=$O/world_maker; mkdir -p "$M/python"; T2=$(mktemp -d); unzip -q "$C/python.zip" 'tools/*' -d "$T2"
for d in Lib/test Lib/idlelib Lib/tkinter Lib/turtledemo Lib/ensurepip Lib/lib2to3 Lib/site-packages include libs Scripts; do rm -rf "${T2:?}/tools/$d"; done
mkdir -p "$T2/tools/Lib/site-packages"; for w in "$C"/wheels_wm/*.whl; do unzip -q -o "$w" -d "$T2/tools/Lib/site-packages"; done
find "$T2/tools/Lib/site-packages" -type d \( -name tests -o -name include \) -prune -exec rm -r {} +; find "$T2/tools" \( -name '*.lib' -o -name '*.pyi' \) -delete
cp -r "$T2/tools/." "$M/python/"; (cd "$R/tools/places" && cp maker.py bake.py overture.py shore.py contact.py states.json places.json map_index.json "$M/"); find "$M" -name __pycache__ -type d -prune -exec rm -r {} +
mkdir -p "$O/places"; cp "$R"/places_more/*.place "$R"/places_more/*.occ "$R"/places_more/*.sea "$O/places/"
cd "$R/build"; N=$(sed -n 's/^config\/version="\(.*\)"/\1/p' "$R/game/project.godot"); mkdir -p send; rm -f send/MAZINDI-"$N"-part1.zip send/MAZINDI-"$N"-part2.zip send/MAZINDI-WorldMaker.zip
zip -q -r -5 "send/MAZINDI-$N-part1.zip" MAZINDI -x 'MAZINDI/vision-ai/*' 'MAZINDI/world_maker/*' 'MAZINDI/places/*' & zip -q -r "send/MAZINDI-$N-part2.zip" MAZINDI/vision-ai MAZINDI/world_maker MAZINDI/places & wait
z() { stat -c %s "$1"; }
sed "s/@VER@/$N/g; s/@S1@/$(z "send/MAZINDI-$N-part1.zip")/; s/@S2@/$(z "send/MAZINDI-$N-part2.zip")/; s/@SX@/$(z MAZINDI/MAZINDI.exe)/; s/\r*$/\r/" "$R/tools/install.bat" >send/MAZINDI-FIX.bat
ls -la send
