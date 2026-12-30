#!/bin/zsh
# Builds dist/Vitals.dmg for a GitHub release.
set -euo pipefail
cd "${0:A:h}"
# Work outside the project: iCloud adds attributes to synced files, and those break the app's signature.
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

if ! xcodebuild -project Vitals.xcodeproj -scheme Vitals -configuration Release \
    -derivedDataPath "$work/build" -destination 'generic/platform=macOS' build > "$work/build.log" 2>&1; then
  grep -E "error:" "$work/build.log" || tail -20 "$work/build.log"
  exit 1
fi

mkdir "$work/image"
ditto "$work/build/Build/Products/Release/Vitals.app" "$work/image/Vitals.app"
codesign --verify --deep --strict "$work/image/Vitals.app"
ln -s /Applications "$work/image/Applications"
hdiutil create -quiet -volname Vitals -srcfolder "$work/image" -fs HFS+ -format UDZO "$work/Vitals.dmg"

mkdir -p dist
mv -f "$work/Vitals.dmg" dist/Vitals.dmg
echo "Built $PWD/dist/Vitals.dmg"
