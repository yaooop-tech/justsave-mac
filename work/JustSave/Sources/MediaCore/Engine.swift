import Foundation

public enum Transfer: Sendable {
    case downloading(Double?, String)
    case encoding(Double?)
    case validating
}

public struct Engine: Sendable {
    let helper: URL
    public init(helper: URL) { self.helper = helper }
    private var fm: FileManager { FileManager.default }

    func binary(_ name: String) throws -> URL {
        let paths = ["/opt/homebrew/bin", "/usr/local/bin",
                     "/Library/Frameworks/Python.framework/Versions/3.12/bin"]
        for base in paths {
            let url = URL(fileURLWithPath:base).appendingPathComponent(name)
            if fm.isExecutableFile(atPath:url.path) { return url }
        }
        throw Issue("没有找到 \(name)，请检查本机运行环境。")
    }

    private func ytdlp(_ source: URL, _ args: [String], timeout: Double? = nil,
                       onLine: (@Sendable (String) -> Void)? = nil) async throws -> Data {
        _ = try Link.parse(source.absoluteString)
        guard fm.fileExists(atPath: helper.path) else { throw Issue("缺少视频解析组件，请重新构建应用。") }
        let executable = try binary("python3")
        let ff = try binary("ffmpeg")
        var flags = ["-I", helper.path, "--ignore-config", "--no-plugin-dirs", "--no-remote-components",
                     "--no-playlist", "--playlist-end", "2", "--no-cache-dir", "--no-color",
                     "--socket-timeout", "18", "--retries", "2", "--fragment-retries", "3",
                     "--extractor-retries", "1", "--abort-on-unavailable-fragments",
                     "--ffmpeg-location", ff.deletingLastPathComponent().path]
        if let node = try? binary("node") { flags += ["--js-runtimes","node:" + node.path] }
        return try await Runner().run(executable, flags + args + ["--",source.absoluteString],
                                      timeout:timeout, onLine:onLine)
    }

    public func inspect(_ source: URL) async throws -> Media {
        let json = try await ytdlp(source, ["--dump-single-json", "--simulate"],timeout:90)
        return try Media.parse(json)
    }

    public func save(_ source: URL, media: Media, quality: Quality, compact: Bool, to folder: URL,
                     progress: @escaping @Sendable (Transfer) -> Void) async throws -> URL {
        guard media.choices.contains(quality) else { throw Issue("请选择当前视频的清晰度。") }
        let temp = fm.temporaryDirectory.appendingPathComponent("JustSave-" + UUID().uuidString,isDirectory:true)
        try fm.createDirectory(at:temp,withIntermediateDirectories:true,attributes:[.posixPermissions:0o700])
        defer { try? fm.removeItem(at:temp) }
        let fields = "download:MEDIA|%(progress._percent_str)s|%(progress._speed_str)s|%(info.format_id)s"
        let args = ["--playlist-items","1", "--no-simulate", "--no-overwrites", "--newline",
                    "--no-warnings", "--progress", "--progress-delta", "0.25", "--progress-template", fields,
                    "--no-write-info-json", "--no-write-thumbnail", "--no-write-subs",
                    "--match-filters", "!is_live", "-f", quality.selector,
                    "-P", temp.path, "-o", "video.%(ext)s"]
        let reporter = Reporter(split:quality.selector.contains("+ba["),send:progress)
        progress(.downloading(nil,""))
        _ = try await ytdlp(source,args) { line in reporter.consume(line) }
        try Task.checkCancellation()
        let files = try fm.contentsOfDirectory(at:temp,includingPropertiesForKeys:nil).filter {
            $0.deletingPathExtension().lastPathComponent == "video" &&
            ["mp4","mov","m4v","webm","mkv","avi","mpg","mpeg","flv","ts","3gp","ogv","m2ts","wmv"].contains($0.pathExtension.lowercased())
        }
        guard files.count == 1, let original = files.first else {
            throw Issue("未取得完整视频，请重新解析，或选择其他清晰度。")
        }
        progress(.validating)
        let check = try await probe(original)
        var result = original
        if compact {
            try Task.checkCancellation()
            progress(.encoding(0))
            let dest = temp.appendingPathComponent("compact.mp4")
            let runtime = check.duration ?? media.duration ?? 0
            let scale = "scale=w='if(gte(iw,ih),-2,trunc(min(iw,1080)/2)*2)':h='if(gte(iw,ih),trunc(min(ih,1080)/2)*2,-2)'"
            let options = ["-nostdin","-hide_banner","-loglevel","error","-progress","pipe:1","-nostats",
                           "-protocol_whitelist","file,pipe","-i",original.path,"-map","0:V:0","-map","0:a:0?",
                           "-vf",scale,"-c:v","libx264","-threads","4","-preset","veryfast","-crf","27","-pix_fmt","yuv420p",
                           "-c:a","aac","-b:a","112k","-movflags","+faststart","-map_metadata","-1","-n",dest.path]
            _ = try await Runner().run(binary("ffmpeg"),options) { line in
                if line.hasPrefix("out_time_us="), let micros = Double(line.dropFirst(12)) {
                    progress(.encoding(runtime > 0 ? min(1,max(0,micros/1000000/runtime)) : nil))
                }
            }
            progress(.validating)
            let after = try await probe(dest)
            guard !check.hasAudio || after.hasAudio else { throw Issue("压缩后的文件缺少音轨，请改用原画质。") }
            result = dest
        }
        try Task.checkCancellation()
        let label = compact ? "压缩" : quality.label
        return try publish(result, title:media.title, label:label, directory:folder)
    }

    private func probe(_ file: URL) async throws -> (duration:Double?, hasAudio:Bool) {
        let data = try await Runner().run(binary("ffprobe"),["-v","error","-protocol_whitelist","file,pipe",
            "-show_entries","stream=codec_type,width,height:stream_disposition=attached_pic:format=duration",
            "-of","json",file.path],timeout:40)
        guard let obj = try JSONSerialization.jsonObject(with:data) as? [String:Any],
              let streams = obj["streams"] as? [[String:Any]],
              streams.contains(where: { $0["codec_type"] as? String == "video" &&
                  ($0["width"] as? Int ?? 0) > 0 && ($0["height"] as? Int ?? 0) > 0 &&
                  ($0["disposition"] as? [String:Int])?["attached_pic"] != 1 }) else {
            throw Issue("没有检测到有效画面，已停止保存。")
        }
        let duration = Double((obj["format"] as? [String:Any])?["duration"] as? String ?? "")
        return (duration,streams.contains { $0["codec_type"] as? String == "audio" })
    }

    // Concurrent saves with identical titles must claim distinct destinations.
    private static let publishLock = NSLock()

    func publish(_ file: URL, title: String, label: String, directory: URL) throws -> URL {
        let unsafe = CharacterSet(charactersIn:"/:\\").union(.controlCharacters).union(.illegalCharacters)
        let cleaned = title.components(separatedBy:unsafe).joined(separator:" ")
            .trimmingCharacters(in:.whitespacesAndNewlines.union(CharacterSet(charactersIn:".")))
        var base = ""
        for character in cleaned {
            if base.utf8.count + character.utf8.count > 170 { break }
            base.append(character)
        }
        if base.isEmpty { base = "视频" }
        Self.publishLock.lock()
        defer { Self.publishLock.unlock() }
        try Task.checkCancellation()
        for n in 1...9999 {
            let suffix = n == 1 ? "" : " (\(n))"
            let dest = directory.appendingPathComponent("\(base) - \(label)\(suffix).\(file.pathExtension)")
            do {
                try fm.moveItem(at:file,to:dest)
                return dest
            } catch CocoaError.fileWriteFileExists { continue }
        }
        throw Issue("此文件夹中同名文件过多，请更换位置。")
    }
}

private final class Reporter: @unchecked Sendable {
    // Called synchronously by the single stdout reader.
    let split: Bool
    let send: @Sendable (Transfer) -> Void
    private var firstID: String?
    init(split: Bool,send: @escaping @Sendable (Transfer) -> Void) {
        self.split = split
        self.send = send
    }
    func consume(_ line:String) {
        let fields = line.components(separatedBy:"|")
        guard fields.count == 4, fields[0] == "MEDIA" else { return }
        if firstID == nil { firstID = fields[3] }
        var fraction = Double(fields[1].trimmingCharacters(in:CharacterSet(charactersIn:" %~"))).map { min(1,max(0,$0/100)) }
        if split { fraction = fraction.map { firstID == fields[3] ? $0*0.85 : 0.85 + $0*0.15 } }
        send(.downloading(fraction,fields[2].trimmingCharacters(in:.whitespaces)))
    }
}
