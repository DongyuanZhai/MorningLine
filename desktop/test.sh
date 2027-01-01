#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .cache/compiler
/usr/bin/swiftc -parse-as-library -swift-version 5 -target arm64-apple-macosx14.0 -module-cache-path .cache/compiler desktop/{Language,AITerminology,Library,Discovery,Notices,Reader,TestReader}.swift -o .cache/test-morning
.cache/test-morning
/usr/bin/python3 -I test_dawn.py
/bin/bash setup/test_input.sh
