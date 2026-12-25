import Foundation
import XCTest
import MediaCore

final class MediaTests: XCTestCase {
    private typealias Item = [String: Any]

    private func parse(_ object: Item) throws -> Media {
        try Media.parse(JSONSerialization.data(withJSONObject: object))
    }

    private func video(_ id: String, _ width: Int, _ height: Int, silent: Bool = false) -> Item {
        ["format_id": id, "width": width, "height": height, "vcodec": "avc1.640028",
         "acodec": silent ? "none" : "mp4a.40.2", "fps": 29.97, "filesize": 10_000]
    }

    private var audio: Item {
        ["format_id": "140", "vcodec": "none", "acodec": "mp4a", "filesize_approx": 1024]
    }

    func testActualRungsPortraitAndLandscape() throws {
        let formats = [video("A", 480, 854), video("B", 1280, 720), video("C", 1080, 1920),
                       video("D", 2560, 1440), video("E", 2160, 3840)]
        let result = try parse(["formats": formats, "title": "  示例  ", "extractor_key": "BiliBili",
                                "duration": 13.25, "thumbnail": "https://example.org/cover.jpg"])
        XCTAssertEqual(result.choices.map(\.label), ["4K", "2K", "1080p", "720p", "480p"])
        XCTAssertEqual(result.choices.first?.details, "2160 × 3840 · 30 fps · H.264")
        XCTAssertEqual(result.site, "哔哩哔哩")
        XCTAssertEqual(result.title, "示例")
        XCTAssertEqual(result.duration, 13.25)
        XCTAssertEqual(result.thumbnail?.host, "example.org")
    }

    func testAdaptiveAudioPicksPreferredTrackAndSumsFileSizes() throws {
        var alternate = audio
        alternate["format_id"] = "139"
        let formats = [alternate, audio, video("22", 1280, 720), video("137", 1920, 1080, silent: true)]
        let choices = try parse(["formats": formats]).choices
        XCTAssertEqual(choices[0].selector, "bv*[format_id='137'][width=1920][height=1080]+ba[format_id='140']")
        XCTAssertEqual(choices[0].bytes, 11_024)
        XCTAssertEqual(choices[1].selector, "bv*[format_id='22'][width=1280][height=720]")
        XCTAssertEqual(choices[1].bytes, 10_000)
    }

    func testSkipUnselectableAudioAndDoNotInventSilentExtraRung() throws {
        let iamf: Item = ["format_id":"773", "ext":"m4a", "audio_channels":6]
        let q = try parse(["formats":[audio, iamf, video("401",3840,2160,silent:true)]]).choices
        XCTAssertTrue(q[0].selector.contains("'140'"))
        let extra: Item = ["format_id":"0","acodec":"none","ext":"mp4"]
        let ig = try parse(["formats":[extra,video("dash",720,1280,silent:true)]]).choices
        XCTAssertEqual(ig.count,1)
        XCTAssertTrue(ig[0].details.contains("无音轨"))
        let direct: Item = ["format_id":"http-2176","ext":"mp4","width":1280,"height":720,"tbr":2176]
        let hls: Item = ["format_id":"hls-441","ext":"mp4","width":1280,"height":720,"tbr":441,"acodec":"none"]
        XCTAssertTrue(try parse(["formats":[audio,direct,hls]]).choices[0].selector.contains("'http-2176'"))
    }

    func testDoNotMisstateCombinedSizeIfAudioSizeUnknown() throws {
        var track = audio
        track.removeValue(forKey: "filesize_approx")
        let choice = try parse(["formats": [track, video("v", 720, 1280, silent: true)]]).choices.first
        XCTAssertNil(choice?.bytes)
    }

    func testPreferenceAndSilence() throws {
        let formats = [video("v1", 800, 600), video("v2", 800, 600),
                       video("v3", 800, 600, silent: true), video("v4", 1920, 1080, silent: true)]
        let result = try parse(["formats": formats]).choices
        XCTAssertEqual(result.map(\.label), ["1080p", "600p"])
        XCTAssertTrue(result[0].details.contains("无音轨"))
        XCTAssertTrue(result[1].selector.contains("'v2'"))
    }

    func testUnknownDirectVideoDoesNotInventResolution() throws {
        let media = try parse(["format_id": "mp4", "ext": "mp4", "thumbnail": "file:///abc",
                               "webpage_url": "https://example.net/media.mp4", "extractor": "generic"])
        XCTAssertEqual(media.site, "example.net")
        XCTAssertNil(media.thumbnail)
        XCTAssertEqual(media.choices.first?.label, "源视频")
        XCTAssertEqual(media.choices.first?.selector, "bv*[format_id='mp4']")
        XCTAssertNil(media.choices.first?.height)
    }

    func testDisallowNonVideoAndMalformedInput() {
        XCTAssertThrowsError(try Media.parse(Data("not-json".utf8)))
        XCTAssertThrowsError(try parse([:]))
        XCTAssertThrowsError(try parse(["format_id": "a", "ext": "m4a"]))
        XCTAssertThrowsError(try parse(["formats": [audio, ["format_id": "sb", "ext": "mhtml",
                                                            "vcodec": "none", "acodec": "none"]]]))
    }

    func testIDCannotInjectSelectorSyntax() throws {
        let formats = [video("all", 800, 600), video("drop']/best", 4096, 2160),
                       video("22+140", 2560, 1440), video("中文:V1.1-A", 1920, 1080)]
        let choices = try parse(["formats": formats]).choices
        XCTAssertEqual(choices.map(\.selector), [
            "bv*[format_id='中文:V1.1-A'][width=1920][height=1080]",
            "bv*[format_id='all'][width=800][height=600]",
        ])
    }

    func testDRMAndMixedFormats() throws {
        var restricted = video("locked", 3840, 2160)
        restricted["has_drm"] = true
        XCTAssertThrowsError(try parse(restricted)) {
            XCTAssertTrue($0.localizedDescription.contains("DRM"))
        }
        XCTAssertThrowsError(try parse(["formats": [restricted]]))
        let choices = try parse(["_has_drm": true, "formats": [restricted, video("normal", 853, 480)]]).choices
        XCTAssertEqual(choices.map(\.label), ["480p"])
    }

    func testOneVideoSocialPostVersusCollection() throws {
        let entry = video("one", 800, 600)
        XCTAssertEqual(try parse(["_type": "playlist", "entries": [entry]]).choices.count, 1)
        XCTAssertThrowsError(try parse(["_type": "playlist", "entries": [entry, entry]]))
        XCTAssertThrowsError(try parse(["playlist_count": 10, "entries": [entry]]))
    }

    func testLiveAndUpcomingRejectedReplayAllowed() throws {
        var entry = video("vid", 1920, 1080)
        entry["is_live"] = true
        XCTAssertThrowsError(try parse(entry))
        entry["is_live"] = false
        for state in ["is_upcoming", "is_live"] {
            entry["live_status"] = state
            XCTAssertThrowsError(try parse(entry))
        }
        entry["live_status"] = "was_live"
        XCTAssertEqual(try parse(entry).choices.first?.label, "1080p")
    }

    func testInvalidNumbersNeverBecomeMisleadingDimensionsOrSizes() throws {
        let media = try parse(["format_id": "x", "ext": "mov", "duration": 1e90, "width": true,
                               "height": 1e80, "fps": -1, "filesize": 1e30])
        XCTAssertNil(media.duration)
        let choice = try XCTUnwrap(media.choices.first)
        XCTAssertNil(choice.width)
        XCTAssertNil(choice.bytes)
        XCTAssertEqual(choice.details, "分辨率未知")
    }
}
