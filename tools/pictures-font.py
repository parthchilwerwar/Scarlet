#!/usr/bin/env python3
"""Makes one font out of several, so that pictures made on Linux show Hindi, Tamil, Japanese and emoji.

Blood's Linux text code knows a single substitute font, "DejaVu Sans"; Windows asks the system for one per script. This is only
for looking at pictures here: nothing of it goes into the program.

    python3 tools/pictures-font.py OUT_DIR EMOJI.woff2 [FONT.ttf ...]     needs: pip install fonttools brotli
    FONTCONFIG_FILE=OUT_DIR/fonts.conf ./scarlet --shot shot.png 1280 800 world

EMOJI is noto-emoji-emoji-400-normal.woff2 of the npm package @fontsource/noto-emoji."""
import pathlib, sys
from fontTools.merge import Merger
from fontTools.subset import Options, Subsetter
from fontTools.ttLib import TTFont
from fontTools.ttLib.scaleUpem import scale_upem

NOTO = "/usr/share/fonts/truetype/noto/"
FONTS = [NOTO + "NotoSans-Regular.ttf", NOTO + "NotoSansDevanagari-Regular.ttf", NOTO + "NotoSansTamil-Regular.ttf"]
KEEP = {"GlyphOrder", "head", "hhea", "maxp", "OS/2", "hmtx", "cmap", "loca", "glyf", "name", "post", "GSUB", "GPOS", "GDEF"}

out = pathlib.Path(sys.argv[1])
out.mkdir(parents=True, exist_ok=True)
parts, seen = [], set()
for i, path in enumerate(FONTS + sys.argv[3:] + [sys.argv[2]]):
    f = TTFont(path)
    f.flavor = None
    chars = set(f.getBestCmap()) - seen
    seen |= chars
    o = Options(layout_features=["*"], hinting=False, notdef_outline=True, drop_tables=[])
    s = Subsetter(o)
    s.populate(unicodes=chars)
    s.subset(f)
    if f["head"].unitsPerEm != 1000:
        scale_upem(f, 1000)
    for t in list(f.keys()):
        if t not in KEEP:
            del f[t]
    part = out / f"part{i}.ttf"
    f.save(part)
    parts.append(str(part))
font = Merger().merge(parts)
for n in font["name"].names:
    if n.nameID in (1, 4, 16):
        n.string = "DejaVu Sans"
font.save(out / "wide.ttf")
for p in parts:
    pathlib.Path(p).unlink()
(out / "fonts.conf").write_text(f"""<?xml version="1.0"?>
<!DOCTYPE fontconfig SYSTEM "fonts.dtd">
<fontconfig><dir>{out.resolve()}</dir><cachedir>{out.resolve()}/cache</cachedir></fontconfig>
""")
