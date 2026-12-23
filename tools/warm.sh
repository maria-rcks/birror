#!/bin/bash
# The first start of the camera takes macOS more than a second, later ones a fraction. Can something be done
# before the first click? Tries each way in a process of its own:
#   ./warm.sh           camera off, no window, no focus; about 20 seconds. Asks macOS all the time whether a
#                       camera runs, and fails if one does.
#   ./warm.sh --camera  the same, and then opens the mirror once in each process; about 35 seconds
# The frameworks to load are those that a birror which has shown a picture has, and a fresh one hasn't. So a
# birror should be running that was opened at least once.
cd "$(dirname "$0")"
w=$(mktemp -d); trap 'rm -rf "$w"' EXIT
how=--warm; kinds="none libs session both"
# Once more with nothing at the end, because the first start on a rested Mac may be slow for everybody.
if [ "${1:-}" = --camera ]; then how=--first; kinds="none libs session both none"; fi
./run.sh --images 2>/dev/null | grep '^/' | sort -u > "$w/fresh"
pid=$(pgrep -x birror | head -n 1)
if [ -n "$pid" ]; then
  vmmap -w "$pid" 2>/dev/null | sed -n 's/^__TEXT .* \(\/.*\)$/\1/p' | sort -u > "$w/used"
  comm -13 "$w/fresh" "$w/used" | grep -E '^/(System|usr/lib)/' > "$w/libs"
else : > "$w/libs"; fi
echo "$(wc -l < "$w/fresh" | tr -d ' ') libraries in a fresh birror, $(wc -l < "$w/libs" | tr -d ' ') more in $([ -n "$pid" ] && echo "process $pid" || echo "no running birror"):"
sed 's/^/      /' "$w/libs"
libs=(); while IFS= read -r l; do libs+=("$l"); done < "$w/libs"
bad=0
for k in $kinds; do
  case $k in libs|both)
    if [ ${#libs[@]} = 0 ]; then echo "== $k: skipped, no list. Open the installed birror once and start this again"; continue; fi
    echo "== $k"; ./run.sh $how $k "${libs[@]}" || bad=1;;
  *) echo "== $k"; ./run.sh $how $k || bad=1;; esac
done
[ $bad = 0 ] && echo "ALL GOOD" || echo "SOMETHING FAILED"
exit $bad
