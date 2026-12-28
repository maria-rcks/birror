#!/bin/bash
# Links DIR/birror.o on Linux, against empty stand-ins for Apple's libraries, and fails if birror.app
# would be larger than 150 KB. The result can't run; it only says how large the real one will be.
set -euo pipefail
dir=$1
w=$(mktemp -d); trap 'rm -rf "$w"' EXIT
{
  printf -- '--- !tapi-tbd\ntbd-version: 4\ntargets: [ arm64-macos ]\ninstall-name: /usr/lib/libSystem.B.dylib\nexports:\n  - targets: [ arm64-macos ]\n    symbols: [ dyld_stub_binder'
  llvm-nm --undefined-only -j "$dir/birror.o" | sed '/^_objc_msgSend\$/d' | sort -u | sed "s/.*/, '&'/" | tr -d '\n'
  printf ' ]\n...\n'
} > "$w/all.tbd"
ld64.lld -arch arm64 -platform_version macos 15.0 15.0 -dead_strip -x -o "$w/birror" "$dir/birror.o" "$w/all.tbd"
# Allow 4 KB of overhead and round each file up to a full 4 KB block.
files=("$w/birror" "$dir/Info.plist")
if [ -f "$dir/birror.icns" ]; then files+=("$dir/birror.icns"); fi
kb=4
for file in "${files[@]}"; do
  bytes=$(stat -Lc %s "$file")
  kb=$(( kb + (bytes + 4095) / 4096 * 4 ))
done
echo "birror.app: about $kb KB on disk, 150 allowed"
[ $kb -le 150 ]
