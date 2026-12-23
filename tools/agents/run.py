#!/usr/bin/env python3
"""Both agents together: find, repair, look again. Stops when a round finds nothing or repairs nothing.

    python tools/agents/run.py                 quick checks, repairs by recipe
    python tools/agents/run.py --ai --rounds 3 with Claude Code for the hard ones"""
import argparse, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import fixer, tester
a = argparse.ArgumentParser(); a.add_argument("--ai", action="store_true"); a.add_argument("--rounds", type=int, default=2); a.add_argument("--all", action="store_true"); a.add_argument("--checks", default=""); a.add_argument("--places", default="suchindram"); a.add_argument("--minutes", type=int, default=8); o = a.parse_args()
left = 0
for n in range(o.rounds):
    print("\n=== Round %d: agent 1 plays the game ===" % (n + 1), flush=True)
    bugs = tester.go([c for c in o.checks.split(",") if c] or (list(tester.CHECKS) if o.all else tester.QUICK), [p for p in o.places.split(",") if p and p != "none"], max(1, (os.cpu_count() or 2) - 1)); left = len(bugs)
    if not bugs: break
    print("\n=== Round %d: agent 2 repairs ===" % (n + 1), flush=True); kept, _ = fixer.go(o.ai, o.minutes, 12)
    if kept == 0: break
print("\nFinished. %s" % ("No faults left." if left == 0 else "The last report is tools/agents/out/bugs.txt, the repairs are in repairs.txt.")); sys.exit(0 if left == 0 else 1)
