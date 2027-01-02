#!/usr/bin/env bash
# Drives the real window on a Mac with keys and the mouse, as a person would, and looks at what is on the disk afterwards. For the workflow's
# computer: it takes the keyboard, so don't run it while working.      bash tools/try-mac.sh dist/Scarlet.app pictures [PART...]
set -uo pipefail
app=$(cd "$1" && pwd) || exit 1; mkdir -p "$2"; pictures=$(cd "$2" && pwd); shift 2
parts=${*:-"first menus strip code agent hands folder keys close"}
tools=$(cd "$(dirname "$0")" && pwd)
at=$(mktemp -d /tmp/scarlet-try.XXXXXX); at=$(cd "$at" && pwd -P)
bad=0; n=0; pid=0; ai=0
hand="$at/mac-hand"
clang -O2 -Wall -framework ApplicationServices -o "$hand" "$tools/mac-hand.c" || exit 1

say() { # say OK? WORDS
  local line; if [ "$1" = 0 ]; then line="ok     $2"; else line="FAILED $2"; bad=$((bad + 1)); fi
  echo "$line"; [ -n "${GITHUB_STEP_SUMMARY:-}" ] && echo "- $line" >> "$GITHUB_STEP_SUMMARY"; return 0
}
is() { local words=$1; shift; "$@"; say $? "$words"; }         # is "words" COMMAND...
no() { ! "$@"; }
until_() { local end=$((SECONDS + $1)); shift; while [ $SECONDS -lt $end ]; do "$@" && return 0; sleep 0.1; done; return 1; }
look() { # A picture of the whole screen, and into the log for whoever can't fetch files.
  n=$((n + 1)); local p; p="$pictures/$(printf %02d $n)-$1.png"
  screencapture -x "$p"
  [ -n "${PICTURES_IN_LOG:-}" ] && { echo "::group::picture $(basename "$p")"; bash "$tools/mac-pictures.sh" "$p"; echo "::endgroup::"; }
  return 0
}
keys() { "$hand" "$@" "sleep 400"; }
file_is() { [ "$(cat "$1" 2> /dev/null; echo .)" = "$2." ]; }   # with every line end
has() { grep -qF -- "$2" "$1" 2> /dev/null; }
runs() { kill -0 "$1" 2> /dev/null; }
command_() { keys "press cmd+shift+p" "sleep 300" "type $1" "sleep 400" "press enter" "sleep ${2:-500}"; }
talk() { find "$APPDATA/Scarlet/chats" -name '*.jsonl' -print0 2> /dev/null | xargs -0 ls -t 2> /dev/null | head -1 | while read -r f; do cat "$f"; done; }
talk_has() { talk | grep -qF -- "$1"; }
where() { "$hand" "window $pid" 2> /dev/null; }
# Starts it as the Finder does, with no more surroundings than that gives it.
start() { # start NAME PATH [VARIABLE=VALUE...]
  local name=$1 path=$2; shift 2
  local env=(--env "APPDATA=$APPDATA"); for x in "$@"; do env+=(--env "$x"); done
  before=$(pgrep -x Scarlet | tr '\n' ' ')
  # Not this shell's: `open` hands on what is in its environment.
  env -i HOME="$HOME" USER="${USER:-$(id -un)}" TMPDIR="$TMPDIR" PATH=/usr/bin:/bin:/usr/sbin:/sbin /usr/bin/open -n "${env[@]}" --stderr "$pictures/errors-$name.txt" "$app" --args "$path"
  until_ 20 newcomer || { say 1 "Scarlet starts"; return 1; }
  until_ 30 where > "$at/where" || { say 1 "a window opens"; cat "$pictures/errors-$name.txt"; return 1; }
  sleep 2
}
newcomer() { for p in $(pgrep -x Scarlet); do case " $before" in *" $p "*) ;; *) pid=$p; return 0;; esac; done; return 1; }
quit() { # quit NAME: by ⌘Q
  keys "press cmd+q" "sleep 1500"
  if until_ 10 no runs "$pid"; then say 0 "⌘Q ends it"; else look "left-$1"; say 1 "⌘Q ends it"; kill -9 "$pid"; fi
  cat "$pictures/errors-$1.txt"
}
of_ai() { AI_PORT=$1; shift; env "$@" python3 "$tools/fake-ai.py" "$AI_PORT" > "$at/ai-$AI_PORT.txt" 2>&1 & ai=$!; until_ 10 has "$at/ai-$AI_PORT.txt" http; }

one="$at/first folder"; two="$at/second"
mkdir -p "$one/src" "$two"
printf one > "$one/hello.txt"; printf two > "$two/other.txt"
rust=$'// नमस्ते 👋 你好\nfn main() {\n    for i in 0..files.len() - 1 {\n        show(i);\n    }\n    Ok(())\n}\n'
printf %s "$rust" > "$one/src/main.rs"; printf 'files\n' > "$one/README.md"
git -C "$one" init -q -b main; git -C "$one" add .
git -C "$one" -c user.name=Try -c user.email=try@example.invalid commit -q -m start
export APPDATA="$at/app"
of_ai 18765 || echo "no service"
"$hand" "move 5 400"
open_first() { [ "$pid" != 0 ] && runs "$pid" || start first "$one" SCARLET_AI_URL=http://127.0.0.1:18765/v1 SCARLET_AI_MODEL=helper; }

first() {
  open_first || return
  say 0 "a window opens: number, place and size $(cat "$at/where")"
  look start
  keys "press cmd+p" "type hello" "sleep 500"; look picker; keys "press enter" "sleep 800" "type typed "
  is "typing alone changes nothing on the disk" file_is "$one/hello.txt" one
  look typed
  keys "press cmd+s" "sleep 1000"
  is "⌘S saves" until_ 5 file_is "$one/hello.txt" "typed one"
  keys "press cmd+right" "type  more" "press opt+backspace" "press cmd+backspace" "type again" "press cmd+s" "sleep 800"
  is "⌘→, ⌥⌫ and ⌘⌫ do what they do on a Mac" until_ 5 file_is "$one/hello.txt" again
  keys "press cmd+z" "press cmd+z" "press cmd+z" "press cmd+z" "sleep 300" "press cmd+a" "type from the keyboard é 你好" "press cmd+s" "sleep 800"
  is "letters beyond the font are typed" until_ 5 file_is "$one/hello.txt" "from the keyboard é 你好"
  keys "press ctrl+\`" "sleep 3000" "type echo made > made.txt" "press enter" "sleep 800"
  is "⌃\` opens a terminal, and a command runs in the folder" until_ 8 test -e "$one/made.txt"
  keys "type ps -o command= -p \$\$ > shell.txt; pwd >> shell.txt; echo \$LANG >> shell.txt; echo \$PATH >> shell.txt" "press enter" "sleep 800"; cat "$one/shell.txt"
  keys "type sleep 321" "press enter" "sleep 600"
  is "a program runs in it" until_ 3 pgrep -f "^sleep 321"
  look terminal
  keys "press ctrl+c" "sleep 500"
  is "⌃C ends it" until_ 3 no pgrep -f "^sleep 321"
  keys "press ctrl+\`"
  printf 'from outside' > "$one/hello.txt"; sleep 2; look outside
  keys "press cmd+shift+f" "sleep 300" "type show" "sleep 1200"; look search; keys "press escape" "press escape"
  rm -f "$one/shell.txt" "$one/made.txt"
}
menus() {
  open_first || return
  local all; all=$(osascript -e 'tell application "System Events" to tell process "Scarlet" to get name of every menu bar item of menu bar 1' 2>&1); echo "$all"
  for m in Scarlet File Edit View Window; do case "$all" in *"$m"*) say 0 "a menu is called $m";; *) say 1 "a menu is called $m";; esac; done
  for m in Scarlet File Edit View Go Agent Window; do echo "$m: $(osascript -e "tell application \"System Events\" to tell process \"Scarlet\" to get name of every menu item of menu 1 of menu bar item \"$m\" of menu bar 1" 2>&1)"; done
  osascript -e 'tell application "System Events" to tell process "Scarlet" to click menu bar item "File" of menu bar 1' > /dev/null 2>&1; sleep 1; look menu; keys "press escape"
  osascript -e 'tell application "System Events" to tell process "Scarlet" to click menu item "Go to File" of menu 1 of menu bar item "Go" of menu bar 1' 2>&1; sleep 1; look menu-go; keys "press escape"
}
strip() {
  open_first || return
  read -r _ x y w h < <(where)
  "$hand" "drag $((${x%.*} + ${w%.*} / 2 + 60)) $((${y%.*} + 6)) $((${x%.*} + ${w%.*} / 2 + 100)) $((${y%.*} + 46))" "sleep 800"
  read -r _ x2 y2 _ _ < <(where)
  echo "from $x $y to $x2 $y2"
  is "the window is pulled by its strip" [ "$y2" != "$y" ]
  keys "press cmd+b" "sleep 600"; look no-files; keys "press cmd+b" "sleep 400"
  keys "press ctrl+cmd+f" "sleep 3000"; look full-screen
  read -r _ _ _ w3 h3 < <(where); echo "full: $w3 $h3, before: $w $h"
  keys "press ctrl+cmd+f" "sleep 3000"; look no-full-screen
  keys "press cmd+m" "sleep 2000"
  is "⌘M puts the window away" no where
  osascript -e 'tell application "Scarlet" to activate' -e 'tell application "System Events" to tell process "Scarlet" to set value of attribute "AXMinimized" of window 1 to false' > /dev/null 2>&1; sleep 2
  is "and it comes back" where
  keys "press cmd+h" "sleep 1500"; is "⌘H hides it" no where
  osascript -e 'tell application "Scarlet" to activate' > /dev/null 2>&1; sleep 1.5; is "and it comes back" where
  look back
}
code() {
  open_first || return
  keys "press cmd+p" "type main" "sleep 500" "press enter" "sleep 1000"; look code
  keys "press cmd+f" "type show" "sleep 500"; look find; keys "press escape"
  keys "press ctrl+g" "sleep 300" "type 4" "press enter" "sleep 400"
  keys "press ctrl+shift+g" "sleep 2500"; look git; keys "press ctrl+shift+g"
}
agent() {
  open_first || return
  keys "press cmd+p" "type main" "sleep 500" "press enter" "sleep 800"
  keys "press cmd+l" "type Fix the loop" "press enter" "sleep 6000"; look agent
  is "the agent alone changes nothing on the disk" file_is "$one/src/main.rs" "$rust"
  keys "press cmd+p" "type main" "sleep 400" "press enter" "sleep 800" "press f7" "sleep 300" "press cmd+opt+y" "sleep 800"; look accepted
  is "Accept alone changes nothing on the disk" file_is "$one/src/main.rs" "$rust"
  keys "press cmd+s" "sleep 1000"
  is "one accepted change, saved, is in the file, and only that" until_ 5 file_is "$one/src/main.rs" "${rust/len() - 1/len()}"
}
hands() {
  open_first || return
  local note="$one/notes/note.txt" allowed="$APPDATA/Scarlet/commands"
  command_ "Reject all changes" 800; command_ "New chat" 800
  keys "press cmd+l" "type Write a note" "press enter" "sleep 4000"; look wants-to-run
  is "a proposed file and a command that waits leave the disk alone" no test -e "$one/notes"
  command_ "save and run"
  is "one press on 'Accept 1 change, save and run' writes the new file" until_ 8 file_is "$note" $'from the agent नमस्ते\n'
  is "the command saw it, and its letters are whole" until_ 8 talk_has "from the agent नमस्ते\\n"
  sleep 2; look ran
  is "nothing may run by itself yet" no test -s "$allowed"
  command_ "Always run this"
  is "'Always run this here' is kept in the app's own folder" until_ 8 has "$allowed" "echo again"
  sleep 3; look always
  is "another command still asks" no pgrep -f "^sleep 300"
  command_ "Run"
  is "the long command runs" until_ 8 pgrep -f "sleep 300"
  look long
  keys "press cmd+l" "press escape"
  is "Stop ends it with everything it started" until_ 5 no pgrep -f "sleep 300"
  is "and only that: the window is still there" runs "$pid"
  sleep 1; look stopped
}
folder() {
  open_first || return
  keys "press cmd+o" "sleep 2500"; look dialog
  keys "press escape" "sleep 1000"; look no-dialog
  keys "press cmd+o" "sleep 2000" "press cmd+shift+g" "sleep 1500" "type $two" "sleep 800" "press enter" "sleep 1500"; look dialog-there; keys "press enter" "sleep 2500"
  look second
  is "the chosen folder is open" until_ 5 has "$APPDATA/Scarlet/last" /second
  # The Finder's way: dropped on the sign, or "Open with".
  open -a "$app" "$one"; sleep 2.5; look from-finder
  is "a folder that the Finder gives us is opened" until_ 5 has "$APPDATA/Scarlet/last" "/first folder"
}
close() {
  open_first || return
  keys "press cmd+p" "type hello" "sleep 500" "press enter" "sleep 800" "type unsaved " "press cmd+q" "sleep 1500"; look asks
  is "with unsaved work ⌘Q asks first" runs "$pid"
  keys "press escape" "sleep 500" "press cmd+z" "press cmd+z" "sleep 300"
  echo "Memory: $(footprint -p "$pid" 2> /dev/null | grep -m1 -i footprint)"
  quit first
}
# A service with a key, which goes into the Keychain and nowhere else. It is made up here for this once.
keys_() {
  local port=18766 key kept="$APPDATA"; key="sk-try-$(uuidgen | tr -d -)"
  local name="Scarlet:127.0.0.1:$port"
  kept_() { security find-generic-password -s Scarlet -a "$name" > /dev/null 2>&1; }
  export APPDATA="$at/app-keys"
  local one_ai=$ai; of_ai $port FAKE_AI_KEY="$key" FAKE_AI_STRICT=1; local strict=$ai; ai=$one_ai
  # What stands on any command line while this goes on.
  printf '%s\n' "$key" > "$at/key"
  while sleep 0.01; do ps -axo command= | grep -qFf "$at/key" && echo told >> "$at/told"; done & local watch=$!
  if start keys "$two"; then
    keys "press cmd+," "sleep 1000"; look settings
    keys "press shift+tab" "press shift+tab" "press enter" "sleep 1000" "type http://127.0.0.1:$port/v1" "press tab"
    printf %s "$key" | pbcopy; keys "press cmd+v"; printf - | pbcopy
    keys "press tab" "type helper" "press enter" "sleep 3000"; look service
    is "before 'Save' nothing is in the Keychain" no kept_
    keys "press cmd+s" "sleep 1500"; look service-saved
    is "'Save' puts $name into the Keychain" until_ 5 kept_
    keys "press escape" "press cmd+l" "type hello" "press enter"
    is "a question is answered with this key" until_ 20 talk_has "The loop left out the last file"
    look service-answered; quit keys
  fi
  if start keys-again "$two"; then
    keys "press cmd+l" "type again" "press enter" "sleep 3000"
    look service-again
    is "started again, the key still counts" [ "$(talk | grep -oF "The loop left out the last file" | wc -l)" -ge 2 ]
    quit keys-again
  fi
  kill "$watch" "$strict" 2> /dev/null; wait "$watch" 2> /dev/null
  is "and was in no command line" no test -e "$at/told"
  echo "files with the address: $(grep -rlF "127.0.0.1:$port" "$APPDATA" | tr '\n' ' ')"
  is "the key is in no file of the app or the project" no grep -rqFf "$at/key" "$APPDATA" "$two" "$pictures"
  security delete-generic-password -s Scarlet -a "$name" > /dev/null 2>&1
  export APPDATA="$kept"
}
for part in $parts; do echo "== $part"; if [ "$part" = keys ]; then keys_; else "$part"; fi; done
[ "$pid" != 0 ] && runs "$pid" && kill "$pid"
kill "$ai" 2> /dev/null
rm -rf "$at"
echo "$bad failed"; [ "$bad" = 0 ]
