<p align="center"><img src="assets/scarlet.png" width="120" alt="Scarlet's logo: an S of flowing blood on black"></p>

<h1 align="center">Scarlet</h1>

<p align="center">
  <b>The small, fast code editor where AI works with you, and you have the last word.</b><br>
  Fully native, about 8 MB, and written in <a href="https://github.com/anomalyco/blood">Blood</a>.
</p>

<p align="center">
  <a href="#features">Features</a> ·
  <a href="#install">Install</a> ·
  <a href="#bring-your-own-ai">Your own AI</a> ·
  <a href="#keyboard-shortcuts">Shortcuts</a> ·
  <a href="#how-it-is-built">How it is built</a> ·
  <a href="#size-and-speed">Size and speed</a> ·
  <a href="#contributing">Contributing</a>
</p>

<!-- video -->

> [!NOTE]
> **Scarlet is at an early stage.** This is version 0.1, and it grows together with Blood, the young, pre-alpha language it is written in.
> Ideas and feedback are very welcome in the [issues](https://github.com/parthchilwerwar/Scarlet/issues).

## Why Scarlet

**You stay in charge.** The agent reads your project and proposes its changes right in your code, line by line. You press **Accept** on what you like.

**It is quick.** Scarlet starts in about a quarter of a second and opens a file of a million lines in an instant.

**It is one small program.** Editor, AI agent, terminals, Git and support for language servers, in about 8 MB.

## Features

### An agent that asks first

Ask it a question or give it a task. It reads the open project and shows its changes as red and green lines in your code.
Accept or reject them one by one, by file, or all together.

![The agent's proposed changes in the code, each with Accept and Reject](docs/review.png)

### Your own agents

Make agents that fit your work: one that reviews, one that explains, one that tidies up. Each gets a name, instructions and
a model of its own, and every change it proposes comes to you for your Accept.

![The form for an agent, with its name, model and instructions](docs/agent.png)

### Git and terminals inside the window

See what changed since the last commit, in the list and in the file. Stage, write a message, commit. Real terminals open below the code.

![Staged and changed files beside the code](docs/git.png)

### A fast editor at heart

- Files with a million lines open in an instant
- Go to any file, run any command by name, search the whole project
- Errors, completion, go to definition and formatting for Rust, Python, TypeScript and JavaScript, through language servers
- Undo by words, find in the file, colours for the usual languages
- A keyboard shortcut for almost everything

## Install

### Windows

For Windows 10 and 11, 64-bit. Download, unpack, start.

1. Open the newest successful run of the [Windows build](https://github.com/parthchilwerwar/Scarlet/actions/workflows/windows.yml?query=branch%3Amain+is%3Asuccess)
   and download `scarlet-windows-x86_64` under **Artifacts**, signed in to GitHub.
2. Unpack the whole zip into a folder of its own, and keep its files together.
3. Start `scarlet.exe` and press **Ctrl+O** to open a folder.

On the first start Windows asks you to confirm a program that is new to it: choose **More info**, then **Run anyway**.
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

## Bring your own AI

Scarlet is made for any service with an OpenAI-compatible chat API. Out of the box it looks for [Ollama](https://ollama.com) on your own computer.

| Variable | Meaning | Default |
|---|---|---|
| `SCARLET_AI_URL` | Address of the service, such as `https://api.example.com/v1` | `http://localhost:11434/v1` |
| `SCARLET_AI_MODEL` | Name of the model | The first one the service offers |

For a service with a key, press **Ctrl+Shift+P** and choose **Set the key**.

### Private by design

- **You see what is sent.** The line under the message box shows how much goes out, and where. Press it to read all of it.
- **Secrets stay with you.** `.env`, key files and everything Git ignores stay on your computer, unless you attach them yourself with `@`.
- **The agent has one place to look:** the project you opened. Terminals and Git stay in your hands.
- **Your key is kept apart from your projects.** Windows holds it in its Credential Manager. On Linux it lives in memory until you close Scarlet.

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
| Ctrl+/ | Turn lines into a comment and back |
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

Scarlet works with the ones you already have, and finds them by itself:

| Language | Install |
|---|---|
| Rust | `rustup component add rust-analyzer` |
| TypeScript, JavaScript | `npm install -g typescript` (version 7 or later) |
| Python | `npm install -g pyright`, and `pip install ruff` for formatting |

A language server can run code from the folder it works in, so the first start in each folder is your decision: Scarlet asks you.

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
| [`text/`](text) | The text itself: edits, undo, cursors, finding |
| [`project/`](project) | Folders, files, saving, search, Git, language servers |
| [`agent/`](agent) | The chat, what is sent, proposed changes, agents of your own |
| [`app/`](app) | What the program knows, and what each key and click does |
| [`draw/`](draw) | One file for each part of the screen |

The window stays free for you: files, Git, language servers and the network run on threads of their own. Every edit takes the same path,
whether you typed it, undid it or accepted it from the agent:

```mermaid
flowchart LR
    A[You ask] --> B[The agent reads<br>the project]
    B --> C[It proposes<br>changes]
    C -->|Reject| D[Your code stays<br>as it is]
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
[`AGENTS.md`](AGENTS.md) has the rules of the code, [`STATUS.md`](STATUS.md) the state of the work.
`python3 tools/fake-ai.py` starts a small practice service on your computer, for trying the agent right away.

## Size and speed

| | Scarlet 0.1 | VS Code 1.151 |
|---|---|---|
| Size on disk | **17 MB** (about 8 MB on Windows) | 1,000 MB |
| Start, until the code is on the screen | **0.26 s** | 1.73 s |
| Open a file of 1.3 million lines | **0.12 s** | 0.90 s |
| Memory with one small file open | **156 MB** | 1,282 MB |
| Processes | **1** | 11 |

Both were measured on the same Linux computer in the cloud, drawing with the processor; the middle of seven rounds. On Linux, 9.3 MB of
Scarlet's size is a graphics library; Windows brings its own. The two have different goals: VS Code offers extensions, a debugger and remote work,
Scarlet is about being small and quick. [All numbers and how they were measured](docs/compare-vscode.md).

## Contributing

Scarlet is open source, and everyone is welcome to help it grow. Report a bug or share an idea in the [issues](https://github.com/parthchilwerwar/Scarlet/issues),
or send a change:

1. Fork the repository and make a branch.
2. Make your change. [`AGENTS.md`](AGENTS.md) shows how the code is organised.
3. Run `blood check`, `blood lint` and `blood test`.
4. Open a pull request that says what it changes and why.

### Contributors

- [**parthchilwerwar**](https://github.com/parthchilwerwar), creator of Scarlet

## License

Scarlet is open source under the [MIT License](LICENSE). The fonts and other bundled parts come with their own licences, in [`licenses/`](licenses).
