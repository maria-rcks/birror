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
# The one package birror uses, Blood's own `objc`, as package.lock pins it. Needs the network once.
blood pkg fetch >/dev/null
# Blood writes one file per group of functions. Joined into one and optimised for size, birror is half as large.
# Every check names its place in the source, should it fail. The app shares one name between all of them,
# as `blood build --strip-blame` would, which can't write IR. The test keeps the places.
unplace() {
  sed -Ei '/^declare/!s/(@__blood_trap_[a-z_]+\(ptr )(nonnull )?@\.site_[A-Za-z0-9_.-]+/\1@birror_place/' "$1"/*.ll
  for f in $(grep -l '@birror_place' "$1"/*.ll); do echo '@birror_place = external hidden constant { i32, i32 }' >> "$f"; done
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
  clang -c $flags -Oz "$w/$2.small.bc" -o "$out/$2.o"
}
one birror.main birror
one birror_test.main birror-test
cp tools/link.sh tools/run.sh tools/idle.sh tools/test.sh tools/times.py tools/messages.m tools/Info.plist "$out/"
if [ -f logo/birror.icns ]; then cp logo/birror.icns "$out/"; fi
tools/check-calls.sh "$out"
python3 tools/messages.py app/sys.blood "$out/messages.txt" "$out/birror.o" "$out/birror-test.o"
tools/check-size.sh "$out"
