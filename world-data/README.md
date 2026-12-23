# Map data

The raw downloads are not kept in this repository; the baked result is in `game/places`.

1. Add the place to `tools/places/places.json`: name, area, state, latitude, longitude, half size, landmarks and start position.
2. `tools/places/fetch_map.py` downloads buildings, roads, water, land use and points of interest (Overture Maps, release 2026-12-16.0).
3. `tools/places/fetch_height.py` downloads terrain tiles.
4. `tools/places/bake.py` writes `<id>.place` and the map picture (`<id>_map.jpg`, up to 1024 pixels).
5. `tools/places/shore.py game/places` writes `<id>.sea`: how far each point is from the shore and how open the water is, for waves and boats.

Python packages needed: numpy, scipy, shapely, pillow. The data licence is ODbL, so the credit in the game must stay.
