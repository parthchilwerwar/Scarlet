#!/bin/sh
# Plays `secret-tool`, for tests: a file for each key, beside itself. It writes down how it was called ("called") and what its
# surroundings held ("around"), for a key must be in neither. A file "locked" makes it refuse to change anything. As the real one
# does, it says why when it can't, and nothing when there is no such key.
d=${0%/*}
printf '%s\n' "$0 $*" >> "$d/called"
env >> "$d/around"
for name; do :; done
case $1 in
store | clear)
    if [ -e "$d/locked" ]; then
        echo "secret-tool: Cannot do that to a locked object" >&2
        exit 1
    fi
    ;;
esac
case $1 in
store) cat > "$d/kept-$name" ;;
lookup) if [ -e "$d/kept-$name" ]; then cat "$d/kept-$name"; else exit 1; fi ;;
clear) rm -f "$d/kept-$name" ;;
esac
