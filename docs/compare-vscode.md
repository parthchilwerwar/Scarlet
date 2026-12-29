# Scarlet and VS Code, measured side by side

**On Linux, in the cloud, on a pretend screen without a graphics card. Not on Windows, and not on a computer that people use.**
The proportions may well be different there. Measured on 29 December 2026.

| | Scarlet 0.1 | VS Code 1.151.1 | VS Code without AI and extensions |
|---|---|---|---|
| Start, until the text of the file is on the screen | **0.26 s** (0.24 to 0.28) | 1.73 s (1.54 to 2.02) | 1.40 s (1.25 to 1.56) |
| The same, with the program's files read from the disk again | **0.28 s** (0.25 to 0.32) | 2.07 s (1.88 to 2.19) | 1.63 s (1.56 to 2.26) |
| Open a file of 150,000 lines (3.6 MB) | **0.05 s** | 0.52 s | 0.51 s |
| Open a file of 1,300,000 lines (32 MB) | **0.12 s** | 0.90 s | 0.91 s |
| Memory with one small file open | **156 MB** | 1,282 MB | 1,186 MB |
| Memory with all three files open | **253 MB** | 1,159 MB | 1,108 MB |
| Processes | 1 | 11 | 11 |
| Size on disk | **7.6 MB** with fonts | 1,000 MB | the same |

The middle of seven rounds, in brackets the fastest and the slowest. On Linux Scarlet also needs `libwgpu_native.so` (9.3 MB), which makes
17 MB; the Windows build is made without it.

## What the numbers don't say

VS Code does far more: extensions for almost everything, a debugger, settings, working on other computers. Scarlet has none of that.
It opens a folder, edits, searches, shows Git, runs terminals, talks to language servers and to an AI. A program that does less should be smaller.

- Both draw without a graphics card here, with the processor. With one, both should be faster, and how much is not known.
- VS Code ran as the administrator, which it advises against, and couldn't reach some of Microsoft's servers from here.
- No language server ran in either of them. One takes memory of its own, the same amount in both.
- The colours of the code are there with the text in Scarlet. In VS Code they come a little later. That was not measured.
- Typing delay was not measured.

## How

`tools/compare.py` does it. Both programs run one after the other on the same pretend screen of 1280 by 800 (`Xvfb`), with the same folder,
the same small file and an AI panel open, in changing order. The screen's picture lies in a file, which is read every 4 ms, so neither program is asked anything.
The time counts from starting the program until nine tenths of the letters stand where they stand in the end; for opening a file,
from Enter in the Ctrl+P list. Before, each had run with these settings, so that nothing is counted that happens only once.
Memory is what all processes of a program hold, with shared parts counted once (PSS), 12 seconds after the picture stood still.

VS Code came from Microsoft's own package (`code_1.151.1`, checksum verified), with telemetry, updates and the welcome page switched off.
"Without AI and extensions" is `chat.disableAIFeatures` and `--disable-extensions`. The computer: 4 cores of an Intel Xeon at 2.1 GHz, 15 GB, Ubuntu 24.04.
