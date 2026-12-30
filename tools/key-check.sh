#!/usr/bin/env bash
# Talks to the fake service with a made-up key, and looks for that key everywhere it must not be: in the command line of every
# program, in what the programs we start are given, in what the app prints, in its own folder and in the project. A terminal, a hook
# that Git runs at a commit, a language server and a command of the agent write down what they are given, too.
# tools/key-check.sh      (needs ./scarlet, git, Xvfb and xdotool; Linux only)
set -euo pipefail
cd "$(dirname "$0")/.."
key="sk-check-$RANDOM$RANDOM$RANDOM"
dir=$(mktemp -d)
mkdir -p "$dir/project/src" "$dir/state"
printf 'fn main() {}\n' > "$dir/project/src/main.rs"
git -C "$dir/project" init -q -b main
git -C "$dir/project" config user.name T
git -C "$dir/project" config user.email t@example.com
git -C "$dir/project" config commit.gpgsign false
printf '#!/bin/sh\nenv > "%s/state/hook"\n' "$dir" > "$dir/project/.git/hooks/pre-commit"
chmod +x "$dir/project/.git/hooks/pre-commit"
mkdir -p "$dir/bin" "$dir/state/scarlet"
printf '#!/bin/sh\nenv > "%s/state/server"\ncat > "%s/state/server-heard"\n' "$dir" "$dir" > "$dir/bin/rust-analyzer"
chmod +x "$dir/bin/rust-analyzer"
echo "$dir/project" > "$dir/state/scarlet/trusted"
FAKE_AI_KEY=$key python3 tools/fake-ai.py > "$dir/url" & server=$!
trap 'kill $server 2>/dev/null || true' EXIT
for _ in $(seq 50); do [ -s "$dir/url" ] && break; sleep 0.1; done

# Looks twenty times a second while the app is busy. What it finds and which curl it saw goes to files.
watch_programs() {
    while [ ! -e "$dir/done" ]; do
        for p in /proc/[0-9]*; do
            if tr '\0' ' ' < "$p/cmdline" 2>/dev/null | grep -qF -- "$key"; then echo "command line of ${p#/proc/}: $(cat "$p/comm" 2>/dev/null)" >> "$dir/found"; fi
            if [ "$(cat "$p/comm" 2>/dev/null)" = curl ]; then
                echo "${p#/proc/}" >> "$dir/curls"
                if tr '\0' '\n' < "$p/environ" 2>/dev/null | grep -qF -- "$key"; then echo "surroundings of curl ${p#/proc/}" >> "$dir/found"; fi
            fi
        done
        sleep 0.05
    done
} 2>/dev/null

talk() { # the key the app has, the model, the picture
    SCARLET_AI_URL=$(cat "$dir/url") SCARLET_AI_KEY=$1 SCARLET_AI_MODEL=$2 XDG_STATE_HOME="$dir/state" APP="./scarlet $dir/project" \
        bash tools/drive.sh "$dir/$3.png" 1280x800 -- "key ctrl+l" "type hello" "key Return" "sleep 2" "key ctrl+q" "sleep 0.5" >> "$dir/said" 2>&1 || true
}
watch_programs & eyes=$!
talk "$key" endless right
talk "$key" locked locked
talk "$key-wrong" good wrong
# "+" behind "Not staged", then the message; and after that a terminal.
PATH="$dir/bin:$PATH" SCARLET_AI_KEY=$key XDG_STATE_HOME="$dir/state" APP="./scarlet $dir/project" SETTLE=2 bash tools/drive.sh "$dir/commit.png" 1280x800 -- \
    "key ctrl+shift+g" "sleep 0.5" "mousemove 226 148 click 1" "sleep 1" "mousemove 100 59 click 1" "type first" "key Return" "sleep 1" \
    "key ctrl+p" "type main.rs" "key Return" "sleep 1.5" "key ctrl+grave" "sleep 1.5" "type env > $dir/state/shell" "key Return" "sleep 1" "key ctrl+q" "sleep 0.5" >> "$dir/said" 2>&1 || true
# A command of the agent, after a press on "Run".
SCARLET_AI_URL=$(cat "$dir/url") SCARLET_AI_KEY=$key SCARLET_AI_MODEL=steps XDG_STATE_HOME="$dir/state" APP="./scarlet $dir/project" bash tools/drive.sh "$dir/run.png" 1280x800 -- \
    "key ctrl+l" "type {\"steps\": [[[\"run_command\", {\"command\": \"env > $dir/state/command\", \"why\": \"To look.\"}]]]}" "key Return" "sleep 2" "mousemove 992 616 click 1" "sleep 2" "key ctrl+q" "sleep 0.5" >> "$dir/said" 2>&1 || true
touch "$dir/done"; wait $eyes || true

grep -rlF -- "$key" "$dir/state" "$dir/project" "$dir/said" >> "$dir/found" 2>/dev/null || true
seen=$(sort -u "$dir/curls" 2>/dev/null | wc -l)
kept=$(find "$dir/state" -name '*.jsonl' | wc -l)
echo "curl was seen $seen times, $kept talks were kept; what is left is in $dir"
[ "$seen" -ge 1 ] && [ "$kept" -ge 1 ] || { echo "The check didn't reach the service, so it says nothing."; exit 1; }
[ -s "$dir/state/hook" ] && [ -s "$dir/state/shell" ] && [ -s "$dir/state/server" ] && [ -s "$dir/state/server-heard" ] && [ -s "$dir/state/command" ] || { echo "The hook, the terminal, the command or the server didn't write anything, so that part says nothing."; exit 1; }
if [ -s "$dir/found" ]; then echo "THE KEY WAS FOUND:"; sort "$dir/found" | uniq -c; exit 1; fi
echo "The key was nowhere to be found."
