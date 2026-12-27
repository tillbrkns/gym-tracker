import SwiftUI

/// Farbwert mit Mischung, damit der Regler „Farbintensität“ alle Töne gemeinsam steuert.
struct Ton {
    var r, g, b, a: Double
    init(_ r: Double, _ g: Double, _ b: Double, _ a: Double = 1) { self.r = r; self.g = g; self.b = b; self.a = a }
    init(_ hex: Int) { self.init(Double(hex >> 16 & 255), Double(hex >> 8 & 255), Double(hex & 255)) }
    func mit(_ a: Double) -> Ton { Ton(r, g, b, a) }
    static func weiss(_ a: Double) -> Ton { Ton(255, 255, 255, a) }
    func zu(_ z: Ton, _ t: Double) -> Ton { Ton(r + (z.r - r) * t, g + (z.g - g) * t, b + (z.b - b) * t, a + (z.a - a) * t) }
    var farbe: Color { Color(.sRGB, red: r / 255, green: g / 255, blue: b / 255, opacity: a) }
}

/// Rohwerte einer Farbwelt, einmal kräftig (100 %) und einmal sanft (40 %)
struct Farbwerte {
    var aura, oben, mitte, unten, glas, schatten, ober, unter: Ton
    var warm = false
    var fensterOben: Ton, fensterUnten: Ton

    func zu(_ z: Farbwerte, _ t: Double) -> Farbwerte {
        Farbwerte(aura: aura.zu(z.aura, t), oben: oben.zu(z.oben, t), mitte: mitte.zu(z.mitte, t), unten: unten.zu(z.unten, t), glas: glas.zu(z.glas, t),
                  schatten: schatten.zu(z.schatten, t), ober: ober.zu(z.ober, t), unter: unter.zu(z.unter, t), warm: warm,
                  fensterOben: fensterOben.zu(z.fensterOben, t), fensterUnten: fensterUnten.zu(z.fensterUnten, t))
    }
}

/// Die vier Farben von Till
enum Farbwelt: Int, CaseIterable, Identifiable {
    case atlantik, burgunder, schwarzweiss, orangegelb
    var id: Int { rawValue }
    var name: String { ["Atlantik", "Burgunder", "Schwarz-Weiß", "Orange-Gelb"][rawValue] }
    var punkt: Color { werte.kraeftig.mitte.farbe }
    var regelbar: Bool { self != .schwarzweiss }

    private static func tief(_ aura: Ton, _ a: Int, _ b: Int, _ c: Int, _ glas: Ton, _ sch: Ton, _ o: Ton, _ u: Ton) -> Farbwerte {
        Farbwerte(aura: aura, oben: Ton(a), mitte: Ton(b), unten: Ton(c), glas: glas, schatten: sch, ober: o, unter: u, fensterOben: Ton(a), fensterUnten: Ton(b))
    }
    private static func warm(_ aura: Ton, _ a: Int, _ b: Int, _ c: Int, _ sch: Ton, _ o: Ton, _ u: Ton, _ fo: Int, _ fu: Int) -> Farbwerte {
        Farbwerte(aura: aura, oben: Ton(a), mitte: Ton(b), unten: Ton(c), glas: .weiss(1), schatten: sch, ober: o, unter: u, warm: true, fensterOben: Ton(fo), fensterUnten: Ton(fu))
    }

    var werte: (kraeftig: Farbwerte, sanft: Farbwerte, schrift: Ton, ruhig: Ton, knopfschrift: Ton, sanftSchrift: Ton, sanftRuhig: Ton, sanftKnopfschrift: Ton) {
        let w = Ton.weiss(1), r = Ton(0xf3f8f4)
        switch self {
        case .atlantik:
            return (Self.tief(Ton(0, 44, 96, 0.5), 0x2f6fab, 0x154a80, 0x2c6a9f, Ton(4, 38, 78), Ton(0, 38, 82), Ton(12, 72, 122), Ton(32, 100, 154)),
                    Self.tief(Ton(23, 41, 61, 0.5), 0x506981, 0x30465b, 0x4c647a, Ton(22, 35, 51), Ton(20, 35, 53), Ton(42, 66, 86), Ton(66, 94, 115)), w, r, Ton(0x0b3a68), w, r, Ton(0x233648))
        case .burgunder:
            return (Self.tief(Ton(120, 0, 30, 0.5), 0xa63c4b, 0x8a2436, 0x9c404c, Ton(84, 6, 24), Ton(56, 0, 16), Ton(112, 14, 36), Ton(140, 34, 52)),
                    Self.tief(Ton(65, 17, 29, 0.5), 0x754a50, 0x5b3239, 0x714c51, Ton(48, 17, 24), Ton(30, 8, 14), Ton(67, 27, 36), Ton(91, 48, 56)), w, r, Ton(0x5a0c1e), w, r, Ton(0x36171e))
        case .schwarzweiss:
            let s = Self.tief(Ton(0, 0, 0, 0.6), 0x3b3b3c, 0x111112, 0x2c2c2d, Ton(0, 0, 0), Ton(0, 0, 0), Ton(16, 16, 17), Ton(62, 62, 64))
            return (s, s, w, r, Ton(0x111112), w, r, Ton(0x111112))
        case .orangegelb:
            return (Self.warm(Ton(232, 92, 0, 0.55), 0xf9a63a, 0xf08422, 0xffd24a, Ton(150, 62, 0), Ton(255, 160, 60), Ton(255, 222, 110), 0xffc765, 0xffb04a),
                    Self.warm(Ton(186, 122, 79, 0.55), 0xecc694, 0xd4a376, 0xfff1b3, Ton(122, 81, 53), Ton(237, 193, 147), Ton(255, 255, 203), 0xffe8bb, 0xf5d1a2),
                    Ton(0x331500), Ton(0x402000), Ton(0x331500), Ton(0x291c12), Ton(0x372819), Ton(0x291c12))
        }
    }

    /// Verläufe der Muskelbilder: Körper (dunkel, hell) und aktive Muskeln (dunkel, voll, hell)
    var muskel: (koerper: [Ton], aktiv: [Ton]) {
        switch self {
        case .atlantik: return ([Ton(20, 64, 112), Ton(122, 162, 202)], [Ton(88, 134, 180), Ton(172, 202, 230), Ton(222, 236, 249)])
        case .burgunder: return ([Ton(98, 28, 42), Ton(198, 124, 132)], [Ton(176, 100, 110), Ton(232, 186, 188), Ton(250, 226, 225)])
        case .schwarzweiss: return ([Ton(26, 26, 28), Ton(108, 108, 112)], [Ton(88, 88, 92), Ton(166, 166, 170), Ton(218, 218, 221)])
        case .orangegelb: return ([Ton(190, 96, 18), Ton(247, 184, 96)], [Ton(226, 140, 58), Ton(252, 214, 154), Ton(255, 241, 212)])
        }
    }
}

/// Fertige Farben für die Oberfläche
struct Farben {
    let welt: Farbwelt
    let w: Farbwerte
    let schrift, ruhig, linie, knopf, knopfschrift, glas, rand, trenner, umriss, hervor, feld, schleier, schatten: Color
    let karte, fenster, ober, unter: LinearGradient

    init(_ nummer: Int, intensitaet: Double = 100) {
        welt = Farbwelt(rawValue: nummer) ?? .atlantik
        let e = welt.werte, t = 1 - (min(100, max(40, intensitaet)) - 40) / 60
        let w = e.kraeftig.zu(e.sanft, t), tx = e.schrift.zu(e.sanftSchrift, t)
        self.w = w
        schrift = tx.farbe; linie = tx.farbe
        ruhig = e.ruhig.zu(e.sanftRuhig, t).farbe
        knopf = Ton.weiss(w.warm ? 0.86 : 0.92).farbe
        knopfschrift = e.knopfschrift.zu(e.sanftKnopfschrift, t).farbe
        glas = w.glas.mit(w.warm ? 0.36 : 0.34).farbe
        rand = Ton.weiss(w.warm ? 0.62 : 0.42).farbe
        trenner = w.warm ? tx.mit(0.2).farbe : Ton.weiss(0.22).farbe
        umriss = w.warm ? tx.mit(0.45).farbe : Ton.weiss(0.5).farbe
        hervor = w.warm ? Ton.weiss(0.55).farbe : w.glas.mit(0.5).farbe
        feld = Ton.weiss(w.warm ? 0.62 : 0.26).farbe
        schleier = w.warm ? Ton(110, 44, 0, 0.55).farbe : w.schatten.mit(0.62).farbe
        schatten = w.schatten.farbe
        func verlauf(_ s: [(Ton, Double)], _ von: UnitPoint = UnitPoint(x: 0.33, y: 0), _ bis: UnitPoint = UnitPoint(x: 0.67, y: 1)) -> LinearGradient {
            LinearGradient(stops: s.map { Gradient.Stop(color: $0.0.farbe, location: $0.1) }, startPoint: von, endPoint: bis)
        }
        karte = w.warm ? verlauf([(.weiss(0.4), 0), (.weiss(0.2), 0.6), (.weiss(0.32), 1)]) : verlauf([(.weiss(0.16), 0), (.weiss(0.04), 0.6), (.weiss(0.1), 1)])
        fenster = verlauf([(w.fensterOben, 0), (w.fensterUnten, 0.75)])
        ober = w.warm ? verlauf([(w.ober.mit(0.26), 0), (w.ober.mit(0.06), 0.6), (w.ober.mit(0.18), 1)]) : verlauf([(w.ober.mit(0.5), 0), (w.ober.mit(0.42), 1)])
        unter = verlauf([(w.unter.mit(0.62), 0), (w.unter.mit(w.warm ? 0.4 : 0.5), 1)])
    }
}

private struct FarbenKey: EnvironmentKey { static let defaultValue = Farben(0) }
extension EnvironmentValues {
    var farben: Farben { get { self[FarbenKey.self] } set { self[FarbenKey.self] = newValue } }
}

extension Font {
    enum Staerke: String { case normal = "Regular", mittel = "Medium", halbfett = "SemiBold", fett = "Bold" }
    /// Familjen Grotesk, wächst mit der Schriftgröße des iPhones
    static func app(_ groesse: CGFloat, _ s: Staerke = .normal, zu stil: Font.TextStyle = .body) -> Font {
        .custom("FamiljenGrotesk-" + s.rawValue, size: groesse, relativeTo: stil)
    }
}
