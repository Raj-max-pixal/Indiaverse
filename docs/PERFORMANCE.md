# Performance

## Measured frame rates

Target: a Ryzen 5 laptop without a graphics card, LOW at 30 FPS or more.

**Not measured yet.** Only numbers from a report of that laptop go here, never estimates or numbers from another computer.

## How to measure

Double-click `Measure FPS.bat` next to `INDIAVERSE.exe`. Close other programs, plug in the charger and leave mouse and keyboard alone.
It writes `INDIAVERSE-FPS.txt` beside the game after every run, so a test that is stopped early still leaves its finished runs.

By hand, for a part of it: `INDIAVERSE.exe -- --script=fps --places=chennai --presets=LOW --seconds=60`. The report is then in `%APPDATA%\Godot\app_userdata\INDIAVERSE\fps`, or in the folder given with `--out=`.

What `game/tests/fps.gd` does:

- Chennai, Kanyakumari and Nagercoil, each at LOW and MEDIUM, standing, walking and driving: 18 runs of 60 seconds, 5 seconds of settling before each.
- Adaptive resolution, automatic quality and V-Sync are off, because they hide a slow picture. Fullscreen, 10 in the morning, no rain, no attacks.
- Walking uses the normal pace of the W key. Driving is a car at up to 50 km/h that keeps its distance to traffic. The route of a place is always the same; traffic and people are not. Parked vehicles on the route are taken away first.
- It has its own save file. The player's save and settings are not written.

How to read the report: "Slowest second" is the lowest FPS over any full second. "1% low" is the FPS of the slowest hundredth of all pictures. "Metres" shows that the run really moved, and "Notes" says when something disturbed it, such as another window taking the focus.
