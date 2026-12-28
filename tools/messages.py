"""Checks every message birror sends: messages.py app/sys.blood out/messages.txt PROGRAM.o...

Reads who gets each message from app/sys.blood and writes the list that link.sh holds against the real
classes on the Mac. Fails if a message has no receiver, if a program sends one that isn't listed, if one
is listed that no program sends, or if the code reaches a selector by counting from another one: Apple's
linker sorts them, so that ends at the wrong one."""
import re, subprocess, sys
from pathlib import Path
from tempfile import TemporaryDirectory

def out(*command):
    try:
        return subprocess.run(command, stdout=subprocess.PIPE, text=True, check=True).stdout
    except subprocess.CalledProcessError as error:
        sys.exit(f'FAIL  {error}')

def split(text):
    """Parameters at the outer level."""
    parts, depth, last = [], 0, ''
    for i, c in enumerate(text):
        if c in '<([': depth += 1
        if c in '>)]' and text[i - 1] != '-': depth -= 1
        if c == ',' and depth == 0: parts.append(last); last = ''
        else: last += c
    return [p for p in parts + [last] if p.strip()]

KINDS = {'f64': 'd', 'f32': 'f', 'bool': 'B', 'i32': 'i', 'u32': 'i', 'i16': 's', 'u16': 's', 'Rect': 'R', 'Point': 'P', 'Size': 'P', '': 'v'}
def kind(blood):
    return KINDS.get(blood.strip(), 'w')  # everything else is one word of 8 bytes

sys_file, list_file, *objects = sys.argv[1:]
faults, listed, lines = [], set(), set()
shapes = {}
for line in open(sys_file):
    declaration, _, comment = line.partition('//')
    m = re.search(r'@objc\("([^"]+)"\)\s+fn\s+(\w+)\((.*)$', declaration)
    if not m: continue
    selector, name, code = m.groups()
    receivers = comment.split()
    depth, end = 1, 0
    while depth:
        depth += {'(': 1, ')': -1}.get(code[end], 0); end += 1
    params = split(code[:end - 1])
    back = code[end:].strip().removeprefix('->').strip()
    listed.add(selector)
    if selector.count(':') != len(params) - 1: faults.append(f'{name}: {selector} takes {selector.count(":")} values, {len(params) - 1} are declared')
    if not receivers or not all(re.fullmatch(r'[+-]\w+', one) for one in receivers):
        faults.append(f'{name}: nobody is named who gets {selector}')
    shape = kind(back) + ''.join(kind(p.split(':', 1)[1]) for p in params[1:])
    for one in receivers:
        # Our own classes don't exist while linking.
        if one[1:].startswith('Birror'): continue
        key = (one, selector)
        previous = shapes.get(key)
        # Like messages.m, allow callers to ignore a result. Keep the known return type.
        if previous and previous != shape and (
            previous[1:] != shape[1:] or 'v' not in (previous[0], shape[0])
        ):
            faults.append(f'{name}: {one} {selector} has conflicting shapes {previous} and {shape}')
        elif not previous or previous[0] == 'v':
            shapes[key] = shape
        lines.add(f'{one[0]} {one[1:]} {selector} {shape}')

slots, sent = 0, set()
for o in objects:
    here = set(re.findall(r' s (_OBJC_SELECTOR_REFERENCES_[\w.]+)', out('llvm-nm', o)))
    code = out('llvm-objdump', '-r', o)
    reached = set(re.findall(r'PAGEOFF12\s+(_OBJC_SELECTOR_REFERENCES_[\w.]+)', code))
    # Other variables may share a block, selectors may not.
    size = re.search(r'__objc_selrefs\)?:? +(\d+)', out('llvm-size', '-m', o))
    if not size or int(size[1]) != 8 * len(here): faults.append(f'{o}: selectors are merged into one block')
    if here - reached: faults.append(f'{o}: {len(here - reached)} of {len(here)} selectors are not reached by name')
    slots += len(here)
    sent |= set(re.findall(r'^[0-9a-f]+\s+(\S+)$', out('llvm-objdump', '--macho', '--section=__TEXT,__objc_methname', o), re.M))
# Blood's runtime sends these itself, to tell about an exception.
own = {'UTF8String', 'description', 'isKindOfClass:', 'name', 'reason', 'respondsToSelector:'}
for s in sorted(sent - listed - own): faults.append(f'{s} is sent but not listed')
for s in sorted(listed - sent): faults.append(f'{s} is listed but in no program: unused, or removed because the code before it can only fail')
for f in faults: print('FAIL ', f)
if faults:
    print(f'{len(faults)} faults')
    sys.exit(1)

# Keep the previous list intact until the new one has been written in full.
target = Path(list_file)
with TemporaryDirectory(dir=target.parent) as folder:
    staged = Path(folder) / target.name
    staged.write_text('\n'.join(sorted(lines)) + '\n')
    staged.replace(target)
print(f'{len(lines)} messages listed with their receivers, {slots} selectors in the code, all reached by name')
