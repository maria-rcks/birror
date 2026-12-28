#!/bin/bash
# What the real birror.app costs while it waits: starts one of its own in the background, leaves it alone
# for 10 seconds, measures, and ends it. No window, no focus, camera off. Another app's process id as
# argument measures that one instead and leaves it running:
#   ./idle.sh             birror
#   ./idle.sh "$(pgrep -x 'Hand Mirror')"
unset CDPATH
cd "$(dirname "$0")" || exit 1
own=
if [ $# -gt 0 ]; then
  [[ $# == 1 && $1 =~ ^[1-9][0-9]*$ ]] || { echo "Expected one positive process id" >&2; exit 1; }
  pid=$1
else
  # A birror that already runs is left alone.
  # pgrep returns 1 when there are no matches. Other errors leave ownership unknown.
  before=$(pgrep -x birror) || [ "$?" = 1 ] || exit 1
  before=" ${before//$'\n'/ } "
  # A bowl instead of the drop, so that nobody takes it for their own birror and quits it.
  # A lone new PID could be someone else's launch. Tag this copy only.
  tag=$(uuidgen) || exit 1
  [[ -n $tag ]] || exit 1
  open -g -n birror.app --args -copy YES -birrorIdle "$tag" || exit 1
  sleep 3 || exit 1
  after=$(pgrep -x birror) || { echo "Could not find the launched birror" >&2; exit 1; }
  pid=
  for p in $after; do
    [[ $p =~ ^[1-9][0-9]*$ ]] || exit 1
    [[ $before == *" $p "* ]] && continue
    if [[ $pid ]]; then
      echo "Multiple new birror processes. Leaving them running." >&2
      exit 1
    fi
    pid=$p
  done
  own=" -copy YES -birrorIdle $tag"
fi
[ -n "$pid" ] || { echo "it isn't running"; exit 1; }
# Recheck even on interruption. The original process may have exited and its
# PID may now belong to a different copy.
passed=
trap '
  if [[ $own ]]; then
    if ! command_line=$(ps -ww -o command= -p "$pid") || [[ $command_line != *"$own" ]]; then
      echo "FAIL  could not confirm the launched copy. Leaving PID $pid alone." >&2
      exit 1
    fi
    kill "$pid" || exit 1
  fi
  if [[ $passed ]]; then echo "RESULT: all good"; fi
' EXIT
spent() {
  local value command_line
  if [[ $own ]]; then
    command_line=$(ps -ww -o command= -p "$pid") || return 1
    [[ $command_line == *"$own" ]] || return 1
  fi
  value=$(ps -o time= -p "$pid") || return 1
  value=${value// /}
  [[ -n $value && $value != *$'\n'* ]] || return 1
  echo "$value"
}
a=$(spent) || { own=; echo "FAIL  could not read initial processor time" >&2; exit 1; }
sleep 10 || { echo "FAIL  measurement interrupted" >&2; exit 1; }
b=$(spent) || { own=; echo "FAIL  could not read final processor time" >&2; exit 1; }
echo "processor time before and after 10 seconds: $a $b"
# macOS's own account of the memory, by kind.
if ! footprint -p "$pid" 2>/dev/null; then
  if ! rss=$(ps -o rss= -p "$pid") || [[ ! $rss =~ ^[[:blank:]]*[0-9]+$ ]]; then
    own=
    echo "FAIL  could not read resident memory" >&2
    exit 1
  fi
  echo "$rss KB resident"
fi
[ "$a" = "$b" ] || { echo "FAIL  it worked while waiting"; exit 1; }
passed=1
