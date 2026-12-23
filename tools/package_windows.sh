#!/bin/bash
# Builds the Windows game and the optional webcam add-on on Linux.
# Usage: tools/package_windows.sh [cache dir]   Needs: godot 4.7.2 + export templates, python3 with pip, curl, unzip, zip
set -euo pipefail
R=$(cd "$(dirname "$0")/.." && pwd); C=${1:-$R/build/cache}; O=$R/build/INDIAVERSE; PY=3.12.10
mkdir -p "$C/wheels" "$O"; touch "$R/build/.gdignore"
godot --headless --path "$R/game" --import >/dev/null 2>&1 || true
godot --headless --path "$R/game" --export-release Windows "$O/INDIAVERSE.exe" >"$C/export.log" 2>&1
cp "$R/docs/PLAY.txt" "$O/PLAY.txt"; printf '@echo off\r\ncd /d "%%~dp0"\r\nstart "" INDIAVERSE.exe --rendering-method forward_plus --rendering-driver d3d12 -- --ultra\r\n' >"$O/Play ULTRA (gaming PC).bat"; cp "$R/LICENSE" "$R/THIRD_PARTY.md" "$O/"
# --- webcam add-on: a private Python that touches nothing else on the PC
[ -f "$C/python.zip" ] || curl -fsSL -o "$C/python.zip" "https://api.nuget.org/v3-flatcontainer/python/$PY/python.$PY.nupkg"
python3 -m pip download -q --only-binary=:all: --platform win_amd64 --python-version 3.12 -d "$C/wheels" -r "$R/vision-ai/requirements.txt"
V=$O/vision-ai; mkdir -p "$V"; T=$(mktemp -d); unzip -q "$C/python.zip" 'tools/*' -d "$T"
for d in Lib/test Lib/idlelib Lib/tkinter Lib/turtledemo Lib/ensurepip Lib/lib2to3 Lib/site-packages include libs Scripts; do rm -rf "${T:?}/tools/$d"; done
mkdir -p "$T/tools/Lib/site-packages"
for w in "$C"/wheels/*.whl; do unzip -q -o "$w" -d "$T/tools/Lib/site-packages"; done
mkdir -p "$V/runtime"; cp -r "$T/tools/." "$V/runtime/"
(cd "$R/vision-ai" && cp -r main.py README.md requirements.txt camera tracking gestures calibration communication models "$V/"); find "$V" -name __pycache__ -type d -prune -exec rm -r {} +
cd "$R/build"; rm -f INDIAVERSE-Windows.zip INDIAVERSE-Webcam-Addon.zip
zip -q -r -9 INDIAVERSE-Windows.zip INDIAVERSE -x 'INDIAVERSE/vision-ai/*' & zip -q -r INDIAVERSE-Webcam-Addon.zip INDIAVERSE/vision-ai & wait
ls -la ./*.zip
