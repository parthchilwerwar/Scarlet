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

| Extra 4. Comparison with VS Code | done on Linux | `docs/compare-vscode.md`, seven rounds with `tools/compare.py` |
| 12. Release | begun; the rest needs a PC with Windows | Key: a box that hides it, one key for each address, the Credential Manager (`native/keys_windows.c`; a test writes, changes, reads and forgets one on Windows). Names and states for screen readers: a test goes over 24 screens. Menus with the arrow keys; every command by name. 100, 150 and 200 percent looked at in the real window. First start without folder and key looked at. Icon: an S of flowing blood on black, as the person asked, in nine sizes (`tools/icon.js`; seen in the taskbar of Windows). README. 185 tests |

With prompt 9 this is version 1, but for Windows.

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

## Next
The zip on the person's own PC. Then the rest of 12: two screens, measurements on a Windows PC, VS Code on the same one, the post.
The full prompts are in `docs/build-prompts.md`.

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

Prompt 3 added 0.73 MB, more than the 0.5 MB that must be told: `ui.app` and `svg` with what they pull in.
Prompt 6 added 0.73 MB too: `watch`, `ui.desktop` and the threads.
Prompt 8 added 0.92 MB: `md`, which knows all of Markdown, and the chat itself.
Prompt 10 added 2.19 MB: 1.59 MB for the terminals (`ui.terminal`, `pty`), 0.60 MB for Git (`git`). 2.9 MB are left below the 10 MB.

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
- "Set the key" (`app/keys.blood`) holds what is typed until Enter, shows dots, and gives it to that worker. `agent/vault.blood` puts it into the
  system's store, one for each address. Without a store (Linux) it counts until the window closes. The key from the environment counts more.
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

## Agents of the person
- `agent/crew.blood` has what one is (`Persona`: name, instructions, model), `app/crew.blood` the list and the form, `draw/crew.blood` draws them.
- One file for each in `agents/` beside `last`, never in the project: a folder from somebody else can't bring an agent along.
- The instructions go behind our own rules, which say that nothing after them lifts one. What really holds is that the tools are the same:
  `Refusal` and Accept don't know who asks.
- Without a model of its own an agent takes the one chosen in the panel. A talk remembers who answered (`Talk.who`).
- At most 20,000 characters of instructions.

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

## Terminals
- `app/shells.blood` has the state, `shells_on` in `workers.blood` runs all of them on one thread. It starts PowerShell (`pwsh`, else
  `powershell`, else `cmd`) on Windows and `$SHELL` elsewhere, in the project's folder. When the window ends they are killed with what they started.
- The variables with the key are taken out of what a shell is given. A program in it can't write to the clipboard (OSC 52 is dropped).
- Most keys go to the shell. The window keeps Ctrl+Shift+letter (but C and V), Ctrl+Alt+letter, Ctrl+Tab and Ctrl+backtick.
- Output is read until 8 ms of a frame are used, and the worker waits when six pieces lie unread. So Ctrl+C stops loud programs at once.
- `State.home` is where the keyboard goes back to when a menu closes: the text, the agent's box or a terminal.
- `ui.terminal` needs grants for `http` and `tls` in `package.blood`, for links and pictures. Nothing here calls that, and none of it is in the program.
- The agent has no way to a terminal or to Git: neither is among its tools.

## Git
- `project/git.blood` reads with Blood's `git` package on a thread of its own (`git_on`). Everything is compared with the last commit.
- Only staging, unstaging and committing change something. They run the installed `git` with a list of words, never through a shell; paths
  are taken literally (`--literal-pathspecs`), nothing is asked (`GIT_TERMINAL_PROMPT=0`), and the key isn't among its variables, so hooks don't see it.
- Looks: after opening, saving, changes on the disk, coming back to the window, and own deeds. Besides, a cheap one every two seconds sees
  what others did to Git (HEAD, index, merge). `.git` itself isn't watched.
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
- **Windows joins signs when the font has lists for it, Linux doesn't.** Geist Mono joins 66 pairs (`--`, `->`, `!=` ...) into one sign that is one letter wide. A command
  then isn't shown letter for letter, and what follows is left of the caret. So the lists are taken out of our copy: run `tools/mono-font.py` after every new version of
  the font. A test looks at it.
- `std.path.join`, `parent`, `file_name` and `relative` know only `/`, on Windows too. `project/tree.blood` has ours (`in_dir`, `dir_of`, `title_of`, `rel_of`).
  Tests with files in memory don't show it. Saving was broken on Windows because of it.
- `*` can't be in a file's name on Windows. A test that wants a pattern in a name takes `[a].txt`.
- `xprop` was missing here at first, and setting the scale did nothing without a word: look at the sizes in the picture.
- `blood lint` ends with an error for warnings too, and the workflow with it.
- A box with a gradient can have two colours only, so the light is three boxes. What is painted has one.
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

## Not tested
- On Windows: saving over a file that another program holds.
- Windows on a PC of a person, with a graphics card. By hand there: typing Hindi with the system's keyboard, colour emoji (नमस्ते was seen joined, 👋 in one colour),
  the scaling of a second screen, `--speed`.
- A real screen reader. Only what it would be given was read.
- A change of the scale while the program runs: the toolkit reads it once on Linux.
- Ollama and any real service: only the fake one was asked, on Windows too, there through its own `curl.exe`. HTTPS from Scarlet on Windows.
- Terminals and Git on Windows: ending what a shell started, line ends, no black window flashing up. The question before
  pasting several lines into a terminal was not looked at.
- Git in very large repositories: a look at one with 100,000 files was not timed. It runs beside the window, so it can only be late.
- Language servers on Windows: npm's `.cmd` files go through `cmd.exe` there, without a window; that path was only read, never run.
- Language servers in large projects, and with `node_modules` in them.
- Text composition was tested with made-up events only, not with a real input method.
