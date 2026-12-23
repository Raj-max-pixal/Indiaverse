#!/usr/bin/env python3
"""Agent 1, the bug finder. It stands outside the game: starts it, lets robots play it, and writes down every fault.

    python tools/agents/tester.py                  a round of about five minutes
    python tools/agents/tester.py --checks move,fight --places suchindram
    python tools/agents/tester.py --list

The result is tools/agents/out/bugs.json, which agent 2 (fixer.py) reads, and bugs.txt for people.
Works by rules, without internet and without any account. Your own saved game is never touched."""
import argparse, concurrent.futures as cf, hashlib, json, os, re, shutil, subprocess, sys, tempfile, threading, time
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(os.path.dirname(HERE)); GAME = os.path.join(ROOT, "game"); OUT = os.path.join(HERE, "out")
# name of the check in game/tests/smoke.gd: (seconds allowed, what it covers)
CHECKS = {"move": (120, "walking, jumping, walls, camera"), "missions": (150, "the first missions"), "body": (120, "driving and getting out"), "streets": (240, "traffic and people for 40 seconds"),
          "exit": (150, "leaving vehicles everywhere"), "people": (200, "characters and reactions"), "police": (180, "crime and police"), "fight": (150, "kicks, falls and loose things"), "work": (240, "the trades in the street"),
          "favours": (240, "small favours and taxi work"), "biz": (150, "shops, garage, save file"), "story1": (240, "story missions 5 to 7"), "story2": (240, "story missions 8 and 9"), "story3": (240, "story missions 10 and 11"),
          "living": (200, "the home"), "shopping": (200, "shops and the mall"), "phone": (200, "the phone"), "life": (200, "jobs, bank, hospital"), "rides": (200, "autos and buses with passengers"), "race": (240, "racing")}
QUICK = ["move", "missions", "body", "streets", "exit", "people", "police", "fight", "work", "favours", "biz", "life"]

def godot():
    for g in [os.environ.get("GODOT"), shutil.which("godot"), shutil.which("godot4"), shutil.which("Godot_v4.7.2-stable_win64_console.exe")]:
        if g and os.path.exists(g): return g
    sys.exit("Godot was not found. Install Godot 4.7.2 and set GODOT to its full path.")

def run(args, seconds):
    """Starts the game with its own empty user folder. Returns (output, exit code or None when time ran out, seconds)."""
    t = time.time(); box = tempfile.mkdtemp(prefix="indiaverse_test_")
    env = dict(os.environ, XDG_DATA_HOME=box, APPDATA=box, LOCALAPPDATA=box)
    p = subprocess.Popen([godot(), "--headless", "--fixed-fps", "60", "--path", GAME] + args, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, errors="replace", env=env)
    lines = []; broken = []                       # code that does not compile leaves the game waiting for ever: no need to wait with it
    def listen():
        for l in p.stdout:
            lines.append(l.rstrip("\n"))
            if "Parse Error" in l and not broken: broken.append(time.time())
    ear = threading.Thread(target=listen, daemon=True); ear.start()
    try:
        while p.poll() is None and time.time() - t < seconds and not (broken and time.time() - broken[0] > 6): time.sleep(0.2)
        code = p.poll()
        if code is None: p.kill(); p.wait(); code = 1 if broken else None
        ear.join(5); return "\n".join(lines), code, time.time() - t
    finally:
        if p.poll() is None: p.kill()
        shutil.rmtree(box, ignore_errors=True)          # the folder made four lines above

def read(check, args, text, code, seconds, deep=True):
    """Turns the output of one run into a list of faults."""
    bugs = {}
    def add(kind, what, file="", line=0, trace=()):
        k = hashlib.sha1(("%s|%s|%s|%s" % (kind, file, line, re.sub(r"[\d.\-]+", "#", what))).encode()).hexdigest()[:10]
        if k in bugs: bugs[k]["times"] += 1
        else: bugs[k] = {"id": k, "check": check, "kind": kind, "what": what[:600], "file": file, "line": line, "trace": list(trace)[:8], "args": args, "seconds": seconds, "times": 1}
    L = text.splitlines(); i = 0
    while i < len(L):
        l = L[i]
        if l.startswith("SCRIPT ERROR:") or l.startswith("ERROR: Failed to load script"):
            at = []; j = i + 1
            while j < len(L) and (L[j].startswith("   ") or L[j].startswith("\t")): at.append(L[j].strip()); j += 1
            m = re.search(r"res://([^\s:)]+):(\d+)", " ".join(at)) or re.search(r"res://([^\s:)\"]+)():?", l)
            what = l.split(":", 1)[1].strip(); add("code does not compile" if "Parse Error" in what else "script error", what, m.group(1) if m else "", int(m.group(2) or 0) if m else 0, at); i = j; continue
        if l.startswith("FAIL  "): add("wrong behaviour", re.sub(r"\s+", " ", l[6:]).strip())
        i += 1
    if code is None: add("stuck", "The check '%s' did not finish in %d seconds." % (check, seconds))
    elif code != 0 and not bugs: add("crash", "The game ended with code %s. Last words: %s" % (code, " / ".join(x for x in L if x.strip())[-300:]))
    return causes(list(bugs.values()), check, args, seconds) if deep else list(bugs.values())

ECHO = r"Could not resolve|Could not parse global class|Cannot infer the type|Failed to compile depended|Failed to load script|because of a parser error|Could not preload|doesn't have a set type"
def causes(bugs, check, args, seconds):
    """One broken file makes dozens of others complain, and the game often names only the others. Finds the file that is really broken."""
    code = [b for b in bugs if b["kind"] == "code does not compile"]
    if not code: return bugs
    first = [b for b in code if not re.search(ECHO, b["what"])]
    if first: return first
    todo = {m for b in code for m in re.findall(r'class "(\w+)"', b["what"])}; seen = set()
    always = re.findall(r'^(\w+)="\*res', open(os.path.join(GAME, "project.godot"), encoding="utf8").read(), re.M)      # looked at alone, a file does not know these
    while todo and len(seen) < 12:
        c = todo.pop(); seen.add(c)
        for d, _, files in os.walk(GAME):
            for f in files:
                p = os.path.join(d, f)
                if not f.endswith(".gd") or not re.search(r"^class_name %s\b" % c, open(p, encoding="utf8", errors="replace").read(), re.M): continue
                text, code2, _ = run(["--check-only", "--script", "res://" + os.path.relpath(p, GAME).replace(os.sep, "/")], 40)
                for b in read(check, args, text, 0, seconds, False):
                    if re.search(ECHO, b["what"]): todo |= set(re.findall(r'class "(\w+)"', b["what"])) - seen
                    elif b["kind"] == "code does not compile" and not any('Identifier "%s"' % n in b["what"] for n in always): first.append(b)
        if first: return first
    for b in code: b["echo"] = True            # the cause was not found: these are only its consequences
    return code

def smoke(name):
    s = CHECKS.get(name, (240, ""))[0]; args = ["--", "--script=smoke", "--part=" + name]; text, code, took = run(args, s); return name, read(name, args, text, code, s), took

def robot(place):
    args = ["--", "--script=robot", "--places=" + place]; text, code, took = run(args, 420); bugs = read("robot:" + place, args, text, None if code is None else 0, 420)
    for l in text.splitlines():
        m = re.match(r"\s*\d+\.\s+(.+)", l)             # the robot numbers what it found
        if m: bugs += read("robot:" + place, args, "FAIL  " + m.group(1), 0, 420)
    return "robot:" + place, bugs, took

def go(checks, places, workers):
    subprocess.run([godot(), "--headless", "--path", GAME, "--import"], capture_output=True, timeout=600)
    done = []; found = []
    with cf.ThreadPoolExecutor(workers) as ex:
        for f in cf.as_completed([ex.submit(smoke, c) for c in checks] + [ex.submit(robot, p) for p in places]):
            name, bugs, took = f.result(); done.append(name); found += bugs; print("%-16s %3.0f s   %s" % (name, took, "fine" if not bugs else "%d fault%s" % (len(bugs), "" if len(bugs) == 1 else "s")), flush=True)
    seen = {}
    for b in found:
        if b["id"] in seen: seen[b["id"]]["times"] += b["times"]; seen[b["id"]].setdefault("also", []).append(b["check"])
        else: seen[b["id"]] = b
    order = ["code does not compile", "crash", "script error", "stuck", "wrong behaviour"]; bugs = sorted(seen.values(), key=lambda b: (order.index(b["kind"]), -b["times"]))
    os.makedirs(OUT, exist_ok=True); json.dump({"when": time.strftime("%Y-%m-%d %H:%M"), "checks": done, "bugs": bugs}, open(os.path.join(OUT, "bugs.json"), "w", encoding="utf8"), indent=1, ensure_ascii=False)
    with open(os.path.join(OUT, "bugs.txt"), "w", encoding="utf8") as f:
        f.write("INDIAVERSE test round, %s\nTried: %s\n%s\n\n" % (time.strftime("%Y-%m-%d %H:%M"), ", ".join(done), "No faults found." if not bugs else "%d faults" % len(bugs)))
        for i, b in enumerate(bugs): f.write("%d. [%s] %s\n   %s%s\n" % (i + 1, b["kind"], b["what"], "game/%s line %d, " % (b["file"], b["line"]) if b["file"] else "", "found by " + b["check"]))
    return bugs

if __name__ == "__main__":
    a = argparse.ArgumentParser(description="Agent 1: plays the game and reports faults."); a.add_argument("--checks", default=""); a.add_argument("--places", default=""); a.add_argument("--all", action="store_true"); a.add_argument("--workers", type=int, default=max(1, (os.cpu_count() or 2) - 1)); a.add_argument("--list", action="store_true"); o = a.parse_args()
    if o.list: [print("%-10s %s" % (k, v[1])) for k, v in CHECKS.items()]; sys.exit()
    places = [p for p in o.places.split(",") if p]; checks = [c for c in o.checks.split(",") if c] or ([] if places and not o.all else (list(CHECKS) if o.all else QUICK))
    b = go(checks, places, o.workers); print("\n%s   (tools/agents/out/bugs.txt)" % ("No faults found." if not b else "%d faults written down." % len(b))); sys.exit(1 if b else 0)
