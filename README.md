# Scarlet

A small native code editor with an AI side panel, written in Blood. This is the tested starting point.

    bash tools/setup.sh                                  # Ubuntu 24.04, x86-64
    blood test
    blood build --release -o scarlet scarlet.main
    ./scarlet                                            # needs a screen
    ./scarlet --shot shot.png                            # one picture, no screen needed

Tested on Linux only. Windows comes in prompt 2. See `AGENTS.md` for the design.
