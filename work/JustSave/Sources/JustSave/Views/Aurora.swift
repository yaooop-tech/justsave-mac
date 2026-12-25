import SwiftUI

struct Aurora: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.scenePhase) private var phase
    var subdued: Bool

    var body: some View {
        let dark = scheme == .dark
        let paused = reduceMotion || phase != .active || ProcessInfo.processInfo.isLowPowerModeEnabled
        ZStack {
            if !reduceTransparency {
                TimelineView(.animation(minimumInterval:1.0/20.0,paused:paused)) { context in
                    let t = Float(context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 4000) * .pi / 10)
                    let a = sin(t), b = cos(t * 0.8), c = sin(t * 1.2)
                    let points: [SIMD2<Float>] = [
                        [0,0],[0.34+0.14*a,0],[0.72+0.15*b,0],[1,0],
                        [0,0.28+0.13*c],[0.22+0.13*b,0.33+0.19*a],[0.7+0.2*a,0.25+0.12*b],[1,0.37+0.12*a],
                        [0,0.71+0.16*a],[0.38+0.19*c,0.71+0.14*b],[0.77+0.12*b,0.68+0.16*c],[1,0.76+0.11*b],
                        [0,1],[0.31+0.12*b,1],[0.71+0.15*c,1],[1,1]
                    ]
                    let light: [UInt] = [
                        0xc0cafe,0xe5dbff,0xf8e9ff,0xd6c0ff,
                        0xc8c8ff,0xf6f4ff,0xe6e0ff,0xb799ff,
                        0xf8e6ff,0xfaf6ff,0xe1ddff,0xb7cafe,
                        0xe1cbff,0xf7edff,0xd9d2ff,0xcfd9ff]
                    let night: [UInt] = [
                        0x29215c,0x201d39,0x251b36,0x492b71,
                        0x3c3782,0x241e41,0x30244b,0x7446b8,
                        0x49285e,0x1e1b2e,0x242340,0x353e8e,
                        0x351e4b,0x231b32,0x1d1f38,0x302452]
                    MeshGradient(width:4,height:4,points:points,colors:(dark ? night : light).map {
                        Color(red:Double($0 >> 16)/255,green:Double(($0 >> 8)&255)/255,blue:Double($0 & 255)/255)
                    },smoothsColors:true)
                }
                .opacity(subdued ? 0.52 : 1.0)
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
