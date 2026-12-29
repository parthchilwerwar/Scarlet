# Scarlet

A small native code editor with an AI side panel, written in [Blood](https://github.com/anomalyco/blood).

![Scarlet with changes that the agent proposed. Each one waits for Accept or Reject.](docs/review.png)

> **An early version, 0.1.** Blood is pre-alpha: it is weeks old and changes with every release. On Windows, Scarlet has been tried on GitHub's
> computers only, not yet on one that people work with. Use it on files that you have in Git.

- **Editing**: files of a million lines, undo by words, find, search in the whole project, colours for the usual languages.
- **An agent that asks first**: it reads the open project and proposes changes in the text. Nothing is in your text before Accept,
  and nothing is on the disk before Ctrl+S. It can't use the terminals or Git.
- **Your own agents**, each with a name, instructions and a model. They have the same limits and need your Accept too.
- **Terminals and Git**: what changed since the last commit, staging and committing.
- **Language servers**: errors, completion, where a name comes from, formatting. For Rust, Python, TypeScript and JavaScript.

| | |
|---|---|
| ![What changed since the last commit, in the list and in the file](docs/git.png) | ![An agent of your own: name, model and instructions](docs/agent.png) |

## Start it on Windows

Windows 10 or 11, 64 bit. There is nothing to install, and it needs about 8 MB.

1. Open the newest green run of [the Windows workflow](https://github.com/parthchilwerwar/Scarlet/actions/workflows/windows.yml?query=branch%3Amain+is%3Asuccess),
   go down to "Artifacts" and download `scarlet-windows-x86_64`. GitHub wants you to be signed in for that.
2. Unpack the whole zip into a folder of its own. What is in it has to stay together.
3. Start `scarlet.exe`, and choose a folder with Ctrl+O.

The program isn't signed, so Windows may say "Windows protected your PC" at the first start: "More info", then "Run anyway". `SHA256SUMS.txt` has
the checksum of every file.

## Start it on Linux

Ubuntu 24.04, x86-64. The first line gets Blood, Clang, the drawing library and the fonts.

    bash tools/setup.sh
    blood build --release -o scarlet scarlet.main
    ./scarlet FOLDER                                     # without FOLDER: what was open last

## The AI service

The agent asks a local [Ollama](https://ollama.com) unless these say something else. Any service with an OpenAI-compatible chat API will do.

    SCARLET_AI_URL=https://api.example.com/v1            # http://localhost:11434/v1 without it
    SCARLET_AI_MODEL=name                                # the first model the service has

The key goes in with the command "Set the key" (Ctrl+Shift+P). On Windows the Credential Manager keeps it, one for each service; on Linux it
is used until you close Scarlet. `SCARLET_AI_KEY` works too and counts more. The line under the box says how much is sent and where;
press it to see all of it. `.env`, key files and what Git ignores are left out unless you add them with `@`.

For trying it without any service: `python3 tools/fake-ai.py` prints an address to use.

## Keys

Ctrl+Shift+P has everything by name, with its keys.

| Keys | |
|---|---|
| Ctrl+P, Ctrl+Shift+P, Ctrl+Shift+F | find a file, a command, words in all files |
| Ctrl+O, Ctrl+N, Ctrl+S, Ctrl+Shift+S, Ctrl+W | open a folder, new file, save, save all, close the tab |
| Ctrl+Tab, Ctrl+Shift+Tab | next and previous tab |
| Ctrl+F, F3, Shift+F3 | find in the file, next, previous |
| Ctrl+Z, Ctrl+Y | undo, redo |
| Ctrl+/ | make the lines a comment, or not |
| Ctrl+B, Ctrl+Alt+B | the files, the agent |
| Ctrl+L | ask the agent. `@` adds a file |
| Ctrl+K | change the chosen lines |
| F7, Shift+F7 | next and previous proposed change, or changed lines when nothing is proposed |
| Ctrl+Alt+Y, Ctrl+Alt+N | accept or reject the one at the caret |
| Ctrl+`` ` ``, Ctrl+Shift+`` ` `` | the terminals, a new one |
| Ctrl+Shift+G, Ctrl+Alt+G | the changes since the last commit, and in the file |
| Ctrl+Space | what could be written here |
| F12, or a click with Ctrl | where a name comes from |
| Ctrl+Alt+H, or the pointer resting | what this is |
| F8, Shift+F8 | next and previous problem |
| Ctrl+Alt+F | format the file |
| Tab, arrows, Enter, Escape | in menus and questions |

## Language servers

Scarlet installs none. It takes those it finds:

    npm install -g typescript                            # TypeScript and JavaScript, from version 7
    npm install -g pyright && pip install ruff           # Python; Ruff formats
    rustup component add rust-analyzer                   # Rust

Such a server can run code that is in the folder, so Scarlet asks before it starts one there for the first time.
Staging and committing need `git` to be installed; reading doesn't.

## Known problems

- On Windows not tried yet: a real graphics card, two screens, typing Hindi or Japanese with the system's keyboard, a real AI service.
- On Linux joined letters, as in नमस्ते, are drawn one by one. Blood's text on Linux can't join them; on Windows the system does it.
- Never tried with a screen reader. All buttons,
  fields and lists have names for one, but the code itself is only read line by line, where the caret is.
- The agent can only change files that exist: no new ones, no deleting, no renaming. It was tried with a made-up service only.
- Deleting a file is for good, not into the recycle bin.
- Files over 50 MB open read-only and show their first part. Only UTF-8 text is shown.
- No settings, extensions, debugger, push, pull or branches. The terminal does the last three.

## How big and how fast

On Linux: 7.2 MB, 0.5 MB of fonts, and 9.3 MB for the drawing library, which Windows doesn't need. On the same computer it
started in 0.26 s where VS Code took 1.73 s, and used 156 MB of memory where VS Code used 1,282 MB. VS Code does much more.
[How this was measured, and what it doesn't say](docs/compare-vscode.md).

## Licences

`licenses/` has those of what is used here: Blood, Bloodify (MIT), whose look Scarlet follows, Geist, Geist Mono and Instrument Serif (Open Font License).
The Windows zip also has `vcruntime140.dll`, which belongs to Microsoft and is shipped as their terms for Visual Studio allow.

`STATUS.md` says what is done and what isn't tested, `AGENTS.md` how it is built. `blood test` runs the tests.
