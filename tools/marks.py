#!/usr/bin/env python3
"""Writes text/marks.blood: which letter and mark are one letter together, by the rules of Unicode.      python3 tools/marks.py"""
import os
import unicodedata as u

by = {}
for c in map(chr, [*range(0x80, 0xAC00), *range(0xE000, 0x110000)]):
    parts = u.decomposition(c).split()
    # Those with three parts are made of one with two. Some are never put together again, as क़.
    if len(parts) == 2 and parts[0][0] != "<" and u.normalize("NFC", c) == c:
        a, b = (chr(int(x, 16)) for x in parts)
        by.setdefault(b, []).append(a + c)
with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../text/marks.blood"), "w", encoding="utf-8", newline="\n") as f:
    f.write(f"/// Written by `tools/marks.py` from Unicode {u.unidata_version}: a mark, its class, and the letters that it makes another one of, each with that one behind it.\n")
    f.write(f"namespace scarlet.text\n\npriv const MARKS: [(u32, u8, str); {len(by)}] = [\n")
    for b in sorted(by):
        f.write(f'    (0x{ord(b):04x}, {u.combining(b)}, "{"".join(sorted(by[b]))}")\n')
    f.write("]\n")
