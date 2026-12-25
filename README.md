<p align="center">
  <img src="docs/icon.png" width="80" height="80" alt="就存图标">
</p>
<h1 align="center">就存 · JustSave for Mac</h1>
<p align="center">
  <strong>在 Safari 或 Chrome 里右键添加视频，在 Mac 上逐条选画质、一起下载。</strong><br>
  Right-click a video, choose the quality and save it to your Mac.
</p>
<p align="center">
  简体中文 · <a href="docs/README.en.md"><strong>English</strong></a>　｜　<a href="#快速开始">快速开始</a> · <a href="#浏览器扩展">浏览器扩展</a> · <a href="docs/RESPONSIBLE_USE.md">使用与隐私</a>
</p>

<p align="center">
  <img src="docs/screenshots/context-menu.png" width="720" alt="在模拟 YouTube 彩胶评测页面上右键点按视频，原生菜单高亮显示就存的「下载此视频…」">
</p>

**看到想保存的视频，右键选「下载此视频…」。** 就存会把链接送到 Mac 应用，显示封面、时长和可用画质。你可以继续浏览其他网页，已添加的视频和选好的参数都会留在当前列表里。确认后再点下载。

> 截图来自实际运行的应用和加载了 Safari 扩展的 WebKit 测试窗口。三张封面均为演示配图。YouTube、Instagram 和哔哩哔哩的帖子、格式和下载进度均为模拟数据。右键菜单的图标显示取决于系统设置。

## 浏览器扩展

| 你在网页上看到的内容 | 如何添加 |
| --- | --- |
| 视频播放器 | 在画面上点右键，选择带省略号的「下载此视频…」，就能在应用内选画质。 |
| 信息流里的单条帖子 | 右键点按帖子链接或发布时间。微博弹层里也可以点浏览器工具栏中的就存图标。 |
| 播放器接管了右键菜单 | 在网页空白处点右键，或直接点就存的工具栏图标。若页面上有多个视频，先打开目标帖子。 |
| 已复制的多个网址 | 在应用中按 ⌘N 打开「批量添加」，每行粘贴一个网址。也可以直接往窗口里拖链接。 |

Safari 扩展随应用构建，Chrome 扩展可单独加载。两者都将链接交给本机应用处理，使用时需要安装 Mac 端。扩展在你操作时读取当前页面的相关信息，无需申请所有网站的常驻访问权限。

## 每条视频，单独选画质

<p align="center">
  <img src="docs/screenshots/queue.png" width="662" alt="下载列表里有三条视频。YouTube 的彩色唱片音质对比选 4K，Instagram 的周日早午餐选压缩 MP4，哔哩哔哩的唱片店探店选 1080p。">
</p>

同一个列表里，你可以用 4K 保存 **YouTube** 的彩胶评测，把 **Instagram** 的 30 秒早午餐短片压成 MP4，再给 **哔哩哔哩** 的二手唱片店探店视频选 1080p。点每一行的「下载」单独保存，或点「全部下载」同时开始。

- **原画质**　保留所选视频流的编码，音画分离时自动合并。平台可能已经转码，无法保证得到作者上传的母文件。
- **压缩 MP4**　在本机转成 H.264 视频和 AAC 音频（如有），短边最高 1080 像素。若想少用下载流量，先选较低分辨率。
- **按片源选画质**　只显示解析到的选项，包括 480p、720p、1080p、2K（1440p）或 4K（2160p）。竖屏视频按短边标注。

## 同时下载，分别查看

<p align="center">
  <img src="docs/screenshots/transfers.png" width="662" alt="三条任务分别显示蓝紫色下载进度、橙色压缩圆点和已保存后的查看按钮">
</p>

蓝紫色进度条表示正在下载，橙色圆点表示正在本机压缩。已完成的项目可以直接点「查看」在访达中定位，无需等其他任务结束。单条任务可以取消或重试，同名文件会自动编号。

| 快捷键 | 操作 | 快捷键 | 操作 |
| --- | --- | --- | --- |
| ⌘N | 批量添加 | ⇧⌘V | 粘贴并解析 |
| ⇧⌘D | 下载全部就绪项目 | ⌘J | 查看下载记录 |
| ⇧⌘S | 更换保存位置 | | |

就存可以识别哔哩哔哩、YouTube、微博、X、Instagram、Pinterest、TikTok、Vimeo 等网站的单条视频链接。能否下载取决于网站、地区、权限和片源。Pinterest 请用单个视频 Pin 的链接。直播、付费内容和受 DRM 保护的视频不在支持范围内。

## 快速开始

**1.2.2 为源码版**，需要 Apple 芯片 Mac、macOS 26 或更高版本，以及安装了相应 SDK 的 Xcode 26 或更新版本。首次使用 Xcode 请先打开它并完成设置。

### 1. 安装依赖并构建

在 GitHub 的 Releases 里下载 v1.2.2 的 Source code (zip)，解压后在项目根目录运行以下命令。已装好依赖时可以直接从构建命令开始。

```sh
brew install python node ffmpeg
ffmpeg -hide_banner -encoders | grep libx264
./script/build_and_run.sh --build
open outputs/就存.app
```

需要 Python 3.11+、Node.js 22.7+（推荐 24）和包含 FFprobe、libx264 的 FFmpeg。首次构建会从官方 GitHub Release 获取固定版本的 yt-dlp 并核对 SHA-256。之后可复用验证过的缓存。

### 2. 启用浏览器扩展

点主窗口右上角的拼图按钮，选择浏览器。

<p align="center">
  <img src="docs/screenshots/extensions.png" width="530" alt="就存的设置浏览器右键窗口，包含 Safari 扩展设置和显示 Chrome 扩展文件夹两个入口">
</p>

- **Safari**　点「打开 Safari 扩展设置」并勾选「就存」。默认构建使用临时签名，Safari 可能无法启用扩展。如有本机开发签名身份，请退出应用，将环境变量 `SIGN_IDENTITY` 设为对应证书标识后重新构建。
- **Chrome**　打开 `chrome://extensions`，启用开发者模式，点「加载已解压的扩展程序」，选择 `outputs/Chrome`。保留此目录。首次使用时按浏览器提示允许打开应用。
- **直接使用 Mac 应用**　无需扩展即可粘贴和拖入链接。在支持 macOS 服务的应用中，还可选中网址，选择「服务 → 用就存打开」。

<details>
<summary><strong>开发、依赖路径和测试</strong></summary>

程序从 `/opt/homebrew/bin`、`/usr/local/bin` 和 `/Library/Frameworks/Python.framework/Versions/3.12/bin` 查找工具。可在 [fetch_engine.sh](script/fetch_engine.sh) 查看解析组件版本与校验值。

```sh
./script/integration.sh
node --test work/Browser/tests/*.test.mjs
./work/Browser/Safari/test.sh --webkit
```

集成测试在回环地址提供合成的 MP4 和 HLS 片段，检查音画合并、转码、并发和重名处理。浏览器测试使用模拟链接与临时 WebKit 容器，无需登录社交网站。

[Mac 应用和媒体处理](work/JustSave) · [浏览器扩展](work/Browser) · [图标生成脚本](script/Icon.swift)

</details>

## 许可与隐私

[MIT 许可证](LICENSE) 允许修改、再发布和商业使用本项目代码，须保留版权及许可声明。第三方组件遵循[各自的许可](THIRD_PARTY_NOTICES.md)。

仅保存本人创作、获准下载或法律允许保存的内容。请遵守平台条款，尊重版权、隐私和访问限制。就存不托管视频，待处理列表仅留在内存中。下载目录和最近最多 20 个已完成文件的路径保存在本机。[了解数据流向与使用范围](docs/RESPONSIBLE_USE.md)
