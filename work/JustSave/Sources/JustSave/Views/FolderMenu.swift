import SwiftUI

struct FolderMenu: View {
    let library: Library
    var body: some View {
        Menu {
            Button("选择保存位置…") { library.chooseDirectory() }
            Button("在访达中打开") { NSWorkspace.shared.open(library.directory) }
            let defaults = FileManager.default.urls(for:.downloadsDirectory,in:.userDomainMask)[0]
            if library.directory.standardizedFileURL != defaults.standardizedFileURL {
                Button("恢复为下载文件夹") { library.directory = defaults }
            }
        } label: {
            HStack(spacing:6) {
                Image(systemName:"folder")
                Text("保存到" + "  " + FileManager.default.displayName(atPath:library.directory.path))
                    .lineLimit(1).truncationMode(.middle)
                Image(systemName:"chevron.down").font(.system(size:9,weight:.semibold))
            }
            .font(.system(size:13,weight:.medium)).foregroundStyle(.secondary)
        }
        .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden)
        .frame(maxWidth:320,alignment:.leading)
        .accessibilityElement(children:.combine)
        .accessibilityLabel("保存到 " + library.directory.lastPathComponent)
        .help(library.directory.path)
    }
}
