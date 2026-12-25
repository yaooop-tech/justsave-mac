# Third-party software

The source release contains the application, extensions, tests and icon generator. Its MIT license covers this project's own code. Each dependency retains its own license.

## Components fetched during a local build

- [yt-dlp 2026.12.12](https://github.com/yt-dlp/yt-dlp/releases/tag/2026.12.12) is obtained from the official release. The build checks the SHA-256 of the Unix zipimport file before copying it into the app. See [upstream licensing](https://github.com/yt-dlp/yt-dlp#licensing) and the [Unlicense](https://github.com/yt-dlp/yt-dlp/blob/2026.12.12/LICENSE).
- The pinned file includes [yt-dlp-ejs](https://github.com/yt-dlp/ejs) 0.9.0 (Unlicense), with [astring](https://github.com/davidbonnet/astring) 1.9.0 (MIT) and [Meriyah](https://github.com/meriyah/meriyah) 7.4.2 (ISC). Their full copyright and permission notices are preserved in the unmodified helper at `yt_dlp_ejs/yt/solver/lib.min.js`.

## External programs

The application invokes separately installed [Python](https://docs.python.org/3/license.html), [FFmpeg and FFprobe](https://ffmpeg.org/legal.html), and, where available, [Node.js](https://github.com/nodejs/node/blob/main/LICENSE). The local FFmpeg build must support libx264 for the MP4 compression option.

Before distributing a compiled app, review the licensing and attribution obligations for every component in your build. Different FFmpeg configurations and different yt-dlp release artifacts can carry different terms.
