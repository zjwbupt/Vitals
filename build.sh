#!/bin/zsh
# Builds a Release copy of Vitals into dist/. Pass --install to also put it in /Applications.
set -euo pipefail
cd "${0:A:h}"
mkdir -p build dist
if ! xcodebuild -project Vitals.xcodeproj -scheme Vitals -configuration Release \
    -derivedDataPath build/Release -destination 'generic/platform=macOS' build > build/release.log 2>&1; then
  grep -E "error:" build/release.log || tail -20 build/release.log
  exit 1
fi
rm -rf dist/Vitals.app
ditto build/Release/Build/Products/Release/Vitals.app dist/Vitals.app
echo "Built $PWD/dist/Vitals.app"
if [[ "${1:-}" == "--install" ]]; then
  pkill -x Vitals || true
  rm -rf /Applications/Vitals.app
  ditto dist/Vitals.app /Applications/Vitals.app
  open /Applications/Vitals.app
  echo "Installed to /Applications"
fi
