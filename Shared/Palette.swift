import SwiftUI

/// A color that can be mixed, so the "Color intensity" slider can drive all tones together.
struct Tone {
    var r, g, b, a: Double
    init(_ r: Double, _ g: Double, _ b: Double, _ a: Double = 1) { self.r = r; self.g = g; self.b = b; self.a = a }
    init(_ hex: Int) { self.init(Double(hex >> 16 & 255), Double(hex >> 8 & 255), Double(hex & 255)) }
    func withAlpha(_ a: Double) -> Tone { Tone(r, g, b, a) }
    static func white(_ a: Double) -> Tone { Tone(255, 255, 255, a) }
    func mixed(_ z: Tone, _ t: Double) -> Tone { Tone(r + (z.r - r) * t, g + (z.g - g) * t, b + (z.b - b) * t, a + (z.a - a) * t) }
    var color: Color { Color(.sRGB, red: r / 255, green: g / 255, blue: b / 255, opacity: a) }
}

/// Raw values of a color theme, once vivid (100 %) and once soft (40 %)
struct ThemeColors {
    var aura, top, middle, bottom, glass, shadow, upperTint, lowerTint: Tone
    var warm = false
    var dialogTop: Tone, dialogBottom: Tone

    func mixed(_ z: ThemeColors, _ t: Double) -> ThemeColors {
        ThemeColors(aura: aura.mixed(z.aura, t), top: top.mixed(z.top, t), middle: middle.mixed(z.middle, t), bottom: bottom.mixed(z.bottom, t), glass: glass.mixed(z.glass, t),
                  shadow: shadow.mixed(z.shadow, t), upperTint: upperTint.mixed(z.upperTint, t), lowerTint: lowerTint.mixed(z.lowerTint, t), warm: warm,
                  dialogTop: dialogTop.mixed(z.dialogTop, t), dialogBottom: dialogBottom.mixed(z.dialogBottom, t))
    }
}

/// The four color themes
enum ColorTheme: Int, CaseIterable, Identifiable {
    case atlantic, burgundy, monochrome, orangeYellow
    var id: Int { rawValue }
    var name: String { ["Atlantic", "Burgundy", "Black & white", "Orange & yellow"][rawValue] }
    var swatch: Color { values.vivid.middle.color }
    var isAdjustable: Bool { self != .monochrome }

    private static func deep(_ aura: Tone, _ a: Int, _ b: Int, _ c: Int, _ glass: Tone, _ shade: Tone, _ o: Tone, _ u: Tone) -> ThemeColors {
        ThemeColors(aura: aura, top: Tone(a), middle: Tone(b), bottom: Tone(c), glass: glass, shadow: shade, upperTint: o, lowerTint: u, dialogTop: Tone(a), dialogBottom: Tone(b))
    }
    private static func warm(_ aura: Tone, _ a: Int, _ b: Int, _ c: Int, _ shade: Tone, _ o: Tone, _ u: Tone, _ fo: Int, _ fu: Int) -> ThemeColors {
        ThemeColors(aura: aura, top: Tone(a), middle: Tone(b), bottom: Tone(c), glass: .white(1), shadow: shade, upperTint: o, lowerTint: u, warm: true, dialogTop: Tone(fo), dialogBottom: Tone(fu))
    }

    var values: (vivid: ThemeColors, soft: ThemeColors, text: Tone, muted: Tone, buttonText: Tone, softText: Tone, softMuted: Tone, softButtonText: Tone) {
        let w = Tone.white(1), r = Tone(0xf3f8f4)
        switch self {
        case .atlantic:
            return (Self.deep(Tone(0, 44, 96, 0.5), 0x2f6fab, 0x154a80, 0x2c6a9f, Tone(4, 38, 78), Tone(0, 38, 82), Tone(12, 72, 122), Tone(32, 100, 154)),
                    Self.deep(Tone(23, 41, 61, 0.5), 0x506981, 0x30465b, 0x4c647a, Tone(22, 35, 51), Tone(20, 35, 53), Tone(42, 66, 86), Tone(66, 94, 115)), w, r, Tone(0x0b3a68), w, r, Tone(0x233648))
        case .burgundy:
            return (Self.deep(Tone(120, 0, 30, 0.5), 0xa63c4b, 0x8a2436, 0x9c404c, Tone(84, 6, 24), Tone(56, 0, 16), Tone(112, 14, 36), Tone(140, 34, 52)),
                    Self.deep(Tone(65, 17, 29, 0.5), 0x754a50, 0x5b3239, 0x714c51, Tone(48, 17, 24), Tone(30, 8, 14), Tone(67, 27, 36), Tone(91, 48, 56)), w, r, Tone(0x5a0c1e), w, r, Tone(0x36171e))
        case .monochrome:
            let s = Self.deep(Tone(0, 0, 0, 0.6), 0x3b3b3c, 0x111112, 0x2c2c2d, Tone(0, 0, 0), Tone(0, 0, 0), Tone(16, 16, 17), Tone(62, 62, 64))
            return (s, s, w, r, Tone(0x111112), w, r, Tone(0x111112))
        case .orangeYellow:
            return (Self.warm(Tone(232, 92, 0, 0.55), 0xf9a63a, 0xf08422, 0xffd24a, Tone(150, 62, 0), Tone(255, 160, 60), Tone(255, 222, 110), 0xffc765, 0xffb04a),
                    Self.warm(Tone(186, 122, 79, 0.55), 0xecc694, 0xd4a376, 0xfff1b3, Tone(122, 81, 53), Tone(237, 193, 147), Tone(255, 255, 203), 0xffe8bb, 0xf5d1a2),
                    Tone(0x331500), Tone(0x402000), Tone(0x331500), Tone(0x291c12), Tone(0x372819), Tone(0x291c12))
        }
    }

    /// Gradients of the muscle images: body (dark, light) and active muscles (dark, full, light)
    var muscle: (base: [Tone], active: [Tone]) {
        switch self {
        case .atlantic: return ([Tone(20, 64, 112), Tone(122, 162, 202)], [Tone(88, 134, 180), Tone(172, 202, 230), Tone(222, 236, 249)])
        case .burgundy: return ([Tone(98, 28, 42), Tone(198, 124, 132)], [Tone(176, 100, 110), Tone(232, 186, 188), Tone(250, 226, 225)])
        case .monochrome: return ([Tone(26, 26, 28), Tone(108, 108, 112)], [Tone(88, 88, 92), Tone(166, 166, 170), Tone(218, 218, 221)])
        case .orangeYellow: return ([Tone(190, 96, 18), Tone(247, 184, 96)], [Tone(226, 140, 58), Tone(252, 214, 154), Tone(255, 241, 212)])
        }
    }
}

/// Ready-to-use colors for the interface
struct Palette {
    let theme: ColorTheme
    let w: ThemeColors
    let text, muted, line, button, buttonText, glass, edge, divider, outline, highlight, field, scrim, shadow: Color
    let card, dialog, upperTint, lowerTint: LinearGradient

    init(_ number: Int, intensity: Double = 100) {
        theme = ColorTheme(rawValue: number) ?? .atlantic
        let e = theme.values, t = 1 - (min(100, max(40, intensity)) - 40) / 60
        let w = e.vivid.mixed(e.soft, t), tx = e.text.mixed(e.softText, t)
        self.w = w
        text = tx.color; line = tx.color
        muted = e.muted.mixed(e.softMuted, t).color
        button = Tone.white(w.warm ? 0.86 : 0.92).color
        buttonText = e.buttonText.mixed(e.softButtonText, t).color
        glass = w.glass.withAlpha(w.warm ? 0.36 : 0.34).color
        edge = Tone.white(w.warm ? 0.62 : 0.42).color
        divider = w.warm ? tx.withAlpha(0.2).color : Tone.white(0.22).color
        outline = w.warm ? tx.withAlpha(0.45).color : Tone.white(0.5).color
        highlight = w.warm ? Tone.white(0.55).color : w.glass.withAlpha(0.5).color
        field = Tone.white(w.warm ? 0.62 : 0.26).color
        scrim = w.warm ? Tone(110, 44, 0, 0.55).color : w.shadow.withAlpha(0.62).color
        shadow = w.shadow.color
        func gradient(_ s: [(Tone, Double)], _ from: UnitPoint = UnitPoint(x: 0.33, y: 0), _ until: UnitPoint = UnitPoint(x: 0.67, y: 1)) -> LinearGradient {
            LinearGradient(stops: s.map { Gradient.Stop(color: $0.0.color, location: $0.1) }, startPoint: from, endPoint: until)
        }
        card = w.warm ? gradient([(.white(0.4), 0), (.white(0.2), 0.6), (.white(0.32), 1)]) : gradient([(.white(0.16), 0), (.white(0.04), 0.6), (.white(0.1), 1)])
        dialog = gradient([(w.dialogTop, 0), (w.dialogBottom, 0.75)])
        upperTint = w.warm ? gradient([(w.upperTint.withAlpha(0.26), 0), (w.upperTint.withAlpha(0.06), 0.6), (w.upperTint.withAlpha(0.18), 1)]) : gradient([(w.upperTint.withAlpha(0.5), 0), (w.upperTint.withAlpha(0.42), 1)])
        lowerTint = gradient([(w.lowerTint.withAlpha(0.62), 0), (w.lowerTint.withAlpha(w.warm ? 0.4 : 0.5), 1)])
    }
}

private struct PaletteKey: EnvironmentKey { static let defaultValue = Palette(0) }
extension EnvironmentValues {
    var palette: Palette { get { self[PaletteKey.self] } set { self[PaletteKey.self] = newValue } }
}

extension Font {
    enum AppWeight: String { case regular = "Regular", medium = "Medium", semibold = "SemiBold", bold = "Bold" }
    /// Familjen Grotesk, scales with the text size set on the iPhone
    static func app(_ size: CGFloat, _ s: AppWeight = .regular, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom("FamiljenGrotesk-" + s.rawValue, size: size, relativeTo: style)
    }
}
