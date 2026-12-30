#!/bin/sh
# Duke plays Crimecouver from a new game to the credits, with no window. Usage: play.sh [work dir] [extra game flags]
# Practice from later on: play.sh /tmp/cc --done four_bucks,overdue,side_hustle --area downtown
set -e
here=$(cd "$(dirname "$0")" && pwd); game=${CRIMECOUVER:-$HOME/Documents/Code/crimecouver}
work=${1:-$(mktemp -d)}; [ $# -gt 0 ] && shift
rm -rf "$work/godot"; mkdir -p "$work"; cp -Rc "$game/godot" "$work/godot"
python3 "$here/patch.py" "$work/godot"
# a script that does not parse leaves a game that sits there for ever
if godot --headless --path "$work/godot" --check-only --script res://scripts/main.gd 2>&1 | grep -A2 "Parse Error"; then echo "story patch does not parse"; exit 1; fi
[ $# -gt 0 ] || set -- --area brookswood
case " $* " in *" --resume "*) ;; *) : > "$work/story.log" ;; esac  # a resumed run adds to the log
echo "log: $work/story.log"
exec godot --headless --fixed-fps 60 --path "$work/godot" -- --qa "$work/s" --demo --story --climb "$@" >> "$work/story.log" 2>&1
