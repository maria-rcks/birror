#!/bin/bash
# Links and signs birror.app and birror-test.app next to this script. A number as argument becomes the
# build number:
#   ./link.sh 2   makes an update, to see whether macOS keeps the permission
# Fails if a message in app/sys.blood does not fit the real classes here, or if birror.app takes more than 150 KB on disk.
set -eu
unset CDPATH
cd "$(dirname "$0")"
clang -fobjc-arc -mmacosx-version-min=15.0 messages.m -framework Foundation -framework AppKit \
  -framework AVFoundation -framework QuartzCore -framework ServiceManagement -o messages
./messages messages.txt
one() {
  local app=$1.app/Contents
  rm -rf "$1.app"; mkdir -p $app/MacOS
  cp Info.plist $app/
  plutil -replace CFBundleVersion -string "$2" $app/Info.plist
  plutil -replace CFBundleExecutable -string "$1" $app/Info.plist
  if [ -f birror.icns ]; then
    mkdir -p $app/Resources; cp birror.icns $app/Resources/
    plutil -replace CFBundleIconFile -string birror $app/Info.plist
  fi
  # The last two are only for the test.
  local more=; if [ "$1" != birror ]; then more="-framework CoreMedia -framework CoreMediaIO"; fi
  clang -mmacosx-version-min=15.0 -Wl,-dead_strip $1.o -lobjc -framework AppKit -framework Carbon \
    -framework CoreGraphics -framework QuartzCore $more -o $app/MacOS/$1
  strip -x $app/MacOS/$1
  # The requirement names the app instead of this one build, so that macOS can recognise the next build.
  # The test shares the name, and so the camera permission.
  codesign --force --sign - --identifier dev.birror.app -r='designated => identifier "dev.birror.app"' "$1.app"
}
one birror "${1:-1}"
one birror-test "${1:-1}"
codesign -d -r- birror.app 2>&1 | tail -n 1
size=$(du -sk birror.app | cut -f1)
echo "birror.app: $size KB on disk, 150 allowed"
[ "$size" -le 150 ]
