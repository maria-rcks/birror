#!/bin/bash
# All quiet tests at the same time, about 18 seconds, printed one after another: no window, no focus,
# camera off. Three icons are in the menu bar meanwhile, one drop and two letters. They come at the start and go at the end,
# because an icon that leaves makes macOS arrange the others again, which would count as work.
cd "$(dirname "$0")"
w=$(mktemp -d); trap 'rm -rf "$w"' EXIT
./run.sh --test --stay 17 > "$w/1" 2>&1 & a=$!
./run.sh --plain --stay 17 > "$w/2" 2>&1 & b=$!
./idle.sh > "$w/3" 2>&1 & c=$!
bad=0
wait $a || bad=1; echo "== birror-test --test"; cat "$w/1"
wait $b || bad=1; echo "== birror-test --plain, a letter instead of the icon"; cat "$w/2"
wait $c || bad=1; echo "== birror.app while it waits"; cat "$w/3"
[ $bad = 0 ] && echo "ALL GOOD" || echo "SOMETHING FAILED"
exit $bad
