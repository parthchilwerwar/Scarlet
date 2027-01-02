#!/usr/bin/env python3
"""Opens files of a large project by name and types at once, without waiting for them. Where do the letters land? They must all be in the right file.

    python3 tools/type-at-once.py ./scarlet /path/to/project [20] [seconds between Enter and the first letter]

Nothing is written into the project: a layer lies over it, as in tools/load.py.
"""
import os, random, shutil, subprocess, sys, tempfile, time
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import load

if len(sys.argv) < 3: sys.exit(__doc__)
app, root = os.path.abspath(sys.argv[1]), sys.argv[2]
n, pause = int(sys.argv[3]) if len(sys.argv) > 3 else 20, float(sys.argv[4]) if len(sys.argv) > 4 else 0
s, l = load.Screen(3000 + os.getpid() % 5000), load.Layer(root)
home = tempfile.mkdtemp(prefix="scarlet-wrong-")
env = dict(s.env, HOME=home, XDG_STATE_HOME=f"{home}/state", PATH="/usr/local/bin:/usr/bin:/bin")
if not l.there: sys.exit("No layer can be laid over the project here, so nothing is tried.")
p = subprocess.Popen(l.inside(app, root), env=env, cwd=home, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, stdin=subprocess.DEVNULL)
win = ""
while not win: win = load.run("xdotool", "search", "--onlyvisible", "--name", "Scarlet", env=s.env, text=True).stdout.split("\n")[0]
time.sleep(4); s.keys("windowfocus", win)
files = [f for f in load.files_in(root) if f.endswith((".c", ".h")) and f.isascii()]
names = {}
for f in files: names.setdefault(os.path.basename(f), []).append(f)
once = sorted(k for k, v in names.items() if len(v) == 1 and len(k) > 14)
pick = random.Random(5).sample(once, n)
# The first time the names of all files are read.
s.keys("key", "ctrl+p"); s.type("MAINTAINERS", 4); time.sleep(6); s.key("Return"); time.sleep(2)
for i, f in enumerate(pick):
    s.keys("key", "--delay", "4", "ctrl+p"); s.type(f, 4); s.key("Return")
    if pause: time.sleep(pause)
    s.type(f"qz{i:02}w ", 4); s.key("ctrl+s")
    time.sleep(random.Random(i).choice([0, 0.05, 0.3, 1.5]))
time.sleep(3)
right = wrong = none = 0
up = {}
for d, _, fs in os.walk(f"{l.dir}/up"):
    for x in fs:
        try: up[os.path.relpath(f"{d}/{x}", f"{l.dir}/up")] = open(f"{d}/{x}", encoding="utf-8", errors="replace").read()
        except OSError: pass
for i, f in enumerate(pick):
    at = [k for k, t in up.items() if f"qz{i:02}w" in t]
    ok = at == [names[f][0]]
    right += ok; wrong += any(k != names[f][0] for k in at); none += not at
    if not ok: print(i, f, "->", at or "nowhere")
print("right", right, "wrong", wrong, "nowhere", none)
p.terminate()
p.wait()
s.end()
l.end()
shutil.rmtree(home)
sys.exit(right != n)
