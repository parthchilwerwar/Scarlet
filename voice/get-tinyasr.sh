#!/bin/bash
# Fetches the sources of Telegram's TinyASR into voice/tinyasr: exactly one commit, which Git checks by its number, and only the code (1 MB).
# Cargo could do it by itself, but it would load the whole history with every model that ever was in it: 3.3 GB.
set -euo pipefail
commit=82df8aaa266baacd80f54f80459028dd24e55b31
cd "$(dirname "$0")"
if [ "$(git -C tinyasr rev-parse HEAD 2>/dev/null)" = "$commit" ] && [ -z "$(git -C tinyasr status --porcelain)" ]; then
  exit 0
fi
mkdir -p tinyasr
cd tinyasr
# A folder of its own, or Git would take the one of Scarlet around it.
[ -d .git ] || git init -q
git config core.autocrlf false
git remote get-url origin >/dev/null 2>&1 || git remote add origin https://github.com/dkaraush/tinyasr
# By its input: as arguments Git for Windows would take them for paths of its own folder.
printf '%s\n' /src/ /include/ /Cargo.toml /LICENSE | git sparse-checkout set --no-cone --stdin
git fetch -q --depth 1 --filter=blob:none origin "$commit"
git checkout -q -f "$commit"
echo "TinyASR $commit is in voice/tinyasr"
