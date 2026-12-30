#!/usr/bin/env python3
"""Takes the joined signs out of the code font: `->`, `--`, `!=` and 63 more become one sign that is one letter wide, and only Windows draws
them. Then a command isn't shown letter for letter, and what stands behind them isn't where the caret is.

  pip install fonttools
  tools/mono-font.py fonts/geist-mono-regular.ttf
"""
import sys
from fontTools.ttLib import TTFont

path = sys.argv[1]
font = TTFont(path, recalcTimestamp=False)
table = font["GSUB"].table
drop = {i for i, r in enumerate(table.FeatureList.FeatureRecord) if r.FeatureTag in ("liga", "clig", "calt", "dlig")}
where = {old: new for new, old in enumerate(i for i in range(len(table.FeatureList.FeatureRecord)) if i not in drop)}
table.FeatureList.FeatureRecord = [r for i, r in enumerate(table.FeatureList.FeatureRecord) if i not in drop]
table.FeatureList.FeatureCount = len(table.FeatureList.FeatureRecord)
for script in table.ScriptList.ScriptRecord:
    for lang in [script.Script.DefaultLangSys] + [r.LangSys for r in script.Script.LangSysRecord]:
        if lang:
            lang.FeatureIndex = [where[i] for i in lang.FeatureIndex if i in where]
            lang.FeatureCount = len(lang.FeatureIndex)
font.save(path)
print(f"{path}: {len(drop)} lists of joined signs taken out")
