# Scarlet

A small native code editor with an AI side panel, written in Blood. `STATUS.md` says what is done.

    bash tools/setup.sh                                  # Ubuntu 24.04, x86-64
    blood test
    blood build --release -o scarlet scarlet.main
    ./scarlet FOLDER                                     # needs a screen; without FOLDER: what was open last
    ./scarlet --shot shot.png                            # one picture, no screen needed

The agent asks a local [Ollama](https://ollama.com) unless these say something else. Any service with an OpenAI-compatible chat API will do.

    SCARLET_AI_URL=https://api.example.com/v1            # http://localhost:11434/v1 without it
    SCARLET_AI_MODEL=name                                # the first model the service has
    SCARLET_AI_KEY=...                                   # none

For trying it without any: `python3 tools/fake-ai.py` prints an address to use.

| Keys | |
|---|---|
| Ctrl+P, Ctrl+Shift+P, Ctrl+Shift+F | find a file, a command, words in all files |
| Ctrl+L | ask the agent. `@` adds a file |
| Ctrl+K | change the chosen lines |
| F7, Shift+F7 | next and previous proposed change, or changed lines when nothing is proposed |
| Ctrl+Alt+Y, Ctrl+Alt+N | accept or reject the one at the caret |
| Ctrl+`` ` ``, Ctrl+Shift+`` ` `` | the terminals, a new one |
| Ctrl+Shift+G | the changes since the last commit: stage and commit |
| Ctrl+Alt+G | show in the file what changed |
| Ctrl+Space | what could be written here |
| F12, or a click with Ctrl | where a name comes from |
| Ctrl+Alt+H, or the pointer resting | what this is |
| F8, Shift+F8 | next and previous problem |
| Ctrl+Alt+F | format the file |

**Your own agents.** The name beside the model in the Agent panel opens the list: "New agent" asks for a name, instructions and a model.
They have the same tools and limits as the built-in one, and they need your Accept too.

The agent only proposes: nothing is in your text before Accept, and nothing is on the disk before Ctrl+S. It can't use the terminals or Git.
Errors, completion and the rest need a language server, which Scarlet doesn't install:

    npm install -g typescript                            # TypeScript and JavaScript, from version 7
    npm install -g pyright && pip install ruff           # Python; Ruff formats
    rustup component add rust-analyzer                   # Rust

Such a server can run code that is in the folder, so Scarlet asks before it starts one there for the first time.

Staging and committing need `git` to be installed; reading doesn't.

Tested on Linux only; Windows is built by `.github/workflows/windows.yml`. See `AGENTS.md` for the design.
