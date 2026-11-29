#!/usr/bin/env bash
# Packages a built RoomTunes.app into a distributable .dmg (CI: build.yml
# and release.yml's build-macos jobs). Run from the repository root.
#
#   scripts/package-macos.sh <build-dir> <output.dmg>
#
# - macdeployqt copies the Qt frameworks, plugins and the QML modules the
#   app imports (found by scanning src/app/qml) into the bundle.
# - The bundle is then ad-hoc signed. Apple Silicon refuses to run
#   unsigned code at all, and macdeployqt's edits invalidate the linker's
#   own ad-hoc signature. Ad-hoc is not a Developer ID: Gatekeeper still
#   asks on first launch (right-click > Open, or Privacy & Security >
#   Open Anyway).
# - The .dmg holds the app plus an /Applications shortcut to drag it onto.
set -euo pipefail

build_dir="$1"
dmg="$2"
app="${build_dir}/RoomTunes.app"

if [[ ! -d "${app}" ]]; then
    echo "No app bundle at ${app}" >&2
    exit 1
fi

macdeployqt "${app}" -qmldir=src/app/qml -always-overwrite

codesign --force --deep --sign - "${app}"
codesign --verify --deep --strict --verbose=2 "${app}"

staging="$(mktemp -d)"
trap 'rm -rf "${staging}"' EXIT
cp -R "${app}" "${staging}/Room Tunes.app"
ln -s /Applications "${staging}/Applications"
for file in LICENSE NOTICES; do
    [[ -f "${file}" ]] && cp "${file}" "${staging}/"
done

rm -f "${dmg}"
hdiutil create -volname "Room Tunes" -srcfolder "${staging}" -fs HFS+ -format UDZO "${dmg}"
echo "Created ${dmg}"
