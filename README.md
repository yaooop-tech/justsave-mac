<p align="center">
  <img src="docs/icon.png" width="112" height="112" alt="就存应用图标">
</p>

<h1 align="center">就存 · JustSave for Mac</h1>

<p align="center">
  在 Safari 或 Chrome 里右键点按视频，选好画质，保存到 Mac。<br>
  A native macOS video saver with browser shortcuts, per-video quality and batch downloads.
</p>

<p align="center">
  <strong>1.2.2</strong> · macOS 26+ · Apple silicon · SwiftUI · <a href="LICENSE">MIT</a><br>
  <a href="docs/README.en.md">English</a> · <a href="docs/RESPONSIBLE_USE.md">使用与隐私说明</a> · <a href="THIRD_PARTY_NOTICES.md">第三方组件</a>
</p>

## 使用

1. 右键点按视频或帖子链接，选「下载此视频…」。也可以把网址粘贴或拖进应用。并排打开多个网页时，每次添加都会保留之前的列表和选择。
2. 检查标题、画质和保存位置。每条视频都可以单独选「原画质」或「压缩 MP4」。
3. 点「下载」，或用「批量添加」一次粘贴多条链接。解析完毕后，「全部下载」会启动所有已就绪的任务。
4. 下载完成后点「查看」，在访达中定位文件。若文件同名，应用会自动编号。

| 模式 | 保存结果 |
| --- | --- |
| 原画质 | 保存所选的可用媒体流，音画分离时自动合并。平台可能已转码，无法保证取得作者上传的母文件。 |
| 压缩 MP4 | 本机转换为 H.264 视频和 AAC 音频（如有），短边最多 1080 像素。若要减少下载流量，请先选择较低画质。 |

可识别哔哩哔哩、YouTube、微博、X、Instagram、Pinterest 等网站的链接。480p、720p、1080p、2K（1440p）和 4K（2160p）按片源提供的实际规格显示。网站、地区与访问权限可能影响结果。请优先使用单条视频链接。在微博弹层中可点浏览器工具栏图标，在 Pinterest 中请使用单个视频 Pin 的网址。

| 快捷键 | 操作 |
| --- | --- |
| ⌘N | 批量添加 |
| ⇧⌘V | 粘贴并解析 |
| ⇧⌘D | 下载所有就绪项目 |
| ⌘J | 下载记录 |
| ⇧⌘S | 选择保存位置 |

## 从源码构建

本版本以源码发布。需要 Apple 芯片 Mac、macOS 26 或更新版本、Xcode 26 或更新版本（含 macOS 26 SDK 或更新版本）。请先打开 Xcode 完成首次设置。

准备 Python 3.11+、Node.js 22.7+（推荐 24）和包含 FFprobe、libx264 的 FFmpeg。使用 Homebrew 时可以运行以下命令。

```sh
brew install python node ffmpeg
ffmpeg -hide_banner -encoders | grep libx264
```

应用从 `/opt/homebrew/bin`、`/usr/local/bin` 和 `/Library/Frameworks/Python.framework/Versions/3.12/bin` 查找工具。请确保这些目录中能找到对应的程序。

在源码根目录运行以下命令。

```sh
./script/build_and_run.sh --build
open outputs/就存.app
```

首次构建会从 yt-dlp 的官方 GitHub Release 下载固定版本并核对 SHA-256。可在 [fetch_engine.sh](script/fetch_engine.sh) 查看版本和校验值。后续构建可复用通过校验的缓存。应用使用本机已安装的 Python、FFmpeg、FFprobe 和可用的 Node.js。

## 启用浏览器扩展

- **Safari**  打开应用后，进入 Safari 的「设置 → 扩展」并启用「就存」。默认的临时签名可能无法启用扩展。若有本机开发签名身份，请退出应用，设置 `SIGN_IDENTITY` 为对应证书的标识，再执行构建命令。无需把证书、密钥或账号写入源码。
- **Chrome**  打开 `chrome://extensions`，启用开发者模式，点「加载已解压的扩展程序」，选中 `outputs/Chrome`。请保留这个目录。首次使用时允许浏览器打开应用。
- **直接粘贴**  无需浏览器扩展。在支持 macOS 服务的应用里，也可以选中网址，选择「服务 → 用就存打开」。

## 开发与测试

```sh
./script/integration.sh
node --test work/Browser/tests/*.test.mjs
./work/Browser/Safari/test.sh --webkit
```

集成测试通过本机回环地址提供合成的 MP4 和 HLS 片段，覆盖音画合并、转码、并发和重名处理。浏览器测试使用合成链接与临时 WebKit 容器，无需登录社交网站。这些测试不保证外部网站始终可用。

- [Mac 应用和媒体处理](work/JustSave) · [浏览器扩展](work/Browser) · [图标绘制脚本](script/Icon.swift)
- 运行 `swift script/Icon.swift` 可重建浏览器和 README 图标。应用图标在构建时自动生成。

## 授权与使用范围

本项目代码采用 [MIT 许可证](LICENSE)，允许修改、再发布和商业使用，须保留版权及许可声明。第三方组件遵循[各自的许可](THIRD_PARTY_NOTICES.md)。

仅保存本人创作、获准下载或法律允许保存的内容。请遵守平台条款和适用法律，尊重版权、隐私及访问限制。项目不提供视频资源。详见[使用与隐私说明](docs/RESPONSIBLE_USE.md)。
