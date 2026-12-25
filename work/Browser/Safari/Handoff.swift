import Foundation

enum Handoff {
    // Accept only a single web URL. The sender can't select an app, action or output path.
    static func inspectionURL(for target: String) -> URL? {
        guard target.utf8.count <= 16_384,
              target.rangeOfCharacter(from: .controlCharacters) == nil,
              !target.contains("\\"),
              let web = URLComponents(string: target),
              ["https", "http"].contains(web.scheme?.lowercased() ?? ""),
              let host = web.host, !host.isEmpty,
              web.user == nil, web.password == nil,
              let encoded = target.addingPercentEncoding(withAllowedCharacters:
                CharacterSet(charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~"))
        else { return nil }
        return URL(string: "justsave-video://inspect?url=" + encoded)
    }

    static func containingApp(of appex: URL) -> URL? {
        let plugins = appex.deletingLastPathComponent()
        let contents = plugins.deletingLastPathComponent()
        let app = contents.deletingLastPathComponent()
        guard appex.pathExtension == "appex", plugins.lastPathComponent == "PlugIns",
              contents.lastPathComponent == "Contents", app.pathExtension == "app" else { return nil }
        return app
    }
}
