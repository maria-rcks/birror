#!/bin/bash
# Fails if a call declared in app/sys.blood is in neither program in DIR. That is a call nobody uses, or
# one the optimiser removed because the code before it can only fail.
set -eu
cd "$(dirname "$0")/.."
w=$(mktemp -d); trap 'rm -rf "$w"' EXIT
sed -n 's/.*@objc("\([^"]*\)").*/\1/p' app/sys.blood | sort -u > "$w/selectors"
{
  sed -n 's/.*@objc_class("\([^"]*\)").*/_OBJC_CLASS_$_\1/p' app/sys.blood
  sed -n 's/.*@c_symbol("\([^"]*\)").*/_\1/p' app/sys.blood | grep -v '^_birror_'
  sed -n 's/^ *fn .* = "\([^"]*\)"$/_\1/p' app/sys.blood
} | sort -u > "$w/symbols"
for o in "$1"/*.o; do
  llvm-nm --undefined-only -j "$o" >> "$w/imports"
  llvm-objcopy --dump-section=__TEXT,__objc_methname="$w/names" "$o" "$w/ignored"
  tr '\0' '\n' < "$w/names" >> "$w/methods"
done
sort -u "$w/imports" > "$w/have"; sort -u "$w/methods" > "$w/sent"
lost=$(comm -23 "$w/symbols" "$w/have"; comm -23 "$w/selectors" "$w/sent")
[ -z "$lost" ] || { echo "declared, but in no program:"; echo "$lost"; exit 1; }
echo "$(wc -l < "$w/symbols") functions and classes and $(wc -l < "$w/selectors") messages, all in use"
