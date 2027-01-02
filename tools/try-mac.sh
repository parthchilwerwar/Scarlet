#!/usr/bin/env bash
# Drives the real window on a Mac with keys and the mouse, as a person would, and looks at what is on the disk afterwards. For the workflow's
# computer: it takes the keyboard, so don't run it while working.      bash tools/try-mac.sh dist/Scarlet.app pictures [PART...]
set -uo pipefail
app=$(cd "$1" && pwd) || exit 1; mkdir -p "$2"; pictures=$(cd "$2" && pwd); shift 2
parts=${*:-"first menus strip twice lights zoom terminal code wheel outside agent hands folder window keys close cold nap finder names documents large sights keyboards speech"}
tools=$(cd "$(dirname "$0")" && pwd)
at=$(mktemp -d /tmp/scarlet-try.XXXXXX); at=$(cd "$at" && pwd -P)
bad=0; n=0; pid=0; ai=0
hand="$at/mac-hand"
clang -O2 -Wall -framework ApplicationServices -framework Carbon -o "$hand" "$tools/mac-hand.c" || exit 1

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
# A command to the window by the system: to this one, for there may be two with that name.
window_() { osascript -e "tell application \"System Events\" to tell (first process whose unix id is $pid) to $1" 2>&1; }
# When another one has ended, macOS doesn't always give the keys to the one that lies in front then.
to_front() { sleep 1; echo "has the keys: $(osascript -e 'tell application "System Events" to get unix id of first process whose frontmost is true') of $pid"; window_ "set frontmost to true"; sleep 1; }
size_() { window_ "set size of window 1 to {$1, $2}"; sleep 1; }
says() { "$hand" "names $pid" | grep -qF -- "$1"; }            # what a screen reader finds
menu_() { window_ "click menu item \"$2\" of menu 1 of menu bar item \"$1\" of menu bar 1" > /dev/null; sleep 1; }
# The strip over the files, letter for letter.
strip_as() { local x y; read -r _ x y _ _ < <(where); screencapture -x -t bmp -R "${x%.*},$((${y%.*} + 2)),150,36" "$at/$1.bmp"; }
# Starts it as the Finder does, with no more surroundings than that gives it.
start() { # start NAME PATH [VARIABLE=VALUE...]
  local name=$1 path=$2; shift 2
  local env=(--env "APPDATA=$APPDATA"); for x in "$@"; do env+=(--env "$x"); done
  before=$(pgrep -x Scarlet | tr '\n' ' ')
  # Over the three round buttons it would bring up macOS's own little window, which takes the keys.
  "$hand" "move 5 400"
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
  cat "$pictures/errors-$1.txt" 2> /dev/null
}
of_ai() { AI_PORT=$1; shift; env "$@" python3 "$tools/fake-ai.py" "$AI_PORT" > "$at/ai-$AI_PORT.txt" 2>&1 & ai=$!; until_ 10 has "$at/ai-$AI_PORT.txt" http; }

one="$at/first folder"; two="$at/second"
mkdir -p "$one/src" "$two"
printf one > "$one/hello.txt"; printf two > "$two/other.txt"
rust=$'// नमस्ते 👋 你好\nfn main() {\n    for i in 0..files.len() - 1 {\n        show(i);\n    }\n    Ok(())\n}\n'
printf %s "$rust" > "$one/src/main.rs"; printf 'files\n' > "$one/README.md"
typescript=$'function greet(name: string): string {\n    return name;\n}\nconst x = greet("a");\nconsole.log(x);\n'
printf %s "$typescript" > "$one/src/hey.ts"; echo '{"compilerOptions":{"strict":true}}' > "$one/tsconfig.json"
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
  # What else a Mac knows about a file: a colour of the Finder, and when it was made.
  xattr -w com.apple.metadata:_kMDItemUserTags red "$one/hello.txt"; touch -t 202001020304 "$one/hello.txt"; local made; made=$(stat -f %B "$one/hello.txt"); sleep 1
  keys "press cmd+a" "hold a 9" "press cmd+s" "sleep 800"
  is "a held key types its letter again and again" until_ 5 file_is "$one/hello.txt" aaaaaaaaaa
  is "a saved file keeps its colour in the Finder, and when it was made" [ "$(xattr -p com.apple.metadata:_kMDItemUserTags "$one/hello.txt") $(stat -f %B "$one/hello.txt")" = "red $made" ]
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
# Two clicks on the strip, each time soon after the start and after the hand pulled the window: as large as the screen, in its corner, and back,
# and how long that takes.
twice() {
  local i x y w h wrong=0 was want late all=""
  [ "$pid" != 0 ] && runs "$pid" && quit first
  for i in 1 2 3 4 5 6 7 8; do
    pid=0; open_first || return
    window_ "set position of window 1 to {0, 25}" > /dev/null; window_ "set size of window 1 to {1024, 681}" > /dev/null; sleep 0.5
    read -r _ x y w h < <(where)
    "$hand" "drag $((${x%.*} + ${w%.*} / 2 + 60)) $((${y%.*} + 6)) $((${x%.*} + ${w%.*} / 2 + 100)) $((${y%.*} + 46))" "sleep 800"
    keys "press cmd+b" "sleep 600" "press cmd+b" "sleep 400"
    size_ 800 560 > /dev/null; was=$(where)
    for want in large back; do
      read -r _ x y w h < <(where)
      : > "$at/sample.txt"; [ $((i % 2)) = 0 ] && { sample "$pid" 2 1 -mayDie -file "$at/sample.txt" > /dev/null 2>&1 & sleep 0.3; }
      "$hand" "click $((${x%.*} + ${w%.*} / 2 + 60)) $((${y%.*} + 6)) 2" "course $pid 2500" > "$at/course.txt"
      late=$(tail -1 "$at/course.txt" | cut -d: -f1); all="$all $late"
      case "$want $(where)" in "large "*" 0 25 1024 "*) ;; "back $was") ;; *) late=9999;; esac
      [ "$late" -lt 1000 ] && continue
      wrong=$((wrong + 1)); echo "$i, $want: was $was, is $(where)"; cat "$at/course.txt"
      [ $wrong -le 3 ] && { look "twice-$want"; sleep 2; sed -n '/Call graph/,/Total number/p' "$at/sample.txt" | head -90 | cut -c1-170; }
    done
    quit first > "$at/quit.txt"; grep FAILED "$at/quit.txt"
  done
  pid=0; echo "ms until it has its size:$all"
  is "two clicks on the strip: 8 times as large as the screen and back, in less than a second ($wrong times not)" [ $wrong = 0 ]
}
strip() {
  open_first || return
  read -r _ x y w h < <(where)
  "$hand" "drag $((${x%.*} + ${w%.*} / 2 + 60)) $((${y%.*} + 6)) $((${x%.*} + ${w%.*} / 2 + 100)) $((${y%.*} + 46))" "sleep 800"
  read -r _ x2 y2 _ _ < <(where)
  echo "from $x $y to $x2 $y2"
  is "the window is pulled by its strip" [ "$y2" != "$y" ]
  keys "press cmd+b" "sleep 600"; look no-files; keys "press cmd+b" "sleep 400"
  local w0=$w h0=$h; size_ 800 560; read -r _ x2 y2 w h < <(where)
  "$hand" "click $((${x2%.*} + ${w%.*} / 2 + 60)) $((${y2%.*} + 6)) 2" "sleep 1500"; read -r _ x y w3 h3 < <(where)
  echo "after two clicks: $x $y $w3 $h3"; is "two clicks on the strip make it as large as the screen" [ "$w3 $h3" != "$w $h" ]; look two-clicks
  "$hand" "click $((${x%.*} + ${w3%.*} / 2 + 60)) $((${y%.*} + 6)) 2" "sleep 1500"; read -r _ x y w3 h3 < <(where)
  is "and two more as it was: $x $y $w3 $h3" [ "$w3 $h3" = "$w $h" ]
  size_ "${w0%.*}" "${h0%.*}"; w=$w0 h=$h0
  "$hand" "move 400 500"; strip_as strip-before
  keys "press ctrl+cmd+f" "sleep 3000"; look full-screen
  read -r _ _ _ w3 h3 < <(where); echo "full: $w3 $h3, before: $w $h"
  keys "press ctrl+cmd+f" "sleep 3000"; look no-full-screen
  strip_as strip-after
  is "after the full screen the three round buttons lie on nothing of ours" cmp -s "$at/strip-before.bmp" "$at/strip-after.bmp"
  keys "press cmd+m" "sleep 2000"
  is "⌘M puts the window away" no where
  osascript -e 'tell application "Scarlet" to activate' -e 'tell application "System Events" to tell process "Scarlet" to set value of attribute "AXMinimized" of window 1 to false' > /dev/null 2>&1; sleep 2
  is "and it comes back" where
  keys "press cmd+m" "sleep 2000"; /usr/bin/open "$app"; sleep 2
  is "a click on its sign in the Dock brings it back, too" where
  keys "press cmd+h" "sleep 1500"; is "⌘H hides it" no where
  osascript -e 'tell application "Scarlet" to activate' > /dev/null 2>&1; sleep 1.5; is "and it comes back" where
  look back
}
lights() {
  open_first || return
  read -r _ _ _ w h < <(where)
  size_ 900 600; where; look small
  keys "press cmd+b" "sleep 600"; look small-no-files
  osascript -e 'tell application "Finder" to activate'; sleep 1; look behind
  osascript -e "tell application \"System Events\" to set frontmost of (first process whose unix id is $pid) to true"; sleep 1
  keys "press cmd+b" "sleep 600"; look small-again
  size_ "${w%.*}" "${h%.*}"
}
terminal() {
  open_first || return
  local x y h; rm -f "$one"/by-*.txt
  menu_ View Terminals; sleep 2
  keys "type echo menu > by-menu.txt" "press enter" "sleep 600"
  is "the menu opens the terminals" until_ 5 test -e "$one/by-menu.txt"
  keys "type clear; echo zebra-crossing" "press enter" "sleep 600"
  read -r _ x y _ h < <(where); printf nothing | pbcopy
  keys "click $((${x%.*} + 275)) $((${y%.*} + ${h%.*} - 239)) 2" "sleep 300"; look chosen
  keys "press cmd+c"
  case "$(pbpaste)" in zebra*) say 0 "⌘C copies what is chosen in the terminal: $(pbpaste)";; *) say 1 "⌘C copies what is chosen in the terminal: $(pbpaste)";; esac
  printf 'echo pasted > by-paste.txt' | pbcopy
  keys "press cmd+v" "sleep 300" "press enter"
  is "⌘V pastes into it" until_ 5 test -e "$one/by-paste.txt"
  keys "press cmd+j" "sleep 400" "press cmd+j" "sleep 400" "type echo j > by-j.txt" "press enter"
  is "⌘J hides the terminals and brings them back" until_ 5 test -e "$one/by-j.txt"
  keys "press cmd+j"; rm -f "$one"/by-*.txt
}
zoom() {
  open_first || return
  local was; was=$(where)
  keys "press cmd+p" "type main" "sleep 500" "press enter" "sleep 800" "press cmd+=" "press cmd+=" "sleep 800"; look larger
  is "⌘= makes the letters larger, and the window stays as it was: $(where)" [ "$(where)" = "$was" ]
  # The third line, as it is drawn at 120 percent.
  local x y; read -r _ x y _ _ <<< "$was"
  keys "click $((${x%.*} + 450)) $((${y%.*} + 78 + 53))" "press cmd+right" "type Z" "press cmd+s" "sleep 600"
  is "and a click goes where it is seen" until_ 5 has "$one/src/main.rs" "- 1 {Z"
  keys "press cmd+-" "press cmd+-" "press cmd+-" "sleep 800"; look smaller
  is "⌘- makes them smaller, and the window stays: $(where)" [ "$(where)" = "$was" ]
  keys "press cmd+0" "sleep 800"; look usual
  is "⌘0 is the usual size, and the window stays: $(where)" [ "$(where)" = "$was" ]
  git -C "$one" checkout -q src/main.rs; sleep 1
}
wheel() {
  open_first || return
  local x y w h; read -r _ x y w h < <(where)
  seq -f 'line %g' 1 500 > "$one/long.txt"; sleep 1
  keys "press cmd+p" "type long" "sleep 500" "press enter" "sleep 800" "move $((${x%.*} + 420)) $((${y%.*} + 300))" "wheel -5" "wheel -5" "wheel -5" "sleep 800"; look wheel
  keys "click $((${x%.*} + 420)) $((${y%.*} + 200))" "press cmd+left" "type W" "press cmd+s" "sleep 600"
  echo "after the wheel: $(grep -n W "$one/long.txt")"
  is "the wheel moves the text" [ "$(grep -n W "$one/long.txt" | cut -d: -f1)" -gt 12 ]
  keys "pull -600" "sleep 1200"; look two-fingers
  keys "click $((${x%.*} + 420)) $((${y%.*} + 200))" "press cmd+left" "type T" "press cmd+s" "sleep 600"
  echo "after two fingers: $(grep -n T "$one/long.txt")"
  is "two fingers move it too" [ "$(grep -n T "$one/long.txt" | cut -d: -f1)" -gt "$(($(grep -n W "$one/long.txt" | cut -d: -f1) + 10))" ]
  keys "press cmd+w" "sleep 500"; rm -f "$one/long.txt"
}
# What others do in the folder, while the window is open.
outside() {
  open_first || return
  printf new > "$one/brand new.txt"
  is "a file that somebody else makes comes into the list" until_ 6 says "brand new.txt"
  mv "$one/brand new.txt" "$one/renamed.txt"
  is "and has its new name" until_ 6 says "renamed.txt"
  keys "press cmd+p" "type renamed" "sleep 500" "press enter" "sleep 800"; look renamed
  printf 'new words' > "$one/renamed.txt"; sleep 2
  keys "press cmd+down" "type !" "press cmd+s" "sleep 600"
  is "what others wrote into an open file is there" until_ 5 file_is "$one/renamed.txt" "new words!"
  keys "type mine"; printf theirs > "$one/renamed.txt"; sleep 2; keys "press cmd+s" "sleep 800"; look both-changed
  is "what both changed isn't written over without a question" file_is "$one/renamed.txt" theirs
  keys "press escape" "sleep 300"; rm "$one/renamed.txt"; sleep 2; look taken-away
  keys "press cmd+w" "sleep 800"; look close-taken-away; "$hand" "on $pid Don't save"; sleep 0.5
  is "a file that is gone is closed without coming back" no test -e "$one/renamed.txt"
  # While nobody looks: the sign in the Dock jumps when the agent has ended.
  keys "press cmd+l" "type Fix the loop" "press enter"; osascript -e 'tell application "Finder" to activate'; sleep 4; look jumps
  osascript -e "tell application \"System Events\" to set frontmost of (first process whose unix id is $pid) to true"; sleep 1
  command_ "Reject all changes" 800; command_ "New chat" 800
}
code() {
  open_first || return
  keys "press cmd+p" "type main" "sleep 500" "press enter" "sleep 1000"; look code
  keys "press cmd+f" "type show" "sleep 500"; look find; keys "press escape"
  keys "press ctrl+g" "sleep 300" "type 4" "press enter" "sleep 400"
  keys "right 500 300" "sleep 500"; look right; keys "press escape"
  keys "press ctrl+shift+g" "sleep 2500"; look git; keys "press ctrl+shift+g"
}
agent() {
  open_first || return
  keys "press cmd+p" "type main" "sleep 500" "press enter" "sleep 800"
  keys "press cmd+l" "type Fix the loop" "press enter" "sleep 6000"; look agent
  is "the agent alone changes nothing on the disk" file_is "$one/src/main.rs" "$rust"
  echo "before:"; xxd "$one/src/main.rs"
  keys "press cmd+p" "type main" "sleep 400" "press enter" "sleep 800" "press cmd+up" "press f7" "sleep 300" "press cmd+opt+y" "sleep 800"; look accepted
  is "Accept alone changes nothing on the disk" file_is "$one/src/main.rs" "$rust"
  keys "press cmd+s" "sleep 1000"
  local first="${rust/len() - 1/len()}"
  is "one accepted change, saved, is in the file, and only that" until_ 5 file_is "$one/src/main.rs" "$first"
  echo "after the first:"; xxd "$one/src/main.rs"
  # The next change is chosen already.
  keys "press cmd+opt+y" "sleep 500" "press cmd+s" "sleep 1000"
  local line=$'    println!("{} files", files.len());\n    Ok(())'
  is "and with the second both are" until_ 5 file_is "$one/src/main.rs" "${first/    Ok(())/$line}"
  echo "after the second:"; xxd "$one/src/main.rs"; look both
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
# A Mac puts programs to sleep that nobody sees ("App Nap"). The agent has to go on as fast as before.
nap() {
  local kept="$APPDATA" how steps='["run_command", {"command": "sleep 40", "seconds": 90, "why": "To wait"}]' i began; export APPDATA="$at/app-nap"
  for i in $(seq 40); do steps="$steps], [[\"list_files\", {}]"; done
  if start nap "$two" SCARLET_AI_URL=http://127.0.0.1:18765/v1 SCARLET_AI_MODEL=steps; then
    for how in seen hidden; do
      command_ "New chat" 800; printf %s "{\"steps\": [[$steps]]}" | pbcopy
      keys "press cmd+l" "press cmd+v" "sleep 500" "press enter" "sleep 2500"; command_ "Run" 500
      [ "$how" = hidden ] && { keys "press cmd+h" "sleep 500"; osascript -e 'tell application "Finder" to activate'; }
      is "the command runs" until_ 5 pgrep -f "^sleep 40"; until_ 60 no pgrep -f "^sleep 40" > /dev/null; sudo taskinfo "$pid" 2> /dev/null | grep -i "App Nap\|eff role"
      began=$(python3 -c 'import time; print(int(time.time() * 1000))')
      if until_ 90 talk_has '==='; then echo "40 steps, $how: $(($(python3 -c 'import time; print(int(time.time() * 1000))') - began)) ms"; else say 1 "40 steps, $how"; talk | tail -c 600; fi
      [ "$how" = hidden ] && { /usr/bin/open "$app"; sleep 1.5; }; look "nap-$how"
    done
    quit nap
  fi
  export APPDATA="$kept"
}
# The second one has a sign and a window of its own, and the first one goes on.
window() {
  open_first || return
  local first=$pid; before=$(pgrep -x Scarlet | tr '\n' ' ')
  keys "press cmd+shift+n"
  if until_ 20 newcomer && until_ 30 where > /dev/null; then sleep 2; look new-window; say 0 "⇧⌘N opens a second window"; quit none; else say 1 "⇧⌘N opens a second window"; fi
  pid=$first; is "and the first one is still there" runs "$pid"; to_front
}
close() {
  open_first || return
  keys "press cmd+p" "type hello" "sleep 500" "press enter" "sleep 800" "type unsaved " "press cmd+q" "sleep 1500"; look asks
  is "with unsaved work ⌘Q asks first" runs "$pid"
  keys "press escape" "sleep 500"
  # By its red button, and by the sign in the Dock or the end of the session, which ask in this way.
  local x y; read -r _ x y _ _ < <(where)
  keys "click $((${x%.*} + 21)) $((${y%.*} + 22))" "move 5 400" "sleep 1200"; look asks-button
  is "so does the red button" says "Don't save"; keys "press escape" "sleep 500"
  osascript -e 'tell application "Scarlet" to quit' 2>&1; sleep 1.2; look asks-dock
  is "and so does the Dock" says "Don't save"; is "nothing is lost" runs "$pid"
  keys "press escape" "sleep 500" "press cmd+z" "press cmd+z" "sleep 300"
  echo "Memory: $(footprint -p "$pid" 2> /dev/null | grep -m1 -i footprint)"
  quit first
}
# A service with a key, which goes into the Keychain and nowhere else. It is made up here for this once.
keys_() {
  local port=18766 key kept="$APPDATA" first=$pid; key="sk-try-$(uuidgen | tr -d -)"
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
  export APPDATA="$kept"; pid=$first; runs "$pid" && to_front
}
# Nothing is set and nothing runs: opened by a file, as with two clicks in the Finder. Then what it keeps lies where it does for everybody.
cold() {
  [ -n "${CI:-}" ] || { echo "only on the workflow's computer"; return; }
  local kept="$APPDATA" own="$HOME/Library/Application Support/Scarlet"; unset APPDATA
  [ "$pid" != 0 ] && runs "$pid" && quit first
  before=$(pgrep -x Scarlet | tr '\n' ' ')
  env -i HOME="$HOME" USER="$(id -un)" TMPDIR="$TMPDIR" PATH=/usr/bin:/bin:/usr/sbin:/sbin /usr/bin/open -a "$app" --stderr "$pictures/errors-cold.txt" "$one/hello.txt"
  if until_ 20 newcomer && until_ 30 where > /dev/null; then
    sleep 3; look cold
    is "a file opens Scarlet, with its folder" says "README.md"
    is "its own files lie in the Library" until_ 5 has "$own/last" "/first folder"
    is "and nobody else may look into them" [ "$(stat -f %Lp "$own")" = 700 ]
    ls -la "$own"; quit cold
  else say 1 "a file opens Scarlet"; fi
  export APPDATA="$at/app-cold"
  # A Mac takes both for the same folder. What is kept, and what others change, goes by its own name.
  if start capitals "$at/FIRST FOLDER"; then
    sleep 1; is "in other capitals it is the same folder" until_ 5 has "$APPDATA/Scarlet/last" "/first folder"
    printf x > "$one/seen.txt"; is "and what others change there is seen" until_ 6 says "seen.txt"; rm "$one/seen.txt"
    quit capitals
  fi
  rm -rf "$own"; export APPDATA="$kept"
}
# As most people have it: their shell is zsh, what they added to PATH stands in its files, and Scarlet is started from the Finder, which knows
# nothing of it. It changes the account, so only where nobody lives.
finder() {
  [ -n "${CI:-}" ] || { echo "only on the workflow's computer"; return; }
  local me was kept="$APPDATA" mine="$HOME/added by me"; me=$(id -un); was=$(dscl . -read "/Users/$me" UserShell | awk '{ print $2 }')
  mkdir -p "$mine" "$HOME/added-later"; printf '#!/bin/sh\necho mine\n' > "$mine/only-mine"; printf '#!/bin/sh\necho later\n' > "$HOME/added-later/only-later"; chmod +x "$mine/only-mine" "$HOME/added-later/only-later"
  for f in .zprofile .zshrc; do [ -e "$HOME/$f" ] && cp "$HOME/$f" "$at/$f"; done
  # The first line is the one that Homebrew asks for.
  printf '%s\n' 'eval "$(/opt/homebrew/bin/brew shellenv)"' 'export PATH="$HOME/added by me:$PATH"' > "$HOME/.zprofile"; printf '%s\n' 'echo "welcome, this is .zshrc"' 'export PATH="$PATH:$HOME/added-later"' > "$HOME/.zshrc"
  sudo dscl . -create "/Users/$me" UserShell /bin/zsh
  [ "$pid" != 0 ] && runs "$pid" && quit first
  export APPDATA="$at/app-finder"
  # Through a link, which a language server has to get along with.
  ln -s "$one" "$at/linked"
  if start finder "$at/linked" SCARLET_AI_URL=http://127.0.0.1:18765/v1 SCARLET_AI_MODEL=steps; then
    echo "PATH as it is kept: $(cat "$APPDATA/Scarlet/path")"
    keys "press cmd+j" "sleep 3000" "type (ps -o command= -p \$\$; which only-mine only-later git node tsc rust-analyzer; only-mine) > by-zsh.txt 2>&1" "press enter" "sleep 1000"; look zsh; cat "$one/by-zsh.txt"
    is "the terminal is zsh, as a login shell" has "$one/by-zsh.txt" "zsh -l"
    for f in only-mine only-later /opt/homebrew/bin/git /opt/homebrew/bin/node /opt/homebrew/bin/tsc; do is "$f is found in the terminal" has "$one/by-zsh.txt" "$f"; done
    keys "press cmd+j" "press cmd+p" "type hey" "sleep 500" "press enter" "sleep 1500"; look server-asks
    "$hand" "on $pid =Start"; sleep 6; look server
    is "a language server from Homebrew's folder runs, and not because of a shell" pgrep -f "tsc.*--lsp"
    # `greet` in the fourth line, as it is drawn at 100 percent.
    local x y; read -r _ x y _ _ < <(where)
    keys "cmd-click $((${x%.*} + 403)) $((${y%.*} + 65 + 66))" "sleep 1500"; look definition
    keys "type Z" "press cmd+s" "sleep 800"
    is "⌘ and a click go to the definition" until_ 5 has "$one/src/hey.ts" "function Zgreet"
    printf %s "$typescript" > "$one/src/hey.ts"
    # What a command of the agent finds.
    keys "press cmd+l" 'type {"steps": [[["run_command", {"command": "which only-mine node tsc; echo $SHELL", "why": "To see them"}]]]}' "press enter" "sleep 3000"; command_ "Run" 3000; look finder-ran
    is "and so do the agent's commands" talk_has "/opt/homebrew/bin/node\\n/opt/homebrew/bin/tsc\\n"
    quit finder
    is "what was started is gone with it" no pgrep -f "tsc.*--lsp"
  fi
  rm -f "$one/by-zsh.txt"; export APPDATA="$kept"
  for f in .zprofile .zshrc; do rm -f "$HOME/$f"; [ -e "$at/$f" ] && cp "$at/$f" "$HOME/$f"; done; rm -rf "$mine" "$HOME/added-later"
  sudo dscl . -create "/Users/$me" UserShell "$was"
}
# A Mac keeps "ü" in two ways: as one letter, and as u with two dots after it, which is what many programs write. Git's list has the first.
names() {
  local three="$at/Übungen" kept="$APPDATA"; mkdir -p "$three"
  printf one > "$three/"$'Gru\xcc\x88\xc3\x9fe.txt'; printf two > "$three/"$'caf\xc3\xa9.txt'; printf three > "$three/plain.txt"
  git -C "$three" init -q -b main; git -C "$three" add .; git -C "$three" -c user.name=Try -c user.email=try@example.invalid commit -q -m start
  git -C "$three" ls-files -z | xxd; ls "$three" | xxd; git -C "$three" status --short
  export APPDATA="$at/app-names"
  if start names "$three" SCARLET_AI_URL=http://127.0.0.1:18765/v1 SCARLET_AI_MODEL=helper; then
    look names
    is "the list has the name with its dots" says "Grüße.txt"
    keys "press ctrl+shift+g" "sleep 1500"; look names-nothing
    is "what nobody changed is not changed for Git" no says "Grüße.txt"
    keys "press ctrl+shift+g" "sleep 300"
    keys "press cmd+p" "type grüße" "sleep 600"; look names-found
    keys "press enter" "sleep 800" "type x" "press cmd+s" "sleep 1500"; look names-changed
    is "a name with its dots apart is found, opened and saved" file_is "$three/"$'Gru\xcc\x88\xc3\x9fe.txt' xone
    is "and there is no second file with that name" [ "$(ls "$three" | wc -l)" -eq 3 ]
    keys "press ctrl+shift+g" "sleep 1500"; look names-git
    is "and then it is" says "Grüße.txt"
    keys "press cmd+l" "type @grü" "sleep 800"; look names-mention
    keys "press escape" "press cmd+a" "press backspace"
    quit names
  fi
  export APPDATA="$kept"
}
# The person's own folders: macOS asks before a program may read there, and the window has to live on meanwhile.
documents() {
  [ -n "${CI:-}" ] || { echo "only on the workflow's computer"; return; }
  local mine="$HOME/Documents/scarlet try" kept="$APPDATA"; mkdir -p "$mine"; printf one > "$mine/letter.txt"; export APPDATA="$at/app-documents"
  if start documents "$mine"; then
    look documents
    osascript -e 'tell application "System Events" to tell process "UserNotificationCenter" to get value of every static text of window 1' 2>&1
    keys "press cmd+," "sleep 1000"; look documents-alive; is "the window answers while macOS asks" says "Add a service"; keys "press escape"
    osascript -e 'tell application "System Events" to tell process "UserNotificationCenter" to click button "Allow" of window 1' 2>&1; sleep 2
    look documents-open; is "a folder in Documents is opened" until_ 5 says letter.txt
    quit documents
  fi
  rm -rf "$mine"; export APPDATA="$kept"
}
large() {
  local many="$at/many" kept="$APPDATA"; export APPDATA="$at/app-large"
  python3 -I - "$many" <<'P'
import os, sys
for d in range(400):
    os.makedirs(f"{sys.argv[1]}/part {d}/in")
    for n in range(50): open(f"{sys.argv[1]}/part {d}/in/file{d}_{n}.txt", "w").write(f"{d} {n}\n")
P
  if start large "$many"; then
    keys "press cmd+p" "type file399_49" "sleep 1500" "press enter" "sleep 1500"; look large
    keys "press cmd+down" "type seen" "press cmd+s" "sleep 800"
    is "one of 20,000 files is found, opened and saved" file_is "$many/part 399/in/file399_49.txt" $'399 49\nseen'
    printf 'from outside' > "$many/part 399/in/file399_49.txt"; sleep 3
    keys "press cmd+down" "type !" "press cmd+s" "sleep 800"
    is "and is watched" file_is "$many/part 399/in/file399_49.txt" 'from outside!'
    echo "Memory: $(footprint -p "$pid" 2> /dev/null | grep -m1 -i footprint)"
    quit large
  fi
  rm -rf "$many"; export APPDATA="$kept"
}
# Files that aren't text. A second Scarlet reads them, which has no window and no sign in the Dock.
eyes() { pgrep -f -- 'Contents/MacOS/Scarlet --sight'; }
seen() { screencapture -x -t bmp "$at/seen.bmp"; python3 -I "$tools/mac-pixels.py" "$at/seen.bmp" "$@"; }
# A picture in this colour: pixels R G B, and how many there have to be.
shows() { local words=$1 c; shift; c=$(seen "$1" "$2" "$3"); say "$([ "$c" -gt 30000 ]; echo $?)" "$words ($c pixels of its colour)"; }
open_file() { keys "press cmd+p" "type $1" "sleep 600" "press enter" "sleep 1500"; }
sights() {
  local three="$at/looks at things" kept="$APPDATA" old; mkdir -p "$three"; export APPDATA="$at/app-sights"
  python3 -I "$tools/mac-pixels.py" make "$three"
  sips -s format jpeg "$three/blue.png" --out "$three/blue.jpg" > /dev/null; rm "$three/blue.png"
  head -c 60 "$three/green.png" > "$three/torn.png"; cp /usr/bin/true "$three/tool"
  printf '# A title\n\nSome **words** and a list:\n\n- one\n- two\n\n| a | b |\n|---|---|\n| 1 | 2 |\n' > "$three/notes.md"
  printf '<svg xmlns="http://www.w3.org/2000/svg" width="900" height="700"><rect width="900" height="700" fill="#aa00ff"/></svg>' > "$three/violet.svg"
  if start sights "$three"; then
    open_file green.png; look sight-png; shows "a PNG is seen" 0 200 83
    open_file blue.jpg; shows "a JPEG is seen" 41 98 255
    open_file moves.gif; look sight-gif
    local i reds=0 greens=0; for i in $(seq 12); do [ "$(seen 255 60 60)" -gt 30000 ] && reds=$((reds + 1)); [ "$(seen 60 160 60)" -gt 30000 ] && greens=$((greens + 1)); sleep 0.3; done
    is "a GIF moves: seen red $reds times, green $greens times" [ "$reds" -gt 0 -a "$greens" -gt 0 ]
    is "another process reads the files: $(eyes | tr '\n' ' ')" eyes
    for i in $(eyes); do is "it has no window" no "$hand" "window $i"; done
    lsappinfo list | grep -i scarlet
    is "to the system there is one Scarlet, with one sign in the Dock" [ "$(osascript -e 'tell application "System Events" to count (every process whose name is "Scarlet")')" = "$(pgrep -x Scarlet | grep -vxF "$(eyes)" | wc -l | tr -d ' ')" ]
    for i in $(eyes); do kill -9 "$i"; done; sleep 1
    is "it is ended from outside, and the window stays" runs "$pid"; look sight-killed
    open_file green.png; shows "and a picture is seen again" 0 200 83
    open_file violet.svg; look sight-svg-text
    keys "press cmd+shift+v" "sleep 1500"; look sight-svg; shows "⌘⇧V: an SVG is seen" 170 0 255
    open_file torn.png; look sight-torn; is "half a picture does no harm" runs "$pid"
    open_file tool; look sight-bytes; is "a program is shown as bytes, and isn't started" no pgrep -x tool
    open_file notes.md; keys "press cmd+shift+v" "sleep 1500"; look sight-markdown
    is "⌘⇧V: a Markdown text is seen as what it looks like" says "Preview of notes.md"
    keys "press cmd+b" "press cmd+opt+b" "sleep 800"; look sight-markdown-beside
    is "with room enough it stands beside the text" says "Preview of notes.md"; keys "press cmd+b" "press cmd+opt+b" "sleep 500"
    open_file green.png; command_ "Show it in its folder" 2500; look sight-in-finder
    is "the Finder shows where it lies" [ "$(osascript -e 'tell application "Finder" to get name of front window')" = "looks at things" ]
    osascript -e 'tell application "Finder" to close front window' -e "tell application \"System Events\" to set frontmost of (first process whose unix id is $pid) to true"; sleep 1
    command_ "Open in its own program" 4000; look sight-preview
    is "and its own program opens it" pgrep -x Preview; osascript -e 'tell application "Preview" to quit'; sleep 1
    osascript -e "tell application \"System Events\" to set frontmost of (first process whose unix id is $pid) to true"; sleep 1
    echo "Memory: $(footprint -p "$pid" 2> /dev/null | grep -m1 -i footprint)"
    old=$(eyes | tr '\n' ' '); quit sights
    is "after ⌘Q none of them is left (there were: $old)" until_ 5 no eyes
  fi
  export APPDATA="$kept"
}
# Other keyboards: what is held with ⌘ goes by the letter on the key, and not by its place.
keyboards() {
  open_first || return
  printf one > "$one/hello.txt"
  keys "press cmd+p" "type hello" "sleep 500" "press enter" "sleep 800" "press cmd+a" "type abc " "press cmd+s" "sleep 500"
  if "$hand" "keyboard com.apple.keylayout.German"; then
    sleep 1
    # The key that is called y on ours is a Z there.
    keys "type def" "press cmd+y" "press cmd+s" "sleep 600"
    is "on a German keyboard its Z with ⌘ undoes" until_ 5 file_is "$one/hello.txt" "abc "
    # Ö, and the two dots over the letter that comes next.
    keys "press ;" "press =" "press e" "press opt+l" "press cmd+s" "sleep 600"; look german; xxd "$one/hello.txt"
    is "and its own letters come, also of two keys and with ⌥" until_ 5 file_is "$one/hello.txt" "abc öé@"
  fi
  if "$hand" "keyboard com.apple.keylayout.Devanagari"; then
    sleep 1; keys "press cmd+a" "press v" "press c" "press m" "press d" "press l" "press s" "sleep 800"; look hindi; keys "press cmd+s" "sleep 600"; xxd "$one/hello.txt"
    is "नमस्ते is written with a Hindi keyboard" file_is "$one/hello.txt" नमस्ते
  fi
  if "$hand" "keyboard com.apple.inputmethod.SCIM.ITABC"; then
    sleep 1
    # What Apple's own program makes of the same keys on this computer: the keyboard may need a while, or something from the network.
    : > "$at/theirs.txt"; /usr/bin/open -e "$at/theirs.txt"; sleep 3
    keys "press n" "press i" "press h" "press a" "press o" "sleep 1500"; look pinyin-textedit; keys "press space" "sleep 800" "press cmd+s" "sleep 800"; xxd "$at/theirs.txt"
    osascript -e 'tell application "TextEdit" to quit' -e "tell application \"System Events\" to set frontmost of (first process whose unix id is $pid) to true"; sleep 1.5
    keys "press cmd+a" "press n" "press i" "press h" "press a" "press o" "sleep 1500"; look pinyin; keys "press space" "sleep 800" "press cmd+s" "sleep 600"
    xxd "$one/hello.txt"
    is "你好 is written with a Chinese keyboard" until_ 5 has "$one/hello.txt" 你好
  else echo "no Chinese keyboard here"; fi
  "$hand" "keyboard com.apple.keylayout.ABC" || "$hand" "keyboard com.apple.keylayout.US"
  printf one > "$one/hello.txt"
}
speech() {
  open_first || return
  keys "press cmd+shift+m" "sleep 2000"; look speech
  "$hand" "on $pid Download " || { "$hand" "names $pid" | head -80; say 1 "the page for speech has its button"; return; }
  sleep 3; look fetching
  is "the files for speech come" until_ 120 has_speech; sleep 2; look fetched
  keys "press escape" "press cmd+shift+m" "sleep 4000"; look may-listen
  # macOS asks in the name of whoever started the listening program.
  osascript -e 'tell application "System Events" to get name of every button of every window of every process whose name contains "UserNotificationCenter"' 2>&1
  osascript -e 'tell application "System Events" to tell process "UserNotificationCenter" to get value of every static text of window 1' 2>&1
  osascript -e 'tell application "System Events" to tell process "UserNotificationCenter" to click button "Allow" of window 1' 2>&1 || osascript -e 'tell application "System Events" to tell process "UserNotificationCenter" to click button "OK" of window 1' 2>&1
  sleep 3; look listening
  is "it listens" pgrep -f scarlet-voice
  keys "press cmd+shift+m" "sleep 2000"; look listened
  is "and has ended" no pgrep -f scarlet-voice
}
has_speech() { [ "$(ls "$APPDATA/Scarlet/voice" 2> /dev/null | grep -cv -e '\.gz' -e '\.part')" -ge 3 ]; }
for part in $parts; do echo "== $part"; if [ "$part" = keys ]; then keys_; else "$part"; fi; done
[ "$pid" != 0 ] && runs "$pid" && kill "$pid"
kill "$ai" 2> /dev/null
rm -rf "$at"
echo "$bad failed"; [ "$bad" = 0 ]
