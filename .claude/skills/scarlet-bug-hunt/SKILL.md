---
name: scarlet-bug-hunt
description: Look for bugs in Scarlet that the tests miss, prove each one, and write it down so that somebody else can repair it. Use before a release, after bigger changes, or when somebody reports that something "does nothing".
---
# Hunt for bugs

The most useful question: *what does somebody see who doesn't know how it is built?* The `@` that seemed to do nothing passed every test, because the tests looked at what was stored and not at what was shown.

## Where they hide
- **Nothing seems to happen.** Press everything once and ask: what changed in sight? Press it twice, four times, quickly, and while something else is going on.
- **Two things at once.** The agent works and the person types, closes the tab, opens another folder, renames the file, switches the branch, presses Stop, or closes the window.
- **Late, never, or too much.** A worker answers after the question is gone; a server sends nothing for ten minutes, one byte at a time, or 200 MB.
- **Odd text.** No end of line, only `\r`, `\r\n` and `\n` mixed, one line of 5 MB, tabs, NUL, other encodings, a BOM, Hindi, Arabic, emoji with joiners, zero-width letters.
- **Odd places.** Spaces, quotes, `#`, `%`, newlines and emoji in names; links in a circle; no right to read; a folder that vanishes; 100,000 files; a name of 255 bytes; names that differ in capitals only.
- **Odd Git.** No commit yet, a detached head, a merge or rebase half done, a worktree, a submodule, a broken index, a huge history.
- **Odd windows.** 900x600, 200 percent, all panels shut, a very long title, no folder, twenty tabs, the keyboard in the wrong box after Escape.
- **Undo.** After every kind of change, undo all of it and redo it. The text has to be the same, byte for byte.

## How
1. Choose an area and write down, before trying, what should happen.
2. Drive the real window (`scarlet-window`) and look at the pictures. For text and lists write a random test against a simple truth.
3. Make each bug small: the fewest steps that show it every time. What can't be repeated is a suspicion and is called that.
4. Write it down: **steps, what happens, what should happen, how bad** (loses work or leaks something; stops working; confuses; looks odd), the place in the code if you know it, and the picture or test.
5. A repair comes with a test that failed before. Then look for the same mistake elsewhere in the code.

Not a bug: what `CLAUDE.md` decides on purpose, and what `STATUS.md` tells as a known limit. Say so if the limit hurts more than it was thought to.
