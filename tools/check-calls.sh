#!/bin/bash
# Fails if a function or class declared in app/sys.blood is in neither program in DIR. That is one nobody
# uses, or one the optimiser removed because the code before it can only fail. messages.py does the same
# for messages.
set -euo pipefail
unset CDPATH
cd "$(dirname "$0")/.."
w=$(mktemp -d); trap 'rm -rf "$w"' EXIT
sed -n '
  s|//.*||
  s/[[:space:]]*$//
  s/.*@objc_class("\([^"]*\)").*/_OBJC_CLASS_$_\1/p
  /@c_symbol("birror_/!s/.*@c_symbol("\([^"]*\)").*/_\1/p
  s/^ *fn .* = "\([^"]*\)"$/_\1/p
' app/sys.blood | sort -u > "$w/symbols"
llvm-nm --undefined-only -j "$1"/birror.o "$1"/birror-test.o | sort -u > "$w/have"
lost=$(comm -23 "$w/symbols" "$w/have")
[ -z "$lost" ] || { echo "declared, but in no program:"; echo "$lost"; exit 1; }
echo "$(wc -l < "$w/symbols") functions and classes, all in use"
