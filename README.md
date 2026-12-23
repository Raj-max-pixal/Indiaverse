# INDIAVERSE

An original third-person open-world game set in India. Version 0.8 has 63 real places, each two to five kilometres wide, built from open map data: most are in South India, plus Delhi, Mumbai and Agra. An optional add-on builds any other spot in India. You can walk, drive, fly, race, skydive, swim, surf, take boats, trains and buses, work, rent a home and use a bank.

Streets, building outlines, water, land use, railways, runways and hills come from map data. House designs, shop names, rooms and people are invented, and most building heights are estimates. See docs/REGIONAL_ACCURACY.md.

- **Play in the browser:** https://rajasaranya.me/Indiaverse/ (the `gh-pages` branch)
- **Play on Windows:** see docs/PLAY.txt
- **Edit:** open `game/project.godot` in Godot 4.7.2
- **Test:** `tests/run_game_tests.sh` and `python tests/test_bodysync.py`
- **Build for Windows (on Linux):** `tools/package_windows.sh`
- **Build for the browser:** `tools/package_web.sh`, then serve `build/web`
- **Test robot:** Esc > Test robot in the game, or `godot --headless --path game -- --script=robot --places=chennai`
- **Find and repair faults:** `python tools/agents/run.py`, see docs/AGENTS.md
- **Add a place:** world-data/README.md

| Folder | Contents |
|---|---|
| game | Godot project; `game/places` holds the baked places |
| vision-ai | webcam add-on (Python, MediaPipe) |
| tools | scripts that bake places and generate characters, vehicles, signs and sounds |
| world-data | how the map data is fetched and baked |
| tests, docs | tests and documentation |

Map data © OpenStreetMap contributors and Overture Maps Foundation (ODbL).

Status: docs/PROGRESS.md. Problems: docs/KNOWN_ISSUES.md.
