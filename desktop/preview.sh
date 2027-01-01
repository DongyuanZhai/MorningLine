#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
app=".cache/Preview.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp .cache/晨线.app/Contents/Resources/{Dawn,Dusk,Brand}.png "$app/Contents/Resources/"
sed -e 's/local.MorningLine.Reader/local.MorningLine.Preview/g' -e 's/<string>晨线<\//<string>Preview<\//g' desktop/Info.plist > "$app/Contents/Info.plist"
/usr/bin/swiftc -parse-as-library -swift-version 5 -target arm64-apple-macosx14.0 -module-cache-path .cache/compiler desktop/{Language,AITerminology,Library,Discovery,Notices,Reader,LocalTranslation,Theme,Home,EditorialViews,Trends,ReadingPane,Pages,Window,Preview}.swift -o "$app/Contents/MacOS/Morning"
/usr/bin/codesign --force --sign - "$app"
