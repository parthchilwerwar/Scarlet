<p align="center"><img src="assets/scarlet.png" width="120" alt="Scarlet's logo: an S of flowing blood on black"></p>

<h1 align="center">Scarlet</h1>

<p align="center">
  <b>A small, native code editor with an AI agent that asks before it changes anything.</b><br>
  Written in <a href="https://github.com/anomalyco/blood">Blood</a>. About 8 MB. No Electron, no web views.
</p>

<p align="center">
  <a href="#features">Features</a> ·
  <a href="#install">Install</a> ·
  <a href="#connect-an-ai-model">AI model</a> ·
  <a href="#keyboard-shortcuts">Shortcuts</a> ·
  <a href="#how-it-is-built">How it is built</a> ·
  <a href="#size-and-speed">Size and speed</a>
</p>

<!-- video -->

> [!NOTE]
> Scarlet is an early version, 0.1, and Blood itself is pre-alpha. Use it on code that you keep in Git.

## Why Scarlet

AI is most useful when you stay in charge of your code. In Scarlet the agent only proposes: you see every change in the code itself, line by line,
and nothing happens until you press **Accept**. Around it is a fast editor that is one small program and starts in a moment.

## Features

### An agent that asks first

Ask it a question or give it a task. It reads the open project and shows its changes as red and green lines in your code.
Accept or reject them one by one, by file, or all together.

![The agent's proposed changes in the code, each with Accept and Reject](docs/review.png)

### Your own agents

Give an agent a name, instructions and a model: one that reviews, one that explains, one that tidies up.
Each has the same limits as the built-in one and needs your Accept too.

![The form for an agent, with its name, model and instructions](docs/agent.png)

### Git and terminals inside the window

See what changed since the last commit, in the list and in the file. Stage, write a message, commit. Real terminals open below the code.

![Staged and changed files beside the code](docs/git.png)

### And a proper editor

- Files with a million lines open and scroll without waiting
- Go to file, run any command by name, search the whole project
- Errors, completion, go to definition and formatting for Rust, Python, TypeScript and JavaScript, through language servers
- Undo by words, find in the file, colours for the usual languages
- A keyboard shortcut for almost everything

## Install

### Windows

Windows 10 or 11, 64-bit. There is nothing to install.

1. Open the newest successful run of the [Windows build](https://github.com/parthchilwerwar/Scarlet/actions/workflows/windows.yml?query=branch%3Amain+is%3Asuccess)
   and download `scarlet-windows-x86_64` under **Artifacts**. You have to be signed in to GitHub.
2. Unpack the whole zip into a folder of its own, and keep its files together.
3. Start `scarlet.exe` and press **Ctrl+O** to open a folder.

The program isn't signed yet, so Windows may show "Windows protected your PC" the first time. Choose **More info**, then **Run anyway**.
`SHA256SUMS.txt` in the zip has the checksum of every file.

### Linux

Built from source on Ubuntu 24.04, x86-64. The first command gets Blood, Clang, the graphics library and the fonts. It also prints an
`export PATH` line to run before the second.

```bash
bash tools/setup.sh
```

```bash
blood build --release -o scarlet scarlet.main
```

```bash
./scarlet path/to/your/project
```

## Connect an AI model

Scarlet talks to any service with an OpenAI-compatible chat API. Without settings it looks for [Ollama](https://ollama.com) on your own computer.

| Variable | Meaning | Without it |
|---|---|---|
| `SCARLET_AI_URL` | Address of the service, such as `https://api.example.com/v1` | `http://localhost:11434/v1` |
| `SCARLET_AI_MODEL` | Name of the model | The first one the service offers |

If the service needs a key, press **Ctrl+Shift+P** and choose **Set the key**.

### What leaves your computer

- The line under the message box always says how much is sent, and where. Press it to see all of it.
- `.env`, key files and everything Git ignores are left out unless you add them yourself with `@`.
- The agent reads the open project only. It can't use your terminals or Git.
- On Windows the key is kept in the Credential Manager. On Linux it is forgotten when you close Scarlet.

## Keyboard shortcuts

**Ctrl+Shift+P** lists every command with its keys. These are the ones to know first:

| Keys | What they do |
|---|---|
| Ctrl+P | Go to a file |
| Ctrl+Shift+F | Search the whole project |
| Ctrl+L | Ask the agent; `@` adds a file |
| Ctrl+K | Ask for a change to the selected lines |
| F7, Shift+F7 | Next and previous proposed change |
| Ctrl+Alt+Y, Ctrl+Alt+N | Accept or reject the change at the cursor |
| Ctrl+`` ` `` | Terminals |
| Ctrl+Shift+G | Git changes |

<details>
<summary><b>All shortcuts</b></summary>

| Keys | What they do |
|---|---|
| Ctrl+O, Ctrl+N | Open a folder, new file |
| Ctrl+S, Ctrl+Shift+S, Ctrl+W | Save, save all, close the tab |
| Ctrl+Tab, Ctrl+Shift+Tab | Next and previous tab |
| Ctrl+B, Ctrl+Alt+B | Show or hide the files, the agent |
| Ctrl+F, F3, Shift+F3 | Find in the file, next, previous |
| Ctrl+Z, Ctrl+Y | Undo, redo |
| Ctrl+/ | Make the lines a comment, or not |
| Ctrl+Space | Completion |
| F12, or Ctrl and a click | Go to definition |
| Ctrl+Alt+H, or rest the pointer | What this is |
| F8, Shift+F8 | Next and previous problem |
| Ctrl+Alt+F | Format the file |
| Ctrl+Shift+`` ` `` | New terminal |
| Ctrl+Alt+G | Changes since the last commit, in the file |
| Tab, arrows, Enter, Escape | Move through menus and questions |

</details>

## Language servers

Scarlet uses the ones that are installed on your computer:

| Language | Install |
|---|---|
| Rust | `rustup component add rust-analyzer` |
| TypeScript, JavaScript | `npm install -g typescript` (version 7 or later) |
| Python | `npm install -g pyright`, and `pip install ruff` for formatting |

A language server can run code from the folder it works in, so Scarlet asks before it starts one there for the first time.

## How it is built

Scarlet is one native program, about 17,500 lines of Blood with its tests. It draws its own window with the graphics card, through Direct3D 12 on
Windows and Vulkan on Linux.

| Part | Built with |
|---|---|
| Language | Blood 0.0.26 |
| Window, text and drawing | Blood's `ui` toolkit |
| Colours for code, differences, search by name | Blood's `syntax`, `diff` and `fuzzy` |
| Git, terminals, watching files | Blood's `git`, `pty`, `ui.terminal` and `watch` |
| Replies in Markdown, language servers | Blood's `md` and `jsonrpc` |
| Folder window and key store on Windows | Two small C files that call Windows itself |

The code is in layers, and each may only use the ones above it:

| Folder | What is in it |
|---|---|
| [`text/`](text) | The text itself: edits, undo, cursors, finding. No files and no window |
| [`project/`](project) | Folders, files, saving, search, Git, language servers |
| [`agent/`](agent) | The chat, what is sent, proposed changes, agents of your own |
| [`app/`](app) | What the program knows, and what each key and click does |
| [`draw/`](draw) | One file for each part of the screen |

The window never waits: files, Git, language servers and the network run on threads of their own. Every edit goes through one function,
whether you typed it, undid it or accepted it from the agent. That is what makes this path reliable:

```mermaid
flowchart LR
    A[You ask] --> B[The agent reads<br>the project]
    B --> C[It proposes<br>changes]
    C -->|Reject| D[Nothing happens]
    C -->|Accept| E[Your open text]
    E -->|Ctrl+S| F[The file on disk]
```

### Work on Scarlet

```bash
blood check && blood lint
```

```bash
blood test
```

Every push to `main` is checked, tested and built on Windows, and a script then opens the real window there and uses it.
[`AGENTS.md`](AGENTS.md) has the rules of the code, [`STATUS.md`](STATUS.md) what is done and what isn't tested yet.
`python3 tools/fake-ai.py` starts a small stand-in for an AI service, for trying the agent without one.

## Size and speed

| | Scarlet 0.1 | VS Code 1.151 |
|---|---|---|
| Size on disk | **17 MB** (about 8 MB on Windows) | 1,000 MB |
| Start, until the code is on the screen | **0.26 s** | 1.73 s |
| Open a file of 1.3 million lines | **0.12 s** | 0.90 s |
| Memory with one small file open | **156 MB** | 1,282 MB |
| Processes | **1** | 11 |

Both were measured on the same Linux computer in the cloud, without a graphics card; the middle of seven rounds.
On Linux 9.3 MB of Scarlet's size is a graphics library that Windows doesn't need.
VS Code does far more: extensions, a debugger, work on other computers. [How this was measured, and what it doesn't say](docs/compare-vscode.md).

## What is missing

- **Not tried yet on Windows:** an everyday PC with a graphics card, two screens, typing Hindi or Japanese. The builds run on GitHub's computers.
- **The agent** changes files that exist; it can't make, delete or rename any. So far it was tested with a stand-in service only.
- **Not there yet:** settings, extensions, a debugger, and push, pull or branches outside the terminal.
- **Files** over 50 MB open read-only and show their first part. Only UTF-8 text is shown. Deleting a file is for good.
- **On Linux** joined letters, as in नमस्ते, are drawn one by one.
- **Screen readers:** buttons, fields and lists have names, but it was never tried with one.

Found something else? [Open an issue](https://github.com/parthchilwerwar/Scarlet/issues).
