# Architecture

    webcam -> vision-ai (Python) --UDP 127.0.0.1:47800--> BodySync --+
                      ^---------- UDP 127.0.0.1:47801 -- settings    |
    keyboard, mouse ------------------------------------> GameInput -+-> Player, Vehicle

- **GameInput** merges sources by mode: KEYBOARD, WEBCAM, HYBRID. If tracking stops for 1.2 s, held webcam input is released and the keyboard takes over.
- **Place** (`systems/world/place.gd`) reads one baked place: height map, land classes, road surfaces, street graph, buildings, trees, landmarks.
- **World** opens a place, builds 100 m chunks in full detail around the player on worker threads and draws the rest as a light skyline. A mask texture hides the skyline where detail is loaded.
- **Brain** (`systems/ai/brain.gd`) is the mind of one person: five personality traits, six needs, a job with hours, and an opinion of the player. It scores about 40 actions and picks one of the best, and scores reactions to punches, crashes, thefts and injuries in the same way.
- **Npc** (`scripts/npc.gd`) is the body: walks the street graph, uses real spots (shops, tea stalls, benches, temples, monuments), talks, fights, helps, films, calls the police.
- **Traffic** keeps 120 residents per place. **Citizens** runs their day: jobs, homes, families, plans, far trips, meetings (see NPC_SIMULATION.md). It also owns vehicles, junction claims, pickpockets and carjacking.
- **Talk**, **Local** and **Voice** (`systems/ai`, `systems/voice.gd`) build conversations from who is speaking, the hour, the place and the news, in English or the state's language, and read them with Windows voices.
- **Life** (`systems/life.gd`) runs rooms, jobs, bank, home, tickets and the hospital. **Hubs** builds tracks, stations, runways and sign boards. **Aeroplane** and **Train** are vehicles. **Maker** starts the World Maker and watches it. See LIFE_SIMULATION.md and GEOGRAPHIC_ARCHITECTURE.md.
- **Signals** runs the traffic lights and the red-light fine.
- **Sea** (`systems/world/sea.gd`) works out wave height for swimmers and boats with the same formula as the water shader. **Fleet** places boats and their crews; **Boat** is a Vehicle that floats, planes and surfs. **Weather** runs the rain.
- **FlyView** is the sky view.
- **Law** counts a crime only when a person reports it or an officer sees it. Up to three stars, which fade when no officer sees the player.
- **Missions** are data in `game/data/missions.json` with three step types: talk, goto, drive. A step can name a place.
- **Settings** has LOW, MEDIUM, HIGH and ULTRA presets plus adaptive 3D resolution.
- **Saves** go to `user://save.json` (version 2, reads version 1), written to a temporary file first. Damaged saves are rejected.
- **Characters** share one skeleton and are animated in code, so webcam arm poses and street gestures can be blended in.
- **Renderer**: Compatibility (OpenGL) by default, for integrated GPUs. `Play ULTRA (gaming PC).bat` starts the same game with Forward+, which adds global light, reflections, contact shadows and mist.
