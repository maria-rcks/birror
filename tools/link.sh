#!/bin/bash
# Links and signs birror.app and birror-test.app next to this script. A number as argument becomes the
# build number:
#   ./link.sh 2   makes an update, to see whether macOS keeps the permission
# Fails if a message in app/sys.blood does not fit the real classes here, or if birror.app takes more than 150 KB on disk.
set -euo pipefail
unset CDPATH
cd "$(dirname "$0")"
check_bundle() {
  local bundle=$1 file
  find "$bundle" -depth -print0 | while IFS= read -r -d '' file; do
    if [[ ! -L $file ]]; then
      case "$file" in
        "$bundle"|"$bundle"/Contents|"$bundle"/Contents/MacOS|\
        "$bundle"/Contents/Resources|"$bundle"/Contents/_CodeSignature)
          if [[ -d $file ]]; then
            if [[ ${3:-} == discard ]]; then rmdir "$file" || exit 1; fi
            continue
          fi ;;
        "$bundle"/Contents/Info.plist|"$bundle"/Contents/MacOS/"$2"|\
        "$bundle"/Contents/Resources/birror.icns|"$bundle"/Contents/_CodeSignature/CodeResources)
          if [[ -f $file ]]; then
            if [[ ${3:-} == discard ]]; then rm "$file" || exit 1; fi
            continue
          fi ;;
      esac
    fi
    printf 'Refusing to replace unexpected entry: %q\n' "$file" >&2
    exit 1
  done
}
for name in birror birror-test; do
  if [[ -e $name.app || -L $name.app ]]; then check_bundle "$name.app" "$name"; fi
done

stage=$(mktemp -d ./.birror.XXXXXXXX)
publishing=
cleanup() {
  local app failed= retain=
  if [[ $publishing ]]; then
    for app in birror-test.app birror.app; do
      if [[ ! -d $stage/new/$app ]]; then
        # Files may have been added while this bundle was published.
        if ! mv "$app" "$stage/new/$app"; then
          failed=1
        elif ! check_bundle "$stage/new/$app" "${app%.app}"; then
          echo "Rolled-back bundle saved in $PWD/$stage/new/$app" >&2
          retain=1
        fi
      fi
      if [[ -e $stage/old/$app || -L $stage/old/$app ]]; then
        if [[ -e $app || -L $app ]] || ! mv "$stage/old/$app" "$app"; then
          failed=1
        fi
      fi
    done
    if [[ $failed ]]; then
      echo "Could not restore all bundles. Check $PWD/$stage/old before retrying." >&2
      return 1
    fi
    if [[ $retain ]]; then return 1; fi
  elif [[ -d $stage/old ]]; then
    # A writer can still have an old bundle open after both moves. Check
    # again, then remove only known files and empty directories.
    for app in birror.app birror-test.app; do
      if [[ -e $stage/old/$app || -L $stage/old/$app ]]; then
        if ! check_bundle "$stage/old/$app" "${app%.app}" ||
           ! check_bundle "$stage/old/$app" "${app%.app}" discard; then
          echo "Previous bundle retained in $PWD/$stage/old/$app" >&2
          retain=1
        fi
      fi
    done
    if [[ $retain ]]; then return 1; fi
    rmdir "$stage/old" || return 1
  fi
  rm -rf "$stage"
}
trap cleanup EXIT
mkdir "$stage/new" "$stage/old"
clang -fobjc-arc -mmacosx-version-min=15.0 messages.m -framework Foundation -framework AppKit \
  -framework AVFoundation -framework QuartzCore -framework ServiceManagement -o "$stage/messages"
"$stage/messages" messages.txt
one() {
  local app=$stage/new/$1.app/Contents
  mkdir -p $app/MacOS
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
  codesign --force --sign - --identifier dev.birror.app -r='designated => identifier "dev.birror.app"' "$stage/new/$1.app"
}
one birror "${1:-1}"
one birror-test "${1:-1}"
codesign -d -r- "$stage/new/birror.app" 2>&1 | tail -n 1
size=$(du -sk "$stage/new/birror.app" | cut -f1)
echo "birror.app: $size KB on disk, 150 allowed"
[ "$size" -le 150 ]

# Keep both originals until both replacements are in place.
publishing=1
for name in birror birror-test; do
  if [[ -e $name.app || -L $name.app ]]; then
    mv "$name.app" "$stage/old/$name.app"
    check_bundle "$stage/old/$name.app" "$name"
  fi
done
for app in birror.app birror-test.app; do
  [[ ! -e $app && ! -L $app ]] || exit 1
  mv "$stage/new/$app" "$app"
done
publishing=
