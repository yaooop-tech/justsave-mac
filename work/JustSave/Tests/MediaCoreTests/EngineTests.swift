import XCTest
@testable import MediaCore

final class EngineTests: XCTestCase {
    func testScheme() throws {
        let raw = "https://www.bilibili.com/video/BV1?p=2&v=3%2B5#tt"
        var c = URLComponents(string:"justsave-video://inspect")!
        c.queryItems = [URLQueryItem(name:"url",value:raw)]
        let target = try Link.received(c.url!)
        XCTAssertEqual(target.absoluteString,raw)
        XCTAssertTrue(Link.autoInspect(target))
        for host in ["www.pinterest.com","pin.it","www.pinterest.co.uk","m.pinterest.de","www.tiktok.com",
                     "fb.watch","vimeo.com","v.redd.it","bsky.app","www.xiaohongshu.com","youtu.be"] {
            XCTAssertTrue(Link.autoInspect(try Link.parse("https://" + host + "/pin/123/")))
        }
        XCTAssertFalse(Link.autoInspect(try Link.parse("https://pinterest.com.untrusted.test/pin/123/")))
        XCTAssertFalse(Link.autoInspect(try Link.parse("https://x.com.badhost.net/1")))
        XCTAssertFalse(Link.autoInspect(try Link.parse("http://127.0.0.1:9800/")))
        for s in ["ftp://a.example/","file:///etc/passwd","https://a:b@evil.com","--version","https://","blob:https://a.b","https://a.example/ aa"] {
            XCTAssertThrowsError(try Link.parse(s))
        }
        for s in ["justsave-video://save?url=https://x.com","justsave-video://inspect?url=https://x.com&url=x",
                  "justsave-video://inspect?url=file:///etc/hosts"] {
            XCTAssertThrowsError(try Link.received(URL(string:s)!))
        }
    }

    func testUniqueSafeFilenames() throws {
        let temp=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at:temp,withIntermediateDirectories:true)
        defer { try? FileManager.default.removeItem(at:temp) }
        let src=temp.appendingPathComponent("input.mp4")
        let engine=Engine(helper:temp)
        for n in 1...2 {
            try Data([UInt8(n)]).write(to:src)
            let file = try engine.publish(src,title:"../片/名:" + String(repeating:"你",count:300),label:"720p",directory:temp)
            XCTAssertEqual(file.deletingLastPathComponent().standardizedFileURL.path,temp.standardizedFileURL.path)
            XCTAssertTrue(file.lastPathComponent.utf8.count < 256)
            XCTAssertTrue(file.lastPathComponent.hasSuffix(n == 2 ? " (2).mp4" : "720p.mp4"))
        }
    }

    func testCancellation() async throws {
        let task = Task { try await Runner().run(URL(fileURLWithPath:"/bin/sleep"),["30"]) }
        try await Task.sleep(nanoseconds:200_000_000)
        let start = Date()
        task.cancel()
        do { _ = try await task.value; XCTFail("未取消") } catch is CancellationError {}
        XCTAssertLessThan(Date().timeIntervalSince(start),4)
    }

    func testFixture() async throws {
        let env = ProcessInfo.processInfo.environment
        guard let root = env["MEDIA_FIXTURE"], let base = env["MEDIA_SOURCE"] else {
            throw XCTSkip("Run script/integration.sh with the local fixture")
        }
        let folder = URL(fileURLWithPath:root)
        let engine = Engine(helper:folder.deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("tools/yt-dlp"))
        for path in ["master.m3u8","input.mp4"] {
            let link = try Link.parse(base + "/" + path)
            let info = try await engine.inspect(link)
            let q = try XCTUnwrap(info.choices.first)
            print("SOURCE",path,info.choices.map { $0.selector })
            if path.hasSuffix(".m3u8") { XCTAssertEqual(info.choices.map(\.label),["720p","480p"]) }
            for compact in [false,true] {
                let selection = compact ? info.choices.last! : q
                let file = try await engine.save(link,media:info,quality:selection,compact:compact,to:folder) { print("PROGRESS",$0) }
                print("SAVED",file.lastPathComponent)
                let check = try await Runner().run(engine.binary("ffprobe"),
                    ["-v","error","-show_entries","stream=codec_type,height,codec_name","-of","json",file.path])
                let report = try XCTUnwrap(try JSONSerialization.jsonObject(with:check) as? [String:Any])
                let streams = try XCTUnwrap(report["streams"] as? [[String:Any]])
                XCTAssertTrue(streams.contains { $0["codec_type"] as? String == "audio" })
                let video = try XCTUnwrap(streams.first { $0["codec_type"] as? String == "video" })
                XCTAssertEqual(video["height"] as? Int, (path == "master.m3u8" && compact) ? 480 : 720)
                if compact { XCTAssertEqual(video["codec_name"] as? String,"h264") }
            }
        }
    }
}
