import SwiftUI

enum TransferPalette {
    static let indigo = Color(red:0.255,green:0.36,blue:0.81)

    static func gradient(_ scheme: ColorScheme) -> LinearGradient {
        let colors: [Color] = scheme == .dark ?
            [Color(red:0.36,green:0.76,blue:1), Color(red:0.43,green:0.55,blue:1), Color(red:0.70,green:0.46,blue:1)] :
            [Color(red:0.10,green:0.46,blue:0.93), indigo, Color(red:0.51,green:0.23,blue:0.91)]
        return LinearGradient(colors:colors,startPoint:.leading,endPoint:.trailing)
    }
}

struct RevealButton: View {
    let library: Library
    let file: URL
    @Environment(\.controlSize) private var size
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        Button { library.reveal(file) } label: {
            Label("查看",systemImage:"folder.fill").fontWeight(.semibold)
                .foregroundStyle(Color(red:0.18,green:0.19,blue:0.23))
                .padding(.horizontal,size == .large ? 15 : 11)
                .frame(height:size == .large ? 29 : 25)
                .background(Color.white,in:.capsule)
                .overlay {
                    if scheme == .light {
                        Capsule().strokeBorder(Color.black.opacity(0.14),lineWidth:0.75)
                    }
                }
                .contentShape(Capsule())
        }
        .buttonStyle(.plain).fixedSize()
        .help("在访达中显示").accessibilityHint("在访达中显示已保存的视频")
    }
}

struct TransferProgress: View {
    let job: Download
    private var compressing: Bool {
        if case .encoding = job.transfer { return true }
        return false
    }
    var body: some View {
        ProgressView(value:job.fraction)
            .progressViewStyle(TransferBarStyle(compressing:compressing))
            .accessibilityLabel(job.title)
            .accessibilityValue(job.status)
    }
}

private struct TransferBarStyle: ProgressViewStyle {
    let compressing: Bool
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.controlSize) private var size
    @Environment(\.scenePhase) private var phase

    @ViewBuilder func makeBody(configuration: Configuration) -> some View {
        if compressing {
            CompressionDots().frame(height:size == .small ? 5 : 7)
        } else {
            bar(configuration)
        }
    }

    private func bar(_ configuration: Configuration) -> some View {
        let fill = TransferPalette.gradient(scheme)
        return GeometryReader { proxy in
            let width = proxy.size.width
            ZStack(alignment:.leading) {
                Capsule().fill(.primary.opacity(scheme == .dark ? 0.15 : 0.11))
                if let fraction = configuration.fractionCompleted {
                    Capsule().fill(fill)
                        .frame(width:width * min(1,max(0,fraction)))
                        .animation(reduceMotion ? nil : .linear(duration:0.18),value:fraction)
                } else {
                    let paused = reduceMotion || phase != .active || ProcessInfo.processInfo.isLowPowerModeEnabled
                    TimelineView(.animation(minimumInterval:1.0/30.0,paused:paused)) { context in
                        let time = context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy:2.2)
                        let position = paused ? 0.5 : (1 - cos(time * .pi / 1.1)) * 0.5
                        Capsule().fill(fill)
                            .frame(width:width * 0.34)
                            .offset(x:width * 0.66 * position)
                    }
                }
            }
        }
        .frame(height:size == .small ? 4 : 6)
        .clipShape(Capsule())
    }
}

private struct CompressionDots: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase

    var body: some View {
        let paused = reduceMotion || phase != .active || ProcessInfo.processInfo.isLowPowerModeEnabled
        let orange = scheme == .dark ? Color(red:1,green:0.62,blue:0.22) : Color(red:0.82,green:0.32,blue:0.015)
        TimelineView(.animation(minimumInterval:1.0 / 30,paused:paused)) { context in
            let cycle = context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy:3.2)
            let t = paused ? Double.pi / 2 : cycle * (2 * .pi / 3.2)
            let angle = t + 0.12 * sin(2 * t)
            Canvas { canvas, bounds in
                let diameter = min(bounds.width,bounds.height)
                guard diameter > 0 else { return }
                let width = bounds.width - diameter
                let intervals = max(6,min(16,Int(width / 24)))
                let packed = min(width,Double(intervals) * diameter * 1.4)
                for index in 0...intervals {
                    let u = Double(index) / Double(intervals)
                    // The spacing wave reverses with the motion. At each end
                    // the dots gather, then spread out without crossing.
                    let wave = sin(2 * .pi * u - 2 * angle)
                    let delay = (1.15 * (u - 0.5) + 0.135 * wave) * sin(angle)
                    let travel = (1 - cos(angle + delay)) * 0.5
                    let center = diameter / 2 + u * packed + travel * (width - packed)
                    let pulse = 0.5 + 0.5 * cos(2 * .pi * u - 2 * angle)
                    let radius = diameter * (0.36 + 0.14 * pulse)
                    let rect = CGRect(x:center - radius,y:bounds.height / 2 - radius,width:2 * radius,height:2 * radius)
                    canvas.fill(Path(ellipseIn:rect),with:.color(orange.opacity(0.70 + 0.30 * pulse)))
                }
            }
        }
    }
}
