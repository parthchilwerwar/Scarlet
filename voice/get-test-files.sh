#!/bin/bash
# Fetches what the tests need into a folder: the speech files for English, and a clip that everybody knows. Every file is from a fixed revision
# and checked by its SHA-256.
#   voice/get-test-files.sh FOLDER
set -euo pipefail
mkdir -p "$1"
cd "$1"
# What a Mac has under this name knows no --status.
if [ "$(uname)" = Darwin ]; then sha256sum() { shasum -a 256 "$@"; }; fi
models=https://huggingface.co/TelegramMessenger/TinyASR/resolve/688bb321efd4609a4ff1378647faba0a6ce4e48e/models
clips=https://huggingface.co/datasets/Xenova/transformers.js-docs/resolve/542437c29cc5273cfd29e25c77696f2b349badd7

fetch() { # address, name, sha256
  if ! echo "$3 *$2" | sha256sum -c --status 2>/dev/null; then
    curl -fsSL --retry 3 --max-time 600 -o "$2.part" "$1"
    echo "$3 *$2.part" | sha256sum -c --status || { echo "$2 is another file than it was" >&2; exit 1; }
    mv -f "$2.part" "$2"
  fi
}

fetch $models/en-ru-uk.tzf.gz en-ru-uk.tzf.gz 5215d4e6c90b9c119f1267862d83833ba5b6ea9c28c5df4ebefe4265e26f2f53
fetch $models/silero_vad.onnx.gz silero_vad.onnx.gz 4f4fd094f7d05a852d037c5c190c91fd2c0b87047f4f788da63ad7322e7fbc13
# Kennedy, 1961.
fetch $clips/jfk.wav en-jfk.wav aa81c2552465568567e670f3823117e633900d16bd6202346a72f3c8464c74c8
echo "And so, my fellow Americans, ask not what your country can do for you, ask what you can do for your country." > en-jfk.txt
for f in en-ru-uk.tzf silero_vad.onnx; do [ -s $f ] || { gzip -dc $f.gz > $f.part && mv -f $f.part $f; }; done
