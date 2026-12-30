#!/usr/bin/env python3
"""Compares Scarlet with VS Code, Zed and Cursor on Linux: time from the start to the text on the screen, opening large files, typing, memory, size on disk.

    tools/compare.py WORK_FOLDER EDITORS_FOLDER RUNS [EDITOR...]

A run takes about two minutes for each editor: "scarlet", "vscode", "vscode, no AI, no extensions", "zed" and "cursor", or only those that are named.
Scarlet is the one that was built in this folder (`scarlet`).

EDITORS_FOLDER has the unpacked packages: `code/usr/share/code`, `zed/zed.app` and `cursor/usr/share/cursor`. docs/compare.md says which, and where they
come from. WORK_FOLDER is made if it isn't there: the project from tools/compare-files.py, and for each editor a folder with its settings, in which it was
started twice before anything is measured. Every start that is measured gets a fresh copy of that folder. Remove WORK_FOLDER to begin anew.

All run on the same pretend screen, one after the other. Xvfb keeps its picture in a file (`-fbdir`), which is read every 4 ms, while typing every
millisecond: no editor is asked anything, and none knows.
- "Shown" is when nine tenths of the letters stand where they stand in the last picture, and nine tenths of the rest is empty as there. Which colour a letter
  has doesn't count, because colours may come later. When a file is opened, only the places count where the file before had something else.
- "Typing" is from sending a key until something wider than a caret has changed in the line.

Cursor wants an account before it shows a file. For it only the time to that first page and the memory there are measured, never as "the text".
"""
import ctypes, json, mmap, os, random, shutil, signal, stat, statistics, struct, subprocess, sys, time
import numpy as np

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if len(sys.argv) < 4: sys.exit(__doc__)
WORK, FROM, RUNS = os.path.abspath(sys.argv[1]), os.path.abspath(sys.argv[2]), int(sys.argv[3])
PROJECT, NOW = f"{WORK}/project", f"{WORK}/now"
SMALL = f"{PROJECT}/src/small.rs"
CODE, ZED, CURSOR = f"{FROM}/code/usr/share/code", f"{FROM}/zed/zed.app", f"{FROM}/cursor/usr/share/cursor"
# This computer has no place for passwords, and Cursor asks about that. None is kept.
CODE_ARGS = ["--no-sandbox", "--password-store=basic", f"--user-data-dir={NOW}/data", f"--extensions-dir={NOW}/extensions"]

QUIET = {"telemetry.telemetryLevel": "off", "update.mode": "none", "extensions.autoUpdate": "off", "extensions.autoCheckUpdates": False,
         "workbench.startupEditor": "none", "security.workspace.trust.enabled": False, "workbench.enableExperiments": False}
ZED_QUIET = {"telemetry": {"diagnostics": False, "metrics": False}, "auto_update": False, "session": {"trust_all_worktrees": True}, "enable_language_server": False}

# "at": where lines 3 to 20 of the text are, x, y, w, h. "line": where line 2 is, in which is typed. "keeps": its settings, and where they lie in its folder.
EDITORS = {
    "scarlet": {"at": (300, 99, 496, 392), "line": (300, 77, 496, 21), "run": [f"{HERE}/scarlet"], "files": [f"{HERE}/scarlet", f"{HERE}/fonts", "/usr/local/lib/libwgpu_native.so"],
        "keeps": ("scarlet/last", f"scarlet 1\nfolder\t{PROJECT}\nat\t0\ntab\t0\t0\t{SMALL}\n"), "env": {"XDG_STATE_HOME": NOW}},
    "vscode": {"at": (420, 128, 440, 342), "line": (420, 109, 440, 19), "run": [f"{CODE}/code", *CODE_ARGS, PROJECT, SMALL], "files": [CODE], "keeps": ("data/User/settings.json", json.dumps(QUIET, indent=1))},
    "vscode, no AI, no extensions": {"at": (420, 128, 440, 342), "line": (420, 109, 440, 19), "run": [f"{CODE}/code", *CODE_ARGS, "--disable-extensions", PROJECT, SMALL], "files": [CODE],
        "keeps": ("data/User/settings.json", json.dumps({**QUIET, "chat.disableAIFeatures": True}, indent=1))},
    "zed": {"at": (95, 161, 480, 430), "line": (95, 137, 480, 24), "run": [f"{ZED}/libexec/zed-editor", "--user-data-dir", f"{NOW}/data", PROJECT, SMALL], "files": [ZED],
        "keeps": ("data/config/settings.json", json.dumps(ZED_QUIET, indent=1)),
        "env": {"ZED_ALLOW_EMULATED_GPU": "1", "ZED_WINDOW_POSITION": "0,0", "ZED_WINDOW_SIZE": "1280,800", "ZED_ALLOW_ROOT": "true", "VK_ICD_FILENAMES": "/usr/share/vulkan/icd.d/lvp_icd.json"}},
    "cursor": {"at": (425, 280, 430, 215), "line": None, "run": [f"{CURSOR}/cursor", *CODE_ARGS, PROJECT, SMALL], "files": [CURSOR], "keeps": ("data/User/settings.json", json.dumps(QUIET, indent=1))},
}
if len(sys.argv) > 4: EDITORS = {n: EDITORS[n] for n in sys.argv[4:]}
LETTERS = "mwnhuaegskmwnhuaegskmwnhu"

class Screen:
    def __init__(self, n):
        self.dir = f"{WORK}/screen"
        shutil.rmtree(self.dir, ignore_errors=True); os.makedirs(self.dir)
        self.x = subprocess.Popen(["Xvfb", f":{n}", "-screen", "0", "1280x800x24", "-noreset", "-fbdir", self.dir], stderr=subprocess.DEVNULL)
        self.env = {**os.environ, "DISPLAY": f":{n}", "LC_ALL": "C.UTF-8", "HOME": f"{WORK}/home"}
        self.env.pop("WAYLAND_DISPLAY", None)
        while subprocess.run(["xdotool", "getdisplaygeometry"], env=self.env, capture_output=True).returncode: time.sleep(0.05)
        # The pointer would stand in the middle of the text, and blink. (Without -noreset it goes back there.)
        self.do("mousemove", "1279", "799")
        with open(f"{self.dir}/Xvfb_screen0", "rb") as f: self.map = mmap.mmap(f.fileno(), 0, access=mmap.ACCESS_READ)
        head = struct.unpack(">25I", self.map[:100])
        self.start, self.line = head[0] + head[19] * 12, head[12]
        self.all = np.frombuffer(self.map, np.uint8, self.line * 800, self.start).reshape(800, self.line // 4, 4)
        # Keys without starting a program for each, which would take longer than what is measured.
        self.lib, self.test = ctypes.CDLL("libX11.so.6"), ctypes.CDLL("libXtst.so.6")
        self.lib.XOpenDisplay.restype = ctypes.c_void_p
        self.lib.XKeysymToKeycode.argtypes = [ctypes.c_void_p, ctypes.c_ulong]
        self.lib.XFlush.argtypes = self.lib.XCloseDisplay.argtypes = [ctypes.c_void_p]
        self.test.XTestFakeKeyEvent.argtypes = [ctypes.c_void_p, ctypes.c_uint, ctypes.c_int, ctypes.c_ulong]
        self.door = self.lib.XOpenDisplay(f":{n}".encode())
    def part(self, at):
        x, y, w, h = at
        return self.all[y:y + h, x:x + w, :3].copy()
    def do(self, *words): subprocess.run(["xdotool", *words], env=self.env, check=True)
    def front(self):
        """Tells the largest window that it is the one that is typed in, which nobody else does here. Some blink their caret only then."""
        best = (0, None)
        for w in subprocess.run(["xdotool", "search", "--onlyvisible", "--name", "."], env=self.env, capture_output=True, text=True).stdout.split():
            size = dict(l.split("=") for l in subprocess.run(["xdotool", "getwindowgeometry", "--shell", w], env=self.env, capture_output=True, text=True).stdout.split() if "=" in l)
            best = max(best, (int(size.get("WIDTH", 0)) * int(size.get("HEIGHT", 0)), w))
        if best[1]: self.do("windowfocus", best[1])
        else: NOTES.append("no window to type in")
    def press(self, letter):
        """Presses and lets go, and says when it was sent."""
        code = self.lib.XKeysymToKeycode(self.door, ord(letter))
        since = time.monotonic()
        self.test.XTestFakeKeyEvent(self.door, code, 1, 0); self.test.XTestFakeKeyEvent(self.door, code, 0, 0); self.lib.XFlush(self.door)
        return since
    def end(self): self.lib.XCloseDisplay(self.door); self.x.terminate(); self.x.wait()

def ink(p, ground):
    """Where something stands: what differs from the colour that is the most usual in its row of the last picture."""
    return abs(p.astype(int) - ground).max(2) > 60

def marks(end, old):
    """The letters of the last picture, and what is empty in it. With `old`, what stood there before, only the places where that was different."""
    ground = np.median(end, axis=1, keepdims=True)
    is_, was = ink(end, ground), None if old is None else ink(old, ground)
    return ground, is_ if old is None else is_ & ~was, ~is_ if old is None else ~is_ & was

def watch(screen, at, since, old=None, still=3.0, most=90.0):
    """Every new picture of that part with its time, until there are letters that weren't there before and nothing changed for `still` seconds."""
    out = [(0.0, screen.part(at))]
    last = time.monotonic()
    while True:
        now, p = time.monotonic(), screen.part(at)
        if not np.array_equal(p, out[-1][1]): out.append((now - since, p)); last = now
        if now - since > most: return out
        if now - last > still and len(out) > 1:
            if marks(p, old)[1].sum() >= 300: return out
            last = now
        time.sleep(0.004)

def shown(seen, old=None):
    """When the text was there, in milliseconds."""
    ground, letters, rest = marks(seen[-1][1], old)
    if letters.sum() < 300: return None
    for t, p in seen[1:]:
        now = ink(p, ground)
        if now[letters].mean() >= 0.9 and (not rest.any() or (~now[rest]).mean() >= 0.9): return round(t * 1000)

def typing(screen, line):
    """Milliseconds from each of 50 keys to the changed line. The text goes into line 2, after "// ", 25 letters and once more."""
    out = []
    screen.do("key", "ctrl+Home"); screen.do("key", "Down"); time.sleep(0.5)
    for again in range(2):
        if again: screen.do("key", "shift+Home"); screen.do("key", "Delete"); time.sleep(0.5)
        screen.do("type", "--delay", "100", "// "); time.sleep(1)
        for letter in LETTERS:
            before = screen.part(line).astype(int)
            since = screen.press(letter)
            while True:
                now, p = time.monotonic(), screen.part(line)
                # A caret is two or three columns wide, a letter more.
                if (abs(p - before).max(2).max(0) > 40).sum() >= 5: out.append(round((now - since) * 1000, 1)); break
                if now - since > 15: out.append(None); break
                time.sleep(0.001)
            time.sleep(random.uniform(0.12, 0.25))
    return out

def copy(a, b):
    """A folder with settings. The doors through which running programs talk can't be copied, and needn't be."""
    shutil.copytree(a, b, symlinks=True, ignore=lambda d, ns: [n for n in ns if stat.S_ISSOCK(os.lstat(f"{d}/{n}").st_mode)])

def begin(name, screen, fresh=True):
    e = EDITORS[name]
    if fresh:
        shutil.rmtree(NOW, ignore_errors=True)
        copy(f"{WORK}/kept/{name}", NOW)
    return time.monotonic(), subprocess.Popen(e["run"], env={**screen.env, **e.get("env", {})}, cwd=PROJECT, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)

def prepare():
    """The project, and each editor's settings after two starts, so that nothing is counted that happens only once."""
    os.makedirs(f"{WORK}/home", exist_ok=True)
    if not os.path.exists(PROJECT): subprocess.run([sys.executable, f"{HERE}/tools/compare-files.py", PROJECT], check=True)
    for name, e in EDITORS.items():
        kept = f"{WORK}/kept/{name}"
        if os.path.exists(kept): continue
        shutil.rmtree(NOW, ignore_errors=True)
        path, text = e["keeps"]
        os.makedirs(os.path.dirname(f"{NOW}/{path}"))
        with open(f"{NOW}/{path}", "w") as f: f.write(text)
        for _ in range(2):
            screen = Screen(299)
            _, p = begin(name, screen, fresh=False)
            time.sleep(25); finish(p); screen.end()
        copy(NOW, kept)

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

REST = {}
def settle(name, pid, least, first):
    """Waits at least that many seconds, and until the program has nothing more to do: some still read a large file long after it is on the screen.
    With only the small file open it is at rest when it uses the same twice in a row; later when it uses hardly more than that. A blinking caret may cost
    something all the time. Returns what it used at last, in parts of one processor."""
    def used():
        total = 0
        for q in family(pid):
            try: total += sum(map(int, open(f"/proc/{q}/stat").read().rsplit(")", 1)[1].split()[11:13]))
            except OSError: pass
        return total / os.sysconf("SC_CLK_TCK")
    since, last = time.monotonic(), -9
    time.sleep(max(0, least - 6))
    while time.monotonic() - since < 120:
        before, start = used(), time.monotonic(); time.sleep(3)
        use = (used() - before) / (time.monotonic() - start)
        if first and abs(use - last) < 0.1: REST[name] = use; return round(use, 2)
        if not first and use <= max(0.4, REST[name] + 0.3): return round(use, 2)
        last = use
    NOTES.append(f"{name}: still uses {use:.1f} processors after two minutes")
    if first: REST[name] = use
    return round(use, 2)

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

def files_of(paths):
    for top in paths:
        for f in [top] if os.path.isfile(top) else [os.path.join(d, n) for d, _, ns in os.walk(top) for n in ns]:
            if not os.path.islink(f): yield f

def forget(paths):
    """Takes the files out of the system's memory, so that they are read from the disk again."""
    for f in files_of(paths):
        fd = os.open(f, os.O_RDONLY); os.posix_fadvise(fd, 0, 0, os.POSIX_FADV_DONTNEED); os.close(fd)

def save(screen, path):
    subprocess.run(["import", "-window", "root", path], env=screen.env, check=True)

KNOWN, NOTES = {}, []
def check(screen, name, what, at, run):
    """A person looks at the first round's picture. The later ones have to be like it, else it is told and kept."""
    p = screen.part(at); p = ink(p, np.median(p, axis=1, keepdims=True)); key = f"{name}-{what}"
    if key not in KNOWN: KNOWN[key] = p; save(screen, f"{WORK}/{key}.png"); return
    same = (p & KNOWN[key]).sum() / max(1, (p | KNOWN[key]).sum())
    if same < 0.95: NOTES.append(f"round {run}, {key}: only {same:.0%} like the first picture"); save(screen, f"{WORK}/{key}-round-{run}.png")

def late(v):
    """The 95th of a hundred."""
    return sorted(v)[max(0, -(-95 * len(v) // 100) - 1)]

def busy(seconds=5):
    """How much of one processor this computer uses while nothing is measured: a forgotten program would spoil every number."""
    def now():
        with open("/proc/stat") as f: x = [int(n) for n in f.readline().split()[1:9]]
        return (sum(x) - x[3] - x[4]) / os.sysconf("SC_CLK_TCK")
    a = now(); time.sleep(seconds)
    return (now() - a) / seconds

def main():
    used = busy()
    print(f"before the start this computer uses {used * 100:.0f} % of one processor", flush=True)
    if used > 0.15: sys.exit("Something else is running here. Stop it first.")
    prepare()
    out = {n: {"start": [], "cold": [], "rest": [], "open": {"large": [], "huge": []}, "type": {"small": [], "huge": []}, "memory": {"small": [], "large": [], "huge": []}} for n in EDITORS}
    for run in range(RUNS):
        for name in list(EDITORS)[run % len(EDITORS):] + list(EDITORS)[:run % len(EDITORS)]:
            e, o = EDITORS[name], out[name]
            for kind in ("start", "cold"):
                screen = Screen(300 + run)
                if kind == "cold":
                    os.sync(); forget(e["files"])
                since, p = begin(name, screen)
                o[kind].append(shown(watch(screen, e["at"], since)))
                check(screen, name, "small", e["at"], run); screen.front()
                if kind == "start":
                    o["rest"].append(settle(name, p.pid, 12, True)); o["memory"]["small"].append(memory(p.pid))
                    for size in ("large", "huge") if e["line"] else ():
                        # The same way in all: Ctrl+P, the name, Enter.
                        old = screen.part(e["at"])
                        screen.do("key", "ctrl+p"); time.sleep(1); screen.do("type", "--delay", "30", f"{size}.rs"); time.sleep(3)
                        t = time.monotonic(); screen.do("key", "Return")
                        o["open"][size].append(shown(watch(screen, e["at"], t, old), old))
                        check(screen, name, size, e["at"], run)
                        settle(name, p.pid, 12, False); o["memory"][size].append(memory(p.pid))
                    if e["line"]: o["type"]["huge"] += typing(screen, e["line"]); time.sleep(5); check(screen, name, "typed-huge", e["line"], run)
                elif e["line"]:
                    settle(name, p.pid, 6, True); o["type"]["small"] += typing(screen, e["line"]); time.sleep(1); check(screen, name, "typed-small", e["line"], run)
                finish(p); screen.end()
            print(run, name, json.dumps({k: (v[-1] if isinstance(v, list) else {a: b[-1:] for a, b in v.items()}) for k, v in o.items()}), flush=True)
    json.dump({"results": out, "notes": NOTES}, open(f"{WORK}/results.json", "w"), indent=1)
    for name, o in out.items():
        print(f"\n{name}   {sum(os.path.getsize(f) for f in files_of(EDITORS[name]['files'])) / 1e6:.1f} MB on the disk")
        word = "the text" if EDITORS[name]["line"] else "its first page, which asks for an account"
        rows = {f"start to {word}": o["start"], "the same, from the disk": o["cold"]}
        for s, v in o["open"].items(): rows[f"open {s}"] = v
        for what, v in rows.items():
            good = [x for x in v if x is not None]
            if good: print(f"  {what:30} middle {statistics.median(good):7.0f} ms   from {min(good)} to {max(good)}" + (f"   {len(v) - len(good)} not seen" if len(good) < len(v) else ""))
        for s, v in o["type"].items():
            good = [x for x in v if x is not None]
            if good: print(f"  typing in {s:20} middle {statistics.median(good):7.0f} ms   95 of 100 within {late(good):.0f}, longest {max(good):.0f}, {len(good)} of {len(v)} keys seen")
        print(f"  while nothing happens          middle {statistics.median(o['rest']) * 100:7.0f} % of one processor   from {min(o['rest']) * 100:.0f} to {max(o['rest']) * 100:.0f}")
        for s, v in o["memory"].items():
            if v: print(f"  memory with {s:18} middle {statistics.median(x[0] for x in v):7.0f} MB   from {min(x[0] for x in v)} to {max(x[0] for x in v)}, {v[-1][1]} processes")
    for n in NOTES: print("noted: " + n)

if __name__ == "__main__": main()
