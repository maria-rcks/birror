#!/bin/bash
# Links DIR/birror.o on Linux, against empty stand-ins for Apple's libraries, and fails if birror.app
# would be larger than 150 KB. The result can't run; it only says how large the real one will be.
set -eu
dir=$1
w=$(mktemp -d); trap 'rm -rf "$w"' EXIT
{
  printf -- '--- !tapi-tbd\ntbd-version: 4\ntargets: [ arm64-macos ]\ninstall-name: /usr/lib/libSystem.B.dylib\nexports:\n  - targets: [ arm64-macos ]\n    symbols: [ dyld_stub_binder'
  llvm-nm --undefined-only -j "$dir/birror.o" | grep -v '^_objc_msgSend\$' | sort -u | sed "s/.*/, '&'/" | tr -d '\n'
  printf ' ]\n...\n'
} > "$w/all.tbd"
ld64.lld -arch arm64 -platform_version macos 15.0 15.0 -dead_strip -x -o "$w/birror" "$dir/birror.o" "$w/all.tbd"
# A disk hands out blocks of 4 KB. The last two are the seal over the files, and the folder's own.
blocks() { echo $(( ($(stat -c %s "$1") + 4095) / 4096 * 4 )); }
kb=$(( $(blocks "$w/birror") + $(blocks "$dir/Info.plist") + 4 ))
if [ -f "$dir/birror.icns" ]; then kb=$(( kb + $(blocks "$dir/birror.icns") )); fi
echo "birror.app: about $kb KB on disk, 150 allowed"
[ $kb -le 150 ]
