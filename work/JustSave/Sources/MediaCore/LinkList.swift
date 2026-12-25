import Foundation

extension Link {
    /// Extract links in paste order. Preserve signed queries and original escaping.
    public static func extract(_ text: String) -> [URL] {
        var result = [URL]()
        var seen = Set<String>()
        let detector = try? NSDataDetector(types:NSTextCheckingResult.CheckingType.link.rawValue)
        func add(_ raw: String) {
            guard let url = try? parse(raw), seen.insert(url.absoluteString).inserted else { return }
            result.append(url)
        }
        for chunk in text.split(whereSeparator: { $0.isNewline }) {
            let line = String(chunk).trimmingCharacters(in:.whitespacesAndNewlines)
            guard !line.isEmpty else { continue }
            if !line.contains(where: \.isWhitespace), (try? parse(line)) != nil,
               line.components(separatedBy:"://").count == 2, !",，。；、」】".contains(line.last!) {
                add(line)
                continue
            }
            let normalized = line.replacingOccurrences(of:#"[,，、；;](?=https?://)"#,with:" ",options:[.regularExpression,.caseInsensitive])
            for match in detector?.matches(in:normalized,range:NSRange(normalized.startIndex...,in:normalized)) ?? [] {
                guard let r = Range(match.range,in:normalized) else { continue }
                let raw = String(normalized[r])
                guard raw.range(of:#"^https?://"#,options:[.regularExpression,.caseInsensitive]) != nil else { continue }
                add(raw)
            }
        }
        return result
    }

    /// Keep a timeline out of yt-dlp's profile and playlist extractors.
    public static func isWeiboPage(_ url: URL) -> Bool {
        guard let host = url.host?.lowercased(), !isWeiboVideoHost(host) else { return false }
        return ["weibo.com","weibo.cn"].contains { host == $0 || host.hasSuffix("." + $0) }
    }

    static func isWeiboVideoHost(_ host: String) -> Bool {
        host.hasSuffix(".video.weibocdn.com") || host.hasSuffix(".video.weibo.com") || host == "video.weibocdn.com"
    }

    // Use the numeric Weibo post id to compare a desktop permalink with the
    // mobile or layerid URL. Keep the actual URL passed to the engine intact.
    public static func queueKey(_ source: URL) -> String {
        let fallback = source.absoluteString
        guard isWeiboPage(source) else { return fallback }
        let parts = source.path.split(separator:"/")
        guard parts.count == 2,
              parts[0] == "detail" || parts[0].allSatisfy(\.isNumber) else { return fallback }
        let token = parts[1]
        if (14...22).contains(token.count), token.allSatisfy(\.isNumber) { return "weibo-post/" + token }
        guard (8...12).contains(token.count) else { return fallback }
        // Weibo groups the decimal id into seven-digit blocks, represented
        // by four base-62 characters per block, right to left.
        let alphabet = Array("0123456789abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ")
        var remaining = token
        var mid = ""
        while !remaining.isEmpty {
            let block = remaining.suffix(4)
            remaining = remaining.dropLast(block.count)
            var value = 0
            for digit in block {
                guard let index = alphabet.firstIndex(of:digit) else { return fallback }
                value = value * 62 + index
            }
            guard value < 10_000_000 else { return fallback }
            mid = (remaining.isEmpty ? String(value) : String(format:"%07d",value)) + mid
        }
        return mid.count >= 14 ? "weibo-post/" + mid : fallback
    }

    public static func normalized(_ url: URL) -> URL? {
        guard isWeiboPage(url) else { return url }
        let parts = url.path.split(separator:"/").map(String.init)
        let query = URLComponents(url:url,resolvingAgainstBaseURL:false)?.queryItems
        func queryValue(_ name: String) -> String? { query?.first { $0.name == name }?.value }
        func matches(_ value: String,_ pattern: String) -> Bool { value.range(of:pattern,options:.regularExpression) != nil }
        let mid = queryValue("layerid") ?? (["status","detail","show","tv","s/video/index"].contains(parts.joined(separator:"/")) ? queryValue("mid") : nil)
        if let mid, matches(mid,"^[0-9]{14,22}$") {
            return URL(string:"https://m.weibo.cn/detail/" + mid)
        }
        let pathID = parts.starts(with:["tv","show"]) ? parts.dropFirst(2).first :
                     (parts.first == "show" ? parts.dropFirst().first : nil)
        let fid = pathID ?? queryValue("fid") ?? queryValue("object_id") ?? queryValue("oid")
        if let fid, matches(fid,"^[0-9]+:(?:[a-fA-F0-9]{32}|[0-9]{16,})$") {
            return URL(string:"https://weibo.com/tv/show/" + fid)
        }
        if parts.count >= 2, matches(parts[1],"^[a-zA-Z0-9]+$") {
            if matches(parts[0],"^[0-9]+$") { return URL(string:"https://weibo.com/" + parts[0] + "/" + parts[1]) }
            if ["status","detail","statuses","comment"].contains(parts[0]) { return URL(string:"https://m.weibo.cn/detail/" + parts[1]) }
        }
        return nil
    }
}
