"""Makes voice/models.json: every file with speech models that the pinned TinyASR can read, with sizes, SHA-256 and the names of its languages.

    python3 -I voice/list-models.py            what Hugging Face says about the files (a few seconds)
    python3 -I voice/list-models.py --unpack   also loads each file once (1.3 GB, nothing is kept), checks it, and adds size and SHA-256 of what is in it

The revision is fixed, so that the files can't change under us. For newer ones, change it here, run with --unpack, and try the tests.
"""
import hashlib
import json
import pathlib
import sys
import urllib.request
import zlib

REPOSITORY = "TelegramMessenger/TinyASR"
REVISION = "688bb321efd4609a4ff1378647faba0a6ce4e48e"
# tinyasr_version() of the commit in get-tinyasr.sh. Files that ask for more are left out.
LIBRARY = 10
SITE = "https://huggingface.co"
ADDRESS = f"{SITE}/{REPOSITORY}/resolve/{REVISION}/"

NAMES = {
    "af": "Afrikaans", "am": "Amharic", "ar": "Arabic", "ar-DZ": "Arabic (Algeria)", "ar-EG": "Arabic (Egypt)", "ar-Gulf": "Arabic (Gulf)",
    "ar-IQ": "Arabic (Iraq)", "ar-LY": "Arabic (Libya)", "ar-Levantine": "Arabic (Levant)", "ar-MA": "Arabic (Morocco)", "ar-MR": "Arabic (Mauritania)",
    "ar-SD": "Arabic (Sudan)", "ar-TN": "Arabic (Tunisia)", "ar-YE": "Arabic (Yemen)", "as": "Assamese", "az": "Azerbaijani", "ba": "Bashkir",
    "be": "Belarusian", "bg": "Bulgarian", "bn": "Bengali", "bs": "Bosnian", "cs": "Czech", "da": "Danish", "de": "German", "el": "Greek",
    "en": "English", "es": "Spanish", "et": "Estonian", "fa": "Persian", "fi": "Finnish", "fr": "French", "gu": "Gujarati", "he": "Hebrew",
    # "hi" writes English words in Latin letters, as people do who talk about code; "hi-Deva" writes them in Devanagari too.
    "hi": "Hindi (with English words)", "hi-Deva": "Hindi (all in Devanagari)", "hr": "Croatian", "hu": "Hungarian", "hy": "Armenian",
    "id": "Indonesian", "is": "Icelandic", "it": "Italian", "ja": "Japanese", "ja-Hira": "Japanese (Hiragana)", "ja-Kana": "Japanese (Katakana)",
    "ka": "Georgian", "kk": "Kazakh", "km": "Khmer", "kn": "Kannada", "ko": "Korean", "ku-Kurmanji": "Kurdish (Kurmanji)", "ku-Sorani": "Kurdish (Sorani)",
    "ky": "Kyrgyz", "lo": "Lao", "lt": "Lithuanian", "lv": "Latvian", "mk": "Macedonian", "ml": "Malayalam", "mn": "Mongolian",
    "mr": "Marathi (with English words)", "mr-Deva": "Marathi (all in Devanagari)", "ms": "Malay", "my": "Burmese", "nl": "Dutch",
    "no-Bokmål": "Norwegian (Bokmål)", "no-Nynorsk": "Norwegian (Nynorsk)", "or": "Odia", "pa": "Punjabi", "pl": "Polish", "pt": "Portuguese",
    "ro": "Romanian", "ru": "Russian", "si": "Sinhala", "sk": "Slovak", "sl": "Slovenian", "sq": "Albanian", "sr": "Serbian (Cyrillic)",
    "sr-Latn": "Serbian (Latin)", "sv": "Swedish", "ta": "Tamil", "te": "Telugu", "tg": "Tajik", "th": "Thai", "tk": "Turkmen", "tr": "Turkish",
    "tt": "Tatar", "uk": "Ukrainian", "ur": "Urdu", "uz-Cyrl": "Uzbek (Cyrillic)", "uz-Latin-Russian": "Uzbek (Latin, Russian)", "uz-Latn": "Uzbek (Latin)",
    "vi": "Vietnamese", "yue": "Cantonese", "zh-Hans": "Chinese (Simplified)", "zh-Hant": "Chinese (Traditional)",
}


def get(address):
    return urllib.request.urlopen(urllib.request.Request(address, headers={"User-Agent": "list-models"}), timeout=120)


def resolve(entries):
    """INTEGRATION.md, "The version rule": for each code the newest file that this library can read."""
    best = {}
    for e in entries:
        if e["version"] <= LIBRARY:
            for code in e["languages"]:
                if code not in best or e["version"] > best[code]["version"]:
                    best[code] = e
    return best


def unpacked(address, size, sha256):
    packed, inside, n, k = hashlib.sha256(), hashlib.sha256(), 0, 0
    d = zlib.decompressobj(31)
    with get(address) as r:
        while piece := r.read(1 << 20):
            packed.update(piece)
            n += len(piece)
            out = d.decompress(piece)
            inside.update(out)
            k += len(out)
    out = d.flush()
    inside.update(out)
    k += len(out)
    if (n, packed.hexdigest()) != (size, sha256) or not d.eof or d.unused_data:
        sys.exit(f"{address} isn't what Hugging Face says it is")
    return k, inside.hexdigest()


here = pathlib.Path(__file__).resolve().parent
with get(f"{SITE}/api/models/{REPOSITORY}/tree/{REVISION}/models?expand=false") as r:
    files = {f["path"]: f for f in json.load(r)}
with get(ADDRESS + "models.json") as r:
    best = resolve(json.load(r))

helpers = {"tinylid", "tinypar", "silero-vad"}
packs, by_path = [], {}
for code, e in best.items():
    if code in helpers and code != "silero-vad":
        continue
    path = e["model"].split("/resolve/main/", 1)[1]
    if path not in by_path:
        f = files[path]
        pack = {"file": pathlib.PurePosixPath(path).name.removesuffix(".gz"), "packed": {"size": f["lfs"]["size"], "sha256": f["lfs"]["oid"]}}
        if "--unpack" in sys.argv:
            size, sha256 = unpacked(ADDRESS + path, f["lfs"]["size"], f["lfs"]["oid"])
            pack["unpacked"] = {"size": size, "sha256": sha256}
            print(f"{pack['file']}: {size} bytes", file=sys.stderr, flush=True)
        by_path[path] = pack
        if code == "silero-vad":
            vad = pack
        else:
            pack["languages"] = []
            packs.append(pack)
    if code != "silero-vad":
        by_path[path]["languages"].append({"code": code, "name": NAMES[code]})

# Written by hand, so that each file is one line.
line = lambda x: json.dumps(x, ensure_ascii=False)
text = f"""{{
  "made by": "voice/list-models.py",
  "library": {LIBRARY},
  "revision": {line(REVISION)},
  "address": {line(ADDRESS + "models/")},
  "ending": ".gz",
  "vad": {line(vad)},
  "packs": [
    {(chr(10) + "    ").join(line(p) + ("," if p is not packs[-1] else "") for p in packs)}
  ]
}}
"""
json.loads(text)
(here / "models.json").write_text(text, encoding="utf-8")
print(f"{len(packs)} files, {sum(len(p['languages']) for p in packs)} languages and variants, {sum(p['packed']['size'] for p in packs) / 1e6:.0f} MB in all", file=sys.stderr)
