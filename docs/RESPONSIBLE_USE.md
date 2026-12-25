# 使用与隐私说明

## 内容与授权

请仅保存本人创作、已取得许可或法律明确允许你保存的内容。公开可见不代表可以任意复制、传播或商用。使用前请查看来源网站的服务条款和相关法律，尊重作者的版权、隐私及其他权益。请勿尝试绕过付费墙、DRM、登录限制或其他访问控制。

本项目独立开发，与文中提到的平台没有隶属或背书关系。项目不提供视频目录、托管或分发服务。用户自行决定要访问哪些链接，并对其下载、使用和分享行为负责。项目的 [MIT 许可](../LICENSE) 适用于本项目的代码，未授予第三方视频的任何权利。软件按现状提供，保证和责任限制以许可证及适用法律为准。

## 数据流向

- 在 Safari 或 Chrome 中点扩展的工具栏按钮，或在浏览器原生菜单可用时调用扩展命令，扩展会取得当前网页、链接或所选视频的相关地址。为识别信息流里的帖子，扩展可能读取当前标签页内与所选内容相关的链接。扩展不申请所有网站的常驻读取权限。
- Safari 通过本地消息将地址交给应用。Chrome 使用系统网址协议。链接可能含有私密参数，请仅处理可信链接。浏览器和系统可能保留相关记录。
- 解析时应用会请求来源网站、媒体服务器及可能的缩略图，即使最终没有下载文件。网络请求会向这些服务暴露 IP 等常规连接信息。应用没有开发者运营的转发服务器，不导入浏览器 Cookie。
- 待处理列表在退出时清空。应用在本机偏好设置中保存下载目录和最近最多 20 个已完成文件的路径。在「下载记录」中选择「清除记录」可移除非活动记录，磁盘中的文件会保留。

## 报告问题

公开反馈请使用合成示例，先移除私密网址、令牌、本机路径及个人资料。涉及本仓库托管材料的版权问题可参阅 [GitHub 的版权投诉政策](https://docs.github.com/en/site-policy/content-removal-policies/dmca-takedown-policy)。来源网站上的内容问题请联系相应网站。

## English summary

Only save content you own, have permission to download, or may lawfully save. Follow platform terms and applicable law. Respect access controls, copyright and privacy. You are responsible for how you use and share content. The MIT license grants rights in the project code and grants no rights in third-party media. The software is provided as is, subject to the license and applicable law.

The browser extension acts on user interaction. Resolving a URL contacts external sites and media providers. The app has no developer-operated relay. The queue is held in memory. The destination and up to 20 completed file paths are kept in local preferences. Clearing history leaves saved files in place. Redact personal information and private links before reporting issues.
