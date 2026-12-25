import SwiftUI
import MediaCore

struct MediaView: View {
    let library: Library
    @Bindable var clip: Clip
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        HStack(spacing:14) {
            cover
            VStack(alignment:.leading,spacing:6) {
                Text(clip.displayName)
                    .font(.system(size:14,weight:.semibold))
                    .lineLimit(1).truncationMode(.tail).help(clip.displayName)
                details
            }
            .frame(maxWidth:.infinity,alignment:.leading)
            HStack(spacing:10) {
                action
                if clip.job?.active != true {
                    Button { library.remove(clip) } label: {
                        Image(systemName:"xmark").font(.system(size:11,weight:.semibold))
                            .frame(width:18,height:22).contentShape(Rectangle())
                    }
                    .buttonStyle(.plain).foregroundStyle(.secondary)
                    .help("从列表移除").accessibilityLabel("移除 " + clip.displayName)
                }
            }
            .fixedSize()
        }
        .contentShape(Rectangle())
        .contextMenu {
            Button("拷贝链接",systemImage:"link") {
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(clip.source.absoluteString,forType:.string)
            }
            if !clip.isPending && clip.job?.active != true {
                Button("重新解析",systemImage:"arrow.clockwise") { library.recheck(clip) }
            }
            if clip.job?.active != true {
                Button("从列表移除",systemImage:"xmark") { library.remove(clip) }
            }
        }
    }

    @ViewBuilder private var details: some View {
        if let job = clip.job {
            if let file = job.file {
                Label(["已保存",job.label,file.fileSizeText].compactMap { $0 }.joined(separator:"  ·  "),systemImage:"checkmark.circle.fill")
                    .font(.callout).foregroundStyle(.secondary).lineLimit(1)
                Text(file.lastPathComponent).font(.caption).foregroundStyle(.secondary)
                    .truncationMode(.middle).lineLimit(1).help(file.path)
            } else if let message = job.failure {
                Text(message).font(.callout).foregroundStyle(.secondary).lineLimit(2).help(message)
                Button("返回画质选择") { clip.job = nil }.font(.callout).buttonStyle(.link)
            } else {
                Text(job.status).font(.callout.monospacedDigit()).foregroundStyle(.secondary).lineLimit(1)
                TransferProgress(job:job).padding(.top,5)
            }
        } else {
            switch clip.phase {
            case .queued, .inspecting:
                HStack(spacing:6) {
                    ProgressView().controlSize(.mini)
                    Text(clip.phase == .queued ? "等待解析" : "正在获取画质…").font(.callout)
                }.foregroundStyle(.secondary)
                source
            case .awaitingConfirmation:
                source
                Text("点「解析」获取此链接的画质").font(.caption).foregroundStyle(.secondary)
            case .failed(let message):
                Text(message).font(.callout).lineLimit(2).help(message)
                source
            case .ready:
                if let media = clip.media, let quality = clip.quality {
                    Text(summary(media,quality))
                        .font(.system(size:11.5)).foregroundStyle(.secondary)
                        .lineLimit(1).truncationMode(.tail).help(quality.details)
                    options(media,quality)
                }
            }
        }
    }

    private var source: some View {
        Text(clip.source.absoluteString).lineLimit(1).truncationMode(.middle).font(.caption)
            .foregroundStyle(.secondary).help(clip.source.absoluteString)
    }

    @ViewBuilder private var action: some View {
        if let job = clip.job {
            if let file = job.file {
                RevealButton(library:library,file:file).controlSize(.large)
            } else if job.failure != nil {
                Button("重试") { clip.job = nil; library.start(clip) }.tint(nil as Color?)
            } else {
                Button("取消") { job.task?.cancel() }.tint(nil as Color?)
            }
        } else {
            switch clip.phase {
            case .ready:
                Button { library.start(clip) } label: {
                    Label("下载",systemImage:"arrow.down").fontWeight(.semibold)
                }.buttonStyle(.glassProminent).controlSize(.large)
            case .failed: Button("重新解析") { library.recheck(clip) }.tint(nil as Color?)
            case .awaitingConfirmation: Button("解析") { library.recheck(clip) }.buttonStyle(.glassProminent)
            case .queued, .inspecting: EmptyView()
            }
        }
    }

    private func options(_ media: Media, _ quality: Quality) -> some View {
        HStack(spacing:8) {
            Menu {
                ForEach(media.choices) { q in
                    Button { clip.quality = q } label: {
                        let title = q.label + "   " + q.details
                        if q == quality { Label(title,systemImage:"checkmark") } else { Text(title) }
                    }
                }
            } label: {
                HStack(spacing:5) {
                    Text(quality.label + (quality == media.choices.first && media.choices.count > 1 ? "  最高" : ""))
                        .lineLimit(1).minimumScaleFactor(0.9).fontWeight(.medium)
                    Spacer(minLength:0)
                    Image(systemName:"chevron.up.chevron.down").font(.system(size:10,weight:.semibold))
                        .accessibilityHidden(true)
                }
                .foregroundStyle(scheme == .dark ? Color(red:0.77,green:0.84,blue:1) : Color(red:0.15,green:0.26,blue:0.68))
                .padding(.horizontal,9).frame(width:109,height:24)
                .background(TransferPalette.indigo.opacity(scheme == .dark ? 0.24 : 0.12),in:.rect(cornerRadius:7))
                .contentShape(Rectangle())
            }
            .menuStyle(.button).buttonStyle(.plain).menuIndicator(.hidden)
            .help("选择视频画质")
            Picker("保存方式",selection:$clip.compact) {
                Text("原画质").tag(false)
                Text("压缩 MP4").tag(true)
            }.labelsHidden().pickerStyle(.segmented).frame(width:161)
                .tint(TransferPalette.indigo)
                .help(clip.compact ? "转为 H.264 和 AAC，短边最高 1080 像素" : "保留平台提供的编码，必要时自动合并音画")
        }
    }

    private func summary(_ media: Media, _ quality: Quality) -> String {
        var parts = [media.site,quality.details]
        if let bytes = quality.bytes {
            parts.append("约 " + ByteCountFormatter.string(fromByteCount:bytes,countStyle:.file))
        }
        return parts.joined(separator:"  ·  ")
    }

    private var cover: some View {
        ZStack(alignment:.bottomTrailing) {
            AsyncImage(url:clip.media?.thumbnail) { phase in
                if let image = phase.image {
                    image.resizable().scaledToFill()
                } else {
                    LinearGradient(colors:[.indigo.opacity(0.68),.purple.opacity(0.85)],startPoint:.topLeading,endPoint:.bottomTrailing)
                        .overlay { Image(systemName:"play.fill").font(.title3).foregroundStyle(.white) }
                }
            }.frame(width:108,height:72).clipped()
            if let seconds = clip.media?.duration {
                Text(duration(Int(seconds))).font(.system(size:10,weight:.medium).monospacedDigit())
                    .foregroundStyle(.white).padding(.horizontal,5).padding(.vertical,2)
                    .background(.black.opacity(0.62),in:.rect(cornerRadius:5)).padding(4)
            }
        }.clipShape(.rect(cornerRadius:11))
    }

    private func duration(_ time: Int) -> String {
        time >= 3600 ? String(format:"%d:%02d:%02d",time/3600,(time/60)%60,time%60) :
                       String(format:"%d:%02d",time/60,time%60)
    }
}
