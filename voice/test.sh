#!/bin/bash
# Tries the finished program as Scarlet uses it: with sound files, with a pretend microphone, and with everything that can go wrong.
#   voice/test.sh PROGRAM FOLDER [--more]
# FOLDER: see get-test-files.sh, which fills it. More clips may lie there: en-NAME.wav with what is said in en-NAME.txt.
# The microphone needs PulseAudio (apt: pulseaudio pulseaudio-utils); without it that part is left out, and the end says so.
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
program=$1 folder=$2
shift 2

if ! command -v pulseaudio >/dev/null || ! command -v paplay >/dev/null; then
  python3 -I "$here/test.py" "$program" "$folder" "$@"
  echo "PulseAudio isn't installed: nothing was tried with a microphone."
  exit 0
fi

# A sound server of its own, away from the one that somebody may be using. What is played on its only output is what its microphone hears.
export PULSE_RUNTIME_PATH=$(mktemp -d) PULSE_STATE_PATH=$(mktemp -d)
export PULSE_SERVER=unix:$PULSE_RUNTIME_PATH/native
pulseaudio -n --daemonize=no --exit-idle-time=-1 --use-pid-file=no --log-level=error \
  --load="module-native-protocol-unix socket=$PULSE_RUNTIME_PATH/native" \
  --load="module-null-sink sink_name=pretend rate=48000" 2>"$PULSE_RUNTIME_PATH/log" &
server=$!
trap 'kill $server 2>/dev/null || true; rm -rf "$PULSE_RUNTIME_PATH" "$PULSE_STATE_PATH"' EXIT
for _ in $(seq 50); do pactl info >/dev/null 2>&1 && break; sleep 0.1; done
pactl set-default-source pretend.monitor || { cat "$PULSE_RUNTIME_PATH/log"; exit 1; }
python3 -I "$here/test.py" "$program" "$folder" --pulse "$@"
