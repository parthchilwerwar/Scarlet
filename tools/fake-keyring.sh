#!/bin/sh
# Plays `secret-tool`, for tests: a file for each key, beside itself. It writes down how it was called ("called") and what its
# surroundings held ("around"), for a key must be in neither. A file "locked" makes it refuse.
d=${0%/*}
printf '%s\n' "$0 $*" >> "$d/called"
env >> "$d/around"
for name; do :; done
case $1 in
store)
    if [ -e "$d/locked" ]; then exit 1; fi
    cat > "$d/kept-$name"
    ;;
lookup) cat "$d/kept-$name" ;;
clear) rm "$d/kept-$name" ;;
esac
