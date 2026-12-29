# Scarlet

A small native code editor with an AI side panel, written in Blood. `STATUS.md` says what is done.

    bash tools/setup.sh                                  # Ubuntu 24.04, x86-64
    blood test
    blood build --release -o scarlet scarlet.main
    ./scarlet FOLDER                                     # needs a screen; without FOLDER: what was open last
    ./scarlet --shot shot.png                            # one picture, no screen needed

Tested on Linux only; Windows is built by `.github/workflows/windows.yml`. See `AGENTS.md` for the design.
