#!/bin/bash
# What the real birror.app costs while it waits: starts one of its own in the background, leaves it alone
# for 10 seconds, measures, and ends it. No window, no focus, camera off. Another app's process id as
# argument measures that one instead and leaves it running:
#   ./idle.sh             birror
#   ./idle.sh "$(pgrep -x 'Hand Mirror')"
unset CDPATH
cd "$(dirname "$0")" || exit 1
own=
if [ $# -gt 0 ]; then pid=$1; else
  # A birror that already runs is left alone.
  before=" $(pgrep -x birror | tr '\n' ' ') "
  # A bowl instead of the drop, so that nobody takes it for their own birror and quits it.
  open -g -n birror.app --args -copy YES; sleep 3
  for p in $(pgrep -x birror); do case "$before" in *" $p "*) ;; *) own=$p;; esac; done
  pid=$own
fi
[ -n "$pid" ] || { echo "it isn't running"; exit 1; }
trap '[ -z "$own" ] || kill "$own" 2>/dev/null' EXIT
spent() { ps -o time= -p "$pid" | tr -d ' '; }
a=$(spent); sleep 10; b=$(spent)
if [ -z "$a" ] || [ -z "$b" ]; then own=; echo "FAIL  somebody ended it while it was measured, so there is no result"; exit 1; fi
echo "processor time before and after 10 seconds: $a $b"
# macOS's own account of the memory, by kind.
footprint -p "$pid" 2>/dev/null || echo "$(ps -o rss= -p "$pid") KB resident"
[ "$a" = "$b" ] && echo "RESULT: all good" || { echo "FAIL  it worked while waiting"; exit 1; }
