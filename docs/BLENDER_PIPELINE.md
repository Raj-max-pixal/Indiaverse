# Blender and generated models

| Made with Blender scripts | Script | Result |
|---|---|---|
| Cars, buses, bikes, autos, boats, aircraft | tools/build_vehicles.py | glTF in game/assets |
| Clothes and characters | tools/build_characters.py | one shared skeleton |
| Street props (from Poly Haven models) | tools/build_props.py | light copies |

Run each script with Blender 5.3 as a Python module. They write only their own files, so unchanged models are not made again unless the script is run.

**Houses are not made in Blender.** There are 337,872 of them. A glTF file for each would need many gigabytes, so `ChunkBuilder` builds each house in the game from its real outline: floors, windows, sunshades, balconies, parapets, tanks, shop fronts. Two levels exist: full detail inside the loaded chunks and plain blocks beyond. The three-level glTF generator from the plan is not built.
Trains, stations, runways and landmarks are also built in code (train.gd, hubs.gd, landmarks.gd). They are simplified, not exact copies.
