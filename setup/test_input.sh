#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
mkdir -p .cache
/usr/bin/swiftc -swift-version 5 -target arm64-apple-macosx14.0 -module-cache-path .cache/compiler setup/KeyEntry.swift setup/TestKeyEntry.swift -o .cache/test-key-entry
.cache/test-key-entry "$@"
