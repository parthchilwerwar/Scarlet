#!/usr/bin/env python3
"""Works in Scarlet's real window like somebody in a great hurry, on any project, and looks whether it holds.

    tools/load.py [--seconds 60] [--seed 1] [--app ./scarlet] [--out out/load] PROJECT...

For each project a window on a pretend screen of its own (Xvfb, xdotool). It opens files by name, scrolls, types and undoes, finds, searches the whole project
and turns away before the end, changes tabs and panels, and pulls the window to other sizes, all by chance but the same again with the same seed. After each
deed one key is pressed whose answer is easy to see (the files go and come): how long that takes is how long the window kept somebody waiting. Nothing is saved.

It tells: crashes with the last deeds, every answer that took over a second, the memory at the start, at most and after closing all tabs, what the window uses
when nobody touches it, and whether anything in the project was changed. All of it goes into OUT/NAME.json, with a picture of the end.
"""
import argparse, hashlib, json, mmap, os, random, shutil, signal, subprocess, sys, tempfile, time

WORDS = ["return", "struct", "TODO", "function", "include", "test", "kmalloc", "error", "the", "x", "self", "class ", "0x", "==", "é", "नम"]
W, H = 1280, 800
# The ground of the files, as the picture has it: blue, green, red.
SIDE = bytes([0x05, 0x05, 0x07])


class Screen:
    """A pretend screen whose picture lies in a file, so looking at it asks nobody."""

    def __init__(self, n):
        self.dir = tempfile.mkdtemp(prefix="scarlet-load-")
        self.name = f":{n}"
        self.p = subprocess.Popen(["Xvfb", self.name, "-screen", "0", f"{W}x{H}x24", "-fbdir", self.dir], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        self.env = dict(os.environ, DISPLAY=self.name)
        self.env.pop("WAYLAND_DISPLAY", None)
        for _ in range(100):
            if subprocess.run(["xdotool", "getdisplaygeometry"], env=self.env, capture_output=True).returncode == 0: break
            time.sleep(0.05)
        f = open(f"{self.dir}/Xvfb_screen0", "rb")
        size = os.fstat(f.fileno()).st_size
        self.data = mmap.mmap(f.fileno(), size, prot=mmap.PROT_READ)
        self.start, self.row = size - W * H * 4, W * 4

    def dot(self, x, y): return self.data[self.start + y * self.row + x * 4:self.start + y * self.row + x * 4 + 3]

    def keys(self, *words): subprocess.run(["xdotool", *map(str, words)], env=self.env, capture_output=True)
    def picture(self, path): subprocess.run(["import", "-window", "root", path], env=self.env, capture_output=True)

    def end(self):
        self.p.terminate(); self.p.wait()
        shutil.rmtree(self.dir, ignore_errors=True)


def memory(pid):
    try:
        for l in open(f"/proc/{pid}/status"):
            if l.startswith("VmRSS"): return int(l.split()[1]) // 1024
    except OSError: pass
    return 0

def used(pid):
    """Seconds of work so far."""
    try: a = open(f"/proc/{pid}/stat").read().rsplit(")", 1)[1].split()
    except OSError: return 0.0
    return (int(a[11]) + int(a[12])) / os.sysconf("SC_CLK_TCK")

def state_of(root):
    """What Git says about the project, so that a change is noticed. None without Git."""
    r = subprocess.run(["git", "-C", root, "status", "--porcelain"], capture_output=True)
    return hashlib.sha1(r.stdout).hexdigest() if r.returncode == 0 else None

def files_in(root):
    r = subprocess.run(["git", "-C", root, "ls-files", "-z"], capture_output=True)
    if r.returncode == 0 and r.stdout: return [x.decode("utf-8", "replace") for x in r.stdout.split(b"\0") if x]
    return [os.path.relpath(os.path.join(d, f), root) for d, ds, fs in os.walk(root) for f in fs][:200000]


def try_one(a, root, n):
    name = os.path.basename(os.path.abspath(root))
    dice, files, before = random.Random(f"{a.seed}{name}"), files_in(root), state_of(root)
    folders = {}
    for f in files: folders.setdefault(f.split("/")[0] if "/" in f else "", []).append(f)
    names = sorted(folders)
    screen, home = Screen(n), tempfile.mkdtemp(prefix="scarlet-home-")
    env = dict(screen.env, HOME=home, XDG_STATE_HOME=f"{home}/state")
    log = open(f"{a.out}/{name}.log", "wb")
    t0 = time.time()
    p = subprocess.Popen([os.path.abspath(a.app), os.path.abspath(root)], env=env, stdout=log, stderr=log, stdin=subprocess.DEVNULL)
    win = ""
    while not win and p.poll() is None and time.time() - t0 < 30:
        win = subprocess.run(["xdotool", "search", "--onlyvisible", "--name", "Scarlet"], env=screen.env, capture_output=True, text=True).stdout.split("\n")[0]
    time.sleep(1.5)
    screen.keys("windowfocus", win)
    out = {"project": name, "files": len(files), "seconds": a.seconds, "seed": a.seed, "deeds": 0, "late": [], "end": "well", "memory": {"start": memory(p.pid)}}
    waits, deeds, spent, most = [], [], {}, memory(p.pid)

    def files_are(shown, longest=20, t=None):
        """Waits until the list of files is there, or gone: its ground has one colour, which the editor beside it doesn't have. None: it never was."""
        t = t or time.time()
        while time.time() - t < longest:
            if (screen.dot(2, 560) == SIDE) == shown: return time.time() - t
            if p.poll() is not None: return None
            time.sleep(0.003)
        return None

    def answers():
        """How long until the files have gone after a key, and come back. None: not within 20 seconds."""
        if files_are(True) is None: return None
        t = time.time()
        screen.keys("key", "ctrl+b")
        a = files_are(False, t=t)
        if a is None: return None
        t = time.time()
        screen.keys("key", "ctrl+b")
        b = files_are(True, t=t)
        return None if b is None else max(a, b)

    def one():
        """One deed, by chance."""
        k = dice.choices(["open", "scroll", "type", "find", "search", "tab", "close", "panel", "size", "command", "click", "jump"], [20, 14, 12, 8, 8, 8, 6, 3, 3, 4, 8, 8])[0]
        if k == "open":
            # A folder first: otherwise one with thousands of files hides all others.
            f = dice.choice(folders[dice.choice(names)])
            short = "".join(c for c in os.path.basename(f) if 32 < ord(c) < 127)[:24] or "a"
            screen.keys("key", "ctrl+p"); screen.keys("type", "--delay", "4", short); time.sleep(0.15); screen.keys("key", "Return")
            # A link, or a name with letters that no keyboard has, may not be in the list.
            if os.path.islink(os.path.join(root, f)) or not f.isascii(): time.sleep(0.2); screen.keys("key", "Escape")
            return f"open {f}"
        if k == "scroll":
            screen.keys("mousemove", 640, 400, "click", "--repeat", dice.randint(3, 40), "--delay", 3, dice.choice([4, 5, 5]))
        elif k == "jump": screen.keys("key", *dice.choice([["ctrl+End"], ["ctrl+Home"], ["Next", "Next", "Next"], ["ctrl+End", "ctrl+Home", "ctrl+End"]]))
        elif k == "type":
            w = dice.choice(WORDS[:12])
            screen.keys("mousemove", 640, 300, "click", 1); screen.keys("type", "--delay", "3", w)
            screen.keys("key", "--delay", 3, *["ctrl+z"] * (len(w) + 2))
        elif k == "find":
            screen.keys("key", "ctrl+f"); screen.keys("type", "--delay", "4", dice.choice(WORDS)); screen.keys("key", "F3", "F3", "F3", "Escape")
        elif k == "search":
            screen.keys("key", "ctrl+shift+f"); screen.keys("type", "--delay", "4", dice.choice(WORDS)); time.sleep(dice.choice([0, 0.05, 0.5, 2])); screen.keys("key", "Escape")
        elif k == "tab": screen.keys("key", *dice.choice([["ctrl+Tab"], ["ctrl+shift+Tab"], ["ctrl+Tab"] * 5]))
        elif k == "close": screen.keys("key", "ctrl+w")
        elif k == "panel": screen.keys("key", "ctrl+alt+b")
        elif k == "size": screen.keys("windowsize", win, dice.randint(900, W), dice.randint(600, H))
        elif k == "command":
            screen.keys("key", "ctrl+shift+p"); screen.keys("type", "--delay", "4", dice.choice(["go", "show", "git", "set", "zz"])); screen.keys("key", "Escape")
        elif k == "click": screen.keys("mousemove", dice.randint(260, 900), dice.randint(60, 560), "click", "--repeat", dice.randint(1, 3), 1)
        return k

    end = time.time() + a.seconds
    while time.time() < end and p.poll() is None:
        t = time.time()
        deeds.append(one())
        long = time.time() - t
        w = answers()
        spent.setdefault(deeds[-1].split()[0], []).append(long)
        if w is None:
            out["end"] = f"ended by itself with {p.poll()}" if p.poll() is not None else "no answer for 20 seconds"
            break
        waits.append(w)
        if w > 1: out["late"].append([round(w, 2), deeds[-1]])
        most = max(most, memory(p.pid))
    screen.picture(f"{a.out}/{name}.png")
    out["deeds"], out["last"] = len(deeds), deeds[-6:]
    if waits:
        waits.sort()
        out["answer ms"] = {"middle": round(waits[len(waits) // 2] * 1000), "95 of 100": round(waits[int(len(waits) * 0.95)] * 1000), "longest": round(waits[-1] * 1000)}
    out["memory"]["most"] = most
    if os.environ.get("LOAD_TIMES"): out["times"] = {k: round(sum(v) / len(v), 2) for k, v in spent.items()}
    if p.poll() is None and out["end"] == "well":
        for _ in range(40): screen.keys("key", "--delay", 10, "ctrl+w", "Escape")
        time.sleep(2)
        out["memory"]["all closed"], u = memory(p.pid), used(p.pid)
        time.sleep(4)
        out["work at rest"] = f"{(used(p.pid) - u) / 4 * 100:.1f} % of a core"
        screen.keys("key", "ctrl+q")
        try: out["exit"] = p.wait(8)
        except subprocess.TimeoutExpired:
            out["exit"] = "still there 8 seconds after Ctrl+Q"
            screen.picture(f"{a.out}/{name}-quit.png")
    if p.poll() is None: p.kill()
    p.wait()
    now = state_of(root)
    out["project untouched"] = "no Git here" if before is None else now == before
    screen.end(); shutil.rmtree(home, ignore_errors=True)
    json.dump(out, open(f"{a.out}/{name}.json", "w"), indent=1, ensure_ascii=False)
    return out


def main():
    x = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    x.add_argument("projects", nargs="+"); x.add_argument("--seconds", type=float, default=60); x.add_argument("--seed", default="1")
    x.add_argument("--app", default="./scarlet"); x.add_argument("--out", default="out/load")
    a = x.parse_args()
    os.makedirs(a.out, exist_ok=True)
    bad = 0
    for i, root in enumerate(a.projects):
        o = try_one(a, root, 100 + os.getpid() % 20000 + i)
        good = o["end"] == "well" and o["project untouched"] in (True, "no Git here") and o.get("exit") == 0
        bad += not good
        print("holds " if good else "FAILS ", json.dumps(o, ensure_ascii=False), flush=True)
    sys.exit(1 if bad else 0)


if __name__ == "__main__": main()
