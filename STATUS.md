# Status

## Versions
Blood 0.0.26 (5e39bf1d) · Clang 19.1.1 · wgpu-native v29.0.1.1 · Ubuntu 24.04 x86-64 · Geist from Bloodify, Geist Mono v1.9.2, Instrument Serif from google/fonts

## Done
| Prompt | State | Proof |
|---|---|---|
| 1. Check the starter | done on Linux | check, lint, 1 test; `--shot` and a real window under Xvfb, clicked and typed into |
| 2. Windows | done on GitHub's computers, **not yet on a PC of a person** | https://github.com/parthchilwerwar/Scarlet/actions/runs/52563169827: check, lint and all 185 tests; the release build and the zip (4.0 MB, unpacked 8.04 MB); `tools/try-windows.ps1` drives the real window: opening, typing, saving, PowerShell, a change from outside, the agent with the made-up service through `curl.exe`, one Accept, the list of changes in Git, the window for choosing a folder, closing. Pictures looked at |
| 3. Look and frame | done on Linux | 7 tests: hiding, pulling, limits at random sizes, tooltips, typing, all 28 signs; pictures at 900x600, 1280x800 and 1920x1080 looked at; real window driven: tooltip, Ctrl+Alt+B, pulling an edge |
| 4. Text engine | done | 16 tests; the random ones ran on 68 seeds; one edit in a 100,000-line file takes 0.004 ms (limit 1 ms) |
| 5. Editor | done on Linux | 15 more tests: every key, press and pull goes through the window; colours after random edits equal those of a fresh reading; real window driven: typing, copy, paste, pulling a choice, wheel, find; pictures of a choice, of hits, and of Hindi, Tamil, Japanese and emoji looked at |
| 6. Folders, tabs, saving | done on Linux | 25 more tests with files in memory, from the keys to the disk and back: a full disk, a held file, a file deleted while open, changed on the disk before and after typing, closing and leaving; real window on a real folder driven: open, type, save, changes from outside, closing with unsaved text, coming back at the next start |
| 7. Picker: files, commands, search | done on Linux | 9 more tests, one of them with late answers in random order: old results never replace new ones; on a real project of 10,000 files (68 MB) a whole search takes 67 ms on its worker, a letter typed costs the window 0.15 ms and a batch of results 0.07 ms; real window driven there with keys only |
| 8. Chat | done on Linux | 22 more tests: 13 of the service, six of them through the real curl against `tools/fake-ai.py`, and 9 from the keys to the question and the kept talk; `tools/key-check.sh`: the key is in no command line, not in what curl is given, not in output, app folder or project; real window driven: sending, Shift+Enter, `@`, Stop, Retry, models, nobody there, wrong key, typing and saving in the editor while a reply streams in |
| 9. AI edits with review | done on Linux | 19 more tests: every refusal, on the pure function and through the whole app; mixed choices in random order against the text made by hand; undo; 25 steps; Stop; Ctrl+K. After every one of them the files on the (pretend) disk are looked at. Real window driven against `tools/fake-ai.py`: three proposals in two files, one accepted, one rejected, saved, undone; checksums of the project's files were the same until Ctrl+S; a model that never stops asking, one without tools |
| 10. Terminal and Git | done on Linux | 20 more tests. Terminals: 6, one with a real `/bin/sh` that ends with the window, and what it started too. Git: 14, in temporary repositories made by the real `git`: without a commit, with a conflict, in a folder below, names with stars and spaces, a broken one; marks after random edits (1,500 runs). Real window driven: two terminals, copy, paste, `vi`, 3,000,000 lines in 3.1 s; staging, committing, a conflict settled and merged, a hook that says no, a commit made in the terminal seen in the list; `tools/key-check.sh` now has a terminal and a commit hook write down what they are given: no key |
| 11. Language servers | done on Linux | 28 more tests. A made-up server that is slow, wrong, late, silent or crashes, talked to by the worker (14) and by the whole window (10); places in UTF-16 (4). The server's copy of the text was the same as ours after 3,000 random runs of edits. Real window driven with the real TypeScript 7.1, Pyright 1.1 with Ruff 0.16, and rust-analyzer: errors behind Hindi and emoji, completion, hover, definition in another file, format; the TypeScript server ended four times by hand: three starts, then a word about it, and typing went on. `tools/key-check.sh` has a pretended server write down what it is given: no key |
| Extra 1, 2. Light behind the editor, Instrument Serif | done on Linux. Titles made smaller as the person asked: 17, 20, 21 and 28 pt (`title` and `empty` in the kit). Red light or one for each language: not answered yet | a test counts the contrast of every code colour on the brightest place: 4.5 or more; pictures of all screens, of 900x600 and of text scrolled sideways looked at; our share of a frame is as before (middle 0.5 ms, 99 of 100 within 0.9 ms while scrolling) |
| Extra 3. Own agents | done on Linux | 7 more tests, one with an agent that is told to ignore the rules: every refusal stays, nothing is on the disk before Accept and Ctrl+S. Real window driven: made one with keys only, asked it, accepted one of its changes, saved; the file was untouched until then |

| Extra 4. Comparison with VS Code, for 1.5 with Zed and Cursor too | done on Linux and on GitHub's Windows, **not on a PC with a graphics card** | `docs/compare.md`, seven rounds each with `tools/compare.py` and `tools/compare-windows.ps1`; pictures looked at |
| 12. Release | begun; the rest needs a PC with Windows | Key: a box that hides it, one key for each address, the Credential Manager (`native/keys_windows.c`; a test writes, changes, reads and forgets one on Windows). Names and states for screen readers: a test goes over 24 screens. Menus with the arrow keys; every command by name. 100, 150 and 200 percent looked at in the real window. First start without folder and key looked at. Icon: an S of flowing blood on black, as the person asked, in nine sizes (`tools/icon.js`; seen in the taskbar of Windows). README. 185 tests |

### Version 1.5
| Part | State | Proof |
|---|---|---|
| A. Stronger engine | done on Linux and on GitHub's Windows, **no real service asked yet** | three formats (Chat Completions, Messages, Responses) through the real curl against `tools/fake-ai.py`; cost and room; waiting for a busy service; making room in long chats |
| B. Files, commands, problems | done on Linux and on GitHub's Windows | 16 commands in one table for `sh` and `cmd`; output in pieces, a loud program, Stop, time limit, grandchildren; real window driven on both systems: new file and command with one press, "Always run this here", Stop |
| C. Team | done on Linux and on GitHub's Windows with a made-up service | four helpers side by side 2.3 s, one after the other 10.0 s (made-up service); plan, "Do it", check, findings that quote a line that isn't there are left out |
| D. Settings page | done on Linux and on GitHub's Windows; there the key went into the Credential Manager and out again | a key goes only to its own address, and into no file, command line or project (`tools/key-check.sh`) |
| E. Guests, and projects made for Claude Code | done on Linux and on GitHub's Windows with a made-up guest; the real Claude Code on Linux only | the real Claude Code 2.1.358 with claude-agent-acp 0.120.1 in the real window on Linux, closed off from the rest of the computer, against a made-up service: a message, a change shown in the file and accepted, a command refused, Escape, closing |
| F. Three reviews | 51 findings; all repaired but one, which stays as it is and is told below (Commands: a key in a variable). 455 tests | each finding has a test |

### Version 2.0, early beta
Built on the branch `v2` in six parts, each with its own tests, then put together. After that six bug hunts and two reviews by somebody who hadn't written the code.
**932 tests**, all passing on Linux and on GitHub's Windows, and all 73 steps of `tools/try-windows.ps1` in the real window there, fetching speech included: https://github.com/parthchilwerwar/Scarlet/actions/runs/53277748274.

Load test with the finished version (`tools/load.py`, with everything it does, also the chat): the answer to one key, and the memory at the start, at most, and after closing all.

| Project | Files | Deeds | Middle | 95 of 100 | Longest | Memory |
|---|---|---|---|---|---|---|
| Linux kernel | 98,477 | 847 in 10 min | 20 ms | 33 ms | 172 ms | 89, 151, 130 MB |
| PHP | 29,440 | 226 | 21 ms | 34 ms | 59 ms | 87, 129, 99 MB |
| VS Code | 21,778 | 344 | 22 ms | 34 ms | 91 ms | 88, 119, 96 MB |
| WordPress | 5,362 | 210 | 20 ms | 30 ms | 63 ms | 86, 111, 91 MB |
| A messy folder (`tools/messy.py`) | 3,050 | 214 | 22 ms | 44 ms | 415 ms | 77, 172, 100 MB |

No crash, and every project was the same afterwards. The 415 ms is one line of 5 MB, see "Known and left as it is".

| Part | What came | Good to know |
|---|---|---|
| Messages | `@` stays in the sentence and goes along, also when it is typed; messages wait in line; `/` with the person's own commands; `/debug`; conceal; notices; all agents side by side | `app/mentions.blood`, `queue.blood`, `slash.blood`, `conceal.blood`, `notices.blood`, `agents.blood` |
| Memory and tools | `/context`, `/compact` with a summary that can be changed, Ask/Always/Off for each tool, limits for cost and steps, slow models at home are waited for, nearly right quotes, a map of the project | `app/room.blood`, `shorter.blood`, `app/prefs.blood`, `agent/rough.blood`, `agent/map.blood` |
| Review | going on after Accept, `/rewind`, what really happened, risky changes first, remarks on lines, OpenCode's changes shown clean and asked about once | `app/back.blood`, `proof.blood`, `remarks.blood`, `agent/risk.blood` |
| Editor | go to a line, replace in the file and the project, several cursors, size, long lines that go on, files that aren't UTF-8, colours for HTML, CSS, Markdown, YAML, TOML | `text/many.blood`, `text/wrap.blood`, `text/coding.blood`, `project/swap.blood`, `tint/` |
| Colours | five looks of one colour each (Blood, Blue, Emerald, Violet, Graphite); `/theme`, `Choose the colours`, `Next colours`. Everything that is red in Blood turns, as bright as before. Terminals take it on. Drawing isn't slower. There were twelve, some of two colours, and two wheels for one's own: the person found two colours bad and wanted five | `app/hues.blood`, `draw/looks.blood`, `draw/light.blood` |
| Code and Git | all uses, another name everywhere, names of the file and the project, Go, C, C++ and Zig; branches, pull, push; the title of a commit | `app/uses.blood`, `names.blood`, `branches.blood`, `project/mending.blood` |
| Speech | the microphone beside the message box, `Ctrl+Shift+M`, `/voice`; words appear while one speaks and wait there; 94 languages and variants, each group about 35 MB, fetched when the person asks for it in the settings under `Speech` | `voice/` is a program of its own (Rust, TinyASR, 1.4 MB, its protocol in `voice/README.md`); `ear_worker.blood`, `app/ear.blood`, `app/packs.blood` (written by `tools/packs.py`), `draw/ear.blood` |
| One list | how it works (Agent, Plan) and who answers are one list beside the message box; also while an answer comes, then for the next message | `crew_choices` in `draw/crew.blood` |
| Speed | less memory, fewer pictures, a meter in the status bar; on Windows one painting for each picture instead of two | `app/meter.blood`, `native/window_windows.c` |
| Files that aren't text | pictures (PNG, JPEG, GIF, WebP, BMP, TIFF, TGA, QOI, PPM, icons, SVG), a Markdown file beside its text, the bytes of every other file | `sight/`, `app/sight.blood`, `app/prose.blood`, `app/bytes.blood` |

## Windows
- Blood 0.0.26 refuses to build any program there that has its package `ui.desktop`, even one that does nothing with it: "inline assembly keyword
  `__asm__` is not allowed on MSVC x86 targets". The smallest example: `tools/blood-on-windows.ps1`, seen in
  https://github.com/parthchilwerwar/Scarlet/actions/runs/52524929160. `ui`, and C files of our own that include `windows.h`, do build.
  C code of a *fetched* package may hold no inline assembly (`compiler/emit/native/probe/external.blood`, policy `Strict`), and headers bring some in.
  In Blood's own repository the package counts as local, so their tests don't see it. Not told to Blood's authors yet: the person decides.
- So `ui.desktop` is out, as the person agreed. `native/folder_windows.c` shows the window for choosing a folder, `native/keys_windows.c` asks the
  Credential Manager. Both are called from `folder.blood` and `keys.blood`.
- Blood's programs need `vcruntime140.dll`, which a clean Windows may not have. The zip brings it along; the try looks that ours is the one used.
- The workflow has two jobs side by side: check, lint and tests; and build, pack and try. The first takes about six minutes, the second about four.
- `tools/try-windows.ps1` puts its pictures into the log too (`jpg:NAME:...`, base64), for whoever can read the log but can't fetch files.

## The Mac
Done on GitHub's computers (macOS 15.8, M1, a screen of 1024x768 at 1x), **not yet on a Mac of a person**: https://github.com/parthchilwerwar/Scarlet/actions/runs/53299263417: check, lint,
all 992 tests, the release build with the same flags as elsewhere, and 124 checks in the real window, whose pictures were looked at. The program has 5.64 MB, the app 6.44 MB, the disk image 4.50 MB,
and it takes 44 MB of memory with a file, a chat and a terminal. The listening program: https://github.com/parthchilwerwar/Scarlet/actions/runs/53294742292.
- **What is different there**: `app/mac.blood` (keys, their signs, the menus at the top of the screen), `mac.blood` with `native/mac.m` (window, menus, the folder's window, what the
  Finder opens, PATH, memory), `native/keys_mac.m` (Keychain), `native/kin_mac.c` (what a command started). `State.mac` is set in `main.blood` only, so tests have the keys
  of Windows everywhere and try those of a Mac with `s.mac = true`.
- **PATH**: started from the Finder a program knows four folders. So the person's shell is asked once (`-ilc`, 3 s at most), the answer is kept in `path` beside `last`, and asked
  anew in the background at each start. The usual places (`MAC_PLACES`) come behind it.
- **Names**: a Mac takes "ü" and "u" with two dots for the same name, and "Work" and "work" too. `project.OwnIgnores` gives every name in the first way, as Git does, and `as_named` opens a
  folder under the name that the disk has. Before that a file that nobody had touched was new to Git, and Ctrl+P didn't find it.
- **Saving** writes a new file that takes the old one's place. `MacFiles` gives it the Finder's colours and remarks, the rights (ACL) and the day it was made.
- **The app**: `tools/mac-app.sh` makes `Scarlet.app` and a disk image, signed without an account ("ad hoc"). Gatekeeper then asks once for "Open Anyway". With an Apple
  Developer account (99 dollars a year) the app would be signed with a Developer ID and checked by Apple (`notarytool`, `stapler`), and it would open at once. Then `designated`
  goes out of the script, and the workflow needs the certificate as a secret: that is for the person to decide.
- **A decision that can be turned back**: the signature says that the identifier `io.github.parthchilwerwar.scarlet` alone decides who Scarlet is. So a new version isn't asked for the
  password of the Keychain and keeps the microphone. But a program that somebody signs with the same identifier could read the keys without a question, as any program of the
  person can on Windows and Linux. Without that line in `tools/mac-app.sh` macOS asks after each new version.
- **Speech**: macOS asks in the name of Scarlet, with our sentence. The listening program was made on GitHub's Mac (`voice.yml`, its text in the log) and comes from the commit that stands in
  `app/ear.blood`: that commit has to stay in the history, so join this part with a merge.
- **Trying it**: `tools/try-mac.sh` presses keys and the mouse through the system (`tools/mac-hand.c`), finds buttons as a screen reader does, and puts its pictures into the log
  (`tools/mac-pictures.sh`). Some of it changes the account, so those parts only run where `CI` is set.
- **A second window** is a second program (`open -n`, ⇧⌘N), for a click on the sign of an app only brings back the one that runs. It opens the last folder, as a second start does on Windows.
- **Files that aren't text**: `scarlet --sight` is started by the app's own path. macOS gives it no window and no sign in the Dock, and it ends with the window.
- Left: the toolkit's own lines in the menus (Undo, Cut, Quit Scarlet) are English in every language. There is no build for Macs with Intel. A program of Apple's that leaves its parents twice within
  40 ms (`native/kin_mac.c` looks so often) goes on after the command that started it. Git from Apple's tools for developers only counts when these are there.

## Next
1. A person tries 2.0 on a PC with Windows, and on a Mac: a sharp screen, two screens, a spoken sentence. Then, with the person's yes: `main`, a release, the website.
2. A try with a real key: a task with several steps with Claude, with an OpenAI model behind Responses, and with DeepSeek or Gemini. No service on the internet has been asked yet.
3. Claude Code and OpenCode with the person's own login, on Windows.
4. The zip on a person's PC with a graphics card: two screens, Hindi with the system's keyboard, `--speed`, and `tools/compare-windows.ps1` once more there.
5. The listening program lies in the repository, at one fixed commit. With many users an asset of a public release is a better home; that needs the person's yes.
6. Prices and models in `agent/providers.blood` are of 30 December 2026. They are renewed by hand.

Known and left as it is:
- A line of 1 MB in front of somebody costs 6.5 ms for each picture at its far end. A file that is one line of 5 MB takes 0.4 s to open while long lines go on in the next row, once.
- Opening the Linux kernel reads 0.6 s longer beside the window than 1.5 did, for the map of the project, and again with each new chat. The first Ctrl+P there waits for the list of names.
- On Linux a command of the agent goes on if Scarlet itself is killed. On Windows it ends, too.
- Files whose names aren't UTF-8 don't show. A file with only CR as line ends is one line. Marks of a search stop at the 20,000th place. Git with a split or sparse index shows nothing.

## Release size
| After prompt | Program | Fonts |
|---|---|---|
| 1 | 1.45 MB | 0.42 MB |
| 3 | 2.18 MB | 0.42 MB |
| 5 | 2.32 MB | 0.42 MB |
| 6 | 3.06 MB | 0.42 MB |
| 7 | 3.30 MB | 0.42 MB |
| 8 | 4.22 MB | 0.42 MB |
| 9 | 4.52 MB | 0.42 MB |
| 10 | 6.72 MB | 0.42 MB |
| 11 | 7.07 MB | 0.42 MB |
| Extra 1 to 3 | 7.14 MB | 0.49 MB |
| Key, names, menus | 7.17 MB | 0.49 MB |
| Without `ui.desktop` | 7.16 MB; on Windows 7.34 MB | 0.49 MB |
| 0.1 as it was before 1.5 | 7.25 MB | 0.49 MB |
| 1.5 | 8.63 MB; on Windows 8.93 MB | 0.49 MB |
| **2.0**, built with `--opt s` | **8.65 MB; on Windows 8.99 MB**, all files of the zip 9.72 MB, the zip 5.0 MB | 0.49 MB |
| The same with speech, built for size | **6.34 MB; on Windows 6.74 MB** (9.13 before), all files of the zip 7.48 MB (9.88) | 0.49 MB |
| The same with thinner fonts | 6.33 MB; on Windows 6.74 MB, all files of the zip **7.36 MB** (run 53288980420: 932 tests, 73 steps in the window, letters as before) | **0.36 MB** |
| with the five looks, the one list and speech | 8.80 MB (+0.15: speech 0.12, looks 0.03) | 0.49 MB |
| On a Mac, with all of the next line | 5.64 MB, the app 6.44 MB, the disk image 4.50 MB | 0.36 MB |
| with pictures, Markdown beside its text and bytes | on Windows 7.28 MB, all files of the zip **7.90 MB** (run 53295151120: 974 tests, 85 steps in the window, pictures counted on the screen) | 0.36 MB |

**Files that aren't text** (the frame, the child, pictures and bytes, without PDF, tables and the Markdown preview) cost 470 KB: 6,335,568 bytes at af228f5, 6,805,472 at 66d171b.
What each format takes of that was measured in a small program with the picture engine alone (687,480 bytes), built with the same flags (`--release --opt z --lto full
--strip-blame`) and then again without one format, in a changed copy of Blood's `image` outside the repository:

| Without | Saves | Without | Saves |
|---|---|---|---|
| WebP, lossy and lossless | 117.4 KB | GIF | 8.8 KB |
| JPEG | 86.5 KB | BMP | 7.6 KB |
| TIFF | 22.3 KB | TGA | 6.4 KB |
| QOI | 13.7 KB | PPM | 2.8 KB |

PNG, icons and SVG were not measured by themselves, and the other 205 KB were not split further. In the program itself no format can be left out alone: BMP, QOI, PPM and
lossless WebP are only reached through `image.decode`, which links them all. The PDF engine's own JPEG reader takes 16.5 KB, measured in the same way. The package's can't
stand in for it: it refuses data that is cut off, and gives CMYK only as red, green and blue.

Prompt 3 added 0.73 MB, more than the 0.5 MB that must be told: `ui.app` and `svg` with what they pull in.
Prompt 6 added 0.73 MB too: `watch`, `ui.desktop` and the threads.
Prompt 8 added 0.92 MB: `md`, which knows all of Markdown, and the chat itself.
Prompt 10 added 2.19 MB: 1.59 MB for the terminals (`ui.terminal`, `pty`), 0.60 MB for Git (`git`).
**1.5 added 1.38 MB**, more than the 0.5 MB that must be told: engine 0.17, files and commands 0.18, team 0.20, settings 0.22, guests 0.37, repairs the rest. No new package.
2.0 would have added about 2 MB (10.3 MB on Linux when built as before). So it was built with `--opt s`: 1.7 MB smaller, a key and a picture take as long as before, lists
15 % and colouring 27 % longer, which is a few milliseconds with large files.

**The release is built with** `blood build --release --opt z --lto full --strip-blame -o scarlet scarlet.main`, and on Windows with `-o scarlet.exe`. The command stands here, in
`README.md`, `docs/compare.md`, the skill `scarlet-window` and `.github/workflows/windows.yml`; all of them have to say the same. What each part brings on Linux:
- `--strip-blame` 0.79 MB: a program that stops by itself no longer names the file and the line. `blood build --help` doesn't list it, but 0.0.26 knows it.
- What somebody can still send when Scarlet ends by itself: what it writes as its last words, which is the kind of mistake with its numbers and the places it came through. On
  Windows nobody sees them unless it was started in a command prompt with `scarlet.exe 2> trouble.txt`; each place is `scarlet.exe+0x...`, and the artifact `names` of the same run
  on GitHub turns it into the name of a function (the workflow says how). On Linux, built with `BLOOD_KEEP_SYMS=1` before the command, the names stand there by themselves. It was
  numbers and places only wherever we saw it, but whoever sends it should read it first. Scarlet keeps no such file itself: on Windows that needs `SetStdHandle` at the start, which has to be tried there first.
- `--opt z` instead of `s` 1.33 MB, and `--lto full` (linked as one piece) 0.35 MB more, and a part of the speed back. With `s`, linking as one piece saves only 0.03 MB.
- Our own part of a frame is as before: scrolling 0.70 ms (0.68), typing 0.66 (0.66), jumping 0.76 (0.75), typing while a reply comes in 1.87 (2.08). Start and one picture take
  577 ms of the processor (580), colouring 100,000 lines 27.5 ms (28.2). Slower, beside the window: Git's state of 22,000 files 119 ms (64), searching 29,000 files 248 ms (223), and
  with Blood's `image` a WebP picture 35 ms (13), a JPEG of 12 MP 59 (52). Measure new decoders with these options: `z` slows such loops most.
- On Windows, run 53283612032 on GitHub against 53277748274: 932 of 932 tests, 73 of 73 steps in the real window, 131 MB of memory in the last window.
- Packages that only the build needs cost nothing: `http` and TLS, which `ui.terminal` brings, are not in the program at all.

`libwgpu_native.so` (9.3 MB) is needed on Linux only and is not counted. Windows draws with Direct3D 12.

## The text engine: what was compared
Our files are source code: mostly under 5 MB, rarely 50 MB.

| | One edit | Finding a line | Work to write | For us |
|---|---|---|---|---|
| Rope (Zed) | a few µs at any size | a few µs | most: a balanced tree with sums | more than we need |
| Piece tree (VS Code) | a few µs; the first text is never copied | a few µs, slower after many edits | much; reading a line jumps between pieces | saves memory we don't lack |
| Line list | moves all later lines: 100,000 lines are 2.4 MB | at once, but byte places need sums | least | too slow at the top of a large file |
| `ui.doc` in Blood | moves all bytes behind it | not there | none | one edit per change, one string, 64 steps of undo: made for text fields |
| **Blocks of 2 KB with running counts** (taken) | 0.004 ms at 100,000 lines | search in the counts, then in one block | 200 lines | a rope of one level: simple, and fast enough by 200 times |

Measured with `blood bench -k text` on 100,000 lines (5 MB): type a letter 0.004 ms, Enter and undo 0.009 ms, read 60 lines
0.16 ms, find in the whole file 1.0 ms, open 1.3 ms.

- `Doc.apply(rev, edits, after, why)` is the only way in. Its places are bytes of the text before the edits.
- Line ends stay as they are in the file, also mixed ones. `\r\n` counts as one character.
- Without "case", plain letters are searched fast; letters like É by a slower way, only when the query has them.

## The editor
- `Colours` keeps what the lexer knew at every sixteenth line. After an edit it reads on from there only until it knows the same as before.
- A column is as wide as a letter of the code font. Everything that font doesn't have is measured by the window, once, and kept in
  `Doc.widths`: caret, clicks, choice and drawing all ask there. `on` can't measure, so it leaves a `Wish` that `grant` in `main.blood` fulfils.
- Our share of a frame in 100,000 lines (`blood bench -k frame`): scrolling 0.16 ms, typing 0.28 ms; a 120 Hz screen leaves 8.3 ms.
  `./scarlet --speed` times whole frames. Here that is 32 ms with 100,000 lines and also with ten: the software GPU. **To be run on Windows.**

## Files
- `project/` does all work on files as jobs (`Disk.work(Job) -> [News]`), one after the other on one worker, so a file is never read in the
  middle of its being saved. A second worker watches the folder. `workers.blood` runs both; tests call `Disk.work` themselves.
- `on` puts jobs into `State.jobs`, and the main loop sends them. News comes back as `.Files(.Got(news))`. Folders have a number (`State.no`)
  and tabs have one (`Tab.id`): late answers for something closed are dropped.
- A file is known by the length and hash of its content (`Stamp`), not by its time. Before saving, what is on the disk is compared with what
  was last read or written; when it differs nothing is written and the person is asked.
- What comes from the disk is put in as an edit (`Doc.become`), so Ctrl+Z brings back what was there.
- Deleting is for good, not into the recycle bin: Blood has no call for that. The question says so.
- Files over 50 MB show their first 1 MB, read-only. What isn't UTF-8 isn't shown.
- The last folder and tabs are kept in `%APPDATA%\Scarlet\last`, on Linux in `$XDG_STATE_HOME/scarlet/last`.
- `package.blood` has a grant for `walk`, which is Blood's own and which `watch` uses to read ignore rules.

## Files that aren't text
- `sight/kinds.blood` says what a file is, by its first bytes before its name. `.svg`, `.md` and CSV open as text and have a second look (the eye, Ctrl+Shift+V).
- One of at most three threads (`sight_worker.blood`) holds a second process for one tab (`scarlet --sight`, `sight_child.blood`). That reads the one file it is told, writes only its
  answers to standard output, and ends with its input. `sight/talk.blood` holds the messages and their limits: 32 MB for a head, 64 MB for pixels, 30 s to open.
- Ends, hangs or talks nonsense: one sentence and the file's bytes. Bytes are read by a thread of the window's own program, so they are always there.
- Blood has no limit for the memory of a child, so the engines count first: 67 megapixels, picture files up to 256 MB, a GIF moves up to 16.8 megapixels. Measured on Linux: a photo of
  40 megapixels (21 MB) 223 MB at most, one of 200 is refused at 61 MB, hostile pictures of 67 megapixels 343 to 402 MB.
- No file is ever started. "Open in its own program" goes by the ending, as the system does, and only for the endings in `sight.may_open`.

## The picker
- `app/pick.blood` has the list of commands and the table of keys (`key_of`), which tooltips and menus read too.
- `project/seek.blood` looks through files on a worker of its own. Every question has a number; `State.heard_answer` drops what belongs to an
  older one. A newer question makes the worker give up between two files. Text that isn't saved is sent along and searched as it is.
- Search stops at 2,000 places, skips files over 4 MB and doesn't follow links.

## The agent
- Set up on the settings page, or from outside for one start: `SCARLET_AI_URL`, `SCARLET_AI_MODEL`, `SCARLET_AI_KEY`. The window's state knows only *that*
  there is a key; the key is with the workers that ask.
- "Set the key" (`app/keys.blood`) holds what is typed until Enter, shows dots, and gives it to that worker. `agent/vault.blood` puts it into the
  system's store, one for each address. Without a store it counts until the window closes. The key from the environment counts more.
- `agent.Net` is the one way out: tests put something else there. The app's layer is `Curl`: address, key and message go in through its
  standard input, and the variables with the key are taken out of what curl is given. A key isn't sent over plain http to another computer.
- `Reader` (`agent/wire.blood`) turns the bytes of a stream into words, wherever they are cut, and says how the reply ended (`End`,
  `Trouble`). `Trouble.words` has what the person reads. What a service says about a wrong key is never shown: it can hold the key.
- Every question has a number; words for another number, or after Stop, are dropped. The worker asks before each piece whether its number is
  still wanted, and ends curl when it isn't.
- The open file goes along by itself, or the lines chosen in it. Not: `.env`, key files (`is_secret`) and what Git leaves out. Those go only
  when added with `@`, and then their chip has a warning. The line under the box says how much goes where; pressing it shows all of it.
- Files stand between tags with a mark made from their content, and the model is told that what stands there is not an instruction.
- Talks are kept in `chats/` beside the file `last`, one folder for each project, one file for each talk, never in the project.
- `agent/parts.blood` makes parts of the Markdown and reads only the last block again when a reply grows. `draw/flow.blood` breaks them into
  lines and keeps the result. Pictures in a reply are never fetched, and a link always shows its address.
- Our own share of a frame while a line of code comes in with every frame, into a block that gets 600 lines long, below 80 messages and beside
  100,000 lines of text: middle 2.1 ms, 99 of 100 within 2.4 ms (`./scarlet --speed reply`).
- Not there yet: choosing text inside a reply (there are Copy buttons), pressing links.

### The three formats
- `agent/wire.blood` has what is the same for all: the rules, the turns, the reader's frame, what an error means. `wire_chat`, `wire_messages` and `wire_responses`
  each write a body and read a piece. `asking(...)` is the one way to a body. `agent/room.blood` is about size, and pure.
- The beginning of what is sent must stay the same from step to step, for the service's cache: the messages come last in the body, and nothing that changes may go
  into `rules`. A test holds this for all three.
- `rules` names only tools that are in `tools(hands)`. A tool with another name loses its sentence in silence: change it in `ways`.
- Thoughts to give back are raw JSON in `Said.thoughts`, with the format, the service and the model they came from. Claude's carry a mark of all that was sent before
  them, for Anthropic refuses them when that changed; then they are left out.
- 429, 529, 5xx and nobody there are asked again by itself, three times at most; not after words were shown, not when the money is used up, not for more than 60 seconds.
- When four fifths of the model's room are full, old results of tools are taken out, oldest first, down to a half.
- curl refuses a line over 100 KB in its settings before version 8.2, and over 10 MB since then. It is then started again and gets the body as the rest of its input.
- One connection for several steps isn't possible: curl reads all its settings to the end before it asks anything.

### Settings
- `settings.json` in the app's own folder says whether a service has a key, never the key. Nothing in an opened project is read as settings.
- **`State.in_use()` is the service that answers**, with its model, room, prices and effort. Never write to `s.chat.service`: it is made anew from the settings.
- **`s.tune()` belongs before every question**: it tells the agent's thread which service is chosen.
- Helpers, the checker and the writer of agents carry their service with them (`Task.to`), and find its key themselves (`Door.key_for`).
- What a service or a model doesn't say is 0, and the page shows "Not known". A price nobody knows counts as nothing.

### Commands
- `app/runs.blood` asks and keeps the list of "always" (file `commands` beside `last`), `run_worker.blood` has the process, `app/output.blood` washes and cuts what
  was printed.
- A command gets the person's environment without `SCARLET_AI_KEY*`. **Other keys that are set there, such as `GITHUB_TOKEN`, reach it, as in any terminal.** It is no
  sandbox: after a yes it can do what the person can. On Linux it could read Scarlet's own environment too, so a key is better kept on the settings page than in a variable.
- It has nothing to read from, prints for a dumb terminal, and may not ask for a Git password. 2 minutes, or up to 10 if the agent asked for that.
- What outlives the group of its command is found by the mark `SCARLET_RUN` in its environment, on Linux only. On Windows a job object holds all of it.
- `cmd` looks only at its start which letters its console takes. So one `cmd` does `chcp 65001` and a second one the work, with the command in a variable.
- The check before "done" gives the running language servers the proposed text for a moment, and then the real one again. Only new errors go back, twice at most.
  For Rust it sees what rust-analyzer finds by itself; what comes from `cargo check` needs saved files.

### Helpers, plan, check
- `agent/helper.blood` is the loop of a helper, `agent/checker.blood` what the checker is told and how its findings are read, `app/team.blood` the state,
  `help_worker.blood` four threads. Four at once, eight for a request, 30 looks each. They have tools that look, and no others.
- What all helpers are sent begins the same; their own instructions come in the first message, for the cache.
- Plan first is held twice: by the tools (`tools(.Plan)`) and by `is_barred` in `take_steps`. A new kind of `Want` is refused until it is named there.
- `proven` drops every finding whose quoted line isn't in the file. The checker isn't told what the writer said.

### The card
- Every question of an agent is one card (`app/pleas.blood`). A yes counts half a second after the card came or changed, and only when all of it was shown. A no counts at once.
  A new kind of card needs `of`, and its handler has to ask `s.is_too_early(of)` before it does anything: the button alone is not enough.
- The same answers stand in the list of commands, ours by name, another program's with "Answer: " before its words.
- `State.card` is brought up to date at the end of `on`. A test that changes the state by hand calls `tend_card`; `Desk.tells` and `press_card` act as if the card had been
  there for long, `k.r.press` doesn't.
- Right before a proposed file is written, renamed or deleted, the disk's thread looks whether it is still the one that was shown. A tiny gap remains.

### Programs and files of the app's own
- `project/tools.blood` finds curl, Git, `secret-tool` and the shells by their full place, never in the open folder and never through a relative entry of PATH. As long as nobody
  said which folder is open it gives none: a new user of `Tools` has to wait for a message of the window. Who opens `/usr` or a home folder with the only curl in it gets "curl is missing".
- `settings.json`, `guests`, `commands` and `trusted` are written by every window. `project/shared.blood` takes a lock, reads the file again and puts in only what this window changed.
  A file of a newer version is never written, and the page says so. For each file one write is on its way at a time; what couldn't be written goes along with the next one.
  An entry is compared by what it says. A tab or a line end in a folder's name makes its line a JSON list; lines from before are still read.
- A service that a window removed comes back only when the person changes it in another one (`settings.touched`), never because something was learned of it.
- A key belongs to its address (`Ask.Lock { url, key }`). `SCARLET_AI_KEY` counts only together with `SCARLET_AI_URL`.

### Guests
- A yes is for one folder and one program with its full place; another program asks again. `claude`, which the adapter starts by itself, isn't part of that. The settings page takes a yes back.
- **A yes allows nothing that the card doesn't show.** So everything that a question brings is on it (`State.card_code`): all fields that the tool is called with, the files that it
  names, a name that is too long for our words. What stands there anyway, letter for letter, is left out. What has no place (200 KB, a change over 1 MB, more than 1000 files) can't be allowed.
- What was told about a step before stays when the question brings neither a command nor a content, as Codex asks. A command from before never stands for what is asked now.
- Tests with a guest have to set `guest.programs` as well as `guest.trusted`.
- `project/acp.blood` speaks the Agent Client Protocol (version 1), `project/guests.blood` knows the agents, `guest_worker.blood` owns the running one, `app/guest.blood`
  has the state. How each is started agrees with the protocol's public registry of 30 December 2026.
- The key of a service goes over standard input (`authenticate`, method `gateway`), not by `ANTHROPIC_BASE_URL`: with that a project's `.claude/settings.json` could
  send it to another address. **Claude Code hands it on to the commands that it runs.** The panel says so.
- When a service answers, the person's own `ANTHROPIC_*`, `CLAUDE_CODE_USE_*` and `CLAUDE_CODE_OAUTH*` are taken out of what the guest is given.
- A guest's changes never go into the list of proposed changes, "Accept all" doesn't touch them, and each is answered as a whole.
- **For a try with a real one, give it an empty home and a cleaned environment, and hide the rest of the disk from it.** An empty `HOME` alone isn't enough.

### What a project says about itself
- `agent/lore.blood` reads `AGENTS.md`, `CLAUDE.md`, `.claude/rules`, skills, commands and agents, after the person's yes for this folder (`guests` beside `last`).
- 24 KB of words, 8 KB for the list of skills, 60 KB for a skill, includes 4 deep. Links out of the project, secret and ignored files aren't read.
- What a project's agent asks for beyond its name, words, model and "only looks" is ignored.

## Agents of the person
- `agent/crew.blood` has what one is (`Persona`: name, instructions, model), `app/crew.blood` the list and the form, `draw/crew.blood` draws them.
- One file for each in `agents/` beside `last`, never in the project: a folder from somebody else can't bring an agent along.
- The instructions go behind our own rules, which say that nothing after them lifts one. What really holds is that the tools are the same:
  `Refusal` and Accept don't know who asks.
- Without a model of its own an agent takes the one chosen in the panel. A talk remembers who answered (`Talk.who`).
- At most 20,000 characters of instructions.

## Changes the agent proposes
- The tools are in `agent/steps.blood`. Those that look are done on the agent's worker (`agent/looks.blood`), which can only read. Those that propose are
  done by the window's state (`State.propose`), which only puts a proposal beside the text. `run_command` puts a card there. No tool writes a file or
  starts a program by itself.
- `Refusal` has every reason, with words for the model and for the person. A path must be made of names that are listed in the project
  exactly so: no `..`, no links, nothing that Git ignores, no `.git`, no secrets unless the person added the file with `@`.
- "Changed since it was read": `Chat.seen` keeps what the model was shown of each file. An edit needs that to be the text as it is now, with
  what was already proposed in it. Typing, rejecting a change, or a new file on the disk make it read again.
- A proposal is a list of `text.Block`: whole lines that go, and what comes instead. They lie beside the text, not in it. When the text is
  edited elsewhere they move along (`follow`); one whose own lines are edited is dropped, and a note says so.
- Accept is one `Doc.apply` like any other, so Ctrl+Z works, and the file stays unsaved until Ctrl+S.
- Rows of the editor are lines of the text plus the proposed lines. `State.y_of`, `line_at` and `tall` count them; nobody else has to.
- Up to 25 steps for a question. Then the model is asked once more without tools. A model that can't use tools is asked again without, and
  that is remembered until another model is chosen.
- Ctrl+K sends the chosen lines with the rest of the file to read, and takes the first block of code in the reply. It goes through the same review.
- Proposals that aren't decided are gone when the tab or the window is closed. The tab asks nothing, as no text of the person is lost.
- `diff` needs a grant for calls *from* C (`allow_callbacks`) in `package.blood`, though it has no C in it and nobody calls it that way.

## Terminals
- `app/shells.blood` has the state, `shells_on` in `workers.blood` runs all of them on one thread. It starts PowerShell (`pwsh`, else
  `powershell`, else `cmd`) on Windows and `$SHELL` elsewhere, in the project's folder. When the window ends they are killed with what they started.
- The variables with the key are taken out of what a shell is given. A program in it can't write to the clipboard (OSC 52 is dropped).
- Most keys go to the shell. The window keeps Ctrl+Shift+letter (but C and V), Ctrl+Alt+letter, Ctrl+Tab and Ctrl+backtick.
- Output is read until 8 ms of a frame are used, and the worker waits when six pieces lie unread. So Ctrl+C stops loud programs at once.
- `State.home` is where the keyboard goes back to when a menu closes: the text, the agent's box or a terminal.
- `ui.terminal` needs grants for `http` and `tls` in `package.blood`, for links and pictures. Nothing here calls that, and none of it is in the program.
- The agent has no way to a terminal of the person: its commands run apart from them.

## Git
- `project/git.blood` reads with Blood's `git` package on a thread of its own (`git_on`). Everything is compared with the last commit.
- Only staging, unstaging and committing change something. They run the installed `git` with a list of words, never through a shell; paths
  are taken literally (`--literal-pathspecs`), nothing is asked (`GIT_TERMINAL_PROMPT=0`), and the key isn't among its variables, so hooks don't see it.
- Looks: after opening, saving, changes on the disk, coming back to the window, and own deeds. Besides, while the window is in front, a cheap one every
  two seconds sees what others did to Git (HEAD, index, merge). `.git` itself isn't watched. Its clock is with the worker, so a look that finds nothing paints nothing.
- Marks move with the lines while typing (`Tab.move_marks`), until the worker has compared again. One question for each tab at a time.
- The diff view is the editor: what is gone stands between the lines as rows that can't be edited, like proposals. Proposals go before it.
- Said instead of done: staging a file that isn't saved, and staging one that still has `<<<<<<<` and `>>>>>>>` in it.
- On Windows a file that differs only by its line ends isn't listed, because Git usually turns them there (`autocrlf`) and Blood's reader
  doesn't know it. Who changes only line ends there doesn't see it in the list.
- Not there: push, pull, changing branches, single lines, amending, discarding. The terminal does them.

## Language servers
- `project/lsp.blood` is the protocol without any process: bytes in, bytes and news out. `project/serve.blood` runs the program and starts it
  again, on a thread for each language. `app/serve.blood` has what the window knows, `draw/serve.blood` draws it. Tests put `Stage` in the
  place of `Speak`, or talk to `Fake` directly.
- Only programs on the PATH, never one inside the open folder: `tsc --lsp` (TypeScript 7), else `typescript-language-server`;
  `pyright-langserver`, `basedpyright-langserver`, `pylsp`; `rust-analyzer`. Nothing is downloaded. What is missing is said in the status bar.
- **A server can run code of the folder** (build scripts, plugins). So the first start in a folder is asked for, once. The folders are kept in
  `trusted` beside `last`. "Stop it" takes the word back.
- Texts go out with rising versions, as changes. An answer for an older text is dropped in the client, and once more in `State.is_now`.
- A server that ends by itself is started again after a second, three times at most, and gets the open files again.
- Errors and warnings only, no hints. They move with the text until the server has looked again (`text.stretched`).
- The server may not change files: `workspace/applyEdit` is answered with no. Formatting is one `Doc.apply`, so Ctrl+Z takes it back.
- Pyright can't format, so Python goes through `ruff format` when Ruff is installed.
- Files over 2 MB are not given to servers.
- Not there: renaming, all places where a name is used, hints for parameters, documentation in the list, imports added by completion.

## Screen readers and keys
- `v.describe_label` and `v.describe` belong to the thing closed last. `chosen` and `holds` in the kit do the usual ones. What only a colour, a letter or a
  dot shows has to be said there too. `app/voice_tests.blood` fails for anything that can be pressed and has no name.
- The toolkit has no way to say "text field" for boxes we draw ourselves: the code and the question to the agent are called buttons, with their text.
- Tab goes to the next button everywhere but in text. The arrow keys in menus are ours (`next_choice`).

## Traps
- What came from the reading process is only "there" once the window took its pixels (`Piece.is_there`). Never ask for it again in between: a moving GIF never showed for that reason.
- `--shot` starts no second process: `State.pretend_eyes` answers for made-up files. `text_w()`, not `mid_w()`, is the width of the code. `State.reveal` takes a look away that covers the text.
- **Git for Windows turns arguments that begin with `/` into paths of its own folder**: `git sparse-checkout set /src/` asked for `C:/Program Files/Git/src/`. Such things go over standard input.
- `Decoder.push_bounded` of `std.compress.gzip` takes the whole chunk, also when what comes out reaches the limit. What is left is drawn out with empty chunks; giving the chunk again adds it twice.
- What starts a pretend program in a test with `read` needs `read -r`, or it eats each backslash of the JSON.
- **Windows joins signs when the font has lists for it, Linux doesn't.** Geist Mono joins 66 pairs (`--`, `->`, `!=` ...) into one sign that is one letter wide. A command
  then isn't shown letter for letter, and what follows is left of the caret. So the lists are taken out of our copy: run `tools/mono-font.py` after every new version of
  the font. A test looks at it. After that `tools/thin-font.py fonts/*.ttf`: it takes out the names of the signs and the other shapes that nothing asks for (0.13 MB of 0.49). All characters
  stay, and shape, width and hints of each were compared. The hints of Geist Mono and Instrument Serif are another 0.06 MB; only Windows uses them, so they stay until somebody has looked there.
- `std.path.join`, `parent`, `file_name` and `relative` know only `/`, on Windows too. `project/tree.blood` has ours (`in_dir`, `dir_of`, `title_of`, `rel_of`).
  Tests with files in memory don't show it. Saving was broken on Windows because of it.
- `*` can't be in a file's name on Windows. A test that wants a pattern in a name takes `[a].txt`.
- `xprop` was missing here at first, and setting the scale did nothing without a word: look at the sizes in the picture.
  The pretend screen needs `Xvfb -noreset`, or it forgets the scale before the window opens. Areas side by side have to end on whole pixels at every scale (128 dpi is a good one to try).
- `blood lint` ends with an error for warnings too, and the workflow with it.
- **Every point of a box costs much without a graphics card**: one box as large as the window about 125 ms of processor time in 2560 x 1600, all the text 25. So nothing
  large lies over something large. The ground (`draw/light.blood`) is a picture for the light, and for the rest small stretched pictures on Windows and triangles elsewhere, side by side, and the panels have no colour of their own.
  What is quicker differs without a graphics card: on Windows 61 ms a picture against 88 with triangles, on Linux 97 ms of the processor against 142 with pictures. So a change to the
  ground is timed on both: "Run workflow" with the numbers of earlier runs in "older" times them beside the new one on the same computer (`--speed`).
- On X11 the toolkit can miss a key that comes in while a picture is handed over: another thread reads it from the connection, and the window sleeps on. Four of 6,900
  letters showed only with the next blink of the caret. `main.blood` wakes three times after each picture (8, 30, 120 ms); then none of 9,200 was late. Not seen on Windows.
- Every message paints the window, also one that changes nothing. What has a clock belongs on a worker that speaks up only when there is news.
- The caret stays lit after 20 beats without a key (`State.beats_on`).
- The text has a clipped box of its own beside the line numbers. A cover painted over text would have to repeat the light.
- Keys of the window (`v.key`) aren't heard while the keyboard is in something drawn over it: the form has its own.
- Two things over each other (a question over the form) both hear Escape, unless the lower one's `behind` is drawn with `on = false`.
- Names of types are taken in the whole program, tests and `workers.blood` too. Search all files before choosing one.
- What is painted (`paint_text`, `paint_rect`) after a child was added to the same box is **not drawn**, without a word. Paint first, then add
  the children: `draw_spotted`.
- A server that closes its output counts as ended. A shell script that stands for one mustn't `exec cat > file`.
- A hint has to go by its place too, not only by its words: the words of a button can change under the pointer.
- `with_temp_dir` is in `std.r#test`. A test that runs the real `git` sets its name, address and `GIT_CONFIG_GLOBAL` itself.
- On Linux a letter with Alt alone comes as typed text, on Windows as a key. Keys with a letter need Ctrl; Ctrl+Alt works on both.
  Tests without a window don't show this: they send the key.
- `View.measure_text` *guesses* the width of words it sees for the first time, and draws again once it knows. Who keeps a layout must not keep
  one with guesses in it: `gauge` in `draw/flow.blood`.
- A `Vec` that a closure changes can't be moved out by name afterwards ("already-moved slot"): `std.mem.replace(mut v, [])`.
- `ui.WindowHost` may not be used from another thread. The one call that may, `blood_ui_post_event`, is bound again as `Bell`, as Blood's own
  terminal does it. Without it a worker's news waits until the next key.
- The window for choosing a folder must be opened on our window's own thread. It exists on Windows only.
- Something drawn over the window (`float`) has to be a child of "window": inside a column it is moved by it.
- A focus command for something that isn't drawn yet is lost. The text of a file takes the keyboard when it has been read.
- Check, lint, a release build and the tests all at once made the tests be refused once, without a word why; alone they passed.
- In tests, `Scene.step_with` draws nothing new unless the scene was invalidated.
- On Windows the program has no console: `scarlet --speed > times.txt`, and PowerShell has to be told to wait (`Start-Process -Wait`).
- Windows switches input methods (Hindi, Japanese ...) off until `Window.set_ime_cursor` says where the caret is; the toolkit does
  that for its own fields only. `main.blood` says it after every turn.
- Blood's Linux text has one substitute font, DejaVu Sans, and puts its letters in one by one: Hindi vowel signs stand on the wrong side
  and joined letters come apart. Windows shapes with the system's fonts. For pictures that show other scripts at all: `tools/pictures-font.py`.
- `View.on_key` belongs to the thing declared just before it. For a field in the kit's frame it goes into `field`'s `on_keys`.
- `*_tests.blood` files are not in the program: what a benchmark borrows from tests must be in such a file too.
- `Runner.window_handle` is 0 before the first turn. A wish that needs the window waits until it is not.
- Blood's test interpreter has a step limit. Large random tests need `blood test text --release --seeds N` besides.
- Text broken over several lines always starts at the left, even with a centred font: `centered` in the kit breaks it itself.
- After a change to `deps`: `blood pkg lock`, then look that every commit in `package.lock` is still the pinned one.
- Signs are drawn when a frame first asks for them, so a picture needs a few frames (`main.blood` draws eight).
- A `priv fn Type.name` is seen in its own file only; a `priv fn name` in the whole namespace.
- `tools/setup.sh`, `fonts/` and `licenses/` were not among the uploaded files. They were made again here.
- Ubuntu's `clang` is 18 and `ui` needs 19: `setup.sh` puts a `clang` that is 19 first on the PATH.
- A font that fails to load only prints a line; the picture is still made, with the wrong letters. Read the output.

- The shell of Windows runs one line only, so commands of several are refused there. A test that needs a long command takes a long line.
- On Windows a folder has the name that the disk gives it (`C:\Users\RUNNER~1` becomes the long one). A test compares with `State.root`, not with what it opened.

From 2.0:
- **One line may have several rows** (long lines that go on, folds of a change). Places come from `Tab.spot_of`, `foot_of`, `y_of_row` and `Doc.rows_to`, never from
  `y_of(line) + CODE_ROW` or `column_of`. How many rows a line has may be a guess until `count_on` has counted. Who changes `Tab.hunks`, `marks` or `fate` calls `measure()`.
- Blood 0.0.26 loses memory when one thread makes many small texts and another drops them (`std/rt/slab.blood`, `slab_find_empty`). Lists go from a worker as one text.
- `keep_little` has to come after Blood's first 128 KB and before the second thread. `Runner.font` has to come before the window opens.
- A timer that is due fires after the keys of the same turn. So `.Blink` asks `beat_due`.
- On Windows the toolkit asks for DirectComposition and then paints the whole window twice for each picture. `native/window_windows.c` answers that there is none.
  With `SCARLET_COMPOSED=1` it is as before, for comparing.
- **Who gives the keyboard to something that can't take it gives it to nobody** (`Cmds.focus`, `apply_focus_effect` in Blood). Every panel drawn with `behind` lies over
  the whole window. So `on` drops what would give the keyboard to the text or the terminal while such a panel stays open (`lies_over`), and a file that
  comes late moves no keyboard: its tab has a box for keys from the start. What is pressed before the text is there waits in `Tab.early`.
  A test window gives the keyboard with `Rig.goes`, in the order in which it was asked for.
- `Doc.become(…, .Disk)` is for text that nobody here made. Undo stops before it once and says so, for Ctrl+Z and Ctrl+S would write the other branch's text back.
- In `on`, `tend_queue` and then `tend_notices` come last. Parts of the last block of a reply get new ids with every piece: remember the message and the place.
- `heard_quick` and `heard_shorter` see news before the chat does: a new `News` that ends a question is handled there too. Every `.Say` carries `seen: s.size_known()`.
- `State.back_for()` comes before `open` is changed. A text that `.Thin` deletes stays in `back_to.texts`.
- `said_h` and `paint_said` have to agree in height; the same goes for every `*_h` beside its painter.
- OpenCode sends `{filepath, diff}` besides the change, asks to write the same file after a yes, and then writes it itself as well.
- A size that the program gives its window isn't reported back: post `EV_RESIZE`. `fit_sides()` comes before `settle` in `on.blood`.
- `.blood` files anywhere in the folder are built, in `out/` too.
- **Git that only looks goes through `look_git`**: no protocol, nothing fetched later, no `core.fsmonitor`. Otherwise a foreign repository can name a program that runs as soon as its
  folder is opened. `ask_git` lets a repository's own programs run: it is for what the person asked for.
- What goes to the model by itself asks `Disk.hides` first, also for the place that a link leads to, and again after a change of the rules (`.Judge`).
- A process that is just becoming another program shows an empty `/proc/PID/environ`, so one look for what a command started isn't enough.
- `write_atomic` makes files that everybody on the computer can read. Only the app's folder (700) protects chats and unsaved texts.
- A project with a link in it under `out/` makes `blood test` refuse to load: keep such folders elsewhere.
- `std.sys.Fs.stat` tells about the link itself: follow it with `led_to` first.
- `ui.ListAt.top` is negative when a list is scrolled by a part of a row: `first * ROW - scroll`.
- `on_input`, `describe_range` and `describe_label` go to the box that closed last, and only without one to the open box: write them after the end of theirs.
- `on_input` on a row also takes the wheel from the list around it: `on_input_masked`.
- `v.key` at the window is off behind a backdrop over the whole window: give the focus to the button, or bind it inside of the panel.
- `Found.stamp`, `Rewrite.stamp` and `Mending.stamp` are of the letters, a tab's `known` is of the bytes.
- `tools/drive.sh` sets only the size of the screen. For a window of 900x600: `xdotool ... windowsize` first. And `xdotool type` with a line break sends Linefeed, which Scarlet doesn't take: `key Return`.
- A file's name in a message may hold `\`, but the disk answers with `/`: compare with `as_place`.
- In tests `.Done { end: .Whole }` without words is "No reply came" now: `k.replies(no)`.
- `blocks_input` only works on a box that is `overlay: true`, too. A press takes the keyboard first: what closes on Blur is gone before the click, so use `on_input` with `.Down`.
- `View.field` can't choose its text; `View.text_field` with a `ui.TextField` of our own can (`held_field`, `chosen_words` in the kit).
- A build or a lint beside `blood test` in the same folder makes tests "superseded before execution": run them alone.
- Any layer over `std.sys.Fs` turns off `watch`: give it `SystemFs` around it. The person's own ignore file is reached through such a layer (`project/everywhere.blood`).
- Git overwrites ignored files unless told `--no-overwrite-ignore`. A `Survey` (many files asked about at once) is for one question only and never kept.
- A repository is found with `repository(root)`, never with `git.discover`: on Windows one that leads to another computer would tell that one who is logged in.
- What a line costs must not grow with its length: a file can be one line of 900 KB. Draw and look at what is in sight of it only (`text/moves.blood`, `draw/editor.blood`).
- The toolkit keeps 1024 widths of words and measures 256 new ones for a picture. A text with more different ones is laid out again and again: keep its rows (`draw/flow.blood`).
- Thousands of files change at once when a branch does. Anything that is done "for each changed file and each tab" stops the window.
- What is kept about a chat is read late. Until `back_to.read` nothing of it may be written or thrown away.
- `xdotool` under about 3 ms a letter loses keys while the window is busy (the toolkit holds 256 events). `tools/type-at-once.py` types into files before they are read and looks where it landed. `tools/load.py` needs root for its layer over the project, else it leaves out what writes.
- What the person began and didn't finish lies in the files `waiting` and `begun`, beside the chats of a folder and in the app's own folder. Call `begun_done` or `form_done` when such a thing is finished, or it comes back.
- `rest_queue(true)` marks messages that Retry may wake, `rest_queue()` those that wait for the person.
- In the real window Space comes as a key and not as text, which a test with typed text misses. `tools/drive.sh` ends the program with a signal, so nothing is kept: to close it as a person does, send `WM_DELETE_WINDOW` (`tools/close-window.py`).
- `project/reach.blood` decides whether a path of a project leads to another computer. Ask it before a link of a project is followed or Git is started there; what can't be judged counts as far.
- `Fs.stat` tells about a link itself: use `led_to` first. Files of a project are read with a limit and only when they are ordinary files (`.clangd` can be a pipe).
- Places found in `.lower()` of a text don't fit the text: some letters change their length. Lower only ASCII there.
- A `priv` field seals `X {}` outside its namespace, and `blood test` then refuses hundreds of tests and can still end with 0: read the "refused" count.
- Blood refuses to build with a link anywhere in the folder, also in `out/`. `blood lint` ends with 1 on warnings, too.
- `Eye.answer` and `act_far` take `gone` (the window is closed); tests use `act`, the program `act_near`. Commits go through `run_git_long`, which has no terminal.
- After changing any words on the screen run `python3 tools/words.py`, otherwise a test fails. The functions of the kit look words up unless the last parameter is `AS_IS`; a direct
  `v.describe` or `v.paint_text` in `draw/` is painted as it is. A sentence with somebody else's name in it needs `look.about`, `filled`, `said_with`, `said_of`, or the field `theirs`
  (`Note`, `Plea`); in a `Command` it is `part`. An error that is all ours must begin like one in `OURS` (`project/words.blood`), or it counts as another program's and stays English.
- No language is shipped yet. With the first one `words` has to be added to the `Copy-Item` line in `.github/workflows/windows.yml`.
- Linux shows Chinese, Japanese and Hindi in the interface as boxes when its font "DejaVu Sans" has none: Blood takes one font for all that is missing.
- Words on the screen take about twenty times the room of their text. In `draw/flow.blood` only what is in sight has them; the rest keeps its height, and the height of a whole message is
  added up once (`Flows.sum`). Whatever changes a height without a new part belongs into `folds_of`, or the old sum stays.
- On Linux memory that was given free stays with the program until `malloc_trim`; `give_back` does it every 20 seconds while something new is shown. Each thread had a store of its own:
  now two for all (`mallopt`, before the second thread starts).
- A tab whose file is gone counts as unsaved, so "Save all" writes it again. That is meant, except after a yes to deleting it.
- A push goes to `target`, a pull comes from `away`; they may be different servers. `--set-upstream` only when nothing is set.
- `Tab.before` holds the old encoding until `.Saved` comes. The disk is read with `Tab.reads()`, not with `wish`.
- While `serve.mending` is set (a new name is being written), leaving the folder or the program waits.
- Every question to a language server that a list waits for needs an answer, also when it is dropped (`.Nothing`). Offers and cards get none, or the window wakes at every key.
- The title of a commit has a number of its own (`titled`), so it and the chat don't stop each other.
- After something was taken from the picker: `s.go_home(mut c)`, or the keyboard is nowhere.
- `tools/key-check.sh` presses at fixed places: who moves the Git panel changes them.
- A tab is there before its file is read. What is typed, cut, pasted or undone until then waits in the tab (`keep_early`) and is done by `do_early`. Who fills a tab in another way
  (a change of the agent or of a guest, `/rewind`) calls `fill_first` and then `do_early`, or those keys are lost. Closing and quitting ask `waits_early` first.
- A held Ctrl+Z comes as `.UndoOn` and not as `.Undo`: it never goes past the stop that stands before a change from the disk.
- An answer that comes late (`Msg.comes_late`: a file that was read, a place from the language server) must not take the keyboard from where somebody writes: ask `is_elsewhere`.
- `/compact` only shows a summary that is there already; `.Anew` writes it again. Both are tasks of their own for the limit.
- What `run_slash` does can call `on` again, and that tends the queue: make the queue rest before, not after.

- **A Mac.** A call of something that only macOS has (`MacWindow`, `MacSystem`, `MacKeys`) has to stand directly behind `std.os.target() is .MacOs`, in the same function, and with that first in
  an `&&`. Blood leaves it out elsewhere only then. Behind a function such as `is_mac()` it refuses the program on Linux and Windows, and `blood check` doesn't say so: only `blood build` and `blood test` do.
- The toolkit's `cmd` is ⌘ on a Mac and Ctrl elsewhere, and its `ctrl` is ⌃. `v.key` with `cmd` needs nothing more; what reads events itself (`v.on_input`) passes them through `from_mac` first.
- On a Mac `set_ui_scale` leaves the window as large as it is; on Windows and Linux it grows with it (`zoom_window`).
- After a full screen the strip has to be laid out again when the system is done: `native/mac.m` sends a tick for it.
- Two tests run on Linux only, for `notify-send` and `secret-tool` are programs of Linux, and two on a Mac only: the Finder's marks, and capitals in a folder's name. What a test
  reads in `/proc` elsewhere it asks `ps` there.
- When another window of Scarlet was ended, macOS once left the keys with nobody although ours lay in front, until somebody clicked (1 of 3 runs; not repeated at will).
- `sha256sum` of macOS knows no `--status`, its `/tmp` is a link to `/private/tmp`, its bash is 3.2, there is no `timeout`, `setsid` or `/proc`, and `ls` sorts names in another order.

## Not tested
- **Pictures, Markdown and bytes**: photos from a real phone (only the eight directions made here), a real screen reader.
- Speech with a real microphone and a real Windows computer of a person: what the system asks for, and whether a virus scanner dislikes the small unsigned program that is fetched. Here sound files played through a pretend microphone, in the real window on Linux.
- On Windows: saving over a file that another program holds.
- Windows on a PC of a person, with a graphics card. By hand there: typing Hindi with the system's keyboard, colour emoji (नमस्ते was seen joined, 👋 in one colour),
  the scaling of a second screen, `--speed`.
- A real screen reader. Only what it would be given was read.
- A change of the scale while the program runs: the toolkit reads it once on Linux.
- **Any real AI service on the internet**: small models at home were asked for real (Qwen3.5 4B and 9B, Granite 4.2 8B behind llama.cpp). All others only as `tools/fake-ai.py`, on Windows too, there through its own `curl.exe`. Its answers are written from the services'
  documents; OpenAI's couldn't be reached from here. Where the reading is wrong, both are wrong.
- Whether a real model starts helpers at the right moments, how good its plans are, how many real bugs the checker finds.
- Claude Code with a real login. Codex, Gemini CLI, Copilot, OpenCode, Cursor CLI and goose were never started.
- A real keyring on Linux: a script played `secret-tool`.
- On a Mac: a sharp screen (GitHub's has none; `--shot` at double size was looked at there, and letters and signs are sharp), a second screen, a spoken word through a real microphone (it has one that
  hears nothing), macOS's question for the person's own folders (GitHub's may read everything), a real screen reader (VoiceOver), a Mac with Intel, and Gatekeeper's question after a download.
- curl before 8.2 with a long chat.
- Terminals and Git on Windows: ending what a shell started, line ends, no black window flashing up. The question before
  pasting several lines into a terminal was not looked at.
- `git-lfs`, and a lock that another Git left behind, can hold a commit or a switch for up to ten minutes.
- Two windows on the same folder share the file of waiting messages: one message might show in both.
- Language servers on Windows: npm's `.cmd` files go through `cmd.exe` there, without a window; that path was only read, never run.
- Real language servers in very large projects: in the kernel only a made-up one that knows thousands of names was asked.
- Text composition was tested with made-up events only, not with a real input method.
