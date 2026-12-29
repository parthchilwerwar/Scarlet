# Status

## Versions
Blood 0.0.26 (5e39bf1d) · Clang 19.1.1 · wgpu-native v29.0.1.1 · Ubuntu 24.04 x86-64 · Geist from Bloodify, Geist Mono v1.9.2

## Done
| Prompt | State | Proof |
|---|---|---|
| 1. Check the starter | done on Linux | check, lint, 1 test; `--shot` and a real window under Xvfb, clicked and typed into |

## Next
2 Windows · 3 look and frame · 4 text engine · 5 editor · 6 files · 7 palette and search · 8 chat · 9 AI edits ·
10 terminal and Git · 11 language servers · 12 release. The full prompts are in `docs/build-prompts.md`.

## Release size
| After prompt | Program | Fonts |
|---|---|---|
| 1 | 1.45 MB | 0.42 MB |

`libwgpu_native.so` (9.3 MB) is needed on Linux only and is not counted. Windows draws with Direct3D 12.

## Traps
- `tools/setup.sh`, `fonts/` and `licenses/` were not among the uploaded files. They were made again here.
- Ubuntu's `clang` is 18 and `ui` needs 19: `setup.sh` puts a `clang` that is 19 first on the PATH.
- A font that fails to load only prints a line; the picture is still made, with the wrong letters. Read the output.

## Not tested
Windows. Nothing has run there yet.
