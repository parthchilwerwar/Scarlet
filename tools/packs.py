#!/usr/bin/env python3
"""Writes app/packs.blood: which file of TinyASR understands which language, how large it is and what it has to be.

  python3 -I tools/packs.py MODELS.json      (the file of that name in TinyASR's sources)

Sizes and SHA-256 come from Hugging Face, for one fixed revision, so that the same bytes are fetched for ever. After a new version of TinyASR
change REVISION and VERSION here, and build the listening program anew (voice/)."""
import json, os, subprocess, sys

REVISION = "688bb321efd4609a4ff1378647faba0a6ce4e48e"
VERSION = 10  # what tinyasr_version() says in voice/
NAMES = dict(x.split("=") for x in """en=English;ru=Russian;uk=Ukrainian;es=Spanish;it=Italian;pt=Portuguese;fr=French;de=German;pl=Polish;cs=Czech;sk=Slovak;nl=Dutch;sv=Swedish
no-Bokmål=Norwegian (Bokmål);no-Nynorsk=Norwegian (Nynorsk);da=Danish;is=Icelandic;af=Afrikaans;ro=Romanian;sq=Albanian;hu=Hungarian;fi=Finnish;et=Estonian;el=Greek;bg=Bulgarian
sr=Serbian;sr-Latn=Serbian (Latin letters);hr=Croatian;bs=Bosnian;sl=Slovenian;mk=Macedonian;be=Belarusian;lt=Lithuanian;lv=Latvian;hi=Hindi (Latin letters);hi-Deva=Hindi
mr=Marathi (Latin letters);mr-Deva=Marathi;ur=Urdu;bn=Bengali;gu=Gujarati;pa=Punjabi;si=Sinhala;or=Odia;as=Assamese;ta=Tamil;te=Telugu;kn=Kannada;ml=Malayalam;zh-Hans=Chinese (simplified)
zh-Hant=Chinese (traditional);ja=Japanese;ja-Hira=Japanese (Hiragana);ja-Kana=Japanese (Katakana);yue=Cantonese;ko=Korean;ar=Arabic;ar-EG=Arabic (Egypt);ar-Levantine=Arabic (Levant)
ar-Gulf=Arabic (Gulf);ar-IQ=Arabic (Iraq);ar-MA=Arabic (Morocco);ar-DZ=Arabic (Algeria);ar-TN=Arabic (Tunisia);ar-LY=Arabic (Libya);ar-SD=Arabic (Sudan);ar-YE=Arabic (Yemen)
ar-MR=Arabic (Mauritania);fa=Persian;am=Amharic;ku-Kurmanji=Kurdish (Kurmanji);ku-Sorani=Kurdish (Sorani);he=Hebrew;id=Indonesian;ms=Malay;vi=Vietnamese;th=Thai;lo=Lao;my=Burmese;km=Khmer
tr=Turkish;az=Azerbaijani;uz-Latn=Uzbek;uz-Latin-Russian=Uzbek with Russian;uz-Cyrl=Uzbek (Cyrillic letters);kk=Kazakh;ky=Kyrgyz;tg=Tajik;tk=Turkmen;mn=Mongolian;tt=Tatar;ba=Bashkir
ka=Georgian;hy=Armenian""".replace("\n", ";").split(";"))

def main():
    url = f"https://huggingface.co/api/models/TelegramMessenger/TinyASR/tree/{REVISION}/models?recursive=1"
    got = json.loads(subprocess.run(["curl", "-fsS", "--max-time", "60", url], check=True, capture_output=True).stdout)
    there = {x["path"].split("/")[-1]: (x["size"], x["lfs"]["oid"]) for x in got if x.get("lfs")}
    packs, all_, seen = [], [], set()
    with open(sys.argv[1]) as f:
        entries = json.load(f)
    for e in entries:
        file = e["model"].split("/")[-1]
        codes = [c for c in e["languages"] if c not in seen]
        if e["version"] > VERSION or not file.endswith(".tzf.gz") or not codes:
            continue
        seen.update(codes)
        packs.append((file[:-3], *there[file]))
        all_ += [(c, NAMES[c], len(packs) - 1) for c in codes]
    vad = there["silero_vad.onnx.gz"]
    all_.sort(key=lambda x: (x[1] != "English", x[1]))
    out = f'''/// Which languages Scarlet can listen to, and the files for it. Written by `tools/packs.py` from TinyASR's own list; don't change it by hand.
namespace scarlet

/// A file to fetch: what it is called without `.gz`, how large it is packed, and the SHA-256 of that.
@derive(Eq, Show)
pub struct Pack {{ pub file: str, pub size: u64, pub sum: str }}

const PACKS_AT: str = "https://huggingface.co/TelegramMessenger/TinyASR/resolve/{REVISION}/models/"
/// Hears whether anybody speaks. Every language needs it.
const VAD: Pack = Pack {{ file: "silero_vad.onnx", size: {vad[0]}, sum: "{vad[1]}" }}
const PACKS: [Pack; {len(packs)}] = [
'''
    for file, size, sum_ in packs:
        out += f'    Pack {{ file: "{file}", size: {size}, sum: "{sum_}" }},\n'
    out += f"]\n/// What the listening program calls a language, its name, and the place of its file in `PACKS`.\nconst HEARD: [(str, str, u64); {len(all_)}] = [\n"
    for c, name, i in all_:
        out += f'    ("{c}", "{name}", {i}),\n'
    out += "]\n"
    with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "app", "packs.blood"), "w") as f:
        f.write(out)
    print(f"{len(packs)} files for {len(all_)} languages")

main()
