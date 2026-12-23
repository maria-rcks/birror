#!/bin/bash
# Runs birror-test.app the way Finder would, in the background, and prints what it says:
#   ./run.sh --test         no window, no focus, camera off; its icon is in the menu bar for about 11 seconds
#   ./run.sh --plain        as quiet, 5 seconds: a letter instead of the icon, to see what the icon costs
#   ./run.sh --permission   may it use the camera? Doesn't ask for it
#   ./run.sh --show         opens the mirror ten times, with the camera, and measures it; about 25 seconds
# --show needs the camera permission: open birror.app once and click its icon.
# --stay N after --test or --plain keeps the icon there until N seconds after the start.
cd "$(dirname "$0")"
run() {
  local log; log=$(mktemp)
  open -g -n -W --stdout "$log" --stderr "$log" birror-test.app --args "$@"
  cat "$log"
  grep -q "^RESULT: all good" "$log"; local good=$?
  rm -f "$log"
  return $good
}
if [ "${1:-}" = --show ]; then run --permission || exit 1; fi
if [ $# = 0 ]; then set -- --test; fi
run "$@"
