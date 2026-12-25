import Foundation
import XCTest
import MediaCore
@testable import JustSave

final class QueueTests: XCTestCase {
    func testBulkExtract() throws {
        let pasted = "收藏 https://weibo.com/123/ABc\nhttps://x.com/u/status/123 https://youtu.be/id1\nhttps://weibo.com/123/ABc\nhttps://video.local/片.mp4?x=3&y=2%2B5\nfile:///tmp/ignore.mp4"
        let result = Link.extract(pasted)
        XCTAssertEqual(result.map(\.host),["weibo.com","x.com","youtu.be","video.local"])
        XCTAssertEqual(result.last?.query,"x=3&y=2%2B5")
        XCTAssertTrue(Link.extract("blob:token\nfile:///secret\n--version").isEmpty)
        XCTAssertEqual(Link.extract("https://a.com/v,https://b.com/watch").count,2)
    }

    func testWeibo() throws {
        let examples = [
            "https://weibo.com/u/123?layerid=4888888888888888":"https://m.weibo.cn/detail/4888888888888888",
            "https://www.weibo.com/123/ABc?from=x":"https://weibo.com/123/ABc",
            "https://video.weibo.com/show?fid=1034%3A4000000000000123":"https://weibo.com/tv/show/1034:4000000000000123",
            "https://weibo.com/tv/show/1034%3A4000000000000123":"https://weibo.com/tv/show/1034:4000000000000123",
            "https://video.weibo.com/show?object_id=2012%3A4000000000000123":"https://weibo.com/tv/show/2012:4000000000000123",
            "https://weibo.com/s/video/index?mid=4888888888888888":"https://m.weibo.cn/detail/4888888888888888"
        ]
        for (url,expected) in examples {
            XCTAssertEqual(Link.normalized(try Link.parse(url))?.absoluteString,expected)
        }
        XCTAssertNil(Link.normalized(try Link.parse("https://weibo.com/u/123")))
        XCTAssertTrue(Link.autoInspect(try Link.parse("https://f.video.weibocdn.com/media.mp4")))
    }

    func testWeiboLayerAndPermalinkShareAQueueKey() throws {
        func key(_ raw: String) throws -> String {
            Link.queueKey(try XCTUnwrap(Link.normalized(Link.parse(raw))))
        }
        // Synthetic short code and its corresponding decimal post ID.
        let permalink = try key("https://weibo.com/12345/AbC1x2Y3Z?from=share")
        XCTAssertEqual(try key("https://weibo.com/?layerid=3627677750707543"),permalink)
        XCTAssertEqual(try key("https://m.weibo.cn/status/3627677750707543"),permalink)
        XCTAssertNotEqual(try key("https://weibo.com/12345/AbC1x2Y3Y"),permalink)
        XCTAssertNotEqual(try key("https://weibo.com/tv/show/1034:3627677750707543"),permalink)
        XCTAssertNotEqual(try key("https://example.org/12345/AbC1x2Y3Z"),permalink)
    }
}

extension QueueTests {
    @MainActor
    func testExternalHandoffAndDedupe() throws {
        let lib = Library()
        lib.draft = "未提交的输入"
        let external = try XCTUnwrap(URL(string:"justsave-video://inspect?url=https%3A%2F%2Fexample.org%2Ftest.mp4"))
        lib.handle(external)
        lib.handle(external)
        XCTAssertEqual(lib.clips.count,1)
        XCTAssertEqual(lib.clips[0].phase,.awaitingConfirmation)
        XCTAssertEqual(lib.draft,"未提交的输入")
        let first = lib.clips[0]
        lib.handle(URL(string:"justsave-video://inspect?url=https%3A%2F%2Fweibo.com%2F")!)
        XCTAssertTrue(lib.error?.contains("微博") == true)
        XCTAssertTrue(first === lib.clips.first)
        lib.remove(first)
        XCTAssertEqual(lib.clips.count,0)
    }

    @MainActor
    func testSimultaneousFiles() async throws {
        let env = ProcessInfo.processInfo.environment
        guard let root = env["MEDIA_FIXTURE"], let base = env["MEDIA_SOURCE"] else {
            throw XCTSkip("Run script/integration.sh")
        }
        let folder = URL(fileURLWithPath:root)
        let helper = folder.deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("tools/yt-dlp")
        let suite = "JustSave.test." + UUID().uuidString
        let prefs = UserDefaults(suiteName:suite)!
        defer { prefs.removePersistentDomain(forName:suite) }
        let lib = Library(engine:Engine(helper:helper),defaults:prefs)
        let dest = folder.deletingLastPathComponent().appendingPathComponent("batch/" + UUID().uuidString)
        try FileManager.default.createDirectory(at:dest,withIntermediateDirectories:true)
        lib.directory = dest
        lib.paste(base + "/master.m3u8")
        let first = try XCTUnwrap(lib.clips.first)
        await first.inspection?.value
        XCTAssertEqual(first.phase,.ready)
        first.quality = first.media?.choices.last
        first.compact = true
        lib.showBatch = true
        lib.paste(base + "/input.mp4\n" + base + "/master.m3u8\n" + base + "/input.mp4?b=2")
        for item in lib.clips { await item.inspection?.value }
        XCTAssertEqual(lib.clips.count,3)
        XCTAssertTrue(lib.clips.first === first)
        XCTAssertTrue(first.compact)
        XCTAssertEqual(first.quality?.label,"480p")
        XCTAssertEqual(lib.readyCount,3)
        lib.startAll()
        XCTAssertEqual(lib.activeCount,3)
        lib.startAll()
        XCTAssertEqual(lib.downloads.count,3)
        lib.remove(first)
        XCTAssertEqual(lib.clips.count,3)
        let jobs = lib.downloads.compactMap(\.task)
        for job in jobs { await job.value }
        let paths = lib.downloads.compactMap(\.file)
        XCTAssertEqual(Set(paths).count,3)
        XCTAssertEqual(lib.finishedCount,3)
        XCTAssertEqual(lib.activeCount,0)
        for file in paths { XCTAssertTrue(FileManager.default.fileExists(atPath:file.path)) }
        lib.clearCompleted()
        XCTAssertTrue(lib.clips.isEmpty)
        XCTAssertEqual(lib.downloads.count,3)
    }
}
