# INDIAVERSE

An original third-person open-world game set in South India. Version 0.3 has ten real places, each about two kilometres wide, built from open map data: Chennai (Mylapore and Marina), Madurai, Kanyakumari, Munnar, Chadayamangalam (Jatayu), Alappuzha, Hampi, Mysuru, Hyderabad and Visakhapatnam. It does not cover all of South India. You can walk, drive, race and skydive in all of them.

Streets, building outlines, water, land use and hills come from map data. House designs, shop names and people are invented, and most building heights are estimates.

- **Play:** see docs/PLAY.txt
- **Edit:** open `game/project.godot` in Godot 4.7.2
- **Test:** `tests/run_game_tests.sh` and `python tests/test_bodysync.py`
- **Build for Windows (on Linux):** `tools/package_windows.sh`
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
