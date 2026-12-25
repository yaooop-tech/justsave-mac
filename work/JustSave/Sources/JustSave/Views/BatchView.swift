import SwiftUI
import MediaCore

struct BatchView: View {
    @Bindable var library: Library
    @Environment(\.dismiss) private var dismiss
    @FocusState private var editing: Bool
    private var links: [URL] { Link.extract(library.batchDraft) }

    var body: some View {
        let list = links
        VStack(alignment:.leading,spacing:14) {
            HStack {
                Text("批量添加视频").font(.title2.bold())
                Spacer()
                Button("粘贴链接",systemImage:"doc.on.clipboard") {
                    if let value = NSPasteboard.general.string(forType:.string) {
                        if !library.batchDraft.isEmpty { library.batchDraft.append("\n") }
                        library.batchDraft.append(value)
                        editing = true
                    }
                }
            }
            Text("每行粘贴一个视频链接。重复链接会合并，列表中的视频会保留。")
                .font(.callout).foregroundStyle(.secondary)
            TextEditor(text:$library.batchDraft)
                .focused($editing)
                .font(.system(size:14)).scrollContentBackground(.hidden)
                .padding(9).frame(height:146)
                .background(.quaternary.opacity(0.45),in:.rect(cornerRadius:12))
                .overlay { RoundedRectangle(cornerRadius:12).strokeBorder(.separator.opacity(0.55)) }
                .accessibilityLabel("视频链接")
            HStack {
                Text("已识别 \(list.count) 个链接").foregroundStyle(.secondary).font(.callout)
                Spacer()
                Button("取消") { library.batchDraft = ""; dismiss() }.keyboardShortcut(.cancelAction)
                Button("添加到列表") {
                    library.add(list)
                    library.batchDraft = ""
                    dismiss()
                }.buttonStyle(.glassProminent).keyboardShortcut(.defaultAction).disabled(list.isEmpty)
            }
        }.padding(22).frame(width:514).onAppear { editing = true }
    }
}
