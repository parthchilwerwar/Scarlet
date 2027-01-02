#!/usr/bin/env python3
"""Works in Scarlet's real window like somebody in a great hurry, on any project, and looks whether it holds.

    tools/load.py [--seconds 60] [--seed 1,2,3] [--app ./scarlet] [--out out/load] [--ai 8123] [--only open,type] [--without chat] PROJECT...

For each project a window on a pretend screen of its own (Xvfb, xdotool). What it does is by chance, but the same again with the same seed: it opens files by
name, goes to lines, scrolls, types with one cursor and with many, undoes, finds and replaces, searches the whole project and turns away before the end, replaces in
all of it and takes that back, changes branches, tabs, panels, the size of the window and of everything in it, lets long lines go on in the next row, asks for
names and uses, lets programs print much in terminals, and with --ai PORT has a long talk with tools/fake-ai.py, which it starts there itself. After each deed one
key is pressed whose answer is easy to see (the files go and come): how long that takes is how long the window kept somebody waiting.

THE PROJECT STAYS AS IT IS: what is written goes into a layer over it (overlayfs in a mount namespace of its own, Linux only) that is thrown away. Without the
right to make one, all deeds that write are left out. At the end the layer is compared with the project: after everything was taken back they have to be the same.

It tells: crashes with the last deeds; every answer that took longer than --late ms, with the part of it that the window's own thread worked and the part that it
waited for the processor; the memory at the start, at most, over time and after closing all tabs; what the window uses when nobody touches it; files that are
not what they were. All of it goes into OUT/NAME-SEED.json, with a picture of the end and with --shots N one after every Nth deed.

    tools/load.py --server       is the language server that the window finds: it knows thousands of names
"""
import argparse, hashlib, json, mmap, os, random, shutil, socket, subprocess, sys, tempfile, time

WORDS = ["return", "struct", "TODO", "function", "include", "test", "kmalloc", "error", "the", "x", "self", "class ", "0x", "==", "é", "नम"]
W, H = 1280, 800
# The ground of the files, as the picture has it: blue, green, red.
SIDE = bytes([0x05, 0x05, 0x07])
# How often each deed comes. Those in WRITES need the layer.
DEEDS = {"open": 20, "scroll": 14, "type": 12, "find": 8, "search": 8, "tab": 8, "close": 6, "panel": 3, "size": 3, "command": 4, "click": 8, "jump": 8, "cursors": 6, "line": 5,
         "swap": 4, "wrap": 3, "zoom": 4, "names": 4, "uses": 3, "sweep": 1, "branch": 2, "terminal": 4, "git": 2, "chat": 10}
WRITES = ("sweep", "branch")
OURS = "scarlet-load"


def run(*words, **more): return subprocess.run([str(w) for w in words], capture_output=True, **more)


class Screen:
    """A pretend screen whose picture lies in a file, so looking at it asks nobody."""

    def __init__(self, n):
        self.dir = tempfile.mkdtemp(prefix="scarlet-load-")
        self.name = f":{n}"
        self.p = subprocess.Popen(["Xvfb", self.name, "-screen", "0", f"{W}x{H}x24", "-noreset", "-fbdir", self.dir], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        self.env = dict(os.environ, DISPLAY=self.name)
        self.env.pop("WAYLAND_DISPLAY", None)
        for _ in range(100):
            if run("xdotool", "getdisplaygeometry", env=self.env).returncode == 0: break
            time.sleep(0.05)
        # How soon a held key comes again, and how often in a second. Without xset it is what the screen has by itself.
        self.again = (0.15, 100) if shutil.which("xset") and run("xset", "r", "rate", 150, 100, env=self.env).returncode == 0 else (0.66, 25)
        f = open(f"{self.dir}/Xvfb_screen0", "rb")
        size = os.fstat(f.fileno()).st_size
        self.data = mmap.mmap(f.fileno(), size, prot=mmap.PROT_READ)
        self.start, self.row = size - W * H * 4, W * 4

    def dot(self, x, y): return self.data[self.start + y * self.row + x * 4:self.start + y * self.row + x * 4 + 3]
    def keys(self, *words): run("xdotool", *words, env=self.env)
    def key(self, *names, delay=6): self.keys("key", "--delay", delay, *names)
    def type(self, words, delay=4): self.keys("type", "--delay", delay, words)
    def picture(self, path): run("import", "-window", "root", path, env=self.env)

    def end(self):
        self.p.terminate(); self.p.wait()
        shutil.rmtree(self.dir, ignore_errors=True)


class Layer:
    """Lies over the project, so that nothing that is written reaches it. Only what is started `inside` sees it."""

    def __init__(self, root):
        self.root, self.dir, self.pid = root, tempfile.mkdtemp(prefix="scarlet-layer-"), 0
        for d in ("up", "work"): os.mkdir(f"{self.dir}/{d}")
        mine = [] if os.geteuid() == 0 else ["-r"]
        # A program that only waits holds the place where the layer is.
        self.p = subprocess.Popen(["unshare", "-m", *mine, "--propagation", "private", "sh", "-c", 'mount -t overlay overlay -o "lowerdir=$1,upperdir=$2/up,workdir=$2/work" "$1" && echo ready && exec sleep 1000000', "sh", root, self.dir],
                                  stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, stdin=subprocess.DEVNULL)
        self.there = self.p.stdout.readline() == b"ready\n"
        self.way = ["nsenter", "-t", str(self.p.pid), *(["-U", "--preserve-credentials"] if mine else []), "-m", "--"]

    def inside(self, *words): return [*self.way, *map(str, words)] if self.there else list(map(str, words))

    def changed(self):
        """The files that are not what they were, without Git's own and ours."""
        out = []
        for d, ds, fs in os.walk(f"{self.dir}/up"):
            rel = os.path.relpath(d, f"{self.dir}/up")
            ds[:] = [x for x in ds if not (rel == "." and x in (".git", OURS))]
            for f in fs:
                up, low = f"{d}/{f}", os.path.normpath(f"{self.root}/{rel}/{f}")
                if os.path.islink(up): same = os.path.islink(low) and os.readlink(up) == os.readlink(low)
                elif os.path.isfile(up): same = os.path.isfile(low) and open(up, "rb").read() == open(low, "rb").read()
                else: same = not os.path.lexists(low)  # the sign that a file was deleted
                if not same: out.append(os.path.normpath(f"{rel}/{f}"))
        return sorted(out)

    def end(self):
        self.p.kill(); self.p.wait()
        shutil.rmtree(self.dir, ignore_errors=True)


def memory(pid):
    """What only the window holds, in MB: without the code of libraries, which the system can read again."""
    n = 0
    try:
        for l in open(f"/proc/{pid}/status"):
            if l.startswith(("RssAnon", "RssShmem")): n += int(l.split()[1])
    except OSError: pass
    return n // 1024

def used(pid):
    """Seconds of work so far, of all its threads."""
    try: a = open(f"/proc/{pid}/stat").read().rsplit(")", 1)[1].split()
    except OSError: return 0.0
    return (int(a[11]) + int(a[12])) / os.sysconf("SC_CLK_TCK")

def thread(pid):
    """Of the window's own thread: ms of work, and ms in which it could have worked but others had the processor."""
    try: a, b, _ = open(f"/proc/{pid}/task/{pid}/schedstat").read().split()
    except (OSError, ValueError): return 0.0, 0.0
    return int(a) / 1e6, int(b) / 1e6

def state_of(root):
    """What Git says about the project, so that a change is noticed. None without Git."""
    r = run("git", "-C", root, "status", "--porcelain")
    return hashlib.sha1(r.stdout).hexdigest() if r.returncode == 0 else None

def files_in(root):
    r = run("git", "-C", root, "ls-files", "-z")
    if r.returncode == 0 and r.stdout: return [x.decode("utf-8", "replace") for x in r.stdout.split(b"\0") if x]
    return [os.path.relpath(os.path.join(d, f), root) for d, ds, fs in os.walk(root) for f in fs][:200000]


def serve():
    """A language server with more names and uses than anybody reads."""
    door, texts = sys.stdin.buffer, {}
    def say(x):
        b = json.dumps(dict(jsonrpc="2.0", **x)).encode()
        sys.stdout.buffer.write(b"Content-Length: %d\r\n\r\n" % len(b) + b); sys.stdout.buffer.flush()
    def at(line, a, b): return {"start": {"line": line, "character": a}, "end": {"line": line, "character": b}}
    while True:
        n = 0
        while (l := door.readline().strip()):
            if l.lower().startswith(b"content-length:"): n = int(l.split(b":")[1])
        if not n: return
        q = json.loads(door.read(n)); way, p = q.get("method"), q.get("params") or {}
        uri = (p.get("textDocument") or {}).get("uri", "")
        if way == "initialize": out = {"capabilities": {"textDocumentSync": 1, "referencesProvider": True, "documentSymbolProvider": True, "workspaceSymbolProvider": True, "definitionProvider": True, "hoverProvider": True}}
        elif way == "textDocument/didOpen": texts[uri] = p["textDocument"]["text"]; out = None
        elif way == "textDocument/didChange": texts[uri] = p["contentChanges"][-1]["text"]; out = None
        elif way == "textDocument/didClose": texts.pop(uri, None); out = None
        elif way == "textDocument/documentSymbol": out = [{"name": l.strip()[:40] or "empty", "kind": 12, "range": at(i, 0, 1), "selectionRange": at(i, 0, 1)} for i, l in enumerate(texts.get(uri, "").split("\n")[:20000]) if l[:1].isalpha()]
        elif way == "textDocument/references": out = [{"uri": u, "range": at(i, 0, min(len(l), 5))} for u, t in texts.items() for i, l in enumerate(t.split("\n")[:3000]) if l]
        elif way == "workspace/symbol": out = [{"name": f"name_{i}_{p.get('query', '')}", "kind": 12, "location": {"uri": next(iter(texts), ""), "range": at(i, 0, 1)}} for i in range(5000)]
        elif way == "exit": return
        else: out = None
        if "id" in q and way: say({"id": q["id"], "result": out})
        if way in ("textDocument/didOpen", "textDocument/didChange"):
            say({"method": "textDocument/publishDiagnostics", "params": {"uri": uri, "diagnostics": [{"range": at(i * 7, 0, 3), "severity": 1 + i % 2, "message": f"made up {i}"} for i in range(200) if i * 7 < texts[uri].count("\n")]}})


class Try:
    """One project in one window."""

    def __init__(self, a, root, seed, n, home, ai):
        self.a, self.root, self.seed, self.home, self.ai = a, os.path.abspath(root), seed, home, ai
        self.name = os.path.basename(self.root)
        self.dice, self.files, self.before = random.Random(f"{seed}{self.name}"), files_in(self.root), state_of(self.root)
        self.folders = {}
        for f in self.files: self.folders.setdefault(f.split("/")[0] if "/" in f else "", []).append(f)
        self.names = sorted(self.folders)
        self.screen, self.layer = Screen(n), Layer(self.root)
        self.win, self.turn, self.said, self.opened, self.shell, self.branch = "", 0, 0, 0, False, ""
        self.weights = {k: v for k, v in DEEDS.items() if (not a.only or k in a.only) and k not in a.without and (self.layer.there or k not in WRITES) and (ai or k != "chat")}
        self.out = {"project": self.name, "files": len(self.files), "seconds": a.seconds, "seed": seed, "layer": self.layer.there, "deeds": 0, "late": [], "end": "well", "memory": {}}
        self.prepare()

    def git(self, *words): return run(*self.layer.inside("git", "-C", self.root, "-c", "user.name=load", "-c", "user.email=load@example.com", "-c", "core.hooksPath=/dev/null", *words))

    def prepare(self):
        """Things of our own in the layer: two branches that differ in hundreds of files, and files that are hard to show."""
        self.branches = []
        if not self.layer.there: return
        ours = f"{self.root}/{OURS}"
        make = r"""import os, sys
d = sys.argv[1]; os.makedirs(d, exist_ok=True)
open(d + "/part.c", "w").write("".join(f"int part_{i}(void) {{ return {i}; }}\n" for i in range(4000)))
open(d + "/lines150000.rs", "w").write("".join(f"    let value_{i} = list(\"src\", {i})?; // the next one\n" for i in range(150000)))
open(d + "/oneline.json", "w").write("[" + ",".join(f"{{\"a\": {i}, \"text\": \"some words that go on\"}}" for i in range(20000)) + "]")
open(d + "/mixed.txt", "w", newline="").write("".join(f"नमस्ते {i} é 🎉\ttab" + ("\r\n" if i % 3 else "\n") for i in range(5000)))
"""
        run(*self.layer.inside(sys.executable, "-c", make, ours))
        here = self.git("symbolic-ref", "--short", "-q", "HEAD").stdout.decode().strip()
        if "branch" not in self.weights or not here or self.git("status", "--porcelain", "-uno").stdout: self.weights.pop("branch", None); return
        some = [f for f in self.files if f.isascii() and os.path.isfile(f"{self.root}/{f}") and not os.path.islink(f"{self.root}/{f}")]
        for b in ("load-a", "load-b"):
            self.git("switch", "-q", "-c", b)
            for f in self.dice.sample(some, min(len(some), 400)): run(*self.layer.inside("sh", "-c", 'echo "// $1" >> "$2"', "sh", b, f"{self.root}/{f}"))
            self.git("commit", "-q", "-a", "-m", b); self.git("switch", "-q", here)
        self.branches, self.branch, self.first = [here, "load-a", "load-b"], here, here

    def start(self):
        s, a = self.screen, self.a
        state = f"{self.home}/state/scarlet"; tools = f"{self.home}/bin"
        os.makedirs(state, exist_ok=True); os.makedirs(tools, exist_ok=True)
        # Servers start without a question in this folder.
        open(f"{state}/trusted", "a").write(self.root + "\n")
        for x in ("clangd", "pyright-langserver", "tsc", "gopls", "rust-analyzer"):
            open(f"{tools}/{x}", "w").write(f"#!/bin/sh\nexec {sys.executable} {os.path.abspath(__file__)} --server\n"); os.chmod(f"{tools}/{x}", 0o755)
        env = dict(s.env, HOME=self.home, XDG_STATE_HOME=f"{self.home}/state", PATH=f"{tools}:/usr/local/bin:/usr/bin:/bin", SHELL="/bin/sh", PS1="$ ")
        if self.ai: env.update(SCARLET_AI_URL=f"http://127.0.0.1:{self.ai}/v1", SCARLET_AI_MODEL="steps")
        self.log, self.list = open(f"{a.out}/{self.name}-{self.seed}.log", "wb"), open(f"{a.out}/{self.name}-{self.seed}.deeds", "w")
        t0 = time.time()
        # No program stands between us and the window: each of these becomes the next one.
        self.p = subprocess.Popen(self.layer.inside(os.path.abspath(a.app), self.root), env=env, stdout=self.log, stderr=self.log, stdin=subprocess.DEVNULL, cwd=self.home)
        while not self.win and self.p.poll() is None and time.time() - t0 < 30:
            self.win = run("xdotool", "search", "--onlyvisible", "--name", "Scarlet", env=s.env, text=True).stdout.split("\n")[0]
        time.sleep(1.5)
        s.keys("windowfocus", self.win)
        self.begun = time.time()
        self.out["memory"] = {"start": memory(self.p.pid), "most": memory(self.p.pid), "over time": []}

    def files_are(self, shown, longest=20, t=None):
        """Waits until the list of files is there, or gone: its ground has one colour, which the editor beside it doesn't have. None: it never was."""
        t = t or time.time()
        while time.time() - t < longest:
            if (self.screen.dot(2, 560) == SIDE) == shown: return time.time() - t
            if self.p.poll() is not None: return None
            time.sleep(0.003)
        return None

    def answers(self, longest=20):
        """How long until the files have gone after a key, and come back, with what the window's thread did meanwhile. None: not in time."""
        worst = (0.0, 0, 0)
        for shown in (None, False, True):
            (w, q), t = thread(self.p.pid), time.time()
            if shown is not None: self.screen.key("ctrl+b")
            x = self.files_are(shown is not False, 2, t)
            if x is None:
                # In a small window that was just zoomed the list gives way to the chat by itself, and a key at that moment turns it the other way
                # round. Only a window that rested meanwhile gets a second key; one that works is waited for.
                if thread(self.p.pid)[0] - w < 500: self.screen.key("ctrl+b"); self.out["pressed twice"] = self.out.get("pressed twice", 0) + 1; t += 2
                x = self.files_are(shown is not False, longest, t)
            if x is None: return None
            w2, q2 = thread(self.p.pid)
            if shown is not None or x > 0.3: worst = max(worst, (x, round(w2 - w), round(q2 - q)))
        return worst

    def word(self, n=12): return self.dice.choice(WORDS[:n])
    def undo(self, n):
        """Takes back what was done, with the key held. A key pressed anew each time may go on past a change from the disk and bring back the text of another
        branch: that is meant, but then the files are not what they were, and nobody can tell that from a mistake."""
        if os.environ.get("LOAD_TAPS"): self.screen.key(*["ctrl+z"] * n, delay=3)
        else:
            s = self.screen
            s.keys("keydown", "ctrl", "keydown", "z"); time.sleep(s.again[0] + (n + 2) / s.again[1]); s.keys("keyup", "z", "keyup", "ctrl")
    def some_file(self):
        """A folder first: otherwise one with thousands of files hides all others."""
        return self.dice.choice(self.folders[self.dice.choice(self.names)])
    def to_code(self): self.screen.keys("mousemove", 420, 200, "click", 1)  # lies in the text in the smallest window too
    def pick(self, words, wait=0.15): self.screen.key("ctrl+shift+p"); self.screen.type(words); time.sleep(wait); self.screen.key("Return")

    def open_(self, f):
        self.opened += 1
        s = self.screen
        short = "".join(c for c in os.path.basename(f) if 32 < ord(c) < 127)[:24] or "a"
        s.key("ctrl+p"); s.type(short); time.sleep(0.15); s.key("Return")
        # A link, or a name with letters that no keyboard has, may not be in the list.
        if os.path.islink(os.path.join(self.root, f)) or not f.isascii(): time.sleep(0.2); s.key("Escape")
        return f"open {f}"

    def chat(self):
        """A message of a long talk: steps that look, proposals, words while it still works, and the commands."""
        s, d = self.screen, self.dice
        self.said += 1
        s.key("ctrl+l")
        k = d.choices(["look", "change", "wait", "context", "compact", "rewind", "new", "conceal"], [8, 5, 4, 2, 1, 2, 0.4, 1])[0]
        look = lambda: {"steps": [[["read_file", {"path": self.some_file()}], ["search", {"words": self.word()}]], [["list_files", {}]], [["read_file", {"path": self.some_file()}]]][:d.randint(1, 3)]}
        if k == "look":
            f = os.path.basename(self.some_file())
            if f.isascii() and d.random() < 0.5: s.type("@" + f[:12]); time.sleep(0.1); s.key("Return")
            s.type(" see " + json.dumps(look()), 6); s.key("Return")
        elif k == "wait":
            for _ in range(d.randint(2, 4)): s.type(json.dumps(look()), 6); s.key("Return")
            if d.random() < 0.3: s.key("Escape")
        elif k == "change" and self.layer.there:
            i = self.said
            s.type(json.dumps({"steps": [[["read_file", {"path": f"{OURS}/part.c"}]], [["propose_edit", {"path": f"{OURS}/part.c", "old_text": f"part_{i}(void) {{ return {i}; }}", "new_text": f"part_{i}(void) {{\n    return {i} + 1;\n}}"}], ["propose_file", {"path": f"{OURS}/new{i}.txt", "text": "one\ntwo\n" * d.randint(1, 20)}]]]}), 6)
            s.key("Return"); time.sleep(d.choice([0.3, 1, 1.5]))
            self.pick(d.choice(["Accept all changes", "Reject all changes", "Next change"])); return f"chat {k}"
        elif k == "conceal": s.key("ctrl+shift+e")
        elif k in ("context", "compact", "rewind", "new"):
            s.type("/" + k); s.key("Escape" if d.random() < 0.1 else "Return"); time.sleep(d.choice([0.2, 1]))
            if k == "compact": s.key("ctrl+Return")
            s.key("Escape")
        return f"chat {k}"

    def one(self):
        """One deed, by chance."""
        s, d = self.screen, self.dice
        k = d.choices(list(self.weights), list(self.weights.values()))[0]
        if k == "open": return self.open_(d.choice([f"{OURS}/part.c", f"{OURS}/lines150000.rs", f"{OURS}/oneline.json", f"{OURS}/mixed.txt"]) if self.layer.there and d.random() < 0.12 else self.some_file())
        if k == "chat": return self.chat()
        if k == "scroll": s.keys("mousemove", 640, 400, "click", "--repeat", d.randint(3, 40), "--delay", 3, d.choice([4, 5, 5]))
        elif k == "jump": s.key(*d.choice([["ctrl+End"], ["ctrl+Home"], ["Next", "Next", "Next"], ["ctrl+End", "ctrl+Home", "ctrl+End"]]))
        elif k == "type":
            w = self.word()
            self.to_code(); s.type(w, 3); self.undo(len(w) + 2)
        elif k == "cursors":
            how = d.choice(["next", "all", "below", "click"])
            self.to_code()
            if how == "next": s.key(*["ctrl+d"] * d.randint(2, 12))
            elif how == "all": s.key("ctrl+d", "ctrl+shift+l")
            elif how == "below": s.key(*[d.choice(["ctrl+alt+Down", "ctrl+alt+Up"])] * d.randint(2, 30))
            else: s.keys("keydown", "alt", *[x for _ in range(5) for x in ("mousemove", d.randint(330, 700), d.randint(100, 500), "click", 1)], "keyup", "alt")
            w = self.word(); s.type(w, 3); s.key("End", "BackSpace", delay=3); self.undo(len(w) + 4); s.key("Escape")
            return f"cursors {how}"
        elif k == "swap":
            # Ctrl+H again goes to the second field; with something chosen the first one would.
            self.to_code(); s.key("ctrl+h"); s.key("ctrl+a"); s.type(self.word()); s.key("ctrl+h"); time.sleep(0.05); s.key("ctrl+a"); s.type("something-else"); s.key("ctrl+Return"); s.key("Escape"); self.to_code(); self.undo(2)
        elif k == "line": s.key("ctrl+g"); s.type(d.choice(["1", "40", "900:7", "70000", "99999999"])); s.key(d.choice(["Return", "Escape"]))
        elif k == "wrap": s.key("ctrl+alt+z")
        elif k == "zoom": s.key(*d.choice([["ctrl+plus"], ["ctrl+minus"], ["ctrl+0"], ["ctrl+plus", "ctrl+plus", "ctrl+minus"]])); time.sleep(0.05); s.key("ctrl+0") if d.random() < 0.7 else None
        elif k == "names": s.key(d.choice(["ctrl+shift+o"])); s.type(d.choice(["", "st", "a", "_i"])); time.sleep(d.choice([0, 0.3])); s.key(d.choice(["Return", "Escape"])); s.key("Escape")
        elif k == "uses": self.to_code(); s.key("shift+F12"); time.sleep(d.choice([0, 0.4])); s.key("Down", "Escape")
        elif k == "find": s.key("ctrl+f"); s.type(d.choice(WORDS)); s.key("F3", "F3", "F3", "Escape")
        elif k == "search": s.key("ctrl+shift+f"); s.type(d.choice(WORDS)); time.sleep(d.choice([0, 0.05, 0.5, 2])); s.key("Escape")
        elif k == "sweep":
            w = self.word(8)
            s.key("ctrl+shift+h"); s.key("ctrl+a"); s.type(w); time.sleep(d.choice([0.5, 3, 6])); s.key("Tab"); s.key("ctrl+a"); s.type("replaced"); s.key("ctrl+Return"); time.sleep(d.choice([0.1, 2])); s.key("Escape")
            self.swept = True
            return f"sweep {w}"
        elif k == "branch":
            b = d.choice(self.branches)
            s.key("Escape"); s.key("ctrl+shift+s", "ctrl+shift+b"); s.type(b); time.sleep(d.choice([0.1, 0.6])); s.key("Return"); time.sleep(d.choice([0, 1])); s.key("Escape")
            return f"branch {b}"
        elif k == "git":
            s.key("ctrl+shift+g"); time.sleep(d.choice([0, 0.3])); s.keys("mousemove", 120, 400, "click", "--repeat", d.randint(3, 20), "--delay", 3, 5); s.key("ctrl+shift+g"); self.to_code(); s.key("ctrl+alt+g")
        elif k == "terminal":
            s.key("ctrl+grave")
            if d.random() < 0.15: s.key("ctrl+shift+asciitilde")
            time.sleep(0.2)
            s.type(d.choice(["seq 1 300000", "ls -R . | head -n 100000", "yes 'some words that go on and on, and on' | head -n 500000", "cat */* | head -c 3000000 | tr -cd '[:print:]\\n'", "printf '\\033[31mred\\033[0m\\n%.0s' $(seq 1 5000)", "exit", "ls"])); s.key("Return")
            if d.random() < 0.3: time.sleep(0.3); s.key("ctrl+c")
            # The keyboard belongs to the text again, also when the terminals stay in sight.
            if d.random() < 0.6: s.key("ctrl+grave")
            self.to_code()
        elif k == "tab": s.key(*d.choice([["ctrl+Tab"], ["ctrl+shift+Tab"], ["ctrl+Tab"] * 5]))
        elif k == "close": s.key("ctrl+w")
        elif k == "panel": s.key("ctrl+alt+b")
        elif k == "size": s.keys("windowsize", self.win, d.randint(900, W), d.randint(600, H))
        elif k == "command": s.key("ctrl+shift+p"); s.type(d.choice(["go", "show", "git", "set", "zz"])); s.key("Escape")
        elif k == "click": s.keys("mousemove", d.randint(260, 900), d.randint(60, 560), "click", "--repeat", d.randint(1, 3), 1)
        return k

    def remember(self):
        m, o = memory(self.p.pid), self.out["memory"]
        o["most"] = max(o["most"], m)
        t = round(time.time() - self.begun)
        if not o["over time"] or t - o["over time"][-1][0] >= max(5, self.a.seconds / 60): o["over time"].append([t, m, round(os.getloadavg()[0], 1)])

    def work(self):
        a, out, waits, deeds, spent = self.a, self.out, [], [], {}
        end, helped = self.begun + a.seconds, []
        while time.time() < end and self.p.poll() is None:
            t = time.time()
            deeds.append(self.one())
            print(f"{t - self.begun:7.1f} {deeds[-1]}", file=self.list, flush=True)
            spent.setdefault(deeds[-1].split()[0], []).append(time.time() - t)
            # What comes late, from a worker, may be what takes long: so it is asked more than once.
            for i in range(self.dice.choice([1, 1, 2, 4])):
                if i: time.sleep(self.dice.choice([0.05, 0.2, 0.5]))
                was = thread(self.p.pid)
                w = self.answers(4)
                if w is None and self.p.poll() is None:
                    now = thread(self.p.pid)
                    out.setdefault("silent", []).append([deeds[-1], f"its thread worked {now[0] - was[0]:.0f} ms and waited {now[1] - was[1]:.0f} ms for the processor"])
                    if a.shots: self.screen.picture(f"{a.out}/{self.name}-{self.seed}-silent{len(helped)}.png")
                    # A question stands there, or a page or a terminal that has the keyboard: as anybody would, it is left with Escape and a press in the text.
                    helped.append(deeds[-1])
                    self.screen.key("Escape", "Escape"); self.to_code(); self.screen.key("Escape")
                    w = self.answers()
                if w is None: break
                waits.append(w[0])
                if w[0] * 1000 > a.late: out["late"].append([round(w[0] * 1000), w[1], w[2], round(os.getloadavg()[0], 1), deeds[-1]])
            if w is None:
                out["end"] = f"ended by itself with {self.p.poll()}" if self.p.poll() is not None else "no answer for 20 seconds"
                break
            self.remember()
            if a.shots and len(deeds) % a.shots == 0: self.screen.picture(f"{a.out}/{self.name}-{self.seed}-{len(deeds):04}.png")
        self.screen.picture(f"{a.out}/{self.name}-{self.seed}.png")
        out["deeds"], out["last"], out["left with Escape"] = len(deeds), deeds[-6:], helped
        if waits:
            waits.sort()
            out["answer ms"] = {"middle": round(waits[len(waits) // 2] * 1000), "95 of 100": round(waits[int(len(waits) * 0.95)] * 1000), "longest": round(waits[-1] * 1000), "asked": len(waits)}
        if os.environ.get("LOAD_TIMES"): out["times"] = {k: [len(v), round(sum(v) / len(v), 2)] for k, v in spent.items()}

    def leave(self):
        s, p, out = self.screen, self.p, self.out
        if p.poll() is None and out["end"] == "well":
            s.keys("windowsize", self.win, W, H); s.key("Escape", "Escape", "Escape", "ctrl+0")
            # What was replaced in the project is taken back, and everything is saved, so that what is on the disk can be compared.
            if getattr(self, "swept", False): self.pick("Take back the replacement", 0.5); time.sleep(4)
            self.to_code(); s.key("ctrl+shift+s"); time.sleep(1)
            # As many tabs may be open as files were opened, and the talk holds what was read.
            for _ in range(self.opened + 40): s.key("ctrl+w", "Escape", delay=10)
            if self.ai: s.key("ctrl+l", "ctrl+a", "BackSpace"); s.type("/new"); s.key("Return", "Escape")
            # Free memory goes back to the system every 20 seconds at most.
            time.sleep(25)
            out["memory"]["all closed"], u = memory(p.pid), used(p.pid)
            time.sleep(5)
            out["work at rest"] = f"{(used(p.pid) - u) / 5 * 100:.1f} % of a core"
            s.picture(f"{self.a.out}/{self.name}-{self.seed}-closed.png")
            s.key("ctrl+q")
            try: out["exit"] = p.wait(8)
            except subprocess.TimeoutExpired:
                out["exit"] = "still there 8 seconds after Ctrl+Q"
                s.picture(f"{self.a.out}/{self.name}-{self.seed}-quit.png")
        if p.poll() is None: p.kill()
        p.wait()
        if self.layer.there:
            left = b""
            if self.branches:
                # What was left changed in a branch is told, and then thrown away with the branch.
                left = self.git("diff", "HEAD").stdout[:100000]; names = self.git("diff", "HEAD", "--name-only").stdout.decode().split("\n")
                self.git("switch", "-q", "-f", self.first)
            out["not what it was"] = (self.layer.changed() + ([x for x in names if x] if left else []))[:20]
            with open(f"{self.a.out}/{self.name}-{self.seed}.diff", "wb") as f:
                f.write(left)
                for x in out["not what it was"]: f.write(run("diff", "-u", f"{self.root}/{x}", f"{self.layer.dir}/up/{x}").stdout[:100000])
        out["project untouched"] = "no Git here" if self.before is None else state_of(self.root) == self.before

    def do(self):
        try:
            self.start(); self.work(); self.leave()
        finally:
            if getattr(self, "p", None) and self.p.poll() is None: self.p.kill(); self.p.wait()
            self.layer.end(); self.screen.end()
        self.out["load"] = [round(x, 1) for x in os.getloadavg()]
        json.dump(self.out, open(f"{self.a.out}/{self.name}-{self.seed}.json", "w"), indent=1, ensure_ascii=False)
        return self.out


def main():
    if sys.argv[1:2] == ["--server"]: return serve()
    x = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    some = lambda w: [y for y in w.split(",") if y]
    x.add_argument("projects", nargs="+"); x.add_argument("--seconds", type=float, default=60); x.add_argument("--seed", type=some, default=["1"])
    x.add_argument("--app", default="./scarlet"); x.add_argument("--out", default="out/load"); x.add_argument("--late", type=float, default=300)
    x.add_argument("--only", type=some, default=[]); x.add_argument("--without", type=some, default=[]); x.add_argument("--shots", type=int, default=0)
    x.add_argument("--ai", type=int, default=0, metavar="PORT"); x.add_argument("--one-home", action="store_true", help="all of them one after the other with the same settings, talks and last folder")
    a = x.parse_args()
    os.makedirs(a.out, exist_ok=True)
    ai = None
    if a.ai:
        ai = subprocess.Popen([sys.executable, os.path.join(os.path.dirname(os.path.abspath(__file__)), "fake-ai.py"), str(a.ai)], stdout=subprocess.PIPE, stderr=open(f"{a.out}/fake-ai.log", "wb"))
        ai.stdout.readline()
    bad, n, shared = 0, 100 + os.getpid() % 20000, tempfile.mkdtemp(prefix="scarlet-home-")
    try:
        for seed in a.seed:
            for root in a.projects:
                n += 1
                home = shared if a.one_home else tempfile.mkdtemp(prefix="scarlet-home-")
                o = Try(a, root, seed, n, home, a.ai).do()
                if not a.one_home: shutil.rmtree(home, ignore_errors=True)
                good = o["end"] == "well" and o["project untouched"] in (True, "no Git here") and o.get("exit") == 0 and not o.get("not what it was")
                bad += not good
                print("holds " if good else "FAILS ", json.dumps(o, ensure_ascii=False), flush=True)
    finally:
        shutil.rmtree(shared, ignore_errors=True)
        if ai: ai.terminate(); ai.wait()
    sys.exit(1 if bad else 0)


if __name__ == "__main__": main()
