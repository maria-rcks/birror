#!/bin/bash
# What the real birror.app costs while it waits: starts it in the background, leaves it alone for 10
# seconds, measures, and ends it. No window, no focus, camera off. Another app's process id as argument
# measures that one instead and leaves it running:
#   ./idle.sh             birror
#   ./idle.sh "$(pgrep -x 'Hand Mirror')"
cd "$(dirname "$0")"
own=
if [ -n "${1:-}" ]; then pid=$1; else
  if pgrep -x birror >/dev/null; then echo "birror already runs; give its process id"; exit 1; fi
  open -g -n birror.app; sleep 3; pid=$(pgrep -x birror); own=1
fi
[ -n "$pid" ] || { echo "it isn't running"; exit 1; }
spent() { ps -o time= -p "$pid" | tr -d ' '; }
a=$(spent); sleep 10; b=$(spent)
echo "processor time before and after 10 seconds: $a $b"
# macOS's own account of the memory, by kind.
footprint -p "$pid" 2>/dev/null || echo "$(ps -o rss= -p "$pid") KB resident"
if [ -n "$own" ]; then kill "$pid"; fi
[ "$a" = "$b" ]
