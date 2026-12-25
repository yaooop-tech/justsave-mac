import AppKit
import WebKit

// An ephemeral WebKit host with a synthetic tab. No real browsing data is opened.
@MainActor
final class TestTab: NSObject, WKWebExtensionTab {
    let clip = URL(string: "https://www.youtube.com/watch?v=Example1234&list=abc#example")!
    weak var parent: TestWindow?
    func url(for context: WKWebExtensionContext) -> URL? { clip }
    func window(for context: WKWebExtensionContext) -> WKWebExtensionWindow? { parent }
    func indexInWindow(for context: WKWebExtensionContext) -> Int { 0 }
    func isLoadingComplete(for context: WKWebExtensionContext) -> Bool { true }
}

@MainActor
final class TestWindow: NSObject, WKWebExtensionWindow {
    let tab = TestTab()
    override init() {
        super.init()
        tab.parent = self
    }
    func tabs(for context: WKWebExtensionContext) -> [WKWebExtensionTab] { [tab] }
    func activeTab(for context: WKWebExtensionContext) -> WKWebExtensionTab? { tab }
}

@MainActor
final class TestHost: NSObject, WKWebExtensionControllerDelegate {
    let window = TestWindow()
    var target: String?
    func webExtensionController(_ controller: WKWebExtensionController,
                                openWindowsFor context: WKWebExtensionContext) -> [WKWebExtensionWindow] { [window] }
    func webExtensionController(_ controller: WKWebExtensionController,
                                focusedWindowFor context: WKWebExtensionContext) -> WKWebExtensionWindow? { window }
    func webExtensionController(_ controller: WKWebExtensionController, sendMessage message: Any,
                                toApplicationWithIdentifier identifier: String?, for context: WKWebExtensionContext,
                                replyHandler: @escaping (Any?, Error?) -> Void) {
        precondition(identifier == "org.justsave.mac")
        target = (message as? [String: String])?["url"]
        replyHandler(["opened": true], nil)
    }
}

@main
struct ToolbarTest {
    @MainActor static func main() async throws {
        _ = NSApplication.shared
        let bundle = Bundle(path: CommandLine.arguments[1])!
        let web = try await WKWebExtension(appExtensionBundle: bundle)
        let controller = WKWebExtensionController(configuration: .nonPersistent())
        let host = TestHost()
        controller.delegate = host
        let context = WKWebExtensionContext(for: web)
        for permission in web.requestedPermissions {
            context.setPermissionStatus(.grantedExplicitly, for: permission)
        }
        try controller.load(context)
        defer { try? controller.unload(context) }
        try await context.loadBackgroundContent()
        try await Task.sleep(for: .milliseconds(200))
        let items = context.menuItems(for: host.window.tab)
        guard let item = items.first(where: { $0.title == "下载此视频…" }) else {
            print("No tab menu", items.map { $0.title }, context.errors)
            exit(1)
        }
        guard let image = item.image, image.size == CGSize(width:16,height:16) else {
            print("Missing 16pt context menu icon")
            exit(1)
        }
        print("WebKit menu icon verified",image.size)
        let menu = NSMenu()
        menu.addItem(item)
        menu.performActionForItem(at: 0)
        for _ in 0..<50 where host.target == nil {
            try await Task.sleep(for: .milliseconds(100))
        }
        guard host.target == host.window.tab.clip.absoluteString, context.errors.isEmpty else {
            print("WebKit menu unsuccessful", host.target ?? "none", context.errors)
            exit(1)
        }
        print("WebKit context menu delivered the URL via native messaging")
        host.target = nil
        context.performAction(for: host.window.tab)
        for _ in 0..<50 where host.target == nil {
            try await Task.sleep(for: .milliseconds(100))
        }
        guard host.target == host.window.tab.clip.absoluteString, context.errors.isEmpty else {
            print("WebKit unsuccessful", host.target ?? "none", context.errors)
            exit(1)
        }
        print("WebKit toolbar delivered the URL via native messaging")
    }
}
