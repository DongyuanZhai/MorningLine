#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
app=".cache/晨线.app"
res="$app/Contents/Resources"
mkdir -p "$app/Contents/MacOS" "$res" .cache/compiler .cache/drawing
compile=(/usr/bin/swiftc -parse-as-library -swift-version 5 -target arm64-apple-macosx14.0 -module-cache-path .cache/compiler)
if [[ ! -f .cache/drawing/Morning.icns || ! -f .cache/drawing/Dusk.png || ! -f .cache/drawing/Dawn.png || desktop/Artwork.swift -nt .cache/drawing/Morning.icns ]]; then
  "${compile[@]}" desktop/Artwork.swift -o .cache/art
  .cache/art .cache/drawing
  /usr/bin/iconutil -c icns .cache/drawing/Morning.iconset -o .cache/drawing/Morning.icns
fi
cp .cache/drawing/{Morning.icns,Dawn.png,Dusk.png} "$res/"
cp .cache/drawing/Morning.iconset/icon_128x128.png "$res/Brand.png"
cp desktop/Info.plist "$app/Contents/Info.plist"
"${compile[@]}" desktop/{Language,AITerminology,Library,Discovery,Notices,Reader,LocalTranslation,Theme,Home,EditorialViews,Trends,ReadingPane,Pages,Window,Main}.swift -o "$app/Contents/MacOS/Morning"
/usr/bin/codesign --force --sign - "$app"
/usr/bin/codesign --verify --strict "$app"
