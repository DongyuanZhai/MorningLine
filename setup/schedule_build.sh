#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
APP=".cache/晨线更新.app"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Library/LaunchAgents"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>local.morningline.scheduler</string>
<key>CFBundleName</key><string>晨线更新</string><key>CFBundleExecutable</key><string>Schedule</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleVersion</key><string>1</string><key>CFBundleShortVersionString</key><string>1.0</string>
<key>LSMinimumSystemVersion</key><string>14.0</string><key>LSUIElement</key><true/>
</dict></plist>
PLIST
/usr/bin/python3 - <<'PY'
import plistlib
cfg={'Label':'local.morningline.digest','BundleProgram':'Contents/MacOS/Schedule','ProgramArguments':['Schedule','--daily'],'RunAtLoad':True,'StartCalendarInterval':[{'Hour':h,'Minute':15} for h in range(8,24)],'ProcessType':'Background','LimitLoadToSessionType':'Aqua'}
with open('.cache/晨线更新.app/Contents/Library/LaunchAgents/local.morningline.digest.plist','wb') as f: plistlib.dump(cfg,f)
PY
/usr/bin/swiftc -swift-version 5 -target arm64-apple-macosx14.0 -module-cache-path .cache/compiler setup/Schedule.swift -o "$APP/Contents/MacOS/Schedule"
/usr/bin/codesign --force --sign - "$APP"
/usr/bin/codesign --verify --strict "$APP"
