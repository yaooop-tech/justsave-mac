#!/bin/bash
# Download only the pinned Unix zipimport artifact. A failed download must
# never replace a good cached executable or become the next build's input.
set -euo pipefail
cd "$(dirname "$0")/.."
version='2026.12.12'
expected='64dc23fcd1838b1c085d20b4e60c63add7d8847f93348f58f28dc91ddf9a07cf'
target=work/tools/yt-dlp
mkdir -p work/tools
verify() {
    printf '%s  %s\n' "$expected" "$1" | shasum -a 256 -c -
}
if [[ -f "$target" ]] && verify "$target" >/dev/null 2>&1; then
    echo "yt-dlp $version verified"
    exit 0
fi
tmp="$(mktemp work/tools/yt-dlp.XXXXXXXX)"
trap 'rm -f "$tmp"' EXIT
echo "Downloading yt-dlp $version from its official GitHub release…"
curl --proto '=https' --proto-redir '=https' --fail --location --silent --show-error \
    --connect-timeout 20 --max-time 600 --retry 2 \
    "https://github.com/yt-dlp/yt-dlp/releases/download/$version/yt-dlp" -o "$tmp"
verify "$tmp"
mv -f "$tmp" "$target"
