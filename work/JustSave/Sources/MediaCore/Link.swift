import Foundation

public struct Issue: LocalizedError, Sendable {
    public let message: String
    public init(_ message: String) { self.message = message }
    public var errorDescription: String? { message }
}

public enum Link {
    public static func parse(_ text: String) throws -> URL {
        let raw = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard raw.utf8.count <= 16384, !raw.contains(where: { $0.isWhitespace }),
              !raw.contains("\\"), let url = URL(string: raw),
              ["https", "http"].contains(url.scheme?.lowercased()),
              let host = url.host, !host.isEmpty, url.user == nil, url.password == nil
        else { throw Issue("请粘贴完整的 http 或 https 视频链接。") }
        return url
    }

    public static func received(_ url: URL) throws -> URL {
        guard let components = URLComponents(url: url, resolvingAgainstBaseURL: false),
              components.scheme == "justsave-video", components.host == "inspect",
              components.user == nil, components.password == nil, components.port == nil,
              components.path.isEmpty, components.fragment == nil,
              let items = components.queryItems, items.count == 1, items[0].name == "url",
              let target = items[0].value
        else { throw Issue("未识别此链接，请从浏览器重新发送。") }
        return try parse(target)
    }

    private static let pinterestDomains = Set(
        "com fr de ch jp cl ca it co.uk nz ru com.au at pt co.kr es com.mx dk ph th com.uy co nl info kr ie vn com.vn ec mx in pe co.at hu co.in co.nz id com.ec com.py tw be uk com.bo com.pe com.br".split(separator:" ").map { "pinterest." + $0 }
    )

    // Other web links can still be inspected explicitly. A custom scheme can be opened by any site.
    public static func autoInspect(_ url: URL) -> Bool {
        let sites = Set(["bilibili.com", "b23.tv", "youtube.com", "youtu.be", "youtube-nocookie.com",
                     "weibo.com", "weibo.cn", "x.com", "twitter.com", "instagram.com", "pin.it",
                     "tiktok.com", "douyin.com", "iesdouyin.com", "xiaohongshu.com", "xhslink.com",
                     "facebook.com", "fb.watch", "fb.com", "fb.me", "threads.net", "threads.com",
                     "vimeo.com", "dailymotion.com", "dai.ly", "reddit.com", "redd.it", "tumblr.com",
                     "bsky.app", "snapchat.com", "twitch.tv", "streamable.com", "flickr.com",
                     "imgur.com", "vk.com", "linkedin.com", "naver.com", "nicovideo.jp", "t.me",
                     "acfun.cn", "kuaishou.com", "gifshow.com", "toutiao.com", "ixigua.com",
                     "ted.com", "rumble.com", "rednote.com", "kwai.com", "vk.ru", "vkvideo.ru", "instagr.am", "tiktokv.com", "dailymotion.fr", "redditmedia.com", "main.bsky.dev"
        ]).union(pinterestDomains)
        guard let host = url.host?.lowercased(), url.port == nil else { return false }
        return isWeiboVideoHost(host) || sites.contains { host == $0 || host.hasSuffix("." + $0) }
    }
}
