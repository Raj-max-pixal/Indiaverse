# Architecture

    webcam -> vision-ai (Python) --UDP 127.0.0.1:47800--> BodySync --+
                      ^---------- UDP 127.0.0.1:47801 -- settings    |
    keyboard, mouse ------------------------------------> GameInput -+-> Player, Vehicle

- **GameInput** merges sources by mode: KEYBOARD, WEBCAM, HYBRID. If tracking stops for 1.2 s, held webcam input is released and the keyboard takes over.
- **World** is 80 m chunks built on worker threads around the player, with MultiMesh props and visibility ranges.
- **Traffic** drives on the left along lanes and claims junctions. Vehicles and people spawn near the player only.
- **Missions** are data in `game/data/missions.json` with three step types: talk, goto, drive. A future offline mission creator can fill the same format.
- **Settings** has LOW, MEDIUM, HIGH and ULTRA presets plus adaptive 3D resolution.
- **Saves** go to `user://save.json`, written to a temporary file first. Damaged saves are rejected.
- **Characters** share one skeleton and are animated in code, so webcam arm poses can be blended in.
- Renderer: Godot Compatibility (OpenGL), chosen for older and integrated GPUs.
