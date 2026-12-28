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
newline=$'\n'
trap '
  if [[ $own ]]; then
    if ! command_line=$(ps -ww -o command= -p "$pid") ||
       [[ $command_line == *"$newline"* || $command_line != *"$own" ]]; then
      echo "FAIL  could not confirm the launched copy. Leaving PID $pid alone." >&2
      exit 1
    fi
    kill "$pid" || exit 1
  fi
  if [[ $passed ]]; then echo "RESULT: all good" || exit 1; fi
' EXIT
identity=
spent() {
  local row current command_line
  if [[ $own ]]; then
    # Only a confirmed identity can enable cleanup. A subsequent failure to
    # read the CPU counter still leaves the EXIT trap to recheck this copy.
    local marker=$own
    own=
    command_line=$(ps -ww -o command= -p "$pid") || return 1
    [[ $command_line != *"$newline"* && $command_line == *"$marker" ]] || return 1
    own=$marker
    row=$(LC_ALL=C ps -o time= -p "$pid") || return 1
  else
    # A PID can be reused. Read the start time and executable in the same
    # snapshot as the CPU counter, without collecting the caller's arguments.
    row=$(LC_ALL=C ps -ww -o time= -o lstart= -o comm= -p "$pid") || return 1
  fi
  [[ $row != *$'\n'* ]] || return 1
  read -r value current <<< "$row"
  [[ $value =~ ^[0-9]+:[0-5][0-9][.][0-9][0-9]$ ]] || return 1
  if [[ $own ]]; then
    [[ -z $current ]] || return 1
  else
    local started='^[A-Za-z]{3} +[A-Za-z]{3} +[0-9]{1,2} +[0-9]{2}:[0-9]{2}:[0-9]{2} +[0-9]{4} +[^[:space:]?]'
    [[ $current =~ $started && ( -z $identity || $identity == "$current" ) ]] || return 1
    identity=$current
  fi
}
spent || { echo "FAIL  could not read initial processor time or identity" >&2; exit 1; }
a=$value
sleep 10 || { echo "FAIL  measurement interrupted" >&2; exit 1; }
spent || { echo "FAIL  could not confirm final processor time or identity" >&2; exit 1; }
b=$value
echo "processor time before and after 10 seconds: $a $b" || exit 1
# Keep a partial footprint report out of the RSS fallback.
if report=$(footprint -p "$pid" 2>/dev/null) && [[ $report == *[![:space:]]* ]]; then
  printf '%s\n' "$report" || exit 1
else
  if ! rss=$(ps -o rss= -p "$pid") || [[ ! $rss =~ ^[[:blank:]]*0*[1-9][0-9]*$ ]]; then
    # A missing measurement still leaves the EXIT trap to verify ownership.
    echo "FAIL  could not read resident memory" >&2
    exit 1
  fi
  echo "$rss KB resident" || exit 1
fi
if [[ ! $own ]] && ! spent; then
  echo "FAIL  could not confirm process identity after memory measurement" >&2
  exit 1
fi
[ "$a" = "$b" ] || { echo "FAIL  it worked while waiting"; exit 1; }
passed=1
