import Foundation
import WebKit

@main
struct Verify {
    @MainActor static func main() async throws {
        let bundle = Bundle(path: CommandLine.arguments[1])!
        precondition(bundle.bundleIdentifier == "org.justsave.mac.Safari")
        let web = try await WKWebExtension(appExtensionBundle: bundle)
        precondition(web.manifestVersion == 3)
        precondition(web.hasBackgroundContent && !web.hasPersistentBackgroundContent)
        precondition(!web.hasInjectedContent && web.requestedPermissionMatchPatterns.isEmpty)
        precondition(web.requestedPermissions == [.activeTab, .scripting, .nativeMessaging, .contextMenus])
        precondition(web.icon(for: .init(width: 32, height: 32)) != nil)
        precondition(web.actionIcon(for: .init(width: 16, height: 16)) != nil)
        guard web.errors.isEmpty else {
            print("WebKit errors", web.errors)
            exit(1)
        }
        print("WebKit verified manifest, permissions, background and icons:", web.displayName ?? "")

        let cases = [
            "https://www.youtube.com/watch?v=abc&list=A+B#test",
            "http://example.com/中文?x=a%2Bb;d=12&url=abc",
            "https://www.bilibili.com/video/BV123/?p=2",
            "https://www.instagram.com/reel/abc/",
            "https://x.com/Test/status/123456",
            "https://weibo.com/tv/show/123:456?test=a%2Fb"
        ]
        for target in cases {
            let encoded = Handoff.inspectionURL(for: target)!
            let parts = URLComponents(url: encoded, resolvingAgainstBaseURL: false)!
            precondition(parts.scheme == "justsave-video" && parts.host == "inspect")
            precondition(parts.queryItems == [URLQueryItem(name: "url", value: target)])
        }
        for bad in ["", "file:///tmp/test.mp4", "javascript:void(0)", "blob:https://example.org/id",
                    "https://", "http://you:me@host/path", "https://example.org/?x=\n",
                    "http://host\\@example.org", "https://example.org/" + String(repeating: "x", count: 16_384)] {
            precondition(Handoff.inspectionURL(for: bad) == nil, bad.prefix(60).description)
        }
        let appex = URL(fileURLWithPath: "/Applications/就存.app/Contents/PlugIns/JustSaveSafari.appex")
        precondition(Handoff.containingApp(of: appex)?.path == "/Applications/就存.app")
        precondition(Handoff.containingApp(of: URL(fileURLWithPath: "/tmp/Test.appex")) == nil)
        print("Handoff roundtrips, rejected inputs and containing app path verified")
    }
}
