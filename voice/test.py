"""Starts the real scarlet-voice and talks to it as Scarlet does. `test.sh` prepares everything and calls this.

    python3 -I voice/test.py PROGRAM FOLDER [--pulse] [--no-microphone | --quiet-microphone]

FOLDER holds en-ru-uk.tzf, silero_vad.onnx and clips: en-*.wav, each with its text in en-*.txt. Other clips (hi-1.wav) are taken if their language's
file is there too (hi-mr-ur.tzf).
--pulse: a PulseAudio server runs whose default microphone hears what is played on the sink "pretend".
--no-microphone: this computer has none, and the program has to say so.
--quiet-microphone: this computer has one that may be used, and nobody speaks there.
"""
import array
import json
import math
import os
import pathlib
import queue
import re
import shutil
import struct
import subprocess
import sys
import tempfile
import threading
import time

sys.stdout.reconfigure(encoding="utf-8")
program, folder = os.path.abspath(sys.argv[1]), pathlib.Path(sys.argv[2]).resolve()
flags = sys.argv[3:]
windows = program.endswith(".exe")
# A Windows program on Linux, for a first look.
before = ["wine"] if windows and os.name != "nt" else []
# Wine falls over a large environment.
surroundings = {k: v for k, v in os.environ.items() if not before or k in ("HOME", "PATH", "DISPLAY") or k.startswith(("WINE", "PULSE"))}
slow = 3 if before else 1
work = pathlib.Path(tempfile.mkdtemp(prefix="scarlet-voice-"))
failed = 0


def path(p):
    return ("Z:" + str(p).replace("/", "\\")) if before else str(p)


class Voice:
    """One run of the program."""

    def __init__(self, *args, model="en-ru-uk.tzf", vad="silero_vad.onnx", lang="en", env=None, whole=None):
        listen = ["listen", "--model", path(folder / model), "--vad", path(folder / vad), "--lang", lang]
        self.start = time.monotonic()
        self.p = subprocess.Popen(before + [program] + (whole if whole is not None else listen + list(args)), stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.PIPE, env={**surroundings, **(env or {})})
        self.lines, self.seen, self.errors = queue.Queue(), [], b""
        self.readers = [threading.Thread(target=self.read, daemon=True), threading.Thread(target=self.read_errors, daemon=True)]
        for r in self.readers:
            r.start()

    def read(self):
        for line in self.p.stdout:
            self.lines.put((time.monotonic() - self.start, line))
        self.lines.put((time.monotonic() - self.start, None))

    def read_errors(self):
        self.errors = self.p.stderr.read()

    def say(self, what):
        try:
            self.p.stdin.write(what if isinstance(what, bytes) else (json.dumps(what) + "\n").encode())
            self.p.stdin.flush()
        except OSError:
            pass

    def next(self, limit=60):
        """The next answer, or None when it has ended."""
        at, line = self.lines.get(timeout=limit)
        if line is None:
            return None
        assert line.endswith(b"\n"), line
        answer = json.loads(line)
        answer["at"] = at
        self.seen.append(answer)
        return answer

    def until(self, kind, limit=60):
        while answer := self.next(limit):
            if answer["is"] == kind:
                return answer
        raise AssertionError(f"ended without {kind}: {self.seen[-3:]} {self.errors[-500:]}")

    def end(self, code, limit=60):
        """Everything until the end, and the last answer."""
        while self.next(limit):
            pass
        for r in self.readers:
            r.join(5)
        got = self.p.wait(10)
        assert got == code, f"ended with {got} and not {code}: {self.seen[-3:]} {self.errors[-500:]}"
        self.took = time.monotonic() - self.start
        return self.seen[-1] if self.seen else None


def check(name, work_of):
    global failed
    try:
        note = work_of()
        print(f"ok    {name}{': ' + note if note else ''}", flush=True)
    except Exception as e:
        failed += 1
        print(f"WRONG {name}: {type(e).__name__} {e}", flush=True)


def plain(text):
    return re.sub(r"[^\w\s]", " ", text.lower(), flags=re.UNICODE).split()


def distance(a, b):
    row = list(range(len(b) + 1))
    for i, x in enumerate(a, 1):
        last, row[0] = row[0], i
        for j, y in enumerate(b, 1):
            last, row[j] = row[j], min(row[j] + 1, row[j - 1] + 1, last + (x != y))
    return row[-1]


def wrong_words(got, want):
    """The part of the words that are wrong: of the characters, where there are no spaces between words."""
    got, want = plain(got), plain(want)
    if re.search("[\u0e00-\u0eff\u3040-\u9fff]", "".join(want)):
        got, want = list("".join(got)), list("".join(want))
    return distance(got, want) / len(want)


# Two of the clips that it was made with are short and have invented names in them (Irolg, Kaliko), which no recognition can know. How well it hears is
# TinyASR's business; what is tried here is that nothing gets lost on the way in and out.
MOST_WRONG = 0.45
from_file = {}


def same_story(seen):
    """What has to hold for every run with text: what is sure stays, and the last text is the answer."""
    sure = ""
    for a in seen:
        if a["is"] == "text":
            assert a["sure"].startswith(sure), f"{sure!r} changed to {a['sure']!r}"
            sure = a["sure"]
            assert "  " not in a["sure"] + a["open"], a
    done = seen[-1]
    assert done["is"] == "done" and done["text"].startswith(sure.strip()), (sure, done)
    for a, b in zip(seen, seen[1:]):
        assert not (a["is"] == b["is"] == "text" and (a["sure"], a["open"]) == (b["sure"], b["open"])), "said twice"


def wav(name, samples, rate=16000, channels=1):
    data = array.array("h", [max(-32768, min(32767, round(s * 32767))) for s in samples for _ in range(channels)]).tobytes()
    form = struct.pack("<HHIIHH", 1, channels, rate, rate * channels * 2, channels * 2, 16)
    (work / name).write_bytes(b"RIFF" + struct.pack("<I", 36 + len(data)) + b"WAVEfmt " + struct.pack("<I", 16) + form + b"data" + struct.pack("<I", len(data)) + data)
    return path(work / name)


def samples_of(file):
    """Of a 16 kHz clip, 16 bit or float."""
    b = file.read_bytes()
    at, kind = 12, 0
    while at < len(b):
        size = struct.unpack_from("<I", b, at + 4)[0]
        if b[at:at + 4] == b"fmt ":
            kind, channels, rate = struct.unpack_from("<HHI", b, at + 8)
            if (channels, rate) != (1, 16000):
                return None
        if b[at:at + 4] == b"data":
            part = b[at + 8:at + 8 + size]
            return [s / 32768 for s in array.array("h", part)] if kind == 1 else list(array.array("f", part))
        at += 8 + size + size % 2


def trouble(what, *args, **more):
    def run():
        limit = more.pop("limit", 10)
        v = Voice(*args, **more)
        last = v.end(1)
        assert (last["is"], last["what"]) == ("trouble", what), last
        assert last["words"].endswith(".") and len(last["words"]) > 20, last
        assert v.took < limit * slow, f"took {v.took:.1f} s"
        return last["words"]
    return run


def version():
    v = Voice(whole=["--version"])
    while line := v.lines.get(timeout=30)[1]:
        assert line.rstrip() == b"scarlet-voice 1", line
    assert v.p.wait(5) == 0


check("--version", version)
check("started in a wrong way", trouble("other", whole=["listen", "--model"]))

languages = {"en": ("en-ru-uk.tzf", "en"), "hi_in": ("hi-mr-ur.tzf", "hi-Deva"), "ja_jp": ("ja.tzf", "ja"), "cmn_hans_cn": ("zh.tzf", "zh-Hans"), "th_th": ("th-lo.tzf", "th")}
clips = []
for text in sorted(folder.glob("*-*.txt")):
    model, lang = languages.get(text.stem.rsplit("-", 1)[0], (None, None))
    if model and (folder / model).exists():
        clips.append((text.with_suffix(".wav"), text.read_text(encoding="utf-8").strip(), model, lang))
english = [c for c in clips if c[3] == "en"]
assert english, f"no clips in {folder}"

for clip, want, model, lang in clips:
    def whole_clip():
        v = Voice("--wav", path(clip), model=model, lang=lang)
        done = v.end(0, 120)
        same_story(v.seen)
        assert v.seen[0]["is"] == "listening" and done["why"] == "stop"
        part = wrong_words(done["text"], want)
        assert part <= MOST_WRONG, f"{part:.0%} wrong: {done['text']!r}"
        from_file[clip] = done["text"]
        if lang in ("ja", "zh-Hans"):
            assert " " not in done["text"], done["text"]
        if lang == "hi-Deva":
            assert re.search("[\u0900-\u097f]", done["text"]) and not re.search("[A-Za-z]", done["text"]), done["text"]
        return f"{part:.0%} wrong: {done['text']}"
    check(f"file {clip.stem}", whole_clip)


def english_words_in_hindi():
    """"hi" writes them in Latin letters, and "hi-Deva" in Devanagari (checked above)."""
    clip = next((c for c in clips if "व्हीलचेयर" in c[1]), None)
    if clip:
        text = Voice("--wav", path(clip[0]), model=clip[2], lang="hi").end(0, 120)["text"]
        assert re.search("[\u0900-\u097f]{3}", text) and re.search("[a-z]{4}", text), text
        return text
    return "no clip for it"


check("Hindi with English words", english_words_in_hindi)


def the_same_at_another_rate():
    for clip, want, model, lang in english:
        x = samples_of(clip)
        if x:
            # Three times as many samples, on straight lines between the old ones.
            more = [a + (b - a) * k / 3 for a, b in zip(x, x[1:] + [0]) for k in range(3)]
            part = wrong_words(Voice("--wav", wav("three.wav", more, 48000, 2)).end(0)["text"], want)
            assert part <= MOST_WRONG, part
            return f"{part:.0%} wrong"
    return "no clip for it"


check("48,000 in stereo", the_same_at_another_rate)


def stop_in_the_middle():
    clip = max(english, key=lambda c: c[0].stat().st_size)
    v = Voice("--wav", path(clip[0]), "--real-time")
    time.sleep(2.5 * slow)
    said = time.monotonic() - v.start
    v.say({"do": "stop"})
    v.p.stdin.close()  # It may close at once; the answer still comes.
    done = v.end(0)
    same_story(v.seen)
    assert done["why"] == "stop"
    levels = [a for a in v.seen if a["is"] == "level"]
    assert all(0 <= a["of"] <= 100 for a in levels) and len(levels) <= 12 * v.took + 1 and max(a["of"] for a in levels) > 30, levels
    for a in levels:
        assert sum(1 for b in levels if a["at"] <= b["at"] < a["at"] + 1) <= 13, "too many levels in a second"
    return f"answered {done['at'] - said:.2f} s after stop, {len(levels)} levels: {done['text']}"


check("stop in the middle, then the end of the input", stop_in_the_middle)


def gone():
    v = Voice("--wav", path(english[0][0]), "--real-time")
    v.until("listening")
    time.sleep(0.5)
    at = time.monotonic()
    v.p.stdin.close()
    v.end(0)
    assert all(a["is"] not in ("done", "trouble") for a in v.seen), v.seen[-1]
    return f"ended after {time.monotonic() - at:.2f} s"


check("end of the input", gone)


def nobody_reads():
    v = subprocess.Popen(before + [program, "listen", "--model", path(folder / "en-ru-uk.tzf"), "--vad", path(folder / "silero_vad.onnx"), "--lang", "en", "--wav", path(english[0][0]), "--real-time"], stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, env=surroundings)
    v.stdout.readline()
    v.stdout.close()
    v.wait(15 * slow)
    assert v.returncode == 0, v.returncode


check("closed output", nobody_reads)


def odd_lines():
    v = Voice("--wav", path(english[0][0]), "--real-time")
    for odd in [b"\n", b"stop\n", b"{}\n", b"\xff\xfe\x00{\n", b'{"do":"dance"}\n', b'{"do":1}\n', b'{"names":' + b"[" * 100_000 + b"\n", b'{"names":"' + b"main.blood " * 1_000_000 + b'"}\n', b'{"names":"' + b"guest_worker.blood, StreamReader.rs \xe0\xa4 " * 20_000 + b'"}\r\n', b'{"names":""}\n']:
        v.say(odd)
    v.until("text")
    v.say(b'\xef\xbb\xbf {"do":"stop", "more":[1,{"do":"x"}]}')
    v.p.stdin.close()  # The last line has no end of its own.
    assert v.end(0)["why"] == "stop"


check("odd and huge lines", odd_lines)


def stop_before_everything():
    (work / "pipe").unlink(missing_ok=True)
    v = Voice("--wav", wav("rest.wav", [0.0] * 160000), "--real-time")
    v.say({"do": "stop"})
    done = v.end(0)
    assert (done["text"], done["why"]) == ("", "stop"), done
    return f"answered after {done['at']:.2f} s"


check("stop at once", stop_before_everything)


def nobody_speaks():
    v = Voice("--wav", wav("quiet.wav", [math.sin(i * 0.05) * 0.001 for i in range(16000 * 60)]))
    done = v.end(0, 120)
    assert (done["text"], done["why"]) == ("", "quiet"), done


check("nobody speaks for 30 s", nobody_speaks)


def speaks_and_then_not():
    clip = next((c for c in english if samples_of(c[0])), None)
    if clip:
        v = Voice("--wav", wav("then-quiet.wav", samples_of(clip[0]) + [0.0] * 16000 * 40))
        done = v.end(0, 120)
        same_story(v.seen)
        assert done["why"] == "quiet" and wrong_words(done["text"], clip[1]) <= MOST_WRONG, done


check("speaks, and then nothing for 30 s", speaks_and_then_not)


def empty_sound():
    done = Voice("--wav", wav("empty.wav", [])).end(0)
    assert (done["text"], done["why"]) == ("", "stop"), done


check("a sound file without sound", empty_sound)
(work / "nothing.wav").write_bytes(b"")
check("a sound file that is none", trouble("other", "--wav", path(work / "nothing.wav")))
check("no sound file", trouble("other", "--wav", path(work / "missing.wav")))
check("a language that the file doesn't have", trouble("language", "--wav", path(english[0][0]), lang="sw"))
check("no language", trouble("language", "--wav", path(english[0][0]), lang=""))
check("no speech file", trouble("model", "--wav", path(english[0][0]), model="missing.tzf"))
check("no file for silence", trouble("model", "--wav", path(english[0][0]), vad="missing.onnx"))


def broken_models():
    whole, vad = (folder / "en-ru-uk.tzf").read_bytes(), (folder / "silero_vad.onnx").read_bytes()
    bad = {"empty": (b"", vad), "text": (b"<html>Not found</html>" * 50, vad), "half": (whole[:len(whole) // 2], vad), "short": (whole[:3000], vad), "packed": (b"\x1f\x8b" + whole[2:200000], vad), "vad-half": (whole, vad[:len(vad) // 2]), "vad-empty": (whole, b""), "swapped": (vad, whole)}
    if "--more" in flags:
        import random
        r = random.Random(7)
        for i in range(40):
            b = bytearray(whole)
            for _ in range(r.choice([1, 5, 50])):
                b[r.randrange(0, r.choice([64, 4000, len(b)]))] = r.randrange(256)
            bad[f"bits-{i}"] = (bytes(b), vad)
            b = bytearray(vad)
            for _ in range(r.choice([1, 5, 50])):
                b[r.randrange(0, r.choice([64, 4000, len(b)]))] = r.randrange(256)
            bad[f"vad-bits-{i}"] = (whole, bytes(b))
    ended = {}
    for name, (m, s) in bad.items():
        (work / "bad.tzf").write_bytes(m)
        (work / "bad.onnx").write_bytes(s)
        v = Voice("--wav", path(english[0][0]), model=work / "bad.tzf", vad=work / "bad.onnx")
        while v.next(60):
            pass
        code = v.p.wait(10)
        last = v.seen[-1]
        how = last.get("what", last["is"])
        # A few other numbers deep in the file can't be noticed: then there is an answer, a right or a wrong one.
        assert (code, how) == (1, "model") or "bits" in name and (code, how) in ((0, "done"), (1, "other"), (1, "language")), (name, code, last, v.errors[-300:])
        ended[how] = ended.get(how, 0) + 1
    return str(ended)


check("broken speech files", broken_models)


def names():
    clip = next((c for c in english if "KALIKO" in c[1]), None)
    if not clip:
        return "no clip for it"
    v = Voice("--wav", path(clip[0]))
    v.say({"names": "src/kaliko_worker.blood, main.blood"})
    done = v.end(0)
    assert "kaliko" in done["text"].lower(), done
    return done["text"]


check("names that may come up", names)

if "--no-microphone" in flags:
    check("no microphone", trouble("no-microphone"))

if "--quiet-microphone" in flags:
    def quiet():
        v = Voice()
        v.until("listening")
        while len([a for a in v.seen if a["is"] == "level"]) < 20:
            assert v.next(10), v.seen
        said = time.monotonic() - v.start
        v.say({"do": "stop"})
        done = v.end(0)
        assert done["why"] == "stop", done
        levels = [a["of"] for a in v.seen if a["is"] == "level"]
        return f"opened after {v.seen[0]['at']:.2f} s, {len(levels)} levels up to {max(levels)}, answered {done['at'] - said:.2f} s after stop: {done['text']!r}"

    check("a microphone where nobody speaks", quiet)

if sys.platform == "linux" and not windows:
    (work / "empty").mkdir()
    for lib in ("libpulse-simple.so.0", "libasound.so.2"):
        (work / "empty" / lib).write_bytes(b"")
    check("no library for sound", trouble("no-microphone", env={"LD_LIBRARY_PATH": str(work / "empty")}))
    compiler = shutil.which("cc") or shutil.which("gcc")
    if compiler:
        (work / "pretend").mkdir()
        source = pathlib.Path(__file__).resolve().with_name("pretend-pulse.c")
        subprocess.run([compiler, "-shared", "-fPIC", "-o", str(work / "pretend" / "libpulse-simple.so.0"), str(source)], check=True)
        (work / "pretend" / "libasound.so.2").write_bytes(b"")

        def pretend(how):
            return {"LD_LIBRARY_PATH": str(work / "pretend"), "PRETEND": how}

        check("no microphone", trouble("no-microphone", env=pretend("none")))
        check("microphone not allowed", trouble("not-allowed", env=pretend("denied")))
        check("microphone in use", trouble("busy", env=pretend("busy")))
        check("microphone that never opens", trouble("no-microphone", env=pretend("never-opens"), limit=7))
        check("microphone that gives nothing", trouble("no-microphone", env=pretend("gives-nothing"), limit=7))

        def lost(how, limit):
            v = Voice(env=pretend(how))
            v.until("listening")
            done = v.end(0)
            assert done["why"] == "lost" and v.took < limit, (done, v.took)
            return f"after {v.took:.1f} s"

        check("microphone that goes away", lambda: lost("goes-away", 5))
        check("microphone that falls silent", lambda: lost("falls-silent", 10))

        def stop_while_it_hangs():
            v = Voice(env=pretend("never-opens"))
            v.say({"do": "stop"})
            assert v.end(0)["text"] == "" and v.took < 2, v.took

        check("stop while the microphone hangs", stop_while_it_hangs)

if "--pulse" in flags:
    def play(file):
        return subprocess.Popen(["paplay", "--device=pretend", str(file)])

    def spoken(clip, want):
        v = Voice("--times")
        # Somebody who speaks as soon as the microphone is open, before the model is there.
        v.until("listening")
        play(clip).wait(60)
        time.sleep(0.3)
        said = time.monotonic() - v.start
        v.say({"do": "stop"})
        done = v.end(0)
        same_story(v.seen)
        part = wrong_words(done["text"], want)
        assert done["why"] == "stop" and part <= MOST_WRONG, f"{part:.0%} wrong: {done}"
        # The microphone hears what the file has, from the first word to the last.
        other = wrong_words(done["text"], from_file[clip])
        assert other <= 0.25, f"{other:.0%} other than from the file: {done['text']!r}"
        first = next(a["at"] for a in v.seen if a["is"] == "text")
        times = re.sub(r"\s+", " ", v.errors.decode())
        return f"{part:.0%} wrong, first text after {first:.1f} s, answer {done['at'] - said:.2f} s after stop ({times.strip()}): {done['text']}"

    for clip, want, model, lang in english:
        check(f"microphone {clip.stem}", lambda: spoken(clip, want))

    if before:
        store = r"Software\Microsoft\Windows\CurrentVersion\CapabilityAccessManager\ConsentStore\microphone"
        own = store + r"\NonPackaged" + "\\" + path(program).replace("\\", "#")
        for key in ("HKLM\\" + store, "HKCU\\" + store, "HKCU\\" + store + r"\NonPackaged", "HKCU\\" + own):
            def switch(what):
                subprocess.run(before + ["reg", "add", key, "/v", "Value", "/d", what, "/f"], env=surroundings, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

            switch("Deny")
            check("not allowed by " + key[:4] + key[len(store) + 5:], trouble("not-allowed"))
            switch("Allow")

    def unplugged():
        v = Voice()
        v.until("listening")
        play(english[0][0]).wait(60)
        time.sleep(1)
        # The whole sound system goes away, as when it is restarted.
        subprocess.run(["pactl", "exit"], check=True)
        done = v.end(0)
        assert done["why"] == "lost" and wrong_words(done["text"], english[0][1]) <= MOST_WRONG, done
        return done["text"]

    check("the sound system goes away", unplugged)

shutil.rmtree(work, ignore_errors=True)
print("all good" if not failed else f"{failed} wrong")
sys.exit(1 if failed else 0)
