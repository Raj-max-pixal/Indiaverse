# BodySync, the webcam add-on

Turns webcam movement into game controls. The game starts and stops it by itself.

**Install on Windows:** extract INDIAVERSE-Webcam-Addon.zip so that `vision-ai` sits next to `INDIAVERSE.exe`. It has its own Python and does not touch any other Python on the PC.

**From source:** in this folder, `python -m venv .venv`, then install `requirements.txt` with that venv's pip (Python 3.12 or 3.13).

| Move | Game action |
|---|---|
| Raise right hand and hold | Interact |
| Raise left hand and hold | Auto-walk on or off |
| Punch forward | Punch |
| Lean left or right | Dodge |
| Squat / jump | Crouch / jump |
| Both fists up | Combat stance |
| March on the spot | Walk |
| Run on the spot (faster steps) | Run |
| Hands forward on an invisible wheel | Drive and steer |
| Both hands up, wide apart beside the head | Brake, then reverse (tilt still steers) |
| Turn your head | Turn the camera |

**Privacy:** frames are processed in memory and never written to disk. Data goes only to 127.0.0.1, UDP ports 47800 and 47801. MediaPipe is pinned to 0.10.32 because 1.5.0 opens an internet connection to a Google logging address. A socket trace of 0.10.32 starting all three trackers on Linux showed no internet connection.

**Test without a webcam:** `python main.py --video clip.mp4 --log`
