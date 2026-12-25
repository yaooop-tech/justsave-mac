#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../work/JustSave"
export CLANG_MODULE_CACHE_PATH="$PWD/../cache/clang"
sub="$1"
shift
swift "$sub" --cache-path "$PWD/../cache/spm" --scratch-path "$PWD/../build" "$@"
