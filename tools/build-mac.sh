#!/bin/bash
# birror for a Mac with Apple silicon, in two halves.
#   on Linux:   tools/build-mac.sh DIR     compiles it, checks its size, and leaves DIR ready to copy
#   on the Mac: DIR/link.sh                links birror.app and birror-test.app there and signs them
# Linux needs Blood, clang 18 and LLVM's tools. The Mac needs Apple's command line tools; nothing is installed.
set -eu
dest=${1:?usage: tools/build-mac.sh DIR}
while [[ $dest == */ && $dest != / ]]; do dest=${dest%/}; done
if [[ -L $dest || -e $dest && ! -d $dest || ${dest##*/} == . || ${dest##*/} == .. ]]; then
  echo "Expected an output directory, not a link or file: $dest" >&2
  exit 1
fi
# Command substitution would strip trailing newlines from these paths.
IFS= read -r -d '' dest < <(realpath -zm -- "$dest")
IFS= read -r -d '' parent < <(dirname -z -- "$dest")
IFS= read -r -d '' caller < <(realpath -ze .)
unset CDPATH
cd "$(dirname "$0")/.."
IFS= read -r -d '' repo < <(realpath -ze .)
if [[ $dest == / || $repo/ == "$dest/"* || $caller/ == "$dest/"* ]]; then
  echo "Refusing to replace $dest" >&2
  exit 1
fi
check_output() (
  set -o pipefail
  local nonempty entry known
  nonempty=$(find "$1" -mindepth 1 -maxdepth 1 -printf x -quit)
  if [[ -L $1 || ! -d $1 || $nonempty && (
      -L $1/birror.o || ! -f $1/birror.o || -L $1/link.sh || ! -f $1/link.sh ) ]]; then
    echo "Expected an empty directory or a previous birror build: $dest" >&2
    exit 1
  fi
  # Only discard files and directories produced by this script or link.sh.
  find "$1" -depth -mindepth 1 -printf '%y:%P\0' | while IFS= read -r -d '' entry; do
    known=
    case "$entry" in
      f:birror.o|f:birror-test.o|f:Info.plist|f:birror.icns|f:messages|f:messages.m|f:messages.txt) known=1 ;;
      f:link.sh|f:run.sh|f:idle.sh|f:test.sh|f:times.py) known=1 ;;
      d:birror.app|d:birror-test.app) known=1 ;;
      f:birror.app/Contents/MacOS/birror|f:birror-test.app/Contents/MacOS/birror-test) known=1 ;;
      d:birror.app/*|d:birror-test.app/*)
        case "${entry#*/}" in
          Contents|Contents/MacOS|Contents/Resources|Contents/_CodeSignature) known=1 ;;
        esac ;;
      f:birror.app/*|f:birror-test.app/*)
        case "${entry#*/}" in
          Contents/Info.plist|Contents/Resources/birror.icns|Contents/_CodeSignature/CodeResources) known=1 ;;
        esac ;;
    esac
    if [[ ! $known ]]; then
      printf 'Refusing to replace unexpected entry: %q\n' "$1/${entry#*:}" >&2
      exit 1
    fi
    if [[ ${2:-} == discard ]]; then
      case "$entry" in
        f:*) rm -- "$1/${entry#*:}" || exit 1 ;;
        d:*) rmdir -- "$1/${entry#*:}" || exit 1 ;;
      esac
    fi
  done
)
previous=
if [[ -d $dest ]]; then
  previous=$(stat -c '%d:%i:%z' "$dest")
  check_output "$dest"
fi
w=$(mktemp -d); trap 'rm -rf "$w"' EXIT
# Keep both moves on the destination filesystem. Never clean up the only good copy.
mkdir -p "$parent"
stage=$(mktemp -d "$parent/.birror.XXXXXXXX")
out=$stage/new
cleanup() {
  rm -rf "$w"
  if [[ ( -e $stage/old || -L $stage/old ) && -d $out ]]; then
    if ! mv -T "$stage/old" "$dest"; then
      echo "Could not restore $dest. Previous build saved in $stage/old" >&2
      return 1
    fi
  elif [[ -e $stage/old || -L $stage/old ]]; then
    # Writers can still hold the old directory open after publication.
    # Recheck it, then remove only recognized files and empty directories.
    if ! check_output "$stage/old" || ! check_output "$stage/old" discard || ! rmdir "$stage/old"; then
      echo "New build published. Previous output retained in $stage/old" >&2
      return 1
    fi
  fi
  rm -rf "$out"
  rmdir "$stage"
}
trap cleanup EXIT
mkdir "$out"
# The one package birror uses, Blood's own `objc`, as package.lock pins it. Needs the network once.
blood pkg fetch >/dev/null
# Blood writes one file per group of functions. Joined into one and optimised for size, birror is half as large.
# Every check names its place in the source, should it fail. The app shares one name between all of them,
# as `blood build --strip-blame` would, which can't write IR. The test keeps the places.
unplace() {
  sed -Ei '/^declare/!s/(@__blood_trap_[a-z_]+\(ptr )(nonnull )?@\.site_[A-Za-z0-9_.-]+/\1@birror_place/' "$1"/*.ll
  local f
  while IFS= read -r -d '' f; do
    echo '@birror_place = external hidden constant { i32, i32 }' >> "$f"
  done < <(grep -lZ '@birror_place' "$1"/*.ll)
  cat > "$1/place.ll" <<'END'
@.birror_name = private constant [7 x i8] c"birror\00"
@birror_place = hidden constant { i32, i32 } { i32 trunc (i64 sub (i64 ptrtoint (ptr @.birror_name to i64), i64 ptrtoint (ptr @birror_place to i64)) to i32), i32 0 }
END
}
one() {
  blood build "$1" --target macos-arm64 --emit ir -o "$w/$2" >"$w/$2.log" 2>&1 || { cat "$w/$2.log"; return 1; }
  # Blood lets clang merge the slots that hold selectors into one block. Apple's linker sorts them, and messages
  # then go out under the wrong name. Fixed in Blood's #1460, which 0.0.20 doesn't have yet.
  local flags; flags="$(sed -n 's/^cflags: //p' "$w/$2/MANIFEST.txt") -mno-global-merge"
  if [ "$2" = birror ]; then
    unplace "$w/$2"
    # Blood 0.0.23 looks up optional profiler symbols by literal name. Inline the lookup
    # so LLVM can see the strings need no freeing and drop the unused allocator code.
    sed -Ei '/^define .*@blood\$std\.rt\.rt_dlsym_optional\$/s/ noinline / alwaysinline /' "$w/$2"/*.ll
  fi
  llvm-link --suppress-warnings "$w/$2"/*.ll -o "$w/$2.bc"
  opt -passes='forceattrs,internalize,default<Oz>,globaldce' -force-attribute=minsize -force-attribute=optsize \
    -internalize-public-api-list=main "$w/$2.bc" -o "$w/$2.small.bc"
  # A selector whose last use was optimised away still has its slot, and messages.py can't tell it from one that is
  # reached by counting. Here it can be told: nothing but the list of what to keep names it.
  llvm-dis "$w/$2.small.bc" -o "$w/$2.small.ll"
  python3 - "$w/$2.small.ll" <<'END'
import re, sys
text = open(sys.argv[1]).read()
kept = re.search(r'^@llvm\.compiler\.used = .*$', text, re.M)
if kept:
    names = re.findall(r'ptr (@"[^"]+"|@[\w.$]+)', kept[0])
    dead = {n for n in names if n.startswith('@OBJC_SELECTOR_REFERENCES_') and len(re.findall(re.escape(n) + r'(?![\w.$])', text)) == 2}
    left = [n for n in names if n not in dead]
    line = f'@llvm.compiler.used = appending global [{len(left)} x ptr] [{", ".join("ptr " + n for n in left)}], section "llvm.metadata"'
    text = text.replace(kept[0], line)
    for n in dead: text = re.sub(rf'^{re.escape(n)} = .*\n', '', text, flags=re.M)
    open(sys.argv[1], 'w').write(text)
END
  clang -c $flags -Oz "$w/$2.small.ll" -o "$out/$2.o"
}
one birror_app.main birror
one birror_test.main birror-test
cp tools/link.sh tools/run.sh tools/idle.sh tools/test.sh tools/times.py tools/messages.m tools/Info.plist "$out/"
if [ -f logo/birror.icns ]; then cp logo/birror.icns "$out/"; fi
tools/check-calls.sh "$out"
python3 tools/messages.py app/sys.blood "$out/messages.txt" "$out/birror.o" "$out/birror-test.o"
tools/check-size.sh "$out"
if [[ $previous ]]; then
  if [[ $(stat -c '%d:%i:%z' "$dest") != "$previous" ]]; then
    echo "Output directory changed during the build: $dest" >&2
    exit 1
  fi
  mv -T "$dest" "$stage/old"
  # Check what actually moved in case a marker changed after stat.
  check_output "$stage/old"
fi
mv -T "$out" "$dest"
