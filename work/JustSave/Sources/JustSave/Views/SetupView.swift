import SwiftUI
import SafariServices

struct SetupView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @State private var enabled: Bool?
    @State private var hint: String?
    private let identifier = "org.justsave.mac.Safari"

    var body: some View {
        VStack(alignment:.leading,spacing:18) {
            HStack {
                Text("设置浏览器扩展").font(.title2.bold())
                Spacer()
                Button("完成") { dismiss() }.keyboardShortcut(.defaultAction)
            }
            Text("打开单条视频或帖子，点浏览器工具栏里的「就存」图标。回到就存，确认画质后点「下载」。")
                .foregroundStyle(.secondary).fixedSize(horizontal:false,vertical:true)
            Divider()
            HStack {
                Label("Safari",systemImage:"safari.fill").font(.headline)
                if enabled == true { Text("已启用").foregroundStyle(.green) }
                Spacer()
                Button("打开 Safari 扩展设置") {
                    SFSafariApplication.showPreferencesForExtension(withIdentifier:identifier) { error in
                        if error != nil { DispatchQueue.main.async { hint = "请在 Safari 的「设置」→「扩展」中选择「就存」。" } }
                    }
                }
            }
            Text("勾选「就存」，根据需要允许访问当前网站。").foregroundStyle(.secondary)
            Divider()
            HStack {
                Label("Google Chrome",systemImage:"globe").font(.headline)
                Spacer()
                Button("显示扩展文件夹") {
                    let folder = Bundle.main.bundleURL.deletingLastPathComponent().appendingPathComponent("Chrome")
                    if FileManager.default.fileExists(atPath:folder.appendingPathComponent("manifest.json").path) {
                        NSWorkspace.shared.activateFileViewerSelecting([folder])
                    } else { hint = "请使用构建目录中的 outputs/Chrome 文件夹。" }
                }
            }
            Text("在地址栏输入 chrome://extensions，打开「开发者模式」，点「加载已解压的扩展程序」并选择 Chrome 文件夹。加载后请保留该文件夹。")
                .foregroundStyle(.secondary).textSelection(.enabled).fixedSize(horizontal:false,vertical:true)
            Divider()
            Text(hint ?? "无需扩展也能添加视频。复制网页地址，在就存窗口中点「粘贴链接」。")
                .font(.callout).foregroundStyle(.secondary).fixedSize(horizontal:false,vertical:true)
        }
        .padding(26).frame(width:512)
        .onAppear { refresh() }
        .onChange(of:phase) { refresh() }
    }

    private func refresh() {
        SFSafariExtensionManager.getStateOfSafariExtension(withIdentifier:identifier) { state,_ in enabled = state?.isEnabled }
    }
}
