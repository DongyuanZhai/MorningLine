#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
APP=".cache/晨线设置.app"
mkdir -p "$APP/Contents/MacOS"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>local.MorningLine.settings</string>
<key>CFBundleName</key><string>晨线设置</string><key>CFBundleExecutable</key><string>MorningLine</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>3</string><key>CFBundleShortVersionString</key><string>2.0</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
PLIST
/usr/bin/swiftc -swift-version 5 -target arm64-apple-macosx14.0 -module-cache-path .cache/compiler setup/Settings.swift setup/KeyEntry.swift -o "$APP/Contents/MacOS/MorningLine"
/usr/bin/codesign --force --sign - "$APP"
/usr/bin/codesign --verify --strict "$APP"
