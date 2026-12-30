#!/usr/bin/env bash
# Talks to the fake service with a made-up key, and looks for that key everywhere it must not be: in the command line of every
# program, in what the programs we start are given, in what the app prints, in its own folder and in the project. A terminal, a hook
# that Git runs at a commit, a language server, a command of the agent and a made-up keyring write down what they are given, too.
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

# Looks many times a second at every program there is. What it finds and which curl it saw goes to files.
printf '%s' "$key" > "$dir/key"
watch_programs() {
    python3 - "$dir" <<'EOF_WATCH'
import os, sys, time

dir = sys.argv[1]
key = open(f"{dir}/key", "rb").read()

def read(pid, what):
    try:
        with open(f"/proc/{pid}/{what}", "rb") as f:
            return f.read()
    except OSError:
        return b""

with open(f"{dir}/found", "a") as found, open(f"{dir}/curls", "a") as curls, open(f"{dir}/passes", "w") as passes:
    while not os.path.exists(f"{dir}/done"):
        for pid in filter(str.isdigit, os.listdir("/proc")):
            line = read(pid, "cmdline")
            name = line.split(b"\0")[0].rsplit(b"/", 1)[-1].decode(errors="replace")
            if key in line:
                print(f"command line of {name}", file=found, flush=True)
            if name in ("curl", "secret-tool"):
                around = read(pid, "environ")
                # Other windows on this computer have a curl too.
                if dir.encode() in around:
                    print(f"{name} {pid}", file=curls, flush=True)
                if key in around:
                    print(f"surroundings of {name}", file=found, flush=True)
        passes.write(".")
        time.sleep(0.005)
EOF_WATCH
}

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
# On the page of settings: a service of its own with its key, which is typed from a file. Then a test, Save, and a question; and after
# another start one more, for which the key has to come out of the keyring.
mkdir -p "$dir/ring" "$dir/state2" && cp tools/fake-keyring.sh "$dir/ring/secret-tool"
page() { PATH="$dir/ring:$PATH" XDG_STATE_HOME="$dir/state2" APP="./scarlet $dir/project" bash tools/drive.sh "$dir/$1.png" 1280x800 -- "${@:2}" "key ctrl+q" "sleep 0.5" >> "$dir/said" 2>&1 || true; }
page page "key ctrl+comma" "sleep 0.5" "mousemove 675 415 click 1" "sleep 0.5" "type $(cat "$dir/url")" "key Tab" "sh xdotool type --delay 30 --file $dir/key" "key Tab" "type locked" \
    "key Tab Tab" "key ctrl+s" "sleep 1" "shot $dir/saved.png" "key Escape" "key ctrl+l" "type hello" "key Return" "sleep 2"
page again "key ctrl+l" "type hello" "key Return" "sleep 2"
touch "$dir/done"; wait $eyes || true

grep -rlF -- "$key" "$dir/state" "$dir/state2" "$dir/project" "$dir/said" "$dir/ring/called" "$dir/ring/around" >> "$dir/found" 2>/dev/null || true
seen=$(sort -u "$dir/curls" 2>/dev/null | grep -c '^curl ' || true)
kept=$(find "$dir/state" -name '*.jsonl' | wc -l)
echo "In $(wc -c < "$dir/passes") looks curl was seen $seen times; $kept talks were kept; what is left is in $dir"
[ "$seen" -ge 3 ] && [ "$kept" -ge 1 ] || { echo "The check didn't reach the service, so it says nothing."; exit 1; }
[ -s "$dir/state/hook" ] && [ -s "$dir/state/shell" ] && [ -s "$dir/state/server" ] && [ -s "$dir/state/server-heard" ] && [ -s "$dir/state/command" ] || { echo "The hook, the terminal, the command or the server didn't write anything, so that part says nothing."; exit 1; }
# The model "locked" answers with the key only: once with the one just typed, once with the one out of the keyring.
[ -s "$dir/state2/scarlet/settings.json" ] && [ "$(cat "$dir"/ring/kept-*)" = "$key" ] && [ "$(cat "$dir"/state2/scarlet/chats/*/*.jsonl | grep -c 'Here is')" -eq 2 ] ||
    { echo "The page of settings didn't keep the service and its key, or the key didn't come back, so that part says nothing."; exit 1; }
if [ -s "$dir/found" ]; then echo "THE KEY WAS FOUND:"; sort "$dir/found" | uniq -c; exit 1; fi
echo "The key was nowhere to be found."
