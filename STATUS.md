# Status

## Versions
Blood 0.0.26 (5e39bf1d) · Clang 19.1.1 · wgpu-native v29.0.1.1 · Ubuntu 24.04 x86-64 · Geist from Bloodify, Geist Mono v1.9.2

## Done
| Prompt | State | Proof |
|---|---|---|
| 1. Check the starter | done on Linux | check, lint, 1 test; `--shot` and a real window under Xvfb, clicked and typed into |
| 2. Windows | written, **never run**: needs the GitHub repository | `.github/workflows/windows.yml`; the Windows code generates from Linux; fonts are found beside the program (picture identical to the pixel from another folder) |
| 3. Look and frame | done on Linux | 7 tests: hiding, pulling, limits at random sizes, tooltips, typing, all 28 signs; pictures at 900x600, 1280x800 and 1920x1080 looked at; real window driven: tooltip, Ctrl+Alt+B, pulling an edge |
| 4. Text engine | done | 16 tests; the random ones ran on 68 seeds; one edit in a 100,000-line file takes 0.004 ms (limit 1 ms) |
| 5. Editor | done on Linux | 15 more tests: every key, press and pull goes through the window; colours after random edits equal those of a fresh reading; real window driven: typing, copy, paste, pulling a choice, wheel, find; pictures of a choice, of hits, and of Hindi, Tamil, Japanese and emoji looked at |
| 6. Folders, tabs, saving | done on Linux | 25 more tests with files in memory, from the keys to the disk and back: a full disk, a held file, a file deleted while open, changed on the disk before and after typing, closing and leaving; real window on a real folder driven: open, type, save, changes from outside, closing with unsaved text, coming back at the next start |
| 7. Picker: files, commands, search | done on Linux | 9 more tests, one of them with late answers in random order: old results never replace new ones; on a real project of 10,000 files (68 MB) a whole search takes 67 ms on its worker, a letter typed costs the window 0.15 ms and a batch of results 0.07 ms; real window driven there with keys only |
| 8. Chat | done on Linux | 22 more tests: 13 of the service, six of them through the real curl against `tools/fake-ai.py`, and 9 from the keys to the question and the kept talk; `tools/key-check.sh`: the key is in no command line, not in what curl is given, not in output, app folder or project; real window driven: sending, Shift+Enter, `@`, Stop, Retry, models, nobody there, wrong key, typing and saving in the editor while a reply streams in |
| 9. AI edits with review | done on Linux | 19 more tests: every refusal, on the pure function and through the whole app; mixed choices in random order against the text made by hand; undo; 25 steps; Stop; Ctrl+K. After every one of them the files on the (pretend) disk are looked at. Real window driven against `tools/fake-ai.py`: three proposals in two files, one accepted, one rejected, saved, undone; checksums of the project's files were the same until Ctrl+S; a model that never stops asking, one without tools |

With prompt 9 this is version 1, but for Windows.

## Next
10 terminal and Git · 11 language servers · 12 release. The full prompts are in `docs/build-prompts.md`.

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

Prompt 3 added 0.73 MB, more than the 0.5 MB that must be told: `ui.app` and `svg` with what they pull in.
Prompt 6 added 0.73 MB too: `watch`, `ui.desktop` and the threads.
Prompt 8 added 0.92 MB: `md`, which knows all of Markdown, and the chat itself.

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

## The picker
- `app/pick.blood` has the list of commands and the table of keys (`key_of`), which tooltips and menus read too.
- `project/seek.blood` looks through files on a worker of its own. Every question has a number; `State.heard_answer` drops what belongs to an
  older one. A newer question makes the worker give up between two files. Text that isn't saved is sent along and searched as it is.
- Search stops at 2,000 places, skips files over 4 MB and doesn't follow links.

## The agent
- Set up from outside: `SCARLET_AI_URL` (without it a local Ollama, `http://localhost:11434/v1`), `SCARLET_AI_MODEL` (without it the first
  one that the service names), `SCARLET_AI_KEY`. The window's state knows only *that* there is a key; the key is with the worker that asks.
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

## Changes the agent proposes
- Four tools (`TOOLS` in `agent/steps.blood`): `list_files`, `read_file`, `search`, `propose_edit`. The first three are done on the agent's
  worker (`agent/looks.blood`), which can only read. `propose_edit` is done by the window's state (`State.propose`), which only puts a
  proposal beside the text. No tool writes a file or starts a program.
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
- Not there yet: proposing new files, deleting or renaming them. The model is told to say so in words.
- `diff` needs a grant for calls *from* C (`allow_callbacks`) in `package.blood`, though it has no C in it and nobody calls it that way.

## Traps
- On Linux a letter with Alt alone comes as typed text, on Windows as a key. Keys with a letter need Ctrl; Ctrl+Alt works on both.
  Tests without a window don't show this: they send the key.
- `View.measure_text` *guesses* the width of words it sees for the first time, and draws again once it knows. Who keeps a layout must not keep
  one with guesses in it: `gauge` in `draw/flow.blood`.
- A `Vec` that a closure changes can't be moved out by name afterwards ("already-moved slot"): `std.mem.replace(mut v, [])`.
- `ui.WindowHost` may not be used from another thread. The one call that may, `blood_ui_post_event`, is bound again as `Bell`, as Blood's own
  terminal does it. Without it a worker's news waits until the next key.
- The folder window (`ui.desktop.open_files`) must be opened on the window's thread, and only exists on Windows and the Mac.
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

## Not tested
- The window for choosing a folder: it doesn't exist here. On Windows also: watching, saving over a file that another program holds.
- Windows. Nothing has run there yet. By hand there: typing Hindi with the system's keyboard, joined letters as in नमस्ते, colour emoji,
  the scaling of a second screen, `--speed`.
- Ollama and any real service: only the fake one was asked. On Windows also: `curl.exe` that comes with it.
- Text composition was tested with made-up events only, not with a real input method.
