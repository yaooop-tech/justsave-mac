import SwiftUI

struct HistoryView: View {
    let library: Library
    var body: some View {
        VStack(alignment:.leading,spacing:12) {
            HStack {
                Text("下载记录").font(.headline)
                Spacer()
                if library.downloads.contains(where:{ !$0.active }) {
                    Button("清除记录") { library.forget() }.controlSize(.small).help("仅清除记录，保留已下载的文件")
                }
            }
            Divider()
            if library.downloads.isEmpty {
                Text("还没有下载记录").foregroundStyle(.secondary)
                    .frame(maxWidth:.infinity).padding(.vertical,24)
            } else {
                ScrollView {
                    LazyVStack(spacing:16) {
                        ForEach(library.downloads) { job in
                            HStack(spacing:12) {
                                VStack(alignment:.leading,spacing:5) {
                                    Text(job.title).fontWeight(.medium).lineLimit(1).help(job.title)
                                    Text(job.label + "  ·  " + job.status).font(.caption).foregroundStyle(.secondary).lineLimit(2)
                                    if job.active { TransferProgress(job:job).controlSize(.small) }
                                }
                                Spacer()
                                if let file = job.file {
                                    RevealButton(library:library,file:file).controlSize(.regular)
                                } else if job.active {
                                    Button("取消下载",systemImage:"xmark") { job.task?.cancel() }.labelStyle(.iconOnly)
                                }
                            }
                        }
                    }
                }.frame(height:min(310,CGFloat(library.downloads.count)*66))
            }
        }.padding(18).frame(width:370)
    }
}
