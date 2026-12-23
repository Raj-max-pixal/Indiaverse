#!/bin/bash
# Builds the browser version into build/web. Usage: tools/package_web.sh   Needs: godot 4.7.2 + web export templates, python3 with pillow
set -euo pipefail
R=$(cd "$(dirname "$0")/.." && pwd); C=$R/build/webcopy; O=$R/build/web; PY=${PY:-python3}
mkdir -p "$C" "$O"; touch "$R/build/.gdignore" "$C/WEBCOPY"
for d in assets data places scenes scripts systems ui; do rm -rf "${C:?}/$d"; done
(cd "$R/game" && tar cf - --exclude=.godot --exclude=./tests --exclude='*.place' --exclude='*.occ' --exclude='*.sea' .) | tar xf - -C "$C"
"$PY" "$R/tools/shrink_web.py" "$C"
sed -i 's/compress\/high_quality=true/compress\/high_quality=false/' $(grep -rl 'high_quality=true' "$C" --include=*.import) /dev/null 2>/dev/null || true
godot --headless --path "$C" --import >"$R/build/web_import.log" 2>&1 || true
rm -f "$O"/index.*; godot --headless --path "$C" --export-release Web "$O/index.html" >"$R/build/web_export.log" 2>&1
"$PY" "$R/tools/pack_web.py" "$O"
mkdir -p "$O/places"; rm -f "$O"/places/*; cp "$R"/game/places/*.place "$R"/game/places/*.occ "$R"/game/places/*.sea "$R"/places_more/*.place "$R"/places_more/*.occ "$R"/places_more/*.sea "$O/places/"
touch "$O/.nojekyll"; ls -la "$O"; du -sh "$O"
