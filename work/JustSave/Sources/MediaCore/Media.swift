import Foundation

public struct Media: Sendable {
    public let title: String
    public let thumbnail: URL?
    public let duration: Double?
    public let site: String
    public let choices: [Quality]

    public static func parse(_ data: Data) throws -> Media {
        guard var info = (try? JSONSerialization.jsonObject(with: data)) as? Fields else {
            throw MediaError.invalid
        }
        // Some extractors (including social posts) wrap even one video in a playlist.
        if let entries = info["entries"] as? [Any] {
            guard entries.count == 1, let entry = entries.first as? Fields,
                  (info.positive("playlist_count") ?? 1) <= 1 else {
                throw MediaError.collection
            }
            info = entry
        }
        guard (info.text("_type") ?? "video") == "video", info["entries"] == nil else {
            throw MediaError.collection
        }
        if info["is_live"] as? Bool == true ||
            ["is_live", "is_upcoming"].contains(info.text("live_status") ?? "") {
            throw MediaError.live
        }
        guard !info.protected else { throw MediaError.protected }
        let formats = info["formats"] as? [Fields] ?? [info]
        let streams = formats.filter { !$0.protected }.compactMap(Stream.init)
        // yt-dlp emits formats in ascending order of preference, including language.
        // yt-dlp's ba selector requires an explicit vcodec of "none". In particular,
        // unrecognized IAMF audio can have an m4a suffix but no such codec marker.
        let audio = streams.last(where: { $0.isAudio })
        var qualities = [Int: Quality]()
        for stream in streams where !stream.isAudio {
            let paired = stream.needsAudio ? audio : nil
            if stream.needsAudio, paired == nil, qualities[stream.resolution]?.isSilent == false {
                continue
            }
            if let existing = qualities[stream.resolution],
               existing.directMP4, stream.id.hasPrefix("hls-"),
               existing.kbps > stream.kbps, stream.kbps > 0 { continue }
            qualities[stream.resolution] = Quality(video: stream, audio: paired)
        }
        if qualities.count > 1, qualities[0]?.isSilent == true {
            qualities.removeValue(forKey: 0)
        }
        guard !qualities.isEmpty else {
            if formats.contains(where: { $0.protected }) || info["_has_drm"] as? Bool == true {
                throw MediaError.protected
            }
            throw MediaError.noVideo
        }
        let thumbnail = info.webURL("thumbnail")
        return Media(
            title: info.text("title") ?? info.text("id") ?? "未命名视频",
            thumbnail: thumbnail,
            duration: info.positive("duration").flatMap { $0 < Double(Int.max) ? $0 : nil },
            site: info.siteName,
            choices: qualities.sorted { $0.key > $1.key }.map(\.value)
        )
    }
}

public struct Quality: Identifiable, Hashable, Sendable {
    public let id: String
    public let label: String
    public let details: String
    public let selector: String
    /// Includes a separate audio track if present. May be an estimate.
    public let bytes: Int64?
    public let width: Int?
    public let height: Int?
    fileprivate let isSilent: Bool
    fileprivate let directMP4: Bool
    fileprivate let kbps: Double

    fileprivate init(video: Stream, audio: Stream?) {
        id = "res-\(video.resolution)"
        directMP4 = video.directMP4
        kbps = video.kbps
        width = video.width
        height = video.height
        switch video.resolution {
        case 0: label = "源视频"
        case 1440: label = "2K"
        case 2160: label = "4K"
        case 4320: label = "8K"
        default: label = "\(video.resolution)p"
        }

        // Filter by literal ID to avoid treating "best", "all" or "mp4" as selectors.
        // Dimensions also guard against IDs being reused between probe and download.
        var spec = "bv*[format_id='\(video.id)']"
        if let width { spec += "[width=\(width)]" }
        if let height { spec += "[height=\(height)]" }
        if let audio { spec += "+ba[format_id='\(audio.id)']" }
        selector = spec
        isSilent = video.needsAudio && audio == nil
        if let audio {
            if let v = video.bytes, let a = audio.bytes, v <= Int64.max - a {
                bytes = v + a
            } else {
                bytes = nil
            }
        } else {
            bytes = video.bytes
        }

        var parts = [String]()
        if let width, let height {
            parts.append("\(width) × \(height)")
        } else if let height {
            parts.append("高 \(height) 像素")
        } else {
            parts.append("分辨率未知")
        }
        if let fps = video.fps { parts.append("\(fps) fps") }
        if let codec = video.codec { parts.append(codec) }
        if isSilent { parts.append("无音轨") }
        details = parts.joined(separator: " · ")
    }
}

private struct Stream {
    let id: String
    let width: Int?
    let height: Int?
    let fps: Int?
    let codec: String?
    let bytes: Int64?
    let isAudio: Bool
    let needsAudio: Bool
    let directMP4: Bool
    let kbps: Double

    // Like yt-dlp's res sort key, use the shorter edge for portrait videos.
    var resolution: Int {
        guard let height else { return 0 }
        return min(width ?? height, height)
    }

    init?(_ fields: Fields) {
        guard let formatID = fields.text("format_id"),
              formatID.utf8.count <= 256,
              formatID.unicodeScalars.allSatisfy({ Self.idCharacters.contains($0) }) else {
            return nil
        }
        id = formatID

        let vcodec = fields.text("vcodec")?.lowercased()
        let ext = fields.text("ext")?.lowercased() ?? ""
        let hasAudio = fields.text("acodec")?.lowercased() != "none"
        guard fields.text("protocol") != "mhtml",
              !["mhtml", "jpg", "jpeg", "webp", "png", "gif", "html", "json"].contains(ext) else {
            return nil
        }
        if vcodec == "none" || Self.audioExtensions.contains(ext) {
            guard vcodec == "none", hasAudio else { return nil }  // Neither audio nor video, e.g. a storyboard.
            isAudio = true
        } else {
            guard vcodec != nil || fields.dimension("height") != nil ||
                  Self.videoExtensions.contains(ext) else { return nil }
            isAudio = false
        }
        directMP4 = hasAudio && ext == "mp4" && formatID.hasPrefix("http-")
        kbps = fields.positive("tbr") ?? 0
        needsAudio = !hasAudio
        width = fields.dimension("width")
        height = fields.dimension("height")
        fps = fields.positive("fps").flatMap { (0.5...1000).contains($0) ? Int($0.rounded()) : nil }
        codec = Self.codecLabel(vcodec)
        bytes = (fields.positive("filesize") ?? fields.positive("filesize_approx")).flatMap {
            ($0 >= 1 && $0 < Double(Int64.max)) ? Int64($0) : nil
        }
    }

    private static let idCharacters = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "_.:-"))
    private static let audioExtensions: Set<String> = [
        "aac", "aiff", "alac", "flac", "m4a", "mka", "mp3", "oga", "ogg", "opus", "wav", "weba", "wma",
    ]
    private static let videoExtensions: Set<String> = [
        "3gp", "asf", "avi", "flv", "m2ts", "m3u8", "m4v", "mkv", "mov", "mp4", "mpd",
        "mpeg", "mpg", "ogv", "ts", "webm", "wmv",
    ]

    private static func codecLabel(_ raw: String?) -> String? {
        switch raw?.split(separator: ".").first {
        case "avc1", "avc3", "h264": return "H.264"
        case "hvc1", "hev1", "hevc", "h265": return "HEVC"
        case "av01", "av1": return "AV1"
        case "vp09", "vp9": return "VP9"
        case "vp08", "vp8": return "VP8"
        default: return nil
        }
    }
}

private typealias Fields = [String: Any]

private extension Dictionary where Key == String, Value == Any {
    func text(_ key: String) -> String? {
        guard let value = self[key] as? String else { return nil }
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    func positive(_ key: String) -> Double? {
        guard let number = self[key] as? NSNumber,
              CFGetTypeID(number) != CFBooleanGetTypeID(),
              number.doubleValue.isFinite, number.doubleValue > 0 else { return nil }
        return number.doubleValue
    }

    func dimension(_ key: String) -> Int? {
        guard let value = positive(key), value <= 131072 else { return nil }
        return Int(exactly: value)
    }

    var protected: Bool {
        guard let flag = self["has_drm"], !(flag is NSNull) else { return false }
        if let number = flag as? NSNumber { return number.boolValue }
        return !["false", "0", "none"].contains(text("has_drm")?.lowercased() ?? "")
    }

    func webURL(_ key: String) -> URL? {
        guard let value = text(key), let url = URL(string: value),
              let scheme = url.scheme?.lowercased(), ["http", "https"].contains(scheme),
              url.host != nil, url.user == nil, url.password == nil else { return nil }
        return url
    }

    var siteName: String {
        let key = text("extractor_key") ?? text("extractor") ?? ""
        switch key.lowercased() {
        case "youtube": return "YouTube"
        case "bilibili", "bilibilibangumi": return "哔哩哔哩"
        case "twitter", "x": return "X"
        case "weibo", "weibovideo": return "微博"
        case "instagram": return "Instagram"
        case "pinterest": return "Pinterest"
        case "xiaohongshu": return "小红书"
        case "douyin": return "抖音"
        case "tiktok": return "TikTok"
        case "facebook", "facebookreel": return "Facebook"
        case "bluesky": return "Bluesky"
        case "", "generic": return webURL("webpage_url")?.host ?? "视频链接"
        default: return key
        }
    }
}

private enum MediaError: LocalizedError {
    case invalid, collection, live, protected, noVideo

    var errorDescription: String? {
        switch self {
        case .invalid: return "未能读取视频信息，请重新解析链接。"
        case .collection: return "请打开要下载的单条视频，然后重新获取链接。"
        case .live: return "暂不支持直播或预告，请在回放上线后重试。"
        case .protected: return "该视频受 DRM 保护，无法下载。"
        case .noVideo: return "没有可下载的视频画面，请检查链接或访问权限。"
        }
    }
}
