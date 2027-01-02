#!/bin/bash
# mac-pictures.sh PICTURE...: writes pictures into the log, for whoever can read the log but can't fetch files.
# Each line has the name, its number, how many there are, and a part of the picture as base64; the log swallows a line now and then.
set -euo pipefail
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
for p in "$@"; do
  [ -s "$p" ] || { echo "no picture: $p"; continue; }
  name=$(basename "${p%.*}")
  sips -s format jpeg -s formatOptions "${QUALITY:-70}" ${WIDTH:+--resampleWidth "$WIDTH"} "$p" --out "$tmp/p.jpg" > /dev/null
  base64 -i "$tmp/p.jpg" -b 3000 > "$tmp/p.txt"
  awk -v name="$name" -v all="$(awk 'END { print NR }' "$tmp/p.txt")" '{ printf "jpg:%s:%d/%d:%s\n", name, NR, all, $0 }' "$tmp/p.txt"
done
