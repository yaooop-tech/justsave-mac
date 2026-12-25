#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
qa="$PWD/../../QA/Safari"
mkdir -p "$qa"
export SAFARI_EXTENSION="$qa/JustSaveSafari.appex"
./build.sh "$SAFARI_EXTENSION"
node --test Tests/events.test.mjs
flags=(-module-cache-path "${CLANG_MODULE_CACHE_PATH:-$qa/cache}" -target arm64-apple-macosx26.0 -parse-as-library)
xcrun --sdk macosx swiftc "${flags[@]}" Handoff.swift Tests/Verify.swift -o "$qa/verify"
"$qa/verify" "$SAFARI_EXTENSION"
if [[ "${1:-}" == --webkit ]]; then
    xcrun --sdk macosx swiftc "${flags[@]}" Tests/Toolbar.swift -o "$qa/toolbar"
    "$qa/toolbar" "$SAFARI_EXTENSION"
fi
