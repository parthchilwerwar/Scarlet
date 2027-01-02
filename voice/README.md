# scarlet-voice

Turns speech into text for Scarlet. Everything happens on this computer: the program has no network code, writes no file, and the sound is only ever in
memory. The recognition is Telegram's [TinyASR](https://github.com/dkaraush/tinyasr); the rest is here, without any other package.

It is a program of its own because Scarlet has to stay small. Scarlet fetches it, and the file of one language pack (`models.json` lists them), when the
person switches speech on. It runs only while the person speaks.

```
scarlet-voice --version                                                       prints: scarlet-voice 1
scarlet-voice listen --model FILE.tzf --vad silero_vad.onnx --lang hi [--threads N]
    [--wav FILE]     a sound file instead of the microphone, as fast as it goes
    [--real-time]    ... as slowly as somebody speaks
    [--times]        says on standard error how long each step took
```

It is a console program: on Windows its parent has to start it without a window (`CREATE_NO_WINDOW`). Both files are unpacked already. `--lang` is one code from `models.json`. Without `--threads` it takes 2 to 4, by the number of cores.

## What Scarlet sends, one JSON object in each line

| Line | Meaning |
|---|---|
| `{"names":"app/keys.blood, StreamReader"}` | Words that may come up: names of files, of the project. Any time; new ones take the place of the old ones. About thirty rare words count |
| `{"do":"stop"}` | Enough: the rest is recognised, `done` follows, exit code 0 |
| the end of the input | Scarlet is gone or doesn't want it: the program ends at once and says nothing. After a `stop` the end means nothing, and the answer still comes |

Anything else is passed over, also lines of more than 1 MB.

## What it answers, one JSON object in each line

| Line | Meaning |
|---|---|
| `{"is":"listening"}` | The first sound came from the microphone |
| `{"is":"level","of":0..100}` | How loud it is, for a picture of it. At most 12 in a second, and only when it changed |
| `{"is":"text","sure":"…","open":"…"}` | All the text so far. `sure` only grows; `open` can still change. Put side by side **with nothing between them** they are the whole text: the space is already at the start of `open` if one belongs there |
| `{"is":"done","text":"…","why":"…"}` | The end, exit code 0. `stop`; `quiet`: no new word for 30 s; `long`: ten minutes; `lost`: the microphone went away or gave nothing for 5 s |
| `{"is":"trouble","what":"…","words":"…"}` | It can't go on, exit code 1. `words` is a sentence for the person |

`what` is `no-microphone`, `not-allowed` (the system's settings for privacy), `busy` (another program has it for itself), `model` (a file can't be read:
fetch it again), `language` (the file doesn't have it) or `other`.

- The last line is always `done` or `trouble`, unless the input ended first. If the program ends without one, treat it as `other`.
- The text at the end can differ from the last `text` in its last words and marks: take the one in `done`.
- The microphone opens before the speech file is loaded, so `text` can come a moment after `listening`, but no word is lost.
- Newer versions of Windows ask the person when a program opens the microphone for the first time, and they will see the name of this program, not
  Scarlet's. It waits up to 30 s for Windows to open it; everywhere else 5 s.
- macOS asks, too, and in the name of whoever started this program: "Scarlet" would like to use the microphone, with the sentence from its `Info.plist`.
  It waits up to 120 s for the answer. A "no" can be taken back under System Settings, Privacy & Security, Microphone.

## Build and try

```
voice/get-tinyasr.sh                          the sources of TinyASR, always the same commit, into voice/tinyasr (1 MB)
cd voice && cargo test && cargo build --release
voice/build.sh OUT                            both finished programs, on Linux; the Linux one runs from glibc 2.31 on (Ubuntu 20.04)
voice/get-test-files.sh FILES                 speech files for English and a clip
voice/test.sh PROGRAM FILES                   the real program: sound files, a pretend microphone, and everything that can go wrong
python3 -I voice/list-models.py --unpack      makes models.json again
```

`test.sh` also takes the Windows program if Wine is there. `.github/workflows/voice.yml` builds and tries it on a real Windows and on a real Mac. Nobody
presses "Allow" there, so the microphone of a Mac is tried by `tools/try-mac.sh`, in Scarlet's window.

| File | Holds |
|---|---|
| `src/main.rs` | the four threads, the lines in and out, every way to end |
| `src/mic/` | the microphone: PulseAudio or ALSA, looked for while it runs; `waveIn` on Windows, an audio queue on a Mac |
| `src/sound.rs` | what was heard and isn't recognised yet, and the level |
| `src/resample.rs`, `src/wav.rs` | any rate to 16,000 a second; sound files |
| `src/text.rs`, `src/json.rs` | words to text, names to words; the little JSON |
