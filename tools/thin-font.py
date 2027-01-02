#!/usr/bin/env python3
"""Takes out of a font what nothing can ever draw: the names of its signs, and the other shapes of letters that a program has to ask for
(`ss01`, `case`, `tnum` ...), which the toolkit never does. Every character stays, and every letter looks as before.

  pip install fonttools
  tools/thin-font.py fonts/*.ttf          after tools/mono-font.py
"""
import os, sys
from fontTools.subset import Options, Subsetter
from fontTools.ttLib import TTFont

for path in sys.argv[1:]:
    was = os.path.getsize(path)
    font = TTFont(path, recalcTimestamp=False, recalcBBoxes=False)
    chars = set(font.getBestCmap())
    # `layout_features` stays as it is: the lists that are used without being asked for. Whose font it is and its licence stay in it.
    keep = Options(glyph_names=False, notdef_outline=True, hinting=True, recalc_bounds=False, name_IDs=["*"], name_languages=["*"], name_legacy=True, drop_tables=["meta"])
    cut = Subsetter(keep)
    cut.populate(unicodes=chars)
    cut.subset(font)
    font.save(path)
    again = TTFont(path)
    assert set(again.getBestCmap()) == chars, "a character was lost"
    print(f"{path}: {was} to {os.path.getsize(path)} bytes, {len(again.getGlyphOrder())} signs for {len(chars)} characters")
