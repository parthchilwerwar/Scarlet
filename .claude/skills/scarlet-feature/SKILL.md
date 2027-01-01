---
name: scarlet-feature
description: Add or change something in Scarlet, from the message to the key, the picture, the names for screen readers and the tests. Use before writing any Blood code here.
---
# Add something to Scarlet

1. **Blood first.** Read `~/refs/blood/skills/blood/SKILL.md` once. Nobody knows Blood by heart: look up every call (`blood guide TOPIC`, `blood map --sig NAME`, `blood show NAME`, or `~/refs/blood`).
2. **Find the place.** `CLAUDE.md` has the layers; `STATUS.md` has what each part promises and the traps. Read the part you change as a whole.
3. **Write it**
   - What can happen is a message. `on` changes the state and hands work out (`s.jobs`, `s.asks`, `s.wishes`, ...); it never waits. Files, processes and the network are for the workers.
   - Every question has a number. An answer for something that was closed, changed or asked anew is dropped.
   - The text changes through `Doc.apply` only. Places are bytes on character boundaries: try `é`, `नमस्ते`, `🎉`, `\r\n`, an empty file, and a file without a last line end.
   - `draw/` reads the state and changes nothing. Colours, sizes and parts come from `draw/kit.blood`; signs are our own (`draw/signs.blood`). Only what is in sight is drawn.
   - Nothing new may lift a rule of `CLAUDE.md`, "Safety". An "always" is for exactly these words in exactly this project.
4. **Make it findable.** A line in `commands` and, with a key, in `key_of` (`app/pick.blood`) and `keys` (`draw/window.blood`); a menu where people look for it; a command with `/` when it belongs to the agent. Look that the key isn't taken, also not on Linux, where Alt with a letter comes as text.
5. **Words** are plain and short, say what happens and what to do next, and never blame the person. Everything that can be pressed has a name for screen readers and can be reached by key. Escape closes it and gives the keyboard back to where it was.
6. **Test it**
   - a test that fails without the change, through `Desk` (`app/files_tests.blood`) with real keys and presses; for a picture of the state, what is *shown*, not only what is stored;
   - the sad ways: nothing open, no folder, nobody answers, a full disk, pressed twice, pressed while the agent works, another tab, the window closed in between;
   - random runs where there is an easy truth to compare with (`for all` in `text/text_tests.blood`).
   - Then the real window: skill `scarlet-window`.
7. **Before you hand it on:** `blood check`, `blood lint`, `blood test` pass; the code looks like the code around it; the release size was looked at, and more than 100 KB is told.
