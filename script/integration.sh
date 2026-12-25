#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
./script/fetch_engine.sh
export MEDIA_FIXTURE="$PWD/work/QA/fixture"
mkdir -p "$MEDIA_FIXTURE"
(
 cd "$MEDIA_FIXTURE"
 ffmpeg -nostdin -v error -y -f lavfi -i testsrc2=size=1280x720:rate=24 -f lavfi -i sine=frequency=550 -t 3 -c:v libx264 -crf 17 -preset veryfast -c:a aac -shortest input.mp4
 for res in 720 480; do
  ffmpeg -nostdin -v error -y -i input.mp4 -an -vf scale=-2:$res -c:v libx264 -crf 17 -preset veryfast -f hls -hls_time 4 -hls_playlist_type vod "v$res.m3u8"
 done
 ffmpeg -nostdin -v error -y -i input.mp4 -vn -c:a aac -f hls -hls_time 4 -hls_playlist_type vod audio.m3u8
 cat > master.m3u8 <<'M3U'
#EXTM3U
#EXT-X-VERSION:3
#EXT-X-MEDIA:TYPE=AUDIO,GROUP-ID="stereo",NAME="Track",DEFAULT=YES,AUTOSELECT=YES,URI="audio.m3u8"
#EXT-X-STREAM-INF:BANDWIDTH=3000000,RESOLUTION=1280x720,CODECS="avc1.64001f,mp4a.40.2",AUDIO="stereo"
v720.m3u8
#EXT-X-STREAM-INF:BANDWIDTH=1300000,RESOLUTION=854x480,CODECS="avc1.64001f,mp4a.40.2",AUDIO="stereo"
v480.m3u8
M3U
)
# Bind a random local port before making the address available to tests.
port_file="$(mktemp work/QA/port.XXXXXXXX)"
python3 - "$MEDIA_FIXTURE" "$port_file" > work/QA/fixture-server.log 2>&1 <<'PYTHON' &
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
import sys

handler = partial(SimpleHTTPRequestHandler, directory=sys.argv[1])
with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
    Path(sys.argv[2]).write_text(str(server.server_port))
    server.serve_forever()
PYTHON
server=$!
stop_fixture_server() {
    kill "$server" 2>/dev/null || true
    wait "$server" 2>/dev/null || true
    rm -f "$port_file"
}
trap stop_fixture_server EXIT
for _ in {1..100}; do
    [[ ! -s "$port_file" ]] || break
    kill -0 "$server"
    sleep 0.05
done
[[ -s "$port_file" ]] || { echo "Fixture server did not start" >&2; exit 1; }
export MEDIA_SOURCE="http://127.0.0.1:$(cat "$port_file")"
./script/swiftpm.sh test
