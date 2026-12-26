#!/bin/bash
# Builds build/AWDL Auto.app (needs Xcode or the Command Line Tools: xcode-select --install)
set -e
cd "$(dirname "$0")"
A="build/AWDL Auto.app/Contents"; rm -rf build; mkdir -p "$A/MacOS"
for arch in arm64 x86_64; do swiftc -O -swift-version 5 -target $arch-apple-macos13 MenuBar.swift -o "build/$arch"; done
lipo -create build/arm64 build/x86_64 -output "$A/MacOS/awdl-auto-menu"; rm build/arm64 build/x86_64
cat > "$A/Info.plist" <<X
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>io.github.m2kyungmin.awdl-auto.menu</string>
<key>CFBundleName</key><string>AWDL Auto</string>
<key>CFBundleExecutable</key><string>awdl-auto-menu</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.0</string>
<key>LSMinimumSystemVersion</key><string>13.0</string>
<key>LSUIElement</key><true/>
</dict></plist>
X
codesign -f -s - "build/AWDL Auto.app"
echo "built: build/AWDL Auto.app"
