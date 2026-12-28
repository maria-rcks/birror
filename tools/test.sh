#!/bin/bash
# All quiet tests at the same time, about 19 seconds, printed one after another: no window, no focus,
# camera off. Three icons are in the menu bar meanwhile, one drop and two bowls. They come at the start and go at the end,
# because an icon that leaves makes macOS arrange the others again, which would count as work.
unset CDPATH
cd "$(dirname "$0")" || exit 1
w=$(mktemp -d) || exit 1
trap 'rm -rf "$w"' EXIT
./run.sh --test --stay 18 > "$w/1" 2>&1 & a=$!
./run.sh --plain --stay 18 > "$w/2" 2>&1 & b=$!
./idle.sh > "$w/3" 2>&1 & c=$!
bad=0
wait "$a" || bad=1
echo "== birror-test --test" || bad=1
cat "$w/1" || bad=1
wait "$b" || bad=1
echo "== birror-test --plain" || bad=1
cat "$w/2" || bad=1
wait "$c" || bad=1
echo "== birror.app while it waits" || bad=1
cat "$w/3" || bad=1
if [ "$bad" = 0 ] && echo "ALL GOOD"; then exit 0; fi
echo "SOMETHING FAILED"
exit 1
