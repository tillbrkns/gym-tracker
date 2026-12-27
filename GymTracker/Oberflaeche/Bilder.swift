import SwiftUI

/// Färbt die grauen Muskelbilder in der Farbwelt ein. Fertige Bilder bleiben im Speicher.
enum Muskelfaerber {
    private static let ablage: NSCache<NSString, CGImage> = { let c = NSCache<NSString, CGImage>(); c.countLimit = 90; return c }()

    static func vorhanden(_ name: String, _ welt: Farbwelt) -> CGImage? { ablage.object(forKey: "\(name)-\(welt.rawValue)" as NSString) }

    static func bild(_ name: String, _ welt: Farbwelt) -> CGImage? {
        if let b = vorhanden(name, welt) { return b }
        guard let q = UIImage(named: name)?.cgImage else { return nil }
        let b = q.width, h = q.height, m = welt.muskel
        let info = CGImageAlphaInfo.premultipliedLast.rawValue | CGBitmapInfo.byteOrder32Big.rawValue
        guard let k = CGContext(data: nil, width: b, height: h, bitsPerComponent: 8, bytesPerRow: b * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: info) else { return nil }
        k.draw(q, in: CGRect(x: 0, y: 0, width: b, height: h))
        guard let roh = k.data else { return nil }
        let stufen: [(Double, Ton)] = name.hasPrefix("muskel") ? [(0, m.aktiv[0]), (0.55, m.aktiv[1]), (1, m.aktiv[2])] : [(0, m.koerper[0]), (1, m.koerper[1])]
        let tafel: [(UInt32, UInt32, UInt32)] = (0..<256).map { i in
            let x = Double(i) / 255, j = max(1, stufen.firstIndex { $0.0 >= x } ?? 1), a = stufen[j - 1], z = stufen[j]
            let t = a.1.zu(z.1, (x - a.0) / (z.0 - a.0))
            return (UInt32(t.r), UInt32(t.g), UInt32(t.b))
        }
        let p = roh.bindMemory(to: UInt8.self, capacity: b * h * 4)
        tafel.withUnsafeBufferPointer { tafel in
            for i in 0..<(b * h) {
                let o = i * 4, a = UInt32(p[o + 3])
                if a == 0 { continue }
                let t = tafel[Int(min(255, UInt32(p[o]) * 255 / a))]
                p[o] = UInt8(t.0 * a / 255); p[o + 1] = UInt8(t.1 * a / 255); p[o + 2] = UInt8(t.2 * a / 255)
            }
        }
        guard let fertig = k.makeImage() else { return nil }
        ablage.setObject(fertig, forKey: "\(name)-\(welt.rawValue)" as NSString)
        return fertig
    }
}

/// Nahaufnahme der aktiven Muskeln, mit ganz leichtem Pulsieren
struct Muskelbild: View {
    let bild: String?
    var pulsieren = true
    @Environment(\.farben) private var f
    @Environment(\.accessibilityReduceMotion) private var ruhe
    @State private var ebenen: (CGImage, CGImage)?
    @State private var hell = false

    var body: some View {
        ZStack {
            if let bild {
                if let e = ebenen ?? schonDa(bild) {
                    Image(decorative: e.0, scale: 2).resizable().scaledToFit()
                    Image(decorative: e.1, scale: 2).resizable().scaledToFit()
                        .opacity(pulsieren && !ruhe ? (hell ? 1 : 0.9) : 1)
                        .animation(ruhe || !pulsieren ? nil : .easeInOut(duration: 1.8).repeatForever(autoreverses: true), value: hell)
                } else { Color.clear }
            } else {
                Hantel().stroke(f.ruhig, style: StrokeStyle(lineWidth: 5, lineCap: .round)).aspectRatio(1.6, contentMode: .fit).padding(26)
            }
        }
        .task(id: "\(bild ?? "")-\(f.welt.rawValue)") {
            guard let bild else { return }
            let welt = f.welt
            let e = await Task.detached(priority: .userInitiated) { () -> (CGImage, CGImage)? in
                guard let k = Muskelfaerber.bild("koerper_" + bild, welt), let m = Muskelfaerber.bild("muskel_" + bild, welt) else { return nil }
                return (k, m)
            }.value
            if !Task.isCancelled { ebenen = e; hell = true }
        }
        .accessibilityHidden(true)
    }
    private func schonDa(_ b: String) -> (CGImage, CGImage)? {
        guard let k = Muskelfaerber.vorhanden("koerper_" + b, f.welt), let m = Muskelfaerber.vorhanden("muskel_" + b, f.welt) else { return nil }
        return (k, m)
    }
}

/// Zeichen für eigene Übungen ohne Muskelbild
private struct Hantel: Shape {
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: r.minX + r.width * 0.25, y: r.midY)); p.addLine(to: CGPoint(x: r.maxX - r.width * 0.25, y: r.midY))
        for (x, h) in [(0.25, 0.4), (0.12, 0.24), (0.75, 0.4), (0.88, 0.24)] {
            p.move(to: CGPoint(x: r.minX + r.width * x, y: r.midY - r.height * h)); p.addLine(to: CGPoint(x: r.minX + r.width * x, y: r.midY + r.height * h))
        }
        return p
    }
}

/// Die leuchtende Person. Sie schwebt langsam auf und ab.
struct Figur: View {
    let pose: Int
    @Environment(\.accessibilityReduceMotion) private var ruhe
    @State private var oben = false
    var body: some View {
        Image(["figur_aufstieg", "figur_surfen", "figur_schritt"][((pose % 3) + 3) % 3]).resizable().scaledToFit()
            .offset(y: ruhe ? 0 : oben ? -4 : 5)
            .animation(ruhe ? nil : .easeInOut(duration: 4.5).repeatForever(autoreverses: true), value: oben)
            .onAppear { oben = true }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}
