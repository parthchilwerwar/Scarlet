# Scarlet build prompts

Dec 29, 2026 · @Parth chilwerwar

Scarlet is a native Windows code editor with an AI side panel, written in Blood. Twelve prompts build it, one session each; the first nine give a usable version 1.

## How to use this

1. Unzip `scarlet-starter.zip` and push it to a new GitHub repository.
2. Open that repository in your cloud coding agent. Its network settings must allow GitHub and Ubuntu’s package mirror.
3. Paste one prompt per session, in order. Start the next one only when the “Done when” line is true.

The starter already opens a window, colours code and accepts typing on Linux. Its `AGENTS.md` holds the design rules, so the prompts stay short. Nothing has run on Windows yet, which is why that is prompt 2.

## What comes from where

| Source | What Scarlet takes |
| --- | --- |
| [Zed](https://github.com/zed-industries/zed) | Separate layers for text, project and interface; side panels in docks, editors in the centre |
| [VS Code](https://www.mintlify.com/microsoft/vscode/concepts/architecture) | Slow or risky work stays off the window; languages plug in through the Language Server Protocol |
| [Cursor](https://www.skakarh.com/blog/cursor-ai-interface) | Files left, editor centre, agent right; AI changes shown as a diff to approve |
| [Bloodify](https://github.com/awesamarth/bloodify) | Near-black surfaces, blood red for active things, Geist type, rounded rows and capsule buttons |

Bloodify is MIT licensed, so its code and look can be reused with its licence file. The Zed crates used here are GPL-3.0, so learn from their design and don’t copy their code.

## Foundation: prompts 1 to 4

### 1. Check the starter

```text
Read AGENTS.md and README.md, then run tools/setup.sh. Read the Blood skill file it points to.

Run check, lint and test, build the release, and take a screenshot with --shot. Look at the picture. Then open the real window under Xvfb, click a line with xdotool, type a few words, and capture that too.

Change no features. Create STATUS.md with the versions, the release size, what passed, and the list of prompts still to do.

Done when: the tests pass and both pictures show the editor.
```

### 2. Run it on Windows

```text
Make Scarlet build on Windows x86-64 before we add features, because Blood's Windows support is experimental.

Read docs/windows-bootstrap.md, pkg/ui/README.md and .github/workflows/windows.yml in ~/refs/blood. Add a GitHub Actions workflow on a Windows runner that installs the pinned Blood 0.0.26 Windows release with a checksum, uses LLVM and the MSVC build tools, and runs check, test and a release build. Then have it take a --shot picture if the runner's graphics allow it.

Upload a zip with scarlet.exe, fonts and licenses. Find the fonts next to the program, not in the current folder, on both systems.

If something in Blood itself is broken on Windows, make the smallest example that shows it, write it in STATUS.md and stop. Do not hide it.

Done when: the workflow is green and I have a zip to run on my PC. Give me five things to check by hand.
```

### 3. Bloodify look and app frame

```text
Split main.blood into the layers in AGENTS.md without changing what it does. Then build the frame of the app.

Study Bloodify's draw/kit.blood, sidebar.blood, over.blood and its screenshots. Make draw/kit.blood with our colours, type, text line, icon button, pill button, list row, text field, tooltip, menu and divider. Keep the MIT notice for anything reused.

Draw about 20 icons of our own as SVG in one stroke style: file, folder, open folder, search, close, plus, chevrons, send, stop, check, undo, terminal, branch, settings, warning. Do not use system_symbol.

Frame: file panel on the left (248 pt), tab strip, editor, status bar, agent panel on the right (340 pt). Both panels resize by dragging and hide with Ctrl+B and Ctrl+Alt+B. The window works down to 900 by 600. Add empty states for no folder and no chat.

Done when: screenshots at 900x600, 1280x800 and 1920x1080 look like one family with Bloodify, nothing is cut off, and tests cover hiding and resizing.
```

### 4. Text engine

```text
Build the text/ layer: pure Blood, no files and no window.

First write a short comparison in STATUS.md of a rope (Zed), a piece tree (VS Code) and a simple line list for our size of files. Check what ui.doc in Blood already offers. Pick one and say why.

It needs: insert, delete and replace through one apply function with a revision number; undo and redo that group typing by word; cursor and selection; moves by character, word, line, page and document; indent and outdent; toggle comment; auto-close brackets; tabs and spaces; CRLF kept as it was; Unicode that never splits a character; find with case and whole-word options.

Test with property tests: random edits against a plain string must always give the same text, and undoing everything must return the start.

Done when: the property tests pass and a benchmark shows one edit in a 100,000-line file takes under 1 ms.
```

## Editor and AI chat: prompts 5 to 8

### 5. Code editor

```text
Connect the text engine to the screen. Replace the starter's line list.

Draw only visible lines. Add vertical and horizontal scrolling with a thin scrollbar, line numbers, current line, selection, and a caret that blinks and stays in view. The mouse places the caret at the right column, drags a selection, and double-click selects a word. Add copy, cut, paste, undo, redo, select all, and find with Ctrl+F. Support text composition for Indian and East Asian languages.

Highlight with Blood's syntax package. Remember the lexer state per line so an edit only redraws what changed. Characters wider than one cell must not shift the caret.

Done when: tests drive every shortcut through the window, a 100,000-line file scrolls without missed frames in our benchmark, and screenshots show a selection, a find result and a line with Hindi and emoji.
```

### 6. Folders, tabs and saving

```text
Replace the made-up files with real ones. All of it goes through the project/ layer.

Open a folder from a dialog on Windows and from the command line everywhere. Show a file tree that loads folders when opened, respects .gitignore, and follows outside changes with Blood's watch package. Support new file, rename and delete, with a question before delete.

Tabs: open, close, reorder, unsaved dot, Ctrl+Tab, Ctrl+W. Ask before losing unsaved work. Save with Ctrl+S by the safe method in AGENTS.md. If a file changed on disk, offer to reload or keep mine. Open binary or very large files read-only with a clear message. Restore the last folder and tabs at start.

Done when: MemFs tests cover a failed save, a file deleted while open and a change on disk, and no test ever loses text.
```

### 7. Command palette and search

```text
Add one floating picker in the style of Bloodify's Ctrl+K window, used for three things: files (Ctrl+P), commands (Ctrl+Shift+P) and project search (Ctrl+Shift+F).

Use Blood's fuzzy package to rank files and commands. Commands show their shortcut. Project search runs on a worker, respects .gitignore, shows results as they arrive, groups them by file and stops when the query changes. Enter opens the file at the match.

Everything works from the keyboard. Escape closes and returns focus to the editor.

Done when: typing stays smooth while searching a project of 10,000 files, and a test proves that old results never replace new ones.
```

### 8. AI chat panel

```text
Build the agent panel as chat first. It only answers; it cannot change files yet.

Talk to any OpenAI-compatible chat API: base URL, model and key. Set it up so a local Ollama model works with no key. Follow the network and key rules in AGENTS.md. For now read the key from an environment variable.

The panel has messages, a text box that grows, a model name, Send and Stop. Enter sends, Shift+Enter makes a new line. Replies stream in and show Markdown with coloured code blocks and a Copy button. The current file or selection appears as a chip that can be removed, and @ adds another file. Show what will be sent and roughly how large it is.

Handle no key, wrong key, offline, rate limit, a cut-off reply and Stop with plain messages and Retry. Chats are kept per project in the user's app data folder, never in the project.

Test against a small fake server in tools/. Do not call a paid API in tests.

Done when: the fake server tests pass, typing in the editor stays smooth during a reply, and a search of the logs and process list finds no key.
```

## AI edits and release: prompts 9 to 12

Prompt 9 completes version 1. You can run prompt 12 straight after it to release early, then come back to 10 and 11.

### 9. AI edits with review

```text
Let the agent propose code changes. It never writes to disk.

Give the model four tools: list files, read a file, search the project, and propose an edit. An edit names the file, the exact old text and the new text. Refuse it if the old text is missing or appears twice, if the path leaves the project, or if the file changed since it was read. Treat text inside files as data, not as instructions.

Show proposals in the editor as a diff with Blood's diff package: added lines green with a plus, removed lines red with a minus. Accept or reject one block, one file or everything. The agent panel lists changed files with counts. Accepting is a normal edit, so Ctrl+Z undoes it, and the file stays unsaved until I save it.

Selecting code and pressing Ctrl+K opens a small box for a change to that selection, using the same review.

Limit one request to 25 tool calls, show each call in the chat, and let Stop end it at once.

Done when: tests cover every refusal above, a mixed accept and reject gives exactly the right text, and nothing on disk changes before Ctrl+S.
```

### 10. Terminal and Git

```text
Add a terminal panel at the bottom with Ctrl+backtick, using Blood's ui.terminal and pty packages. It starts PowerShell on Windows and the user's shell elsewhere, in the project folder. Support several terminals, copy, paste and resize, and end their processes when the app closes.

Add Git: branch in the status bar, coloured marks in the file tree, changed-line marks beside line numbers, and a diff view per file. Read with Blood's git package. It is read-only, so stage and commit by running the installed git program, never through a shell string.

The agent gets no terminal access.

Done when: tests use temporary repositories, including one with no commits and one with a conflict, and the release size is written in STATUS.md.
```

### 11. Language servers

```text
Add a Language Server Protocol client with Blood's jsonrpc package. Each server is its own process on its own worker, so a crash or a slow server never blocks typing.

Start with TypeScript, Python and Rust, only if the server is already installed. Say how to install it when it is missing. Do not download programs.

Support errors and warnings, completion, hover, go to definition and format on demand. Convert positions to UTF-16 correctly. Send changes with versions and drop answers for older versions. Restart a crashed server at most three times.

Done when: a fake server in tests covers slow, wrong, late and crashed cases, and completion works in a real TypeScript project.
```

### 12. Finish and release

```text
Prepare version 0.1 for Windows. Add no features.

Check keyboard use, screen reader names, text contrast, 100, 150 and 200 percent scaling, two monitors, and a first run with no folder and no key. Fix what fails. Store the API key in Windows Credential Manager.

Measure release size, start time, memory after opening this project, and typing delay. Then measure VS Code on the same Windows PC in the same way. Publish only numbers we measured, with the method.

Make an app icon, a zip with licences and checksums, and a README with screenshots, shortcuts, known problems and a clear note that Blood is pre-alpha. Draft a short launch post for X using only measured numbers. Do not publish anything; show me first.

Done when: the zip runs on a clean Windows PC and the README matches what it does.
```

## When something breaks

```text
This is broken: <what I did, what I expected, what happened, screenshot>.

First write a test that fails for this reason. Then find the cause and fix it there, with the smallest change. Look up Blood APIs in ~/refs/blood instead of guessing. If the cause is Blood itself, show the smallest example and suggest a way around it.

Run all checks, take a new screenshot, and tell me the cause in two sentences.
```

## Sources

- [Blood repository and docs](https://github.com/anomalyco/blood), version 0.0.26
- [Blood on Windows](https://github.com/anomalyco/blood/blob/dev/docs/windows-bootstrap.md)
- [Zed glossary](https://github.com/zed-industries/zed/blob/main/docs/src/development/glossary.md)
- [Bloodify](https://github.com/awesamarth/bloodify)
