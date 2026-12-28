#!/bin/bash
# Runs birror-test.app the way Finder would, in the background, and prints what it says:
#   ./run.sh --test         no window to see, no focus, camera off; its icon is in the menu bar for about 13 seconds
#   ./run.sh --plain        only its start, for the memory, 5 seconds
#   ./run.sh --clicks       only the clicks of --test, about 7 seconds
#   ./run.sh --permission   may it use the camera? Doesn't ask for it
#   ./run.sh --show         opens the mirror ten times, with the camera, and measures it; about 25 seconds
#   ./run.sh --rest 5 30 120   starts the camera after 5 seconds of rest, after 30, after 120
#   ./run.sh --formats 120     starts it with each of its sizes, always after 120 seconds of rest
# These three need the camera permission: open birror.app once and click its icon.
# --stay N after --test or --plain keeps the icon there until N seconds after the start.
unset CDPATH
cd "$(dirname "$0")" || exit 1
run() {
  local log status=0 report_status=0
  log=$(mktemp) || exit 1
  open -g -n -W --stdout "$log" --stderr "$log" birror-test.app --args "$@" || status=$?
  cat "$log" || report_status=$?
  # Only retry the startup budget in prove(). Memory is printed in truncated
  # tenths, so even a sample printed as 12.0 MB can be over the limit.
  result=$(LC_ALL=C awk '
    /^RESULT:/ { results++ }
    /^RESULT: all good$/ { good++ }
    /^RESULT: 1 failed$/ { single++ }
    /^FAIL/ { failures++ }
    /memory after the application object/ { samples++ }
    /^      memory after the application object: [0-9]+[.][0-9] MB$/ { heavy = ($6 > 7) }
    /MB while waiting, 12 allowed$/ { budgets++ }
    /^FAIL  [0-9]+[.][0-9] MB while waiting, 12 allowed$/ { over = ($2 >= 12) }
    END {
      if (results == 1 && good && !failures) print "pass"
      else if (results == 1 && single && failures == 1 && budgets == 1 && over && samples == 1 && heavy)
        print "retry"
    }
  ' "$log") || result=
  rm -f "$log"
  if [ "$status" -ne 0 ]; then
    echo "open failed with status $status" >&2
    exit "$status"
  fi
  [ "$report_status" = 0 ] || exit "$report_status"
  [ "$result" = pass ]
}
if [ "${1:-}" = --show ] || [ "${1:-}" = --formats ] || [ "${1:-}" = --rest ]; then run --permission || exit 1; fi
if [ $# = 0 ]; then set -- --test; fi
run "$@" && exit 0
[ "$result" = retry ] || exit 1
case $1 in --test|--plain|--show) ;; *) exit 1 ;; esac
echo "== once more, because AppKit alone took over 7 MB" || exit 1
run "$@"
