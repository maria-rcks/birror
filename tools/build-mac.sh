#!/bin/bash
# birror for a Mac with Apple silicon, in two halves.
#   on Linux:   tools/build-mac.sh DIR     compiles it, checks its size, and leaves DIR ready to copy
#   on the Mac: DIR/link.sh                links birror.app and birror-test.app there and signs them
# Linux needs Blood, clang 18 and LLVM's tools. The Mac needs Apple's command line tools; nothing is installed.
set -eu
out=$(realpath -m "$1")
cd "$(dirname "$0")/.."
w=$(mktemp -d); trap 'rm -rf "$w"' EXIT
rm -rf "$out"; mkdir -p "$out"
# Blood writes one file per group of functions. Joined into one and optimised for size, birror is half as large.
one() {
  blood build "$1" --target macos-arm64 --emit ir -o "$w/$2" >"$w/$2.log" 2>&1 || { cat "$w/$2.log"; return 1; }
  local flags; flags=$(sed -n 's/^cflags: //p' "$w/$2/MANIFEST.txt")
  llvm-link "$w/$2"/*.ll -o "$w/$2.bc" 2>/dev/null
  opt -passes='forceattrs,internalize,default<Oz>,globaldce' -force-attribute=minsize -force-attribute=optsize \
    -internalize-public-api-list=main "$w/$2.bc" -o "$w/$2.small.bc"
  clang -c $flags -Oz "$w/$2.small.bc" -o "$out/$2.o"
}
one birror.main birror
one birror_test.main birror-test
cp tools/link.sh tools/run.sh tools/idle.sh tools/Info.plist "$out/"
if [ -f logo/birror.icns ]; then cp logo/birror.icns "$out/"; fi
tools/check-calls.sh "$out"
tools/check-size.sh "$out"
