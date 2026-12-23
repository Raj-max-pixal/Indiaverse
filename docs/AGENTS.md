# Two agents outside the game

| Agent | File | Job |
|---|---|---|
| 1, the bug finder | `tools/agents/tester.py` | Starts the game without a window, lets robots play it (walk, drive, fight, work, missions, shops, the free-roaming robot) and writes every fault to `tools/agents/out/bugs.json` and `bugs.txt` |
| 2, the repairer | `tools/agents/fixer.py` | Reads that report, repairs one fault after another, and lets the same check play again |
| both | `tools/agents/run.py`, `run.bat` | Find, repair, look again, until nothing is left or nothing more can be repaired |

Needed: Python 3, Git and Godot 4.7.2 (set `GODOT` to its full path if it is not found). No account and no internet.

    python tools/agents/run.py                     quick round
    python tools/agents/run.py --all --rounds 3    every check
    python tools/agents/run.py --ai                hard faults go to Claude Code, if it is installed and signed in
    python tools/agents/tester.py --places nagercoil    the robot plays one place

**What keeps it safe.** Agent 2 starts only when the game folder has no unsaved changes. It works on a new branch `repairs/...`, never changes the tests and never pushes. A repair stays only when the fault is gone, no new one has come, and a second check still passes. Otherwise it is taken back. You decide whether to merge the branch.

**What it can do.** Without `--ai` it knows a few recipes: classes Godot has not registered, mixed tabs and spaces, values without a type, people who left the game while a list was read. With `--ai` Claude Code reads the code and makes the change; it may read and edit files, and it cannot run commands. That uses your own Claude account.

**Tested** with two planted faults: a broken indentation, where 36 other errors hid the cause, and a jump that was too weak. The first was repaired by recipe, the second by Claude Code, both in one go, and the checks passed afterwards.

**Limits.** It finds what the checks look at. It does not judge looks or fun, and it does not work on the finished exe.
