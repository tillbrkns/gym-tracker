import SwiftUI

/// Tints the gray muscle images with the color theme. Finished images are cached.
enum MuscleTinter {
    private static let cache: NSCache<NSString, CGImage> = { let c = NSCache<NSString, CGImage>(); c.countLimit = 90; return c }()

    static func cached(_ name: String, _ theme: ColorTheme) -> CGImage? { cache.object(forKey: "\(name)-\(theme.rawValue)" as NSString) }

    static func image(_ name: String, _ theme: ColorTheme) -> CGImage? {
        if let b = cached(name, theme) { return b }
        guard let q = UIImage(named: name)?.cgImage else { return nil }
        let b = q.width, h = q.height, m = theme.muscle
        let info = CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue
        guard let k = CGContext(data: nil, width: b, height: h, bitsPerComponent: 8, bytesPerRow: b * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: info) else { return nil }
        k.draw(q, in: CGRect(x: 0, y: 0, width: b, height: h))
        guard let raw = k.data else { return nil }
        let stops: [(Double, Tone)] = name.hasPrefix("muscle") ? [(0, m.active[0]), (0.55, m.active[1]), (1, m.active[2])] : [(0, m.base[0]), (1, m.base[1])]
        let table: [(UInt32, UInt32, UInt32)] = (0..<256).map { i in
            let x = Double(i) / 255, j = max(1, stops.firstIndex { $0.0 >= x } ?? 1), a = stops[j - 1], z = stops[j]
            let t = a.1.mixed(z.1, (x - a.0) / (z.0 - a.0))
            return (UInt32(t.r), UInt32(t.g), UInt32(t.b))
        }
        let p = raw.bindMemory(to: UInt8.self, capacity: b * h * 4)
        table.withUnsafeBufferPointer { table in
            for i in 0..<(b * h) {
                let o = i * 4, a = UInt32(p[o + 3])
                if a == 0 { continue }
                let t = table[Int(min(255, UInt32(p[o]) * 255 / a))]
                p[o] = UInt8(t.0 * a / 255); p[o + 1] = UInt8(t.1 * a / 255); p[o + 2] = UInt8(t.2 * a / 255)
            }
        }
        guard let tinted = k.makeImage() else { return nil }
        cache.setObject(tinted, forKey: "\(name)-\(theme.rawValue)" as NSString)
        return tinted
    }
}

/// Close-up of the active muscles with a very subtle pulse
struct MuscleImage: View {
    let image: String?
    var isPulsing = true
    @Environment(\.palette) private var f
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var layers: (CGImage, CGImage)?
    @State private var isBright = false

    var body: some View {
        ZStack {
            if let image {
                if let e = layers ?? cachedLayers(image) {
                    Image(decorative: e.0, scale: 2).resizable().scaledToFit()
                    Image(decorative: e.1, scale: 2).resizable().scaledToFit()
                        .opacity(isPulsing && !reduceMotion ? (isBright ? 1 : 0.9) : 1)
                        .animation(reduceMotion || !isPulsing ? nil : .easeInOut(duration: 1.8).repeatForever(autoreverses: true), value: isBright)
                } else { Color.clear }
            } else {
                Dumbbell().stroke(f.muted, style: StrokeStyle(lineWidth: 5, lineCap: .round)).aspectRatio(1.6, contentMode: .fit).padding(26)
            }
        }
        .task(id: "\(image ?? "")-\(f.theme.rawValue)") {
            guard let image else { return }
            let theme = f.theme
            let e = await Task.detached(priority: .userInitiated) { () -> (CGImage, CGImage)? in
                guard let k = MuscleTinter.image("body_" + image, theme), let m = MuscleTinter.image("muscle_" + image, theme) else { return nil }
                return (k, m)
            }.value
            if !Task.isCancelled { layers = e; isBright = true }
        }
        .accessibilityHidden(true)
    }
    private func cachedLayers(_ b: String) -> (CGImage, CGImage)? {
        guard let k = MuscleTinter.cached("body_" + b, f.theme), let m = MuscleTinter.cached("muscle_" + b, f.theme) else { return nil }
        return (k, m)
    }
}

/// Icon for custom exercises without a muscle image
private struct Dumbbell: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX + r.width * 0.25, y: r.midY)); p.addLine(to: CGPoint(x: r.maxX - r.width * 0.25, y: r.midY))
        for (x, h) in [(0.25, 0.4), (0.12, 0.24), (0.75, 0.4), (0.88, 0.24)] {
            p.move(to: CGPoint(x: r.minX + r.width * x, y: r.midY - r.height * h)); p.addLine(to: CGPoint(x: r.minX + r.width * x, y: r.midY + r.height * h))
        }
        return p
    }
}

/// The glowing figure, slowly floating up and down.
struct FloatingFigure: View {
    let pose: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var raised = false
    var body: some View {
        Image(["figure_ascend", "figure_surf", "figure_step"][((pose % 3) + 3) % 3]).resizable().scaledToFit()
            .offset(y: reduceMotion ? 0 : raised ? -4 : 5)
            .animation(reduceMotion ? nil : .easeInOut(duration: 4.5).repeatForever(autoreverses: true), value: raised)
            .onAppear { raised = true }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
