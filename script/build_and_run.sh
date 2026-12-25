#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
MODE="${1:-run}"
export CLANG_MODULE_CACHE_PATH="$PWD/work/cache/clang"
APP="$PWD/outputs/就存.app"
CONTENTS="$APP/Contents"
EXT="$CONTENTS/PlugIns/JustSaveSafari.appex"
TOOLS="$PWD/work/tools"
case "$MODE" in
    --build|--debug|debug|run|--verify|verify|--logs|logs|--telemetry|telemetry) ;;
    *) echo "Usage: $0 [--build|--debug|--verify|--logs|--telemetry]" >&2; exit 2;;
esac
if [[ "$(uname -m)" != "arm64" ]]; then
    echo "需要 Apple 芯片 Mac，请使用原生 arm64 终端。" >&2
    exit 1
fi
if [[ -e "$CONTENTS/MacOS/JustSave" ]] && /usr/sbin/lsof -t "$CONTENTS/MacOS/JustSave" >/dev/null 2>&1; then
    echo "请先完成下载并退出正在运行的就存，再重新构建。" >&2
    exit 1
fi
./script/fetch_engine.sh
./script/swiftpm.sh build -c release
BIN="$(./script/swiftpm.sh build -c release --show-bin-path)/JustSave"
mkdir -p "$CONTENTS/MacOS" "$CONTENTS/Resources/zh-Hans.lproj" outputs/Chrome
cp "$BIN" "$CONTENTS/MacOS/JustSave"
cp work/JustSave/Resources/Info.plist "$CONTENTS/"
ICON="$(plutil -extract CFBundleIconFile raw "$CONTENTS/Info.plist")"
swift script/Icon.swift --app-only
iconutil -c icns -o "$CONTENTS/Resources/$ICON" work/build/JustSave.iconset
cp "$TOOLS/yt-dlp" "$CONTENTS/Resources/"
echo '"CFBundleDisplayName" = "就存"; "CFBundleName" = "就存";' > "$CONTENTS/Resources/zh-Hans.lproj/InfoPlist.strings"
cp LICENSE THIRD_PARTY_NOTICES.md "$CONTENTS/Resources/"
cp -R work/Browser/Chrome/. outputs/Chrome/
./work/Browser/Safari/build.sh "$EXT"
IDENTITY="${SIGN_IDENTITY:--}"
if [[ "$IDENTITY" == "-" ]]; then
    echo "使用临时签名进行本地构建。Safari 扩展可能无法启用。" >&2
fi
codesign --force --sign "$IDENTITY" --options runtime --entitlements work/Browser/Safari/Safari.entitlements "$EXT"
codesign --force --sign "$IDENTITY" --options runtime "$APP"
plutil -lint "$CONTENTS/Info.plist"
codesign --verify --deep --strict --verbose=2 "$APP"
# Updating nested files alone leaves Finder and Dock with the old bundle date.
touch "$APP"
case "$MODE" in
    --build) exit 0;;
    --debug|debug) lldb -- "$CONTENTS/MacOS/JustSave";;
    run|--verify|verify|--logs|logs|--telemetry|telemetry)
        /usr/bin/open -n "$APP"
        case "$MODE" in
            --verify|verify) sleep 2; pgrep -x JustSave;;
            --logs|logs) /usr/bin/log stream --info --style compact --predicate 'process == "JustSave"';;
            --telemetry|telemetry) /usr/bin/log stream --info --style compact --predicate 'subsystem == "org.justsave.mac"';;
        esac;;
esac
