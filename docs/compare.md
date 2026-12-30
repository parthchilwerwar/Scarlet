# Scarlet beside Zed, Cursor and VS Code

**A draft: the method is ready, nothing has been measured yet.** Until then `docs/compare-vscode.md` holds the older numbers for VS Code on Linux.

We make Scarlet, so read this as what it is: a comparison by one of the four. Everything that is needed to repeat it is here and in `tools/`.

## On Windows

On a computer that GitHub lends (`windows-2025`), **without a graphics card. Zed is made for a graphics card and draws with the processor here,
which it says itself is not supported. Its numbers here are not what a person with an ordinary PC sees.** The same holds, less strongly, for the others:
all of them would draw with a graphics card if there were one.

| | Scarlet | Zed | VS Code | VS Code without AI and extensions |
|---|---|---|---|---|
| Version | | | | |
| Start, until the text of the file is on the screen | | | | |
| Open a file of 150,000 lines (5.4 MB) | | | | |
| Open a file of 1,300,000 lines (49 MB) | | | | |
| Typing in the small file: middle, and 95 of 100 keys within | | | | |
| Typing in the largest: middle, and 95 of 100 keys within | | | | |
| Memory with one small file open | | | | |
| Memory with all three files open | | | | |
| Processes | | | | |
| Processor used while nothing happens, in parts of one processor | | | | |
| Download | | | | |
| Size on disk | | | | |

**Cursor** (since late 2026 "Grok Build"; the package is still called `cursor`) shows no file before one has signed in with an account, and offers no way past
that. We made no account. So it can't stand in the table above. What could be measured of it is another thing:

| | Cursor |
|---|---|
| Version | |
| Start, until the page that asks for an account is on the screen | |
| Memory at that page, and processes | |
| Download | |
| Size on disk | |
| Text on the screen, opening files, typing, memory with files | not measured: needs an account |

## On Linux

On a computer in the cloud, on a pretend screen, also without a graphics card. The same warning about Zed holds here.

*(the same two tables)*

## What the numbers don't say

All three others do far more. VS Code and Cursor have extensions for almost everything, a debugger, notebooks, and work on other computers through a
connection. Zed has extensions, a debugger, work on other computers, and several people writing in one file. Scarlet has none of that. It opens a folder, edits,
searches, shows Git, runs terminals, talks to language servers and has an agent. A program that does less should be smaller and start sooner.

- Nothing here says which of them is better to work with, or how good its AI is.
- Without a graphics card, what a program draws, and how often, costs far more than on an ordinary PC. That can change the order, above all in typing.
- No language server ran in any of them. One takes memory of its own, the same in all.
- The colours of the code come later than the text in some of them. That was not measured.
- They don't do the same with the largest file. VS Code says that it leaves out colours, folding and wrapping there. Zed shows it plain at first and reads all of
  it in the background, for its colours and its outline, and again after each key. A file of 1,300,000 lines without any structure is the worst case for that.
- The files are made up and very regular.
- The panels are those that each shows by itself: Scarlet its files and its agent, VS Code its files and its chat, Zed its files.

## How

Each round starts every program twice, in changing order, each time with a fresh copy of the same settings: once for the time to the text, the memory and the
large files, once for the time to the text and the typing. The files are written by `tools/compare-files.py`, the same letter for letter everywhere:
a folder with `src/small.rs` (200 lines), `large.rs` (150,000) and `huge.rs` (1,300,000).

- **Looking.** A part of the screen is copied over and over and compared. No program is asked anything. On Windows that is `BitBlt` from the screen, on Linux
  Xvfb's picture in a file. How long lay between two looks is measured and stands beside the results; no number is finer than that. On GitHub's computers
  Windows puts a new picture together every 16 ms, and a look waits for it, sometimes for the next but one. So the times there are good to about 16 ms, and those of typing may be up to 31 ms too long,
  for all alike.
- **Start** is from starting the process until nine tenths of the letters of lines 3 to 20 stand where they stand in the end, whatever their colour.
  Scarlet opens the folder and file that were open last, the others get folder and file in the command.
- **Opening** is from Enter in the Ctrl+P list until the same is true of the new file. Only places count where the old file had something else.
- **Typing** is from sending a key until something wider than a caret has changed in the line: 50 letters in each round and file, in line 2, after `// `, with 120 to
  250 ms between them, also only when the program had nothing more to do. The first line of a file is the easiest place for some ways to keep a text; the end wasn't tried.
- **Memory** is over all processes that the program started, 12 seconds after the picture stood still, or later, when the program had nothing more to do: when it used
  hardly more of the processor than it does with only the small file open. What it uses then, with a blinking caret, is a row of its own. On Windows "Working Set - Private", which Task Manager calls Memory; the log also has "Private Bytes". On Linux what they hold with shared parts counted once (PSS). The two can't be compared with each other.
- **Size on disk** is the folder after installing, **download** the installer that winget names, for Scarlet the zip. MB are millions of bytes.
- Pictures of the first round were looked at, so that what was timed is the text and not a question or an empty window. The other rounds were compared with them.
- Before, each was started twice (Zed on Windows three times) with these settings and closed, so that nothing is counted that happens only once. All windows are of the same size, 1280 by 800 on
  a screen of 1920 by 1080 on Windows; windows don't fly in there.

| | Settings that differ from what it comes with |
|---|---|
| Scarlet | none |
| VS Code, Cursor | `telemetry.telemetryLevel` off, `update.mode` none, `extensions.autoUpdate` off, `extensions.autoCheckUpdates` off, `workbench.startupEditor` none, `security.workspace.trust.enabled` off, `workbench.enableExperiments` off; own folders for settings and extensions |
| VS Code without AI and extensions | the same, `chat.disableAIFeatures` on, and `--disable-extensions` |
| Zed | `telemetry.diagnostics` and `telemetry.metrics` off, `auto_update` off, `session.trust_all_worktrees` on, `enable_language_server` off; `ZED_WINDOW_POSITION` and `ZED_WINDOW_SIZE`, because it doesn't remember where it was put; `ZED_ALLOW_EMULATED_GPU=1`, without which it doesn't start on a computer without a graphics card |

On Linux all ran as the administrator, because the cloud's computer has nobody else. VS Code and Cursor advise against that and need `--no-sandbox`; with
`--password-store=basic` they don't ask where to keep passwords, of which there are none. Zed needs `ZED_ALLOW_ROOT=true`.

## Do it yourself

**Windows:** in GitHub, Actions, "Windows", "Run workflow" with "Compare" on; or `pwsh tools/compare-windows.ps1 -Scarlet PATH\scarlet.exe -Work C:\compared -Rounds 7`.
It installs the others with winget and takes keyboard and screen for more than an hour.

**Linux:** unpack the three packages as the head of `tools/compare.py` says, build Scarlet (`blood build --release -o scarlet scarlet.main`), then
`tools/compare.py WORK_FOLDER EDITORS_FOLDER 7`. It needs `Xvfb`, `xdotool`, ImageMagick, numpy, and for Zed and Scarlet a Vulkan driver that draws with the processor (lavapipe).

| Package | From | SHA-256 |
|---|---|---|
| VS Code 1.151.1, `code_1.151.1-1797643246_amd64.deb` | packages.microsoft.com/repos/code | `a640c30d7111d6d0bddf9e8aa3ebec9a9a541a43d2299453eb75ad77123f7d93` |
| Cursor 3.36.19, `cursor_3.36.19_amd64.deb` | downloads.cursor.com/aptrepo | `06aeab06e8e72cfdede68f68f3694bf18a3b9ab94364b943042350b34523d37c` |
| Zed 1.33.0, `zed-linux-x86_64.tar.gz` | cloud.zed.dev, stable | `6faf1458d6b77315b9db8d1e5d2ce8d38bf0b0ed31b70d546abc040760da3eba` |

Those for Windows are in the log of the run, with address and checksum.

*Cursor's terms (1.5 vii) allow giving results to others only with everything needed to repeat the test. That is why the scripts, versions, settings and checksums are here.*
