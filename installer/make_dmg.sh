#!/bin/bash
# dist/Temly.app -> dist/Temly-<version>-mac-<arm64|x86_64>.dmg and latest-mac-<arch>.json.   Run on macOS after pyinstaller.
set -euo pipefail
ver="$1"; arch=$(uname -m)
cd "$(dirname "$0")/../dist"
file="Temly-$ver-mac-$arch.dmg"
rm -rf dmg "$file"; mkdir dmg
ditto Temly.app dmg/Temly.app
ln -s /Applications dmg/Applications
hdiutil create -volname Temly -srcfolder dmg -format UDZO -quiet "$file"
rm -rf dmg
printf '{"version":"%s","file":"%s","sha256":"%s","size":%s}\n' "$ver" "$file" "$(shasum -a 256 "$file" | cut -d' ' -f1)" \
  "$(stat -f %z "$file")" > "latest-mac-$arch.json"
cat "latest-mac-$arch.json"
