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

Tested on Linux only; Windows is built by `.github/workflows/windows.yml`. See `AGENTS.md` for the design.
