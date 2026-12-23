#!/bin/bash
# Runs birror-test.app the way Finder would, in the background, and prints what it says:
#   ./run.sh --test   no window, no focus, camera off; its icon is in the menu bar for about 6 seconds
#   ./run.sh --show   opens the mirror twice, with the camera, and measures it; about 15 seconds
# --show needs the camera permission: open birror.app once and click its icon.
cd "$(dirname "$0")"
log=$(mktemp); trap 'rm -f "$log"' EXIT
open -g -n -W --stdout "$log" --stderr "$log" birror-test.app --args "$@"
cat "$log"
grep -q "^RESULT: all good" "$log"
