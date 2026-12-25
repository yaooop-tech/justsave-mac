import Foundation
import Darwin

// One instance per command. Keep both pipes draining even when an output limit is hit.
final class Runner: @unchecked Sendable {
    private let lock = NSLock()
    private var active: Process?
    private var stopped = false
    private var timedOut = false

    private func stop(timeout: Bool = false) {
        lock.lock()
        defer { lock.unlock() }
        if stopped { return }
        stopped = true
        timedOut = timeout
        guard let process = active, process.isRunning else { return }
        let pid = process.processIdentifier
        let target = getpgid(pid) == pid ? -pid : pid
        kill(target, SIGTERM)
        DispatchQueue.global().asyncAfter(deadline: .now() + 1.5) {
            if process.isRunning { kill(target, SIGKILL) }
        }
    }

    private func start(_ process: Process) throws {
        lock.lock()
        defer { lock.unlock() }
        guard !stopped else { throw CancellationError() }
        try process.run()
        active = process
    }

    private func finish() throws {
        lock.lock()
        defer { lock.unlock() }
        active = nil
        if timedOut { throw Issue("连接超时。请检查网络，稍后再试。") }
        if stopped { throw CancellationError() }
    }

    func run(_ executable: URL, _ args: [String], timeout: Double? = nil,
             onLine: (@Sendable (String) -> Void)? = nil) async throws -> Data {
        try await withTaskCancellationHandler {
            try Task.checkCancellation()
            return try await withCheckedThrowingContinuation { continuation in
                DispatchQueue.global(qos: .userInitiated).async { [self] in
                    do {
                        let process = Process(), out = Pipe(), err = Pipe()
                        process.executableURL = executable
                        process.arguments = args
                        var env = ProcessInfo.processInfo.environment
                        env["PATH"] = "/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin"
                        env["LC_ALL"] = "en_US.UTF-8"
                        env["SSL_CERT_FILE"] = "/etc/ssl/cert.pem"
                        process.environment = env
                        process.currentDirectoryURL = FileManager.default.temporaryDirectory
                        process.standardInput = FileHandle.nullDevice
                        process.standardOutput = out
                        process.standardError = err
                        try start(process)
                        if let timeout {
                            DispatchQueue.global().asyncAfter(deadline:.now()+timeout) { [weak self] in
                                self?.stop(timeout: true)
                            }
                        }
                        let errors = ErrorSink(), group = DispatchGroup()
                        group.enter()
                        DispatchQueue.global().async {
                            while true {
                                let bytes = err.fileHandleForReading.availableData
                                if bytes.isEmpty { break }
                                errors.value.append(bytes)
                                if errors.value.count > 32_768 { errors.value = Data(errors.value.suffix(16_384)) }
                            }
                            group.leave()
                        }
                        var data = Data(), buffer = Data()
                        var overflow = false
                        while true {
                            let bytes = out.fileHandleForReading.availableData
                            if bytes.isEmpty { break }
                            if let onLine {
                                buffer.append(bytes)
                                while let end = buffer.firstIndex(of: 10) {
                                    onLine(String(decoding:buffer[..<end],as:UTF8.self))
                                    buffer.removeSubrange(...end)
                                }
                                if buffer.count > 131072 { buffer.removeAll() }
                            } else if data.count + bytes.count <= 32 * 1024 * 1024 {
                                data.append(bytes)
                            } else { overflow = true }
                        }
                        if !buffer.isEmpty { onLine?(String(decoding:buffer,as:UTF8.self)) }
                        process.waitUntilExit()
                        group.wait()
                        try finish()
                        if overflow { throw Issue("页面包含太多媒体信息，请使用单个视频的链接。") }
                        guard process.terminationStatus == 0 else {
                            throw Self.explain(String(decoding:errors.value,as:UTF8.self),tool:executable.lastPathComponent)
                        }
                        continuation.resume(returning: data)
                    } catch { continuation.resume(throwing:error) }
                }
            }
        } onCancel: { self.stop() }
    }

    private static func explain(_ log: String, tool: String) -> Issue {
        let s = log.lowercased()
        func matches(_ keys: String...) -> Bool { keys.contains { s.contains($0) } }
        if matches("no space left") { return Issue("磁盘空间不足，请更换文件夹或释放空间。") }
        if matches("drm protected", "drm-protected", "protected by drm") { return Issue("此视频受 DRM 保护，无法下载。") }
        if matches("sign in","log in","login","cookies","private video","requires authentication","members-only","premium","age-restricted") {
            return Issue("平台要求登录、验证或特定权限。应用不会读取浏览器账号，请换用允许公开访问的视频。")
        }
        if matches("geo-restricted","in your country","in your region") { return Issue("平台限制了当前地区的访问。") }
        if matches("http error 429","rate limit","too many requests") { return Issue("平台暂时限制了访问频率，请稍后重试。") }
        if matches("unsupported url","is not a valid url","no video formats","no video could","not a video") { return Issue("没有找到可下载的视频。请打开单条视频或帖子，再复制地址。") }
        if matches("requested format is not available") { return Issue("该清晰度已不可用，请重新解析并选择其他画质。") }
        if matches("certificate verify failed","ssl:") { return Issue("无法验证网站证书，请检查网络和系统时间。") }
        if matches("timed out","connection reset","nodename nor servname","network is unreachable","unable to connect","connection refused","temporary failure") {
            return Issue("连接失败，请检查这台 Mac 能否访问该网站。")
        }
        if matches("403","forbidden","http error 412") { return Issue("平台拒绝了这次访问。请检查视频是否公开，或稍后重新解析。") }
        if matches("404","video unavailable","has been deleted") { return Issue("视频不可用，请检查原链接是否有效。") }
        if matches("permission denied","operation not permitted") { return Issue("没有文件访问权限，请重新选择保存位置。") }
        if tool == "ffmpeg" { return Issue("无法将这个视频转成 MP4，请尝试保留原画质。") }
        if tool == "ffprobe" { return Issue("保存前检查失败，未检测到有效的视频文件。") }
        return Issue("平台没有返回可用的视频。请检查链接、网络或访问权限后重试。")
    }
}
private final class ErrorSink: @unchecked Sendable { var value = Data() }
