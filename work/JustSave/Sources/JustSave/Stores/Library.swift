import AppKit
import MediaCore
import SwiftUI

@MainActor @Observable
final class Library {
    static let shared = Library()
    private let engine: Engine
    private let defaults: UserDefaults
    private var runningInspections = 0
    private(set) var clips = [Clip]()
    var draft = ""
    var error: String?
    var showSetup = false
    var showHistory = false
    var showBatch = false
    var batchDraft = ""
    var scrollTarget: UUID?
    var downloads = [Download]()
    var directory: URL {
        didSet { defaults.set(directory.path,forKey:"savePath") }
    }
    var activeCount: Int { downloads.filter(\.active).count }
    var inspecting: Bool { clips.contains { $0.isPending } }
    var readyCount: Int { clips.filter(\.canStart).count }
    var finishedCount: Int { clips.filter { $0.job?.file != nil }.count }

    init(engine: Engine = Engine(helper:Bundle.main.resourceURL!.appendingPathComponent("yt-dlp")),
         defaults: UserDefaults = .standard) {
        self.engine = engine
        self.defaults = defaults
        let fallback = FileManager.default.urls(for:.downloadsDirectory,in:.userDomainMask)[0]
        if let saved = defaults.string(forKey:"savePath") { directory = URL(fileURLWithPath:saved) }
        else { directory = fallback }
        for path in defaults.stringArray(forKey:"finishedFiles") ?? [] where FileManager.default.fileExists(atPath:path) {
            let url = URL(fileURLWithPath:path)
            downloads.append(Download(title:url.deletingPathExtension().lastPathComponent,label:url.pathExtension.uppercased(),file:url))
        }
    }

    func chooseDirectory() {
        let panel = NSOpenPanel()
        panel.title = "选择保存位置"
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = true
        panel.directoryURL = directory
        panel.prompt = "选择"
        if panel.runModal() == .OK, let url = panel.url { directory = url }
    }

    func reveal(_ url: URL) {
        if FileManager.default.fileExists(atPath:url.path) { NSWorkspace.shared.activateFileViewerSelecting([url]) }
        else { showHistory = false; error = "文件已移动或删除。" }
    }

    func submit() {
        if draft.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty { paste(); return }
        if add(Link.extract(draft)) { draft = "" }
    }

    func paste(_ value: String? = nil) {
        let board = NSPasteboard.general
        guard let string = value ?? board.string(forType:.string) ?? board.string(forType:.URL) else {
            error = "剪贴板里没有视频链接。"
            return
        }
        _ = add(Link.extract(string))
    }

    func handle(_ url: URL) {
        showHistory = false
        showSetup = false
        showBatch = false
        do { _ = add([try Link.received(url)], external:true) }
        catch { self.error = error.localizedDescription }
    }

    @discardableResult
    func add(_ links: [URL], external: Bool = false) -> Bool {
        error = nil
        guard !links.isEmpty else { error = "未找到视频链接，请粘贴完整的网址。"; return false }
        var seen = Dictionary(uniqueKeysWithValues:clips.map { (Link.queueKey($0.source),$0) })
        var added = [Clip]()
        var existing: Clip?
        for link in links {
            guard let source = Link.normalized(link) else {
                error = "没能确定是哪条微博。请展开视频后点 Safari 工具栏的下载图标，或粘贴分享链接。"
                continue
            }
            let key = Link.queueKey(source)
            if let clip = seen[key] {
                existing = clip
                continue
            }
            let item = Clip(source,inspect:!external || Link.autoInspect(source))
            added.append(item)
            seen[key] = item
        }
        clips.append(contentsOf:added)
        if let last = added.last { scrollTarget = last.id }
        else if let existing {
            scrollTarget = existing.id
            if existing.phase == .awaitingConfirmation && !external { recheck(existing) }
            else if case .failed = existing.phase { recheck(existing) }
            else { error = "这条视频已在列表中，原来的设置已保留。" }
        }
        scheduleInspections()
        return !added.isEmpty || existing != nil
    }

    func recheck(_ item: Clip) {
        guard !item.isPending, item.job?.active != true, clips.contains(where:{ $0 === item }) else { return }
        item.phase = .queued
        item.job = nil
        error = nil
        scheduleInspections()
    }

    private func scheduleInspections() {
        while runningInspections < 4, let item = clips.first(where:{ $0.phase == .queued }) {
            runningInspections += 1
            item.phase = .inspecting
            item.inspection = Task { [engine] in
                defer {
                    item.inspection = nil
                    runningInspections -= 1
                    scheduleInspections()
                }
                do {
                    let media = try await engine.inspect(item.source)
                    try Task.checkCancellation()
                    let preferred = item.quality?.id
                    item.media = media
                    item.quality = media.choices.first(where:{ $0.id == preferred }) ?? media.choices.first
                    item.phase = .ready
                } catch {
                    if !Task.isCancelled { item.phase = .failed(error.localizedDescription) }
                }
            }
        }
    }

    func remove(_ item: Clip) {
        guard item.job?.active != true else { return }
        item.inspection?.cancel()
        clips.removeAll { $0 === item }
        error = nil
    }

    func clearCompleted() {
        clips.removeAll { $0.job?.file != nil }
        error = nil
    }

    func startAll() {
        for item in clips where item.canStart { start(item) }
    }

    func start(_ item: Clip) {
        guard item.canStart, let media = item.media, let quality = item.quality,
              clips.contains(where:{ $0 === item }) else { return }
        let compact = item.compact
        let job = Download(title:media.title,label:compact ? quality.label + " · 压缩 MP4" : quality.label)
        item.job = job
        downloads.insert(job,at:0)
        error = nil
        job.task = Task { [engine,directory,source = item.source] in
            defer { job.task = nil }
            do {
                try Task.checkCancellation()
                let result = try await engine.save(source,media:media,quality:quality,compact:compact,to:directory) { status in
                    Task { @MainActor in if job.active { job.transfer = status } }
                }
                job.file = result
                remember()
            } catch {
                job.failure = error is CancellationError ? "已取消" : error.localizedDescription
            }
        }
    }
    func cancelForQuit() async {
        let tasks = clips.compactMap(\.inspection) + downloads.compactMap(\.task)
        clips.removeAll()
        tasks.forEach { $0.cancel() }
        for task in tasks { await task.value }
    }
    func forget() {
        downloads.removeAll { !$0.active }
        remember()
    }
    private func remember() {
        let paths = downloads.compactMap { $0.file?.path }.prefix(20)
        defaults.set(Array(paths),forKey:"finishedFiles")
    }
}
