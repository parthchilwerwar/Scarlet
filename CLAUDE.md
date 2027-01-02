# Scarlet

A small native code editor for Windows with an AI side panel, written in Blood. "Scarlet" is a working name.
Architecture follows ideas from Zed and VS Code. The look follows Bloodify.

## Start of every session
1. Run `bash tools/setup.sh` and the `export PATH` line it prints.
2. Read `~/refs/blood/skills/blood/SKILL.md`. Blood is weeks old: your training does not know it. Never guess an API.
   Look it up with `blood guide <topic>`, `blood map --sig <name>`, `blood show <name>`, or in `~/refs/blood`.
3. Read `STATUS.md` if it exists. It says what is done, what is next and what was learned.
4. Skills for this project are in `.claude/skills`: `scarlet-feature` before writing code, `scarlet-window` to see and press it, `scarlet-bug-hunt` to
   look for what tests miss.

## End of every session
- `blood check`, `blood lint` and `blood test` pass.
- `./scarlet --shot shot.png` was run and you looked at the picture. For changed keys or clicks, also run the real
  window under `Xvfb` and drive it with `xdotool`.
- `STATUS.md` is up to date: done, next, traps, release size. Commit.
- The author of every commit is `parthchilwerwar <80417759+parthchilwerwar@users.noreply.github.com>` (`git commit --author`), without a co-author line.
- Report what you did not test. Windows is never "working" until it ran on Windows, and a Mac not until it ran on a Mac.

## Fixed decisions
- Blood is pinned to 0.0.26. Do not upgrade unless asked; releases break code.
- Dependencies: Blood's own packages only (`ui`, `ui.app`, `syntax`, `diff`, `fuzzy`, `git`, `watch`, `pty`,
  `ui.terminal`, `jsonrpc`, `md`, `image`, `svg`, `bind`). Ask before anything else.
- Speech: Scarlet may fetch TinyASR's files and our own small program `voice/`, which listens (allowed by the person for this one thing). Both are no part of
  the app and are only fetched when the person asks for it; the app stays under 10 MB without them.
- Target: a release program under 10 MB with its fonts. Say so when a change adds more than 500 KB.
- No extension marketplace, collaboration or debugger.
- Version 1.5 is a code editor and an agent in the style of Claude Code in one: a settings page, services in their own formats, commands
  with permission, helpers that the agent makes for itself, and guests such as Claude Code itself.
- Version 2.0 is an early beta. It adds what fills the model's room in the open (`/context`, `/compact`), which tools may be used, the way back (`/rewind`), a card
  of what really happened, commands of the person's own, and the basics that every editor has. It may not become slower or larger than 10 MB for it.
- What the person chose once stands in `Prefs` (`app/prefs.blood`). A tool can be asked about or switched off; "always" exists for tools that only look and for
  a command in exactly these words.
- One agent writes. Helpers only look, plan and check, for several writers at once were slower and dearer in every good test we found.

## Layers. A layer may only use the ones above it
| Folder | Holds | Rule |
|---|---|---|
| `text/` | buffer, edits, undo, cursors, positions | pure: no files, no window |
| `project/` | open folder, file tree, open files, saving, search | files only through `std.sys.Fs`, so tests use `MemFs` |
| `agent/` | chat, context, proposed edits | network only through one service, so tests use a fake |
| `sight/` | readers for files that aren't text: pictures, PDF, tables | pure, and run in a process of their own (`scarlet --sight`), so that a broken or hostile file never stops the window |
| `app/` | `State`, `Msg`, `on` | `on` changes state and sends work out; it never waits |
| `draw/` | `kit.blood` and one file per screen part | reads state, changes nothing |

- The window thread never waits for a file, a process or the network. Slow work runs on worker threads that talk through
  channels, as in `~/refs/bloodify/app/bloodify/main.blood` and `workers.blood`. Each request has a number, so late answers
  for something closed are dropped.
- Every edit, from typing, undo or the AI, goes through one function: apply(revision, ranges, new text).
- Positions are byte offsets on UTF-8 character boundaries. Convert to columns only when drawing, and to UTF-16 only for
  language servers.
- Draw only the lines that are visible.

## Look
Read `~/refs/bloodify/app/bloodify/draw/kit.blood`, `sidebar.blood`, `over.blood` and `docs/*.jpg` before drawing.

| Name | Value | Use |
|---|---|---|
| BACK | 0a0708 | editor |
| SIDE | 070505 | side panels, status bar |
| RAISED | 171213 | cards, menus, messages |
| TEXT / DIM / FAINT / NUMBERS | f6f0f0 / b5aaac / 8b7f81 / 9a8d8f | text, secondary, least important, line numbers |
| BLOOD / BRIGHT | e0122f / ff3550 | what is chosen or active; the main button. Nothing else |
| Light | 5e0716, dying away into BACK | behind the whole editor column, from the tabs down to 620 pt. Side panels, cards and status bar stay flat |

- The table is the look "Blood", and the values in the code are always those. Another look (`app/hues.blood`) turns them to its own colour, each exactly as
  bright as before. So colours in `draw/` are painted with `look.ink(...)` and `look.type_of(...)`, never with `ui.Color.from_rgb`. A new one stands in
  `TINTED` or, when it has a meaning that may not turn (added, removed, warning, delete), in `KEEPS`. A test finds one that stands in neither.
- Code must stay easy to read on the light: every code colour and the line numbers have a contrast of 4.5 or more where it is
  brightest, also in added and removed lines, in every look and in every pair of colours that a person can choose. A test in `app/colours_tests.blood` counts it out. The light is in `draw/light.blood` only.
- Type: Instrument Serif for titles (`title` in the kit), Geist for the interface, Geist Mono for code. Titles are small and quiet: 17 pt in
  the panels, 20 in questions and forms, 28 at most. Never for text to read or press; interface 12 to 14 pt, code 14 pt on 22 pt rows.
- Radius 8 for rows and tabs, 10 for cards, capsules for buttons. Hover is thin white, never a border.
- The colour of the look means "active", in Blood that is red, so errors need an icon and words too. What deletes something is red in every look (`GRAVE`). Added lines are green, removed lines are red with a minus.
- Icons: Bloodify uses Apple's symbols (`system_symbol`). Off the Mac those turn into rough characters: a folder is a
  square, search is a question mark. Draw our own from SVG with the `svg` package and upload them with
  `Window.upload_image`.

## Safety
- The AI may read the open project only. It never writes a file or runs a command without the person pressing Accept.
- A command is shown letter for letter before it runs. "Always" means exactly these words in exactly this project, is kept in the app's own
  folder, and is never read from a project. A command gets no API key, has a time limit, and ends with all that it started.
- The same goes for agents that the person made, and for helpers that the agent makes. Name, instructions and model are all they have of
  their own: same limits, same Accept. Their instructions come after our rules and can't lift one. Helpers have tools that look, and no others.
- What a project says about itself (`AGENTS.md`, `CLAUDE.md`, skills, `.claude/agents`) is read only from a folder that the person trusts. It comes
  after our rules, can't lift one, and can't set an address, a key, a model's price or an allowed command.
- A guest such as Claude Code is the person's own installed program with its own login. It follows its own rules, and the panel says so.
  "Nothing changes before Accept" is promised for Scarlet's own agent only.
- A file that isn't text is only looked at. Scarlet starts none, and hands one to another program only when the person asks for it and its ending stands in
  `sight.may_open`; what can run never stands there.
- `.env`, key files and anything ignored by Git are never sent unless the person attaches them.
- API keys are never put in a command line, a log, the project folder or a commit.
- Blood's own TLS is unaudited. HTTPS goes through the system's `curl`, with the key passed on its standard input.
- What is spoken never leaves the computer. The microphone is on only while the window shows it, no sound is written to a file, and what was understood waits in
  the message box until the person sends it. Files for it come over HTTPS from a fixed revision, and one with another SHA-256 than ours is thrown away.
- Save by writing a new file and swapping it in (`std.sys.Fs.write_atomic`). If the file changed on disk, ask first.

## Licences
- Scarlet itself is MIT (`LICENSE`), copyright parthchilwerwar.
- Bloodify is MIT; Geist and Instrument Serif are under the Open Font License. Keep `licenses/` and ship it with the app.
- The Zed crates we look at are GPL-3.0. Learn from how they are organised. Do not copy or translate their code.

## The Mac
- In the code every key has the name that it has on Windows and Linux. Which one it is on a Mac (⌘ where Ctrl stands elsewhere, ⌃ for the terminal), and
  how it is written there, is decided in `app/mac.blood` and nowhere else. Tests do the same by `s.mac = true`.
- What calls macOS stands in `mac.blood` and `native/*.m`, without packages from outside. Each such call stands directly behind `std.os.target() is .MacOs`.
- Names of files go by one way to write a letter with its marks (`text/one_way.blood`), for a Mac takes both ways for the same file.
- `.github/workflows/macos.yml` is the only Mac there is: it runs all tests and `tools/try-mac.sh`. Nobody is told to switch off Gatekeeper.

## Already proven here
- `main.blood` draws coloured code with `View.paint_text`, and takes keys with `View.on_input` on a `button_box`.
- In tests, typed text is `.Commit { text }`, not `.Key`.
- `Vec.insert` can fail: handle it with `?` or `??`.
- wgpu-native must be in `/usr/local`; other folders are refused.
- Known gaps in the starter: made-up files, no scrolling, no selection, a click always goes to column 0.
