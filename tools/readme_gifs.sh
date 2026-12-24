#!/bin/bash
# readme_gifs.sh FILMS_FOLDER: every folder of pictures made by game/tests/film.gd becomes one GIF in "assets 2/gifs"
cd "$(dirname "$0")/.."
for d in "$1"/*/; do n=$(basename "$d"); ffmpeg -v error -y -framerate 12 -i "$d%04d.jpg" -vf "scale=${W:-480}:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=${C:-96}:stats_mode=diff[p];[b][p]paletteuse=dither=bayer:bayer_scale=4:diff_mode=rectangle" "assets 2/gifs/$n.gif" < /dev/null; ls -lh "assets 2/gifs/$n.gif" | awk '{print $5, $9, $10}'; done
