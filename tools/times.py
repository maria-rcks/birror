"""What real clicks cost, from macOS's log: python3 times.py [hours, 24 if left out]

One line for each opening: how long the camera had rested, and how long after the click the window was there,
the camera ran and the first picture was shown."""
import json, re, subprocess, sys
from datetime import datetime

hours = sys.argv[1] if len(sys.argv) > 1 else '24'
command = ['log', 'show', '--last', hours + 'h', '--style', 'ndjson', '--predicate', 'eventMessage BEGINSWITH "birror: "']
events = []
# Only use the ISO parser for log timestamps with milliseconds or microseconds.
# It would also accept other separators and normalize invalid offsets like +0160.
log_time = re.compile(r'\d{4}-\d\d-\d\d \d\d:\d\d:\d\d\.\d{3}(?:\d{3})?(?:[+-]\d\d:?[0-5]\d|Z)', re.ASCII)
# Read one record at a time, but don't report a partial log if the command fails.
with subprocess.Popen(command, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL) as log:
    try:
        for line in log.stdout:
            try:
                e = json.loads(line.decode('utf-8'))
                if not isinstance(e, dict): continue
                path, message = e['processImagePath'], e['eventMessage']
                # Tests write the same lines, but don't show what a click costs.
                if not isinstance(path, str) or not path.endswith('/birror') or not isinstance(message, str): continue
                pid = e.get('processID')
                if 'processID' in e:
                    if type(pid) not in (int, str): continue
                    pid = str(pid).lstrip('0')
                    if not pid.isascii() or not pid.isdecimal(): continue
                boot = e.get('bootUUID')
                if boot is not None and not isinstance(boot, str): continue
                stamp = e['timestamp']
                if log_time.fullmatch(stamp):
                    if sys.version_info < (3, 11):
                        if stamp.endswith('Z'):
                            stamp = stamp[:-1] + '+00:00'
                        elif stamp[-3] != ':':
                            stamp = stamp[:-2] + ':' + stamp[-2:]
                    when = datetime.fromisoformat(stamp)
                else:
                    when = datetime.strptime(stamp, '%Y-%m-%d %H:%M:%S.%f%z')
            except (KeyError, TypeError, ValueError):
                continue
            # Different copies can reuse a PID within one boot, or lack a PID entirely.
            stream = (boot.lower() if boot else None, pid, path)
            events.append((when, stream, message.removeprefix('birror: ')))
    except BaseException:
        log.kill()
        raise
    if log.wait():
        raise subprocess.CalledProcessError(log.returncode, command)

def ms(a, b): return f'{(b - a).total_seconds() * 1000:6.0f} ms' if a and b else '        -'

# Process IDs can repeat after a reboot. Missing IDs stay separate from known ones.
clicks, stops, openings = {}, {}, {}
def finish(opening):
    if 'camera starts' in opening:
        start = opening['camera starts']
        rest = f"{(start - opening['off']).total_seconds():8.0f} s" if opening['off'] else '   unknown'
        c = opening['click']
        print(f"{start:%d %b %H:%M:%S}  rested {rest}  window {ms(c, opening.get('window shown'))}  camera runs {ms(c, opening.get('camera runs'))}  first picture {ms(c, opening.get('first picture'))}")
    opening.clear()

events.sort(key=lambda e: e[0])
for when, stream, what in events:
    opening = openings.setdefault(stream, {})
    if what == 'click': clicks[stream] = when
    elif what == 'click opens menu': clicks.pop(stream, None)
    elif what in ('click closes mirror', 'click elsewhere'):
        clicks.pop(stream, None)
        # The camera may still report on this opening before the next one begins.
        if opening: opening['closed'] = True
    elif what in ('window shown', 'camera starts'):
        # Either can be first, because the camera has a queue of its own.
        # A pending click separates openings even when the delay is too
        # long to report a reliable click latency.
        click = clicks.pop(stream, None)
        # A start cannot belong to a camera that already ran or showed a picture.
        new_run = what == 'camera starts' and ('camera runs' in opening or 'first picture' in opening)
        if click or 'closed' in opening or what in opening or new_run:
            finish(opening)
        if not opening:
            opening['click'] = click if click and (when - click).total_seconds() < 1 else None
        if what == 'camera starts': opening['off'] = stops.pop(stream, None)
        opening[what] = when
    elif what in ('camera runs', 'first picture'):
        # The first run may be a late report for the previous opening. A
        # second run after a new click belongs to a different opening.
        if what == 'camera runs' and what in opening and stream in clicks:
            finish(opening)
        # A picture during an opening proves camera use even if both start logs
        # are missing. A late picture after camera off has no opening.
        if what == 'camera runs' or opening: stops.pop(stream, None)
        if opening: opening.setdefault(what, when)
        # Don't carry a click past a run whose opening records were lost.
        elif what == 'camera runs': clicks.pop(stream, None)
    elif what == 'camera off': finish(opening); stops[stream] = when
    elif what.startswith(('click ignored', 'there is', 'macOS says')):
        if what.startswith('click ignored'): clicks.pop(stream, None)
        if what == "there is a picture, but macOS didn't say since when":
            # The preview proves camera use, but tells us no first-picture time.
            stops.pop(stream, None)
            if not opening: clicks.pop(stream, None)
            if 'camera starts' not in opening: opening.clear()
        print(f'{when:%d %b %H:%M:%S}  {what}')
for opening in openings.values(): finish(opening)
