# Map data

The raw downloads are not kept in this repository; the baked result is in `game/places`.

1. Add the place to `tools/places/places.json`: name, area, state, latitude, longitude, half size, landmarks and start position.
2. In `tools/places`: `python maker.py --fetch RAW <id>` downloads the map data and heights (Overture Maps, release in map_index.json).
3. `python bake.py` writes `<id>.place` and the map picture; `shore.py ../../game/places`, `contact.py ../../game/places/*.place` and `stand.py ../../game/places` add waves, contact shade and hand-picked start points.
4. `python validate.py ../../game/places ../../world-data/regions.json` checks the result and writes the manifest.

Python packages needed: numpy, scipy, shapely, pillow, pyarrow. The data licence is ODbL, so the credit in the game must stay.
