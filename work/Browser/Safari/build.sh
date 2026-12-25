#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
case "${1:-}" in
  /*.appex) ;;
  *) echo "Usage: $0 /absolute/path/to/JustSaveSafari.appex" >&2; exit 2 ;;
esac

contents="$1/Contents"
resources="$contents/Resources"
mkdir -p "$contents/MacOS" "$resources/icons"
plutil -lint Info.plist Safari.entitlements
xcrun --sdk macosx swiftc -module-cache-path "${CLANG_MODULE_CACHE_PATH:-$PWD/../../QA/Safari/cache}" -O -target arm64-apple-macosx26.0 -application-extension \
    -parse-as-library -module-name JustSaveSafari -Xlinker -e -Xlinker _NSExtensionMain \
    Handoff.swift SafariWebExtensionHandler.swift -o "$contents/MacOS/JustSaveSafari"
cp Info.plist "$contents/"
cp Resources/manifest.json Resources/background.js Resources/toolbar-icon.svg Resources/menu-dark.svg Resources/menu-light.svg ../Chrome/resolve.js "$resources/"
for size in 16 32 48 128; do
    cp "../Chrome/icons/$size.png" "$resources/icons/"
done
codesign --force --sign - --entitlements Safari.entitlements "$1"
codesign --verify --strict "$1"
