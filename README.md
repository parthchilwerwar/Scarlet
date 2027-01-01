<p align="center"><img src="assets/scarlet.png" width="120" alt="Scarlet's logo: an S of flowing blood on black"></p>

<h1 align="center">Scarlet</h1>

<p align="center">
  <b>The small, fast code editor with a team of AI agents inside, where you have the last word.</b><br>
  Fully native, about 9 MB, and written in <a href="https://github.com/anomalyco/blood">Blood</a>.
</p>

<p align="center">
  <a href="#features">Features</a> ·
  <a href="#install">Install</a> ·
  <a href="#bring-your-own-ai">Your own AI</a> ·
  <a href="#claude-code-inside-scarlet">Claude Code inside</a> ·
  <a href="#keyboard-shortcuts">Shortcuts</a> ·
  <a href="#how-it-is-built">How it is built</a> ·
  <a href="#size-and-speed">Size and speed</a> ·
  <a href="#contributing">Contributing</a>
</p>

> [!NOTE]
> **Scarlet is at an early stage.** This is version 1.5, and it grows together with Blood, the young, pre-alpha language it is written in.
> Ideas and feedback are very welcome in the [issues](https://github.com/parthchilwerwar/Scarlet/issues).

## Why Scarlet

**A code editor and an agent in one.** The agent reads your project, makes a plan, writes the changes, runs the tests and repairs what fails.

**You stay in charge.** Every change shows up in your code, line by line, and every command is shown letter for letter. You press **Accept** or **Run**.

**Any model you like.** Claude, GPT, Gemini, DeepSeek, Mistral, Grok, hundreds more through OpenRouter, or a free one on your own computer.

**It is quick and small.** One native program of about 9 MB: editor, agents, terminals, Git and support for language servers.

## Features

### An agent that finishes the job

Give it a task. It reads the project, proposes edits, new files, renames and deletions, and asks to run your tests. When something fails, it
reads the errors and tries again. Accept or reject its changes one by one, by file, or all together.

![The agent asks to run the tests, with the command in full](docs/run.png)

"Always run this here" remembers exactly that command for exactly that project, and the settings page takes it back.

### A team that builds itself

For larger work the agent makes its own helpers, each with a name, instructions and a task: a bug finder, a tester, a reader of the manual.
Up to four work at the same time. They look and report; one agent writes.

![Three helpers at work side by side](docs/helpers.png)

- **Plan first:** press **Shift+Tab**, read the plan, then choose "Do it" or "Change the plan".
- **Check:** a second agent with fresh eyes looks for real bugs in the changes, in a file, or in everything since your last commit. A finding counts only if the line it quotes is really in your code. It can be a different model, even from another service.
- **Your own agents:** say in one sentence what an agent should do, press "Write it for me", and keep it.

### Claude Code inside Scarlet

Have [Claude Code](https://claude.com/product/claude-code) on your computer? Choose it in the agent menu, and it works in Scarlet's panel. Its questions
are cards, and its changes show up in your code before you say yes.

![Claude Code asks for a change, shown in the open file](docs/claude-code.png)

It answers through its own login, or through a service from your settings page that speaks Claude's format. Codex, Gemini CLI, GitHub Copilot, OpenCode,
Cursor CLI and goose are in the same menu when they are installed, and any other program that speaks the
[Agent Client Protocol](https://agentclientprotocol.com) can join.

Projects that are ready for Claude Code are ready for Scarlet's own agent, too. After your yes it follows `CLAUDE.md`, `AGENTS.md` and `.claude/rules`,
uses the project's skills and agents, and offers its commands after `/`.

### One page for all settings

Press **Ctrl+,**. Choose a service, paste your key, pick a model, press **Test**. The chat then shows what each question costs.

![The settings page with three services](docs/settings.png)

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
blood build --release --opt s -o scarlet scarlet.main
```

```bash
./scarlet path/to/your/project
```

## Bring your own AI

Open the settings with **Ctrl+,** and choose a service:

| Service | What you need |
|---|---|
| Claude, OpenAI, Gemini, DeepSeek, Mistral, Groq, xAI | A key from that service |
| OpenRouter | One key for hundreds of models |
| Ollama, LM Studio | A model on your own computer, for free |
| Other | Any address that speaks the format of OpenAI or Claude |

**Test** asks the service one small question and says in plain words what came of it. Set up several and change between them in the panel.

### Claude Code and other guests

Claude Code and Codex need [Node.js](https://nodejs.org) and one small part that lets them work in an editor. Scarlet shows the command that gets it and puts it into the terminal for you.
A guest is your own program and follows its own rules, which the panel says at the start. Choose a service from your settings for it, and it gets the key of that service, as do the commands it runs.

### Private by design

- **You see what is sent.** The line under the message box shows how much goes out, and where. Press it to read all of it.
- **Secrets stay with you.** `.env`, key files and everything Git ignores stay on your computer, unless you attach them yourself with `@`.
- **The agent has one place to look:** the project you opened. It writes and runs only what you said yes to.
- **Your key is kept apart from your projects.** Windows holds it in its Credential Manager, Linux in the keyring when `secret-tool` is there. Scarlet never hands it to the commands that its agent runs.
- **A project speaks only when you let it.** Its instructions count after your yes, and Scarlet's own rules always come first.

## Keyboard shortcuts

**Ctrl+Shift+P** lists every command with its keys. These are the ones to know first:

| Keys | What they do |
|---|---|
| Ctrl+P | Go to a file |
| Ctrl+Shift+F | Search the whole project |
| Ctrl+L | Ask the agent; `@` adds a file, `/` a command |
| Shift+Tab | Plan first, in the message box |
| Ctrl+, | Settings |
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

Scarlet is one native program, about 35,000 lines of Blood, a third of them tests. It draws its own window with the graphics card, through Direct3D 12 on
Windows and Vulkan on Linux.

| Part | Built with |
|---|---|
| Language | Blood 0.0.26 |
| Window, text and drawing | Blood's `ui` toolkit |
| Colours for code, differences, search by name | Blood's `syntax`, `diff` and `fuzzy` |
| Git, terminals, watching files | Blood's `git`, `pty`, `ui.terminal` and `watch` |
| Replies in Markdown, language servers, guests | Blood's `md` and `jsonrpc` |
| Folder window and key store on Windows | Two small C files that call Windows itself |

The code is in layers, and each may only use the ones above it:

| Folder | What is in it |
|---|---|
| [`text/`](text) | The text itself: edits, undo, cursors, finding |
| [`project/`](project) | Folders, files, saving, search, Git, language servers, guests |
| [`agent/`](agent) | The services and their formats, what is sent, proposed changes, helpers, agents of your own |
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

Scarlet 1.5 beside Zed and VS Code on the same Windows computer, with the same files. The middle of seven rounds:

| | Scarlet 1.5 | Zed 1.33 | VS Code 1.151 |
|---|---|---|---|
| Download | **4.9 MB** | 71 MB | 262 MB |
| Size on disk | **9.6 MB** | 296 MB | 1,018 MB |
| Start, until the code is on the screen | **0.48 s** | **0.51 s** | 1.81 s |
| Open a file of 150,000 lines | 0.11 s | **0.09 s** | 0.42 s |
| Open a file of 1.3 million lines | **0.18 s** | **0.19 s** | 1.03 s |
| Memory with one small file open | 93 MB | **54 MB** | 968 MB |
| Memory with all three files open | **155 MB** | 2,139 MB | 1,088 MB |
| From a key to its letter, small file | 66 ms | 51 ms | **35 ms** |
| From a key to its letter, 1.3 million lines | 67 ms | 1,430 ms | **34 ms** |

Bold is the best of a row, twice where two are level. This was a computer from GitHub that draws with its processor. Zed is made for a graphics card, so
expect it to be quicker on a PC that has one. On Linux, Scarlet starts in 0.24 s, Zed in 0.46 s and VS Code in 2.01 s.

Cursor asks for an account before it opens a file, so only its first page was measured: 4.3 s to get there, 1,417 MB of memory, 781 MB on disk.

The four have different goals: the others offer extensions, a debugger and work on other computers, Scarlet is about being small and quick.
[All numbers, how they were measured, and how to repeat it](docs/compare.md).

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
