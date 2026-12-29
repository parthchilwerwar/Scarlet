#!/usr/bin/env python3
"""Compares Scarlet with VS Code on Linux: time from the start to the text on the screen, opening large files, memory, size on disk.

    tools/compare.py WORK_FOLDER VSCODE_FOLDER RUNS [EDITOR...]

A run takes about a minute for each editor: "scarlet", "vscode" and "vscode, no AI, no extensions", or only those that are named.

VSCODE_FOLDER is an unpacked package (`usr/share/code`). WORK_FOLDER has `project/src/{small,large,huge}.rs`, and for each editor a folder
with its settings after one start, `scarlet-state`, `code-profile` and `code-bare-profile` (AI switched off). Every run gets a fresh copy of these.

Both run on the same pretend screen. Xvfb keeps its picture in a file (`-fbdir`), which is read every 4 ms: neither editor is asked anything,
and neither knows. "Shown" is when nine tenths of the letters stand where they stand in the last picture. Their colours may come later.
"""
import json, mmap, os, shutil, signal, statistics, struct, subprocess, sys, time
import numpy as np

WORK, CODE, RUNS = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2]), int(sys.argv[3])
HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PROJECT = f"{WORK}/project"
CODE_RUN = [f"{CODE}/code", "--no-sandbox", f"--user-data-dir={WORK}/now", f"--extensions-dir={WORK}/no-extensions", PROJECT, f"{PROJECT}/src/small.rs"]
# Where lines 3 to 20 of the text are: x, y, w, h. The line with the caret isn't in it, because that blinks.
EDITORS = {
    "scarlet": {"at": (305, 95, 380, 390), "keeps": "scarlet-state", "run": [f"{HERE}/scarlet"], "files": [f"{HERE}/scarlet", f"{HERE}/fonts", "/usr/local/lib/libwgpu_native.so"]},
    "vscode": {"at": (422, 130, 440, 340), "keeps": "code-profile", "run": CODE_RUN, "files": [CODE]},
    "vscode, no AI, no extensions": {"at": (422, 130, 440, 340), "keeps": "code-bare-profile", "run": [*CODE_RUN, "--disable-extensions"], "files": [CODE]},
}

if len(sys.argv) > 4: EDITORS = {n: EDITORS[n] for n in sys.argv[4:]}

class Screen:
    def __init__(self, n):
        self.dir = f"{WORK}/screen"
        shutil.rmtree(self.dir, ignore_errors=True); os.makedirs(self.dir)
        self.x = subprocess.Popen(["Xvfb", f":{n}", "-screen", "0", "1280x800x24", "-noreset", "-fbdir", self.dir], stderr=subprocess.DEVNULL)
        self.env = {**os.environ, "DISPLAY": f":{n}"}
        self.env.pop("WAYLAND_DISPLAY", None)
        while subprocess.run(["xdotool", "getdisplaygeometry"], env=self.env, capture_output=True).returncode: time.sleep(0.05)
        # The pointer would stand in the middle of the text, and blink. (Without -noreset it goes back there.)
        self.do("mousemove", "1279", "799")
        with open(f"{self.dir}/Xvfb_screen0", "rb") as f: self.map = mmap.mmap(f.fileno(), 0, access=mmap.ACCESS_READ)
        head = struct.unpack(">25I", self.map[:100])
        self.start, self.line = head[0] + head[19] * 12, head[12]
        self.all = np.frombuffer(self.map, np.uint8, self.line * 800, self.start).reshape(800, self.line // 4, 4)
    def part(self, at):
        x, y, w, h = at
        return self.all[y:y + h, x:x + w, :3].copy()
    def do(self, *words): subprocess.run(["xdotool", *words], env=self.env, check=True)
    def end(self): self.x.terminate(); self.x.wait()

def watch(screen, at, since, still=3.0, most=90.0):
    """Every new picture of that part with its time, until nothing changed for `still` seconds."""
    out = [(0.0, screen.part(at))]
    last = time.monotonic()
    while True:
        now, p = time.monotonic(), screen.part(at)
        if not np.array_equal(p, out[-1][1]): out.append((now - since, p)); last = now
        if (now - last > still and len(out) > 1) or now - since > most: return out
        time.sleep(0.004)

def shown(seen):
    """When the text was there, in milliseconds."""
    before, end = seen[0][1].max(2).astype(int), seen[-1][1].max(2).astype(int)
    moved = abs(end - before) > 60
    for t, p in seen[1:]:
        if (abs(p.max(2).astype(int) - end)[moved] < 60).mean() >= 0.9: return round(t * 1000)

def begin(name, screen):
    e = EDITORS[name]
    shutil.rmtree(f"{WORK}/now", ignore_errors=True)
    shutil.copytree(f"{WORK}/{e['keeps']}", f"{WORK}/now")
    env = {**screen.env, "XDG_STATE_HOME": f"{WORK}/now"} if name == "scarlet" else screen.env
    return time.monotonic(), subprocess.Popen(e["run"], env=env, cwd=PROJECT, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)

def family(pid):
    """The process and all it started, also what those started."""
    kids = {}
    for p in filter(str.isdigit, os.listdir("/proc")):
        try: kids.setdefault(int(open(f"/proc/{p}/stat").read().rsplit(")", 1)[1].split()[1]), []).append(int(p))
        except OSError: pass
    out, todo = [], [pid]
    while todo: p = todo.pop(); out.append(p); todo += kids.get(p, [])
    return out

def memory(pid):
    """Megabytes, what is shared counted once (PSS), and how many processes."""
    all_ = family(pid); kb = 0
    for p in all_:
        try: kb += next(int(l.split()[1]) for l in open(f"/proc/{p}/smaps_rollup") if l.startswith("Pss:"))
        except (OSError, StopIteration): pass
    return round(kb / 1024), len(all_)

def finish(p):
    ours = family(p.pid)
    p.terminate()
    try: p.wait(10)
    except subprocess.TimeoutExpired: pass
    time.sleep(0.5)
    for q in ours:
        try: os.kill(q, signal.SIGKILL)
        except ProcessLookupError: pass
    p.wait()

def forget(paths):
    """Takes the files out of the system's memory, so that they are read from the disk again."""
    for top in paths:
        for f in [top] if os.path.isfile(top) else [os.path.join(d, n) for d, _, ns in os.walk(top) for n in ns]:
            if os.path.islink(f): continue
            fd = os.open(f, os.O_RDONLY); os.posix_fadvise(fd, 0, 0, os.POSIX_FADV_DONTNEED); os.close(fd)

def save(screen, path):
    subprocess.run(["import", "-window", "root", path], env=screen.env, check=True)

def main():
    out = {n: {"start": [], "cold": [], "open": {"large": [], "huge": []}, "memory": {"small": [], "large": [], "huge": []}} for n in EDITORS}
    for run in range(RUNS):
        for name in list(EDITORS)[run % len(EDITORS):] + list(EDITORS)[:run % len(EDITORS)]:
            e, o = EDITORS[name], out[name]
            for kind in ("start", "cold"):
                screen = Screen(300 + run)
                if kind == "cold":
                    os.sync(); forget(e["files"])
                since, p = begin(name, screen)
                o[kind].append(shown(watch(screen, e["at"], since)))
                if kind == "start":
                    time.sleep(12); o["memory"]["small"].append(memory(p.pid))
                    if run == 0: save(screen, f"{WORK}/{name}-small.png")
                    for size in ("large", "huge"):
                        # The same way in both: Ctrl+P, the name, Enter.
                        screen.do("key", "ctrl+p"); time.sleep(1); screen.do("type", "--delay", "30", f"{size}.rs"); time.sleep(3)
                        t = time.monotonic(); screen.do("key", "Return")
                        o["open"][size].append(shown(watch(screen, e["at"], t)))
                        time.sleep(12); o["memory"][size].append(memory(p.pid))
                        if run == 0: save(screen, f"{WORK}/{name}-{size}.png")
                finish(p); screen.end()
            print(run, name, json.dumps({k: (v[-1] if isinstance(v, list) else {a: b[-1] for a, b in v.items()}) for k, v in o.items()}), flush=True)
    json.dump(out, open(f"{WORK}/results.json", "w"), indent=1)
    for name, o in out.items():
        print("\n" + name)
        rows = {"start": o["start"], "start from the disk": o["cold"]}
        for s, v in o["open"].items(): rows[f"open {s}"] = v
        for what, v in rows.items(): print(f"  {what:30} middle {statistics.median(v):7.0f} ms   from {min(v)} to {max(v)}")
        for s, v in o["memory"].items(): print(f"  memory with {s:18} middle {statistics.median(x[0] for x in v):7.0f} MB   from {min(x[0] for x in v)} to {max(x[0] for x in v)}, {v[-1][1]} processes")

if __name__ == "__main__": main()
