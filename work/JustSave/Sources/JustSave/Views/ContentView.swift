import SwiftUI
import MediaCore
import UniformTypeIdentifiers

struct ContentView: View {
    @Bindable var library: Library
    @State private var targeted = false
    @FocusState private var typing: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var hasItems: Bool { !library.clips.isEmpty }
    private var listHeight: CGFloat { CGFloat(min(library.clips.count,4)) * 110 }

    var body: some View {
        VStack(spacing:0) {
            addressBar
            if let text = library.error {
                HStack(spacing:6) {
                    Text(text).font(.callout).lineLimit(2).fixedSize(horizontal:false,vertical:true)
                    Spacer(minLength:2)
                    Button("关闭提示",systemImage:"xmark.circle.fill") { library.error = nil }
                        .buttonStyle(.plain).labelStyle(.iconOnly)
                }.foregroundStyle(.secondary).padding(.horizontal,6).padding(.top,10)
            }
            if hasItems {
                clipList.padding(.top,6)
                Divider().padding(.horizontal,3)
                footer.frame(height:54)
            } else {
                FolderMenu(library:library).padding(.top,15).fixedSize()
            }
        }
        .padding(.horizontal,24).padding(.top,9).padding(.bottom,hasItems ? 4 : 20)
        .frame(minWidth:626,idealWidth:662,maxWidth:900)
        .fixedSize(horizontal:false,vertical:true)
        .background { Aurora(subdued:hasItems) }
        .tint(Color(red:0.49,green:0.29,blue:0.96))
        .overlay {
            if targeted { RoundedRectangle(cornerRadius:22).strokeBorder(Color.accentColor,lineWidth:4).allowsHitTesting(false) }
        }
        .onDrop(of:[.url,.plainText],isTargeted:$targeted,perform:drop)
        .toolbar {
            ToolbarSpacer(.flexible,placement:.primaryAction)
            ToolbarItem(placement:.primaryAction) {
                Button { library.showBatch = true } label: {
                    Label("批量添加",systemImage:"plus").labelStyle(.titleAndIcon)
                        .fixedSize().padding(.horizontal,10)
                }.help("一次添加多个视频  ⌘N")
            }
            ToolbarSpacer(.fixed,placement:.primaryAction)
            ToolbarItemGroup(placement:.primaryAction) {
                Button("浏览器扩展",systemImage:"puzzlepiece.extension") { library.showSetup = true }.help("设置浏览器扩展")
                Button("下载记录",systemImage:library.activeCount > 0 ? "arrow.down.circle.fill" : "clock.arrow.circlepath") {
                    library.showHistory.toggle()
                }
                .help("下载记录  ⌘J")
                .popover(isPresented:$library.showHistory,arrowEdge:.bottom) { HistoryView(library:library) }
            }
        }
        .sheet(isPresented:$library.showSetup) { SetupView() }
        .sheet(isPresented:$library.showBatch) { BatchView(library:library) }
        .onChange(of:library.clips.count) { typing = false }
    }

    private var clipList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing:0) {
                    ForEach(library.clips) { clip in
                        MediaView(library:library,clip:clip)
                            .frame(height:110)
                            .padding(.horizontal,5)
                            .overlay(alignment:.bottom) {
                                if clip.id != library.clips.last?.id { Divider().padding(.horizontal,3) }
                            }
                            .id(clip.id)
                    }
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .frame(height:listHeight)
            .onChange(of:library.scrollTarget,initial:true) {
                if let id = library.scrollTarget {
                    Task { @MainActor in
                        withAnimation(reduceMotion ? nil : .easeOut(duration:0.18)) {
                            proxy.scrollTo(id,anchor:.bottom)
                        }
                    }
                }
            }
        }
    }

    private var footer: some View {
        HStack(spacing:12) {
            FolderMenu(library:library)
            Spacer(minLength:2)
            if library.finishedCount > 0 {
                Button("移除已完成") { library.clearCompleted() }.buttonStyle(.plain)
                    .foregroundStyle(.secondary).help("仅从列表中移除，不删除已下载的文件")
            }
            if library.clips.count >= 2 {
                if library.activeCount > 0 {
                    Text("\(library.activeCount) 项下载中").font(.callout).foregroundStyle(.secondary)
                } else if library.inspecting {
                    Text("正在解析").font(.callout).foregroundStyle(.secondary)
                }
                if library.finishedCount < library.clips.count {
                    Button { library.startAll() } label: {
                        Label(library.readyCount == 0 ? "全部下载" : "全部下载 (\(library.readyCount))",systemImage:"arrow.down.to.line")
                            .fontWeight(.semibold)
                    }
                    .disabled(library.readyCount == 0 || library.inspecting)
                    .help("同时开始所有已就绪的视频  ⇧⌘D")
                    .controlSize(.large).buttonStyle(.glassProminent)
                }
            }
        }.padding(.horizontal,3)
    }

    private var addressBar: some View {
        HStack(spacing:10) {
            Image(systemName:"link").font(.system(size:17,weight:.medium)).foregroundStyle(.secondary)
                .padding(.leading,10)
            TextField("粘贴或拖入视频链接",text:$library.draft)
                .font(.system(size:15)).textFieldStyle(.plain).focused($typing)
                .onSubmit { if !library.draft.isEmpty { library.submit() } }
                .onChange(of:library.draft) { _,new in if !new.isEmpty { library.error = nil } }
            if !library.draft.isEmpty {
                Button { library.draft = ""; typing = true } label: {
                    Image(systemName:"xmark.circle.fill").font(.system(size:15)).foregroundStyle(.secondary)
                }.buttonStyle(.plain).help("清除输入")
            }
            Button { library.submit() } label: {
                if library.draft.isEmpty {
                    Label("粘贴链接",systemImage:"doc.on.clipboard").fontWeight(.semibold)
                } else {
                    Label("添加",systemImage:"plus").fontWeight(.semibold)
                }
            }.buttonStyle(.glassProminent).controlSize(.large).buttonBorderShape(.capsule)
        }
        .padding(.horizontal,9).frame(height:50)
        .glassEffect(.regular,in:.rect(cornerRadius:26))
    }

    private func drop(_ providers:[NSItemProvider]) -> Bool {
        let supported = providers.filter { $0.canLoadObject(ofClass:NSURL.self) || $0.canLoadObject(ofClass:NSString.self) }
        guard !supported.isEmpty else { return false }
        Task { @MainActor in
            var links = [URL]()
            for item in supported {
                let text: String? = await withCheckedContinuation { continuation in
                    if item.canLoadObject(ofClass:NSURL.self) {
                        _ = item.loadObject(ofClass:NSURL.self) { object,_ in
                            continuation.resume(returning:(object as? URL)?.absoluteString)
                        }
                    } else {
                        _ = item.loadObject(ofClass:NSString.self) { object,_ in
                            continuation.resume(returning:object as? String)
                        }
                    }
                }
                if let text { links.append(contentsOf:Link.extract(text)) }
            }
            library.add(links)
        }
        return true
    }
}
