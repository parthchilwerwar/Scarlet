---
name: scarlet-window
description: Start Scarlet's real window on a pretend screen, press keys and the mouse in it, and look at pictures of it. Use after every change that somebody can see or press, and to reproduce a bug.
---
# See and drive the real window

Tests call `on` and `draw` by themselves. Many bugs are only in the real window: a key that never arrives, a list behind another one, a word that is cut off.

## A picture of one scene, without a window
`./scarlet --shot out/x.png 1280 800 SCENE` draws one picture. The scenes are in `scene_of` in `app/pretend.blood`; give a new screen part one there.

## The real window
```bash
mkdir -p out/home out/state && blood build --release --opt z --lto full --strip-blame -o scarlet scarlet.main
cp -r some/project out/project            # never a project that matters: the window may save files
HOME=$PWD/out/home XDG_STATE_HOME=$PWD/out/state APP="./scarlet out/project" \
  bash tools/drive.sh out/end.png 1280x800 -- "key ctrl+p" "type main" "shot out/1.png" "key Return" "sleep 1" "mousemove 400 176 click 1"
```
- A step is what `xdotool` takes, or `type WORDS`, `sleep N`, `shot FILE`, `sh COMMAND`. The window is at 0,0, so places in the picture are places for the mouse.
- Look at every picture yourself. "window still running" only says that it didn't crash.
- `HOME` and `XDG_STATE_HOME` of its own: otherwise the last folder, settings and talks of another try come along.
- This is the program that people get. Where it ends by itself it says `in ?`, for the places in the code are left out of it (0.8 MB). Build without
  `--strip-blame` to be told the file and the line.
- Sizes to look at: 900x600 (the smallest), 1280x800, 1920x1080.

## With an agent that answers
```bash
python3 tools/fake-ai.py 8123 & echo $! > out/fake.pid      # its head lists the models; `steps` does exactly what the message says
SCARLET_AI_URL=http://127.0.0.1:8123/v1 SCARLET_AI_MODEL=helper ... bash tools/drive.sh ...
kill "$(cat out/fake.pid)"
```
Another program as a guest: `tools/fake-guest.py`, `tools/odd-guest.py`.

## Rules
- Several people may use this computer: a port and an `out/` folder of your own. End only what you started, by its number, never with `pkill scarlet`.
- A real window here draws without a graphics card, about 30 ms for a frame. Compare times only with the version before, in turns, on a quiet computer.
