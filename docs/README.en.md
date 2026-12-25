<p align="center">
  <img src="icon.png" width="80" height="80" alt="JustSave app icon">
</p>
<h1 align="center">JustSave for Mac · 就存</h1>
<p align="center">
  <strong>Right-click a video in Safari or Chrome. Pick a quality for each clip and download them together.</strong>
</p>
<p align="center">
  <a href="../README.md">简体中文</a> · English　｜　<a href="#quick-start">Quick start</a> · <a href="#browser-extensions">Browser extensions</a> · <a href="RESPONSIBLE_USE.md#english-summary">Privacy and usage</a>
</p>

<p align="center">
  <img src="screenshots/context-menu.png" width="720" alt="The JustSave command is highlighted in the native context menu over a simulated YouTube video about colored vinyl">
</p>

**Right-click a video or a post link and choose 下载此视频… (Download this video).** JustSave opens the link in the Mac app and shows a preview, duration and available resolutions. Keep browsing and adding clips without losing earlier selections. Downloads start when you confirm.

> The screenshots show the running app and its Safari extension in a WebKit test window. The cover photos illustrate fictional YouTube, Instagram and Bilibili posts. Formats and progress values are simulated. Menu icons depend on your system settings. The app interface is in Simplified Chinese.

## Browser extensions

| Where you are | How to add a video |
| --- | --- |
| Watching a video | Right-click the player. Choose **下载此视频…**, the command with an ellipsis, to open the quality picker in JustSave. |
| Scrolling through a feed | Right-click a post link or its timestamp. In a Weibo video overlay you can also click the JustSave toolbar icon. |
| A player replaces the browser menu | Right-click an empty part of the page or use the toolbar icon. If there are several videos, open the individual post first. |
| You already have several links | Press ⌘N for **批量添加** (Add multiple), then paste one URL per line. You can also drag links into the window. |

The Safari extension is bundled with the app. The Chrome extension loads separately. Both send links to JustSave on your Mac and require the desktop app. They read relevant page information when you interact with them and do not request permanent access to every site.

## Choose a quality for each video

<p align="center">
  <img src="screenshots/queue.png" width="662" alt="A 4K YouTube video about colored vinyl, a Sunday brunch Reel set to compressed MP4 and a 1080p Bilibili record store visit in one queue">
</p>

Keep a **YouTube** comparison of colored vinyl in 4K, compress a 30-second **Instagram** brunch Reel to MP4 and save a **Bilibili** record shop visit in 1080p. Click **下载** (Download) on a single row or **全部下载** (Download all) to start every ready item.

- **原画质 · Original quality** preserves the selected stream without re-encoding. Separate video and audio tracks are merged automatically. The platform may already have transcoded the creator's upload.
- **压缩 MP4 · Compressed MP4** converts the video locally to H.264 with AAC audio when present. The short edge is capped at 1080 pixels. To use less bandwidth, select a lower source resolution first.
- **Available formats** depend on the source. Options can include 480p, 720p, 1080p, 2K (1440p) and 4K (2160p). Portrait videos are labeled by their shorter edge.

## Follow each transfer

<p align="center">
  <img src="screenshots/transfers.png" width="662" alt="One item downloading with a blue-to-purple progress bar, one compressing with orange dots and one ready to reveal in Finder">
</p>

Blue and purple bars track downloads. Orange dots indicate local compression. Click **查看** (Show in Finder) on a finished item while the others continue. You can cancel or retry individual items. Files with matching names receive a number to keep both copies.

| Shortcut | Action | Shortcut | Action |
| --- | --- | --- | --- |
| ⌘N | Add multiple URLs | ⇧⌘V | Paste and inspect |
| ⇧⌘D | Download all ready items | ⌘J | Open download history |
| ⇧⌘S | Choose a destination | | |

JustSave recognizes individual video links from sites including YouTube, Bilibili, Weibo, X, Instagram, Pinterest, TikTok and Vimeo. On Pinterest, use a single video Pin. Availability varies with the website, region, permissions and source. Live streams, paywalled content and DRM-protected videos are outside the supported scope.

## Quick start

**Version 1.2.2 is a source release.** You need an Apple silicon Mac running macOS 26 or later and Xcode 26 or later with the corresponding SDK. Open Xcode once to finish setup.

### 1. Build the app

Download **Source code (zip)** from the v1.2.2 release on GitHub. Extract it and run the following commands in the project directory. Skip the first two commands if your dependencies are ready.

```sh
brew install python node ffmpeg
ffmpeg -hide_banner -encoders | grep libx264
./script/build_and_run.sh --build
open outputs/就存.app
```

Use Python 3.11+, Node.js 22.7+ (24 recommended) and FFmpeg with FFprobe and libx264. The build downloads a pinned yt-dlp release from its official GitHub repository and verifies its SHA-256 digest before caching it.

### 2. Enable your browser extension

Click the puzzle piece in the top-right corner of the app to open the browser setup panel.

<p align="center">
  <img src="screenshots/extensions.png" width="530" alt="The browser setup panel offers Safari extension settings and a button to reveal the unpacked Chrome extension">
</p>

- In **Safari**, click **打开 Safari 扩展设置** (Open Safari Extension Settings) and enable **就存**. Safari may reject the default ad hoc signature. If you have a local developer identity, quit the app, set the `SIGN_IDENTITY` environment variable to your certificate identifier and rebuild.
- In **Chrome**, open `chrome://extensions`, enable Developer mode, select **Load unpacked** and choose `outputs/Chrome`. Keep the directory in place. Allow Chrome to open the app when prompted.
- **Without an extension**, paste or drag a link into the app. In apps that support macOS Services, select a URL and choose **Services → 用就存打开** (Open with JustSave).

<details>
<summary><strong>Development and tests</strong></summary>

The app looks for tools in `/opt/homebrew/bin`, `/usr/local/bin` and `/Library/Frameworks/Python.framework/Versions/3.12/bin`. See [fetch_engine.sh](../script/fetch_engine.sh) for the pinned version and digest.

```sh
./script/integration.sh
node --test work/Browser/tests/*.test.mjs
./work/Browser/Safari/test.sh --webkit
```

Integration tests serve generated MP4 and HLS clips over loopback to check merging, transcoding, concurrent downloads and file naming. Browser tests use example URLs and a nonpersistent WebKit context. No social media sign-in is required.

[App and media handling](../work/JustSave) · [Browser extensions](../work/Browser) · [Icon generator](../script/Icon.swift)

</details>

## License and privacy

The [MIT license](../LICENSE) permits modification, redistribution and commercial use of the project code with the copyright and license notices retained. [Third-party software](../THIRD_PARTY_NOTICES.md) has its own terms.

Only save content you own or have the right to download. Respect platform terms, copyright, privacy and access controls. JustSave does not host videos. The queue stays in memory. The destination and up to 20 completed file paths are kept in local preferences. [Read about data handling and responsible use](RESPONSIBLE_USE.md#english-summary).
