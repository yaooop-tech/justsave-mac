# JustSave for Mac · 就存

A native macOS app for saving videos you have permission to download. The interface is in Simplified Chinese. This release provides source code for Apple silicon Macs running macOS 26 or later.

[中文说明](../README.md) · [MIT license](../LICENSE) · [Responsible use and privacy](RESPONSIBLE_USE.md#english-summary)

## Build

Install Xcode 26 or later, Python 3.11+, Node.js 22.7+ (24 recommended), and FFmpeg with FFprobe and libx264. The app searches for tools in `/opt/homebrew/bin`, `/usr/local/bin` and the Python 3.12 framework bin directory.

From the repository root, run the following commands.

```sh
./script/build_and_run.sh --build
open outputs/就存.app
```

The build downloads a pinned Unix yt-dlp release and checks its SHA-256 digest. Subsequent builds can reuse a verified copy. Review [third-party notices](../THIRD_PARTY_NOTICES.md) before distributing binaries.

## Save a video

Paste or drop a link into the app. To use the context menu, enable 就存 in Safari Settings → Extensions, or load `outputs/Chrome` as an unpacked Chrome extension. Safari may require a local developer signature. The build defaults to ad hoc signing. Set `SIGN_IDENTITY` to your own signing identity to rebuild with a certificate.

Right-click a video or link and select **下载此视频…**. Confirm the title, then pick a resolution. **原画质** keeps the selected available stream without re-encoding. **压缩 MP4** converts it locally to H.264 with optional AAC audio and a maximum short edge of 1080 pixels. Availability depends on the site and the source.

Press ⌘N to add multiple links, ⇧⌘D to start ready items, or ⌘J for history. Click **查看** to reveal a saved file in Finder.

## Tests

```sh
./script/integration.sh
node --test work/Browser/tests/*.test.mjs
./work/Browser/Safari/test.sh --webkit
```

Tests use local generated media and a nonpersistent WebKit context. They do not establish availability on third-party websites.
