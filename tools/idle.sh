#!/bin/bash
# What the real birror.app costs while it waits: starts one of its own in the background, leaves it alone
# for 10 seconds, measures, and ends it. No window, no focus, camera off. Another app's process id as
# argument measures that one instead and leaves it running:
#   ./idle.sh             birror
#   ./idle.sh "$(pgrep -x birror)" "$(pgrep -x 'Hand Mirror')"
# With explicit pids, measure all processes over the same interval.
cd "$(dirname "$0")"
own=
if [ $# -eq 0 ]; then
  # A birror that already runs is left alone.
  before=" $(pgrep -x birror | tr '\n' ' ') "
  # A bowl instead of the drop, so that nobody takes it for their own birror and quits it.
  open -g -n birror.app --args -copy YES; sleep 3
  for p in $(pgrep -x birror); do case "$before" in *" $p "*) ;; *) own=$p;; esac; done
  set -- "$own"
fi
trap '[ -z "$own" ] || kill "$own" 2>/dev/null' EXIT
spent() { ps -o time= -p "$1" | tr -d ' '; }
before=()
for pid in "$@"; do
  case "$pid" in ''|*[!0-9]*) echo "expected one process id per argument"; exit 1;; esac
  a=$(spent "$pid")
  [ -n "$a" ] || { echo "$pid isn't running"; exit 1; }
  before+=("$a")
done
sleep 10
after=()
for pid in "$@"; do after+=("$(spent "$pid")"); done
i=0
bad=0
for pid in "$@"; do
  a=${before[i]}
  b=${after[i]}
  i=$((i + 1))
  if [ -z "$b" ]; then
    own=
    echo "FAIL  $pid ended during the measurement"
    bad=1
    continue
  fi
  echo "$pid ($(ps -o comm= -p "$pid")) processor time before and after 10 seconds: $a $b"
  footprint -p "$pid" 2>/dev/null || echo "$(ps -o rss= -p "$pid") KB resident"
  [ "$a" = "$b" ] && echo "RESULT: all good" || { echo "FAIL  it worked while waiting"; bad=1; }
done
exit "$bad"
