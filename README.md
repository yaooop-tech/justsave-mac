<p align="center">
  <img src="docs/icon.png" width="80" height="80" alt="就存图标">
</p>
<h1 align="center">就存 · JustSave for Mac</h1>
<p align="center">
  <strong>粘贴视频网址，或轻点 Safari 扩展。每条视频单独选画质，一起下载。</strong><br>
  Paste a link or use Safari. Choose the quality for each video and save them together.
</p>
<p align="center">
  简体中文 · <a href="docs/README.en.md"><strong>English</strong></a>　｜　<a href="#快速开始">快速开始</a> · <a href="#添加视频">添加视频</a> · <a href="docs/RESPONSIBLE_USE.md">使用与隐私</a>
</p>

<p align="center">
  <a href="https://github.com/yaooop-tech/justsave-mac/releases/download/v1.2.2/JustSave-Demo-1080p120.mp4"><img src="docs/screenshots/preview.webp" width="896" alt="操作模拟。复制 YouTube 网址到就存，或在 Instagram 单条视频页点击 Safari 工具栏中的就存图标。两种方式均在应用内确认下载。"></a>
</p>
<p align="center">
  <a href="https://github.com/yaooop-tech/justsave-mac/releases/download/v1.2.2/JustSave-Demo-1080p120.mp4"><strong>下载高清演示视频</strong></a>　·　27 秒　·　1080p / 120 fps　·　中英字幕
</p>

## 添加视频

先打开单条视频或帖子的详情页。YouTube、微博、哔哩哔哩等网站的播放器可能只显示自己的菜单。用下面任一方式添加视频，都无需在播放器上点右键。

| 演示时间与方式 | 操作 |
| --- | --- |
| **00:00　复制网址** | 在浏览器地址栏选中网址，按 ⌘C。切换到就存，在输入框按 ⌘V，再点「添加」或按回车。输入框为空时，也可以直接点「粘贴链接」完成粘贴和解析。 |
| **00:12　Safari 扩展** | [启用扩展](#2-启用浏览器扩展)后，在视频详情页点 Safari 工具栏中的就存图标。演示中它位于地址栏左侧，实际位置可调整。就存会接收当前页面的链接。 |

**确认封面和画质，再点「下载」。** 添加链接会先获取可用画质。若该行显示「解析」，点它继续。要保存多个视频，继续添加即可，先前的选择会保留。也可以按 ⌘N 打开「批量添加」，每行粘贴一个网址。

> 演示以就存的实际窗口为基础。浏览器页面、帖子、网址和下载数据均为模拟，等待时间已缩短。三张照片仅用作示例封面。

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

<details>
<summary><strong>全部保存后的列表</strong></summary>

<p align="center">
  <img src="docs/screenshots/completed.png" width="662" alt="三条视频都已保存，显示各自的文件名、大小和查看按钮">
</p>

</details>

| 快捷键 | 操作 | 快捷键 | 操作 |
| --- | --- | --- | --- |
| ⌘N | 批量添加 | ⇧⌘V | 粘贴并解析 |
| ⇧⌘D | 下载全部就绪项目 | ⌘J | 查看下载记录 |
| ⇧⌘S | 更换保存位置 | | |

就存可以识别哔哩哔哩、YouTube、微博、X、Instagram、Pinterest、TikTok、Vimeo 等网站的单条视频链接。能否下载取决于网站、地区、权限和片源。Pinterest 请用单个视频 Pin 的链接。直播、付费内容和受 DRM 保护的视频不在支持范围内。

## 快速开始

**1.2.2 为源码版**，需要 Apple 芯片 Mac、macOS 26 或更高版本，以及安装了相应 SDK 的 Xcode 26 或更新版本。首次使用 Xcode 请先打开它并完成设置。

### 1. 安装依赖并构建

在仓库首页点「Code → Download ZIP」下载含最新说明的源码，解压后在项目根目录运行以下命令。已装好依赖时可以直接从构建命令开始。

```sh
brew install python node ffmpeg
ffmpeg -hide_banner -encoders | grep libx264
./script/build_and_run.sh --build
open outputs/就存.app
```

需要 Python 3.11+、Node.js 22.7+（推荐 24）和包含 FFprobe、libx264 的 FFmpeg。首次构建会从官方 GitHub Release 获取固定版本的 yt-dlp 并核对 SHA-256。之后可复用验证过的缓存。

### 2. 启用浏览器扩展

点就存窗口右上角的拼图按钮，选择浏览器。Safari 扩展随应用构建，Chrome 扩展需单独加载。两者都需要 Mac 应用。

<p align="center">
  <img src="docs/screenshots/extensions.png" width="530" alt="浏览器扩展设置页，包含 Safari 扩展设置和显示 Chrome 扩展文件夹两个入口">
</p>

- **Safari**　点「打开 Safari 扩展设置」并勾选「就存」。默认构建使用临时签名，Safari 可能无法启用扩展。如有本机开发签名身份，请退出应用，将环境变量 `SIGN_IDENTITY` 设为对应证书标识后重新构建。已启用但找不到图标时，可在 Safari 的「显示」菜单中自定义工具栏。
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
