import AppKit
import SwiftUI

// Rebuild from the project root:
// swift script/Icon.swift
// iconutil -c icns work/build/JustSave.iconset
private let iconset = "work/build/JustSave.iconset"
private let chrome = "work/Browser/Chrome/icons"
private typealias ShapePath = NSBezierPath
private typealias Color = NSColor

private func color(_ hex: UInt32, _ opacity: CGFloat = 1) -> Color {
    Color(srgbRed: CGFloat(hex >> 16) / 255,
          green: CGFloat(hex >> 8 & 255) / 255,
          blue: CGFloat(hex & 255) / 255, alpha: opacity)
}

private func tile(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat, _ radius: CGFloat) -> ShapePath {
    let box = CGRect(x: x, y: y, width: width, height: height)
    let path = RoundedRectangle(cornerRadius: radius, style: .continuous).path(in: box)
    return ShapePath(cgPath: path.cgPath)
}

private func capsule(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) -> ShapePath {
    ShapePath(roundedRect: CGRect(x: x, y: y, width: width, height: height),
              xRadius: height / 2, yRadius: height / 2)
}

private func arrow(_ small: Bool) -> ShapePath {
    let offset: CGFloat = small ? 11 : 0
    let path = ShapePath()
    path.move(to: .init(x: 461 - offset, y: 618))
    path.curve(to: .init(x: 481 - offset, y: 638),
               controlPoint1: .init(x: 461 - offset, y: 631), controlPoint2: .init(x: 468 - offset, y: 638))
    path.line(to: .init(x: 543 + offset, y: 638))
    path.curve(to: .init(x: 563 + offset, y: 618),
               controlPoint1: .init(x: 556 + offset, y: 638), controlPoint2: .init(x: 563 + offset, y: 631))
    path.line(to: .init(x: 563 + offset, y: 535))
    path.curve(to: .init(x: 570 + offset, y: 528),
               controlPoint1: .init(x: 563 + offset, y: 530), controlPoint2: .init(x: 565 + offset, y: 528))
    path.line(to: .init(x: 616 + 2 * offset, y: 528))
    path.curve(to: .init(x: 628 + 2 * offset, y: 499),
               controlPoint1: .init(x: 634 + 2 * offset, y: 528), controlPoint2: .init(x: 639 + 2 * offset, y: 511))
    path.line(to: .init(x: 528, y: 396))
    path.curve(to: .init(x: 496, y: 396),
               controlPoint1: .init(x: 518, y: 386), controlPoint2: .init(x: 506, y: 386))
    path.line(to: .init(x: 396 - 2 * offset, y: 499))
    path.curve(to: .init(x: 408 - 2 * offset, y: 528),
               controlPoint1: .init(x: 385 - 2 * offset, y: 511), controlPoint2: .init(x: 390 - 2 * offset, y: 528))
    path.line(to: .init(x: 454 - offset, y: 528))
    path.curve(to: .init(x: 461 - offset, y: 535),
               controlPoint1: .init(x: 459 - offset, y: 528), controlPoint2: .init(x: 461 - offset, y: 530))
    path.close()
    return path
}

private struct Surface {
    let context: CGContext
    let scale: CGFloat

    func clip(_ shape: ShapePath, _ draw: () -> Void) {
        context.saveGState()
        shape.addClip()
        draw()
        context.restoreGState()
    }

    func fill(_ shape: ShapePath, _ colors: [Color], _ angle: CGFloat = -90) {
        NSGradient(colors: colors, atLocations: nil, colorSpace: .sRGB)!.draw(in: shape, angle: angle)
    }

    func glow(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat, tint: UInt32, opacity: CGFloat) {
        context.saveGState()
        context.translateBy(x: x, y: y)
        context.scaleBy(x: width, y: height)
        let rgb = [color(tint, opacity), color(tint, opacity * 0.42), color(tint, 0)]
        NSGradient(colors: rgb, atLocations: nil, colorSpace: .sRGB)!.draw(
            fromCenter: .zero, radius: 0, toCenter: .zero, radius: 1, options: [])
        context.restoreGState()
    }

    func shadow(_ shape: ShapePath, x: CGFloat = 0, y: CGFloat, blur: CGFloat,
                tint: UInt32, opacity: CGFloat, fill: UInt32) {
        context.saveGState()
        context.setShadow(offset: .init(width: x * scale, height: y * scale),
                          blur: blur * scale, color: color(tint, opacity).cgColor)
        color(fill).setFill()
        shape.fill()
        context.restoreGState()
    }

    // Only the inside portion of the soft rim is visible. Keeping it in a clip
    // also preserves the icon's transparent silhouette at 16 and 32 points.
    func rim(_ shape: ShapePath, width: CGFloat, _ colors: [Color], angle: CGFloat = -90) {
        let stroked = shape.cgPath.copy(strokingWithWidth: width * 2, lineCap: .round, lineJoin: .round, miterLimit: 4)
        clip(shape) {
            fill(ShapePath(cgPath: stroked), colors, angle)
        }
    }

    func glass(_ shape: ShapePath, depth: CGFloat, opacity: CGFloat) {
        let layers = 16
        for index in 1...layers {
            let t = CGFloat(index) / CGFloat(layers)
            rim(shape, width: depth * t,
                [color(0xffffff, opacity * 0.085), color(0xffffff, opacity * 0.024),
                 color(0xb1a1ff, opacity * 0.04), color(0xffffff, opacity * 0.105)], angle: -63)
        }
        rim(shape, width: 4.5 * depth / 28,
            [color(0xffffff, opacity), color(0xffffff, opacity * 0.87),
             color(0xffffff, opacity * 0.16), color(0xffffff, opacity * 0.6)], angle: -79)
    }

    func draw(small: Bool) {
        // Native macOS icon grid. The visible 824-unit tile has a 100-unit inset.
        let base = tile(100, 100, 824, 824, 186)
        shadow(base, y: -10, blur: 20, tint: 0x160a42, opacity: 0.29, fill: 0x7148e5)
        fill(base, [color(0xcdbdff), color(0xac97fa), color(0x9780f7), color(0x7c5ce9)], -78)
        clip(base) {
            glow(x: 235, y: 880, width: 566, height: 496, tint: 0xefeaff, opacity: 0.48)
            glow(x: 804, y: 826, width: 486, height: 413, tint: 0xe6caff, opacity: 0.37)
            glow(x: 663, y: 323, width: 542, height: 350, tint: 0x5d2fc6, opacity: 0.20)
            glow(x: 198, y: 171, width: 423, height: 350, tint: 0xb0b2ff, opacity: 0.54)
            glow(x: 830, y: 114, width: 488, height: 163, tint: 0xb39fff, opacity: 0.48)
        }
        glass(base, depth: 19, opacity: 0.36)
        rim(base, width: 3, [color(0xffffff, 0.94), color(0xffffff, 0.04), color(0x6955d5, 0.52)])

        // A floating, translucent monitor above the violet base.
        let inset: CGFloat = small ? 18 : 0
        let screen = tile(212 - inset, 278 - inset, 600 + 2 * inset, 434 + 2 * inset, 94)
        shadow(screen, y: -28, blur: 51, tint: 0x30177f, opacity: 0.51, fill: 0xbdabf5)
        shadow(screen, y: -9, blur: 16, tint: 0x472194, opacity: 0.30, fill: 0xb6a8f1)
        fill(screen, [color(0xf5f3ff), color(0xe2dcfc), color(0xcabdf6)], -58)
        clip(screen) {
            glow(x: 408, y: 380, width: 334, height: 268, tint: 0xffffff, opacity: 0.31)
            glow(x: 681, y: 556, width: 280, height: 266, tint: 0x9376e9, opacity: 0.15)
            glow(x: 477, y: 725, width: 343, height: 193, tint: 0xffffff, opacity: 0.42)
            glow(x: 495, y: 409, width: 177, height: 94, tint: 0x8364eb, opacity: 0.20)
            glow(x: 740, y: 263, width: 220, height: 92, tint: 0xf2eaff, opacity: 0.71)
        }
        glass(screen, depth: 24, opacity: 0.91)
        rim(screen, width: 4.5, [color(0xffffff), color(0xffffff, 0.04), color(0x9f81eb, 0.6)])
        rim(screen, width: 2.0, [color(0xffffff), color(0xffffff, 0.6), color(0xf9f3ff, 0.38)])

        // The glyph has a darker lower facet and a luminous bevel along the top.
        let glyph = arrow(small)
        shadow(glyph, x: 1, y: -17, blur: 25, tint: 0x5130a3, opacity: 0.39, fill: 0xb19bf7)
        shadow(glyph, y: -3, blur: 7, tint: 0x4d2698, opacity: 0.20, fill: 0x9273dd)
        fill(glyph, small ? [color(0x8657fa), color(0x4e27c2)] :
                              [color(0xa17afa), color(0x8458e7), color(0x6435cf)], -66)
        if !small {
            clip(glyph) {
                glow(x: 458, y: 594, width: 121, height: 153, tint: 0xdac8ff, opacity: 0.44)
                glow(x: 585, y: 491, width: 115, height: 125, tint: 0xbfa1ff, opacity: 0.56)
                glow(x: 482, y: 419, width: 83, height: 110, tint: 0xc7aeff, opacity: 0.45)
            }
            glass(glyph, depth: 17, opacity: 0.77)
            rim(glyph, width: 4.6, [color(0xffffff, 0.96), color(0xffffff, 0.86),
                                    color(0xfefaff, 0.61), color(0x6336ca, 0.83), color(0x5728bc, 0.95)])
            rim(glyph, width: 1.4, [color(0xffffff), color(0xffffff, 0.87), color(0x8a5fed)])
        }

        // Half-complete recessed progress slot.
        let thickness: CGFloat = small ? 42 : 29
        let barY: CGFloat = small ? 329 : 340
        let track = capsule(264, barY - thickness / 2, 496, thickness)
        let completed = capsule(264, barY - thickness / 2, 262, thickness)
        shadow(track, y: -2.1, blur: 5.5, tint: 0xffffff, opacity: 0.98, fill: 0xbaa5f5)
        fill(track, [color(0xaa95e4), color(0xb5a1ef), color(0xd4c5ff)])
        fill(completed, [color(0x7854df), color(0x8d66f2), color(0x7142d6)], -70)
        if !small {
            rim(completed, width: 2.3, [color(0x5325b5, 0.67), color(0xfffaff, 0.2)])
            rim(track, width: 3.7, [color(0x6335be, 0.4), color(0xe8deff, 0.04), color(0xffffff, 0.3)])
            track.lineWidth = 2.9
            color(0xffffff, 0.93).setStroke()
            track.stroke()
        }
    }
}

private func render(_ size: Int, toolbar: Bool) -> Data {
    let oversample = size < 128 ? 4 : (size < 512 ? 2 : 1)
    let side = size * oversample
    let colorSpace = CGColorSpace(name: CGColorSpace.sRGB)!
    func bitmap(_ n: Int) -> CGContext {
        CGContext(data: nil, width: n, height: n, bitsPerComponent: 8, bytesPerRow: n * 4,
                  space: colorSpace, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    }
    let canvas = bitmap(side)
    let scale = CGFloat(side) / (toolbar ? 850 : 1024)
    canvas.scaleBy(x: scale, y: scale)
    if toolbar { canvas.translateBy(x: -87, y: -87) }
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(cgContext: canvas, flipped: false)
    Surface(context: canvas, scale: scale).draw(small: size <= 48)
    NSGraphicsContext.restoreGraphicsState()
    let result = bitmap(size)
    result.interpolationQuality = .high
    result.draw(canvas.makeImage()!, in: .init(x: 0, y: 0, width: size, height: size))
    return NSBitmapImageRep(cgImage: result.makeImage()!).representation(using: .png, properties: [:])!
}

for directory in [iconset, chrome] {
    try FileManager.default.createDirectory(atPath: directory, withIntermediateDirectories: true)
}
if !CommandLine.arguments.contains("--app-only") {
    for size in [16, 32, 48, 128] {
        try render(size, toolbar: true).write(to: URL(fileURLWithPath: "\(chrome)/\(size).png"))
    }
    try render(256, toolbar: false).write(to: URL(fileURLWithPath: "docs/icon.png"))
}
for size in [16, 32, 128, 256, 512] {
    for scale in 1...2 {
        let filename = "icon_\(size)x\(size)\(scale == 1 ? "" : "@2x").png"
        try render(size * scale, toolbar: false).write(to: URL(fileURLWithPath: "\(iconset)/\(filename)"))
    }
}
