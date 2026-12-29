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

## Next
6 files · 7 palette and search · 8 chat · 9 AI edits ·
10 terminal and Git · 11 language servers · 12 release. The full prompts are in `docs/build-prompts.md`.

## Release size
| After prompt | Program | Fonts |
|---|---|---|
| 1 | 1.45 MB | 0.42 MB |
| 3 | 2.18 MB | 0.42 MB |
| 5 | 2.32 MB | 0.42 MB |

Prompt 3 added 0.73 MB, more than the 0.5 MB that must be told: `ui.app` and `svg` with what they pull in.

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

## Traps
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
- Windows. Nothing has run there yet. By hand there: typing Hindi with the system's keyboard, joined letters as in नमस्ते, colour emoji,
  the scaling of a second screen, `--speed`.
- Text composition was tested with made-up events only, not with a real input method.
