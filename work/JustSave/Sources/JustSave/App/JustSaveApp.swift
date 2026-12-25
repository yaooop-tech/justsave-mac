import SwiftUI
import AppKit

@main
struct JustSaveApp: App {
    @NSApplicationDelegateAdaptor(Delegate.self) var delegate
    @State private var library = Library.shared
    var body: some Scene {
        Window("就存", id:"main") {
            ContentView(library:library)
                .onOpenURL { url in
                    library.handle(url)
                    NSApp.activate(ignoringOtherApps:true)
                }
        }
        .defaultSize(width:662,height:182)
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .commands {
            CommandGroup(replacing:.newItem) {
                Button("批量添加视频…") { library.showBatch = true }.keyboardShortcut("n")
                Button("粘贴并解析链接") { library.paste() }.keyboardShortcut("v",modifiers:[.command,.shift])
                Button("全部下载") { library.startAll() }.keyboardShortcut("d",modifiers:[.command,.shift]).disabled(library.readyCount == 0 || library.inspecting)
                Button("下载记录") { library.showHistory.toggle() }.keyboardShortcut("j")
                Divider()
                Button("选择保存位置…") { library.chooseDirectory() }.keyboardShortcut("s",modifiers:[.command,.shift])
            }
            CommandGroup(replacing:.help) {
                Button("设置浏览器扩展…") { library.showSetup = true }
            }
        }
    }
}

@MainActor
final class Delegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApplication.shared.servicesProvider = self
        NSUpdateDynamicServices()
        NSApp.setActivationPolicy(.regular)
        // The same bundle URL can retain an older Dock image across local updates.
        if let name = Bundle.main.object(forInfoDictionaryKey:"CFBundleIconFile") as? String,
           let url = Bundle.main.url(forResource:name,withExtension:nil),
           let icon = NSImage(contentsOf:url), icon.isValid {
            NSApp.applicationIconImage = icon
            NSApp.dockTile.display()
        }
        NSApp.activate(ignoringOtherApps:true)
    }
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        let library = Library.shared
        guard library.activeCount > 0 || library.inspecting else { return .terminateNow }
        if library.activeCount > 0 {
            let alert = NSAlert()
            alert.messageText = "仍有视频正在下载"
            alert.informativeText = "退出会取消未完成的下载。"
            alert.addButton(withTitle:"继续下载")
            alert.addButton(withTitle:"取消下载并退出")
            if alert.runModal() != .alertSecondButtonReturn { return .terminateCancel }
        }
        Task {
            await library.cancelForQuit()
            sender.reply(toApplicationShouldTerminate:true)
        }
        return .terminateLater
    }
    @objc func inspectVideo(_ board: NSPasteboard, userData: String?, error: AutoreleasingUnsafeMutablePointer<NSString?>) {
        guard let raw = board.string(forType:.URL) ?? board.string(forType:.string) else {
            error.pointee = "请先选择视频链接。"; return
        }
        Library.shared.paste(raw)
        NSApp.activate(ignoringOtherApps:true)
        if let main = NSApp.windows.first(where: { $0.canBecomeMain }) { main.makeKeyAndOrderFront(nil) }
        else { NSWorkspace.shared.open(Bundle.main.bundleURL) }
    }
}
