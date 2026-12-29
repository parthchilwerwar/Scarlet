#!/usr/bin/env bash
# Opens the real window on a pretend screen, runs the xdotool steps given as arguments, and takes a picture.
# A step may also be "sleep 1", "shot other.png" or "sh COMMAND".
# tools/drive.sh out.png 1280x800 -- "mousemove 400 176 click 1" "type hello" ...      (APP="./scarlet folder" to change the program)
set -euo pipefail
out=$1; size=$2; shift 3
app=${APP:-./scarlet}
n=$((90 + RANDOM % 900))
Xvfb ":$n" -screen 0 "$((${size%x*} + 20))x$((${size#*x} + 20))x24" >/dev/null 2>&1 &
xvfb=$!
trap 'kill "$pid" 2>/dev/null || true; kill "$xvfb" 2>/dev/null || true' EXIT
pid=$xvfb
export DISPLAY=":$n"
unset WAYLAND_DISPLAY
for _ in $(seq 50); do xdotool getdisplaygeometry >/dev/null 2>&1 && break; sleep 0.1; done
$app & pid=$!
win=""
for _ in $(seq 100); do win=$(xdotool search --onlyvisible --name Scarlet 2>/dev/null | head -1) && [ -n "$win" ] && break; sleep 0.1; done
[ -n "$win" ] || { echo "no window" >&2; exit 1; }
sleep "${SETTLE:-1}"
xdotool windowfocus "$win" || true
for step in "$@"; do
    # shellcheck disable=SC2086
    case "$step" in type\ *) xdotool type --delay 30 "${step#type }";; sleep\ *) sleep "${step#sleep }";; shot\ *) import -window root "${step#shot }";; sh\ *) bash -c "${step#sh }";; *) xdotool $step;; esac
    sleep 0.2
done
import -window root "$out"
kill -0 "$pid" 2>/dev/null && echo "window still running" || { echo "program ended early" >&2; exit 1; }
