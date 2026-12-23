# Geographic engine

    Overture Maps (OpenStreetMap + open buildings, public bucket)    Mapzen terrain tiles
                 | overture.py: only the file parts inside the box            |
                 +-------------------------> bake.py <------------------------+
                                               |  metres from the centre, x east, z south
             .place (streets, houses, land, height)   .sea (depth, shelter)   .occ (contact shade)   _map.jpg
                                               |
                          Place -> World (100 m chunks) -> Hubs, Traffic, Life, map page

- The centre latitude and longitude, the size and the data release are stored in every `.place`, so any point converts back to real coordinates (`Geo`, `Place.latlon`).
- The street graph (nodes, edges, middle lines) is stored apart from the road surfaces. Traffic, walkers, routes and bus lines use the graph only.
- Streets that do not meet in the map do not meet in the game. Nothing is joined by guesswork. Railway pieces are joined only where their ends touch.
- Widths come from the class of street and shrink where the houses on both sides stand closer. They are estimates.
- `tools/places/validate.py` checks each place and writes `world-data/regions.json`: bounds, data, counts, what is VERIFIED, INFERRED, PROCEDURAL and MISSING, size and result.
- The map page (M) shows India with every named town and village, and one complete street picture of Kanniyakumari district.

Not used: Google Maps, Google Earth, Street View. Their terms do not allow copying pictures or 3D data into a game.
