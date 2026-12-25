import AppKit
import SafariServices

final class SafariWebExtensionHandler: NSObject, NSExtensionRequestHandling {
    func beginRequest(with context: NSExtensionContext) {
        let request = context.inputItems.first as? NSExtensionItem
        let message = request?.userInfo?[SFExtensionMessageKey] as? [String: Any]
        guard let target = message?["url"] as? String,
              let inspection = Handoff.inspectionURL(for: target),
              let app = Handoff.containingApp(of: Bundle.main.bundleURL)
        else {
            Self.reply(to: context, opened: false)
            return
        }
        // Address this specific copy of the containing app, including after a Finder move.
        NSWorkspace.shared.open([inspection], withApplicationAt: app,
                                configuration: NSWorkspace.OpenConfiguration()) { running, error in
            Self.reply(to: context, opened: running != nil && error == nil)
        }
    }

    private static func reply(to context: NSExtensionContext, opened: Bool) {
        let response = NSExtensionItem()
        response.userInfo = [SFExtensionMessageKey: ["opened": opened]]
        context.completeRequest(returningItems: [response], completionHandler: nil)
    }
}
