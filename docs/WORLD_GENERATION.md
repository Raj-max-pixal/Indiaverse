# World generation

**Places that ship with the game** are listed in `tools/places/places.json` and baked once: `maker.py --fetch RAW ids`, `bake.py`, `shore.py`, `contact.py`, `stand.py`, `validate.py`.

**World Maker** (`tools/places/maker.py`, part 2 of the Windows download) does the same for any point in India on the player's own PC. It needs the internet for the download, no account and no key. Results go to the game's user folder. A finished place loads without the internet. A 2.4 km square took 45 to 70 seconds on the build machine with four builds side by side, and a village 5 seconds.

**In the game** `World` keeps 100 m chunks in full detail around the player. Worker threads build them; far houses are plain blocks. Only one place is loaded at a time.

Order in `bake.py`: height, land and water, street graph, widths, surfaces and junctions, houses (outlines cut back from the street, overlaps dropped), trees, pavements, facilities with a door on the nearest street, rails, runways, bus stops, start point.
Hospitals, schools, banks and stations stand where the map has them. A place without a hospital gets one that is marked as a guess; `facilities_inferred` counts these.
