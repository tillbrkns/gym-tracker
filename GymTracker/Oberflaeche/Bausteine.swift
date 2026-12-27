import SwiftUI

struct Hintergrund: View {
    @Environment(\.farben) private var f
    var body: some View {
        GeometryReader { g in
            ZStack {
                LinearGradient(stops: [.init(color: f.w.oben.farbe, location: 0), .init(color: f.w.mitte.farbe, location: 0.48), .init(color: f.w.unten.farbe, location: 1)], startPoint: .top, endPoint: .bottom)
                RadialGradient(colors: [f.w.aura.farbe, f.w.aura.mit(0).farbe], center: .center, startRadius: 0, endRadius: 330)
                    .frame(width: 660, height: 660).scaleEffect(x: 0.82)
                    .position(x: g.size.width / 2, y: g.size.height * 0.46)
            }
            .clipped()
        }
        .ignoresSafeArea()
    }
}

/// Eine Seite: Hintergrund, Rand und wahlweise Scrollen
struct Rahmen<Inhalt: View>: View {
    var scrollen = true
    var leiste: Bereich?
    @ViewBuilder var inhalt: Inhalt

    var body: some View {
        VStack(spacing: 0) {
            if scrollen {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) { inhalt }
                        .padding(.horizontal, 22).padding(.top, 8).padding(.bottom, 24)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .scrollIndicators(.hidden)
                .scrollDismissesKeyboard(.interactively)
                /// Über der Leiste läuft der Inhalt weich aus.
                .mask {
                    VStack(spacing: 0) {
                        Color.black
                        if leiste != nil { LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom).frame(height: 22) }
                    }
                    /// Ohne Leiste läuft der Inhalt bis zum Bildschirmrand.
                    .ignoresSafeArea(edges: leiste == nil ? .vertical : .top)
                }
            } else {
                VStack(alignment: .leading, spacing: 14) { inhalt }
                    .padding(.horizontal, 22).padding(.top, 8).padding(.bottom, 10)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
            if let leiste { Bereichsleiste(aktiv: leiste) }
        }
        .background(Hintergrund())
    }
}

struct Bereichsleiste: View {
    let aktiv: Bereich
    @EnvironmentObject private var s: Speicher
    @Environment(\.farben) private var f
    private let bilder: [Bereich: Symbol] = [.training: .haus, .verlauf: .kurve, .koerper: .herz, .erfolge: .pokal]
    var body: some View {
        HStack(spacing: 0) {
            ForEach(Bereich.allCases, id: \.self) { b in
                Button { s.bereich = b } label: {
                    VStack(spacing: 3) { Zeichen(bilder[b]!, 22); Text(b.rawValue).font(.app(13)).lineLimit(1) }
                        .foregroundStyle(b == aktiv ? f.schrift : f.ruhig)
                        .frame(maxWidth: .infinity, minHeight: 54)
                        .background(b == aktiv ? f.hervor : .clear, in: RoundedRectangle(cornerRadius: 20))
                        .contentShape(Rectangle())
                }
                .accessibilityAddTraits(b == aktiv ? .isSelected : [])
            }
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16).padding(.bottom, 4)
    }
}

// MARK: Zeichen

/// Die Linienzeichen aus dem Entwurf, auf ein Feld von 24 × 24 gezeichnet
enum Symbol {
    case haus, kurve, herz, pokal, zurueck, weiter, regler, plus, minus, haken, kreuz, ort

    func pfad() -> Path {
        var p = Path()
        func l(_ q: [(Double, Double)], zu: Bool = false) { p.addLines(q.map { CGPoint(x: $0.0, y: $0.1) }); if zu { p.closeSubpath() } }
        func k(_ x: Double, _ y: Double, _ r: Double) { p.addEllipse(in: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)) }
        switch self {
        case .haus: l([(4, 10.5), (12, 4), (20, 10.5), (20, 20), (4, 20)], zu: true)
        case .kurve: l([(4, 18), (9, 12), (13, 15), (20, 6)])
        case .herz:
            p.move(to: CGPoint(x: 12, y: 20))
            p.addCurve(to: CGPoint(x: 3, y: 8.5), control1: CGPoint(x: 5, y: 15), control2: CGPoint(x: 3, y: 11.5))
            p.addCurve(to: CGPoint(x: 12, y: 7), control1: CGPoint(x: 3, y: 4), control2: CGPoint(x: 9.5, y: 2.8))
            p.addCurve(to: CGPoint(x: 21, y: 8.5), control1: CGPoint(x: 14.5, y: 2.8), control2: CGPoint(x: 21, y: 4))
            p.addCurve(to: CGPoint(x: 12, y: 20), control1: CGPoint(x: 21, y: 11.5), control2: CGPoint(x: 19, y: 15))
            p.closeSubpath()
        case .pokal:
            p.move(to: CGPoint(x: 8, y: 4)); p.addLine(to: CGPoint(x: 16, y: 4)); p.addLine(to: CGPoint(x: 16, y: 9))
            p.addArc(center: CGPoint(x: 12, y: 9), radius: 4, startAngle: .degrees(0), endAngle: .degrees(180), clockwise: false)
            p.closeSubpath()
            for m in [1.0, -1.0] {
                p.move(to: CGPoint(x: 12 - 4 * m, y: 5)); p.addLine(to: CGPoint(x: 12 - 8 * m, y: 5))
                p.addCurve(to: CGPoint(x: 12 - 4 * m, y: 10), control1: CGPoint(x: 12 - 8 * m, y: 9), control2: CGPoint(x: 12 - 6 * m, y: 10))
            }
            l([(12, 13), (12, 20)]); l([(8, 20), (16, 20)])
        case .zurueck: l([(15, 5), (8, 12), (15, 19)])
        case .weiter: l([(9, 5), (16, 12), (9, 19)])
        case .regler:
            l([(4, 7), (13, 7)]); l([(17, 7), (20, 7)]); l([(4, 17), (7, 17)]); l([(11, 17), (20, 17)]); k(15, 7, 2); k(9, 17, 2)
        case .plus: l([(12, 5), (12, 19)]); l([(5, 12), (19, 12)])
        case .minus: l([(5, 12), (19, 12)])
        case .haken: l([(5, 13), (10, 18), (19, 7)])
        case .kreuz: l([(6, 6), (18, 18)]); l([(18, 6), (6, 18)])
        case .ort:
            p.move(to: CGPoint(x: 12, y: 21))
            p.addCurve(to: CGPoint(x: 19, y: 9), control1: CGPoint(x: 17, y: 15), control2: CGPoint(x: 19, y: 12.5))
            p.addArc(center: CGPoint(x: 12, y: 9), radius: 7, startAngle: .degrees(0), endAngle: .degrees(180), clockwise: true)
            p.addCurve(to: CGPoint(x: 12, y: 21), control1: CGPoint(x: 5, y: 12.5), control2: CGPoint(x: 7, y: 15))
            p.closeSubpath(); k(12, 9, 2.5)
        }
        return p
    }
}

struct Zeichen: View {
    let s: Symbol, g: CGFloat
    init(_ s: Symbol, _ g: CGFloat = 24) { self.s = s; self.g = g }
    var body: some View {
        s.pfad().applying(CGAffineTransform(scaleX: g / 24, y: g / 24))
            .stroke(style: StrokeStyle(lineWidth: 1.8 * g / 24, lineCap: .round, lineJoin: .round))
            .frame(width: g, height: g)
            .accessibilityHidden(true)
    }
}

// MARK: Text

struct Titel: View {
    let t: String
    var g: CGFloat = 36
    init(_ t: String, _ g: CGFloat = 36) { self.t = t; self.g = g }
    var body: some View {
        Text(t).font(.app(g, .fett, zu: .largeTitle)).tracking(-g * 0.035).lineLimit(2).minimumScaleFactor(0.7).accessibilityAddTraits(.isHeader)
    }
}
struct Abschnitt: View {
    let t: String
    init(_ t: String) { self.t = t }
    var body: some View { Text(t).font(.app(18, .fett, zu: .headline)).tracking(-0.36).padding(.top, 4).accessibilityAddTraits(.isHeader) }
}
struct Ruhig: View {
    let t: String, g: CGFloat
    @Environment(\.farben) private var f
    init(_ t: String, _ g: CGFloat = 15) { self.t = t; self.g = g }
    var body: some View { Text(t).font(.app(g)).foregroundStyle(f.ruhig) }
}
struct Kennzahl: View {
    let n: String, t: String
    var g: CGFloat = 26
    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(n).font(.app(g, .fett)).tracking(-0.7).lineLimit(1).minimumScaleFactor(0.6)
            Ruhig(t, 14).lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

// MARK: Knöpfe und Flächen

struct Tippen: ButtonStyle {
    func makeBody(configuration c: Configuration) -> some View { c.label.opacity(c.isPressed ? 0.6 : 1).contentShape(Rectangle()) }
}

struct Hauptknopf: View {
    let t: String
    let tun: () -> Void
    @Environment(\.farben) private var f
    init(_ t: String, tun: @escaping () -> Void) { self.t = t; self.tun = tun }
    var body: some View {
        Button(action: tun) {
            Text(t).font(.app(18, .fett)).lineLimit(1).minimumScaleFactor(0.7).foregroundStyle(f.knopfschrift)
                .padding(.horizontal, 12).frame(maxWidth: .infinity, minHeight: 56).background(f.knopf, in: Capsule())
        }
        .buttonStyle(Tippen())
    }
}
struct Nebenknopf: View {
    let t: String
    let tun: () -> Void
    @Environment(\.farben) private var f
    init(_ t: String, tun: @escaping () -> Void) { self.t = t; self.tun = tun }
    var body: some View {
        Button(action: tun) {
            Text(t).font(.app(17, .fett)).lineLimit(1).minimumScaleFactor(0.7)
                .padding(.horizontal, 12).frame(maxWidth: .infinity, minHeight: 54).overlay(Capsule().strokeBorder(f.umriss, lineWidth: 1))
        }
        .buttonStyle(Tippen())
    }
}
struct Textknopf: View {
    let t: String
    let tun: () -> Void
    @Environment(\.farben) private var f
    init(_ t: String, tun: @escaping () -> Void) { self.t = t; self.tun = tun }
    var body: some View {
        Button(action: tun) { Text(t).font(.app(16)).foregroundStyle(f.ruhig).frame(minHeight: 44) }.buttonStyle(Tippen())
    }
}
struct Rundknopf: View {
    let s: Symbol, name: String
    var g: CGFloat = 22
    let tun: () -> Void
    init(_ s: Symbol, _ name: String, _ g: CGFloat = 22, tun: @escaping () -> Void) { self.s = s; self.name = name; self.g = g; self.tun = tun }
    var body: some View {
        Button(action: tun) { Zeichen(s, g).frame(width: 44, height: 44) }.buttonStyle(Tippen()).accessibilityLabel(name)
    }
}

struct Zurueckzeile<Rechts: View>: View {
    let t: String
    @ViewBuilder var rechts: Rechts
    @EnvironmentObject private var s: Speicher
    var body: some View {
        HStack(spacing: 8) {
            Button { if !s.pfad.isEmpty { s.pfad.removeLast() } } label: {
                HStack(spacing: 4) { Zeichen(.zurueck); Text(t).font(.app(16)).lineLimit(1) }.frame(minHeight: 44)
            }
            .buttonStyle(Tippen()).accessibilityLabel(t == "Zurück" ? t : "Zurück zu \(t)")
            Spacer(minLength: 0)
            rechts
        }
        .padding(.leading, -8)
    }
}
extension Zurueckzeile where Rechts == EmptyView { init(_ t: String) { self.init(t: t) { EmptyView() } } }

private struct Glas: ViewModifier {
    @Environment(\.farben) private var f
    let r: CGFloat, hervor: Bool
    func body(content: Content) -> some View {
        let form = RoundedRectangle(cornerRadius: r, style: .continuous)
        content
            .background { if hervor { form.fill(f.hervor) } else { form.fill(f.karte) } }
            .overlay { form.strokeBorder(LinearGradient(colors: [.white.opacity(0.5), .white.opacity(0.05), .clear], startPoint: .topLeading, endPoint: .center), lineWidth: 3).blur(radius: 3).clipShape(form).allowsHitTesting(false) }
            .overlay { form.strokeBorder(hervor ? f.linie : f.rand, lineWidth: 1).allowsHitTesting(false) }
            .background { form.fill(f.schatten.opacity(0.35)).blur(radius: 11).offset(y: 10).padding(.horizontal, 10)
                .mask { Rectangle().padding(-40).overlay { form.blendMode(.destinationOut) }.compositingGroup() } }
    }
}
extension View {
    func glas(_ r: CGFloat = 22, hervor: Bool = false) -> some View { modifier(Glas(r: r, hervor: hervor)) }
}

struct Karte<Inhalt: View>: View {
    var innen = EdgeInsets(top: 14, leading: 16, bottom: 14, trailing: 16)
    @ViewBuilder var inhalt: Inhalt
    var body: some View { VStack(alignment: .leading, spacing: 8) { inhalt }.padding(innen).frame(maxWidth: .infinity, alignment: .leading).glas() }
}

/// Umschalter mit weißem aktivem Feld
struct Umschalter<W: Hashable>: View {
    let werte: [(W, String)]
    let aktiv: W
    let waehlen: (W) -> Void
    @Environment(\.farben) private var f
    var body: some View {
        HStack(spacing: 0) {
            ForEach(werte, id: \.0) { w, n in
                Button { waehlen(w) } label: {
                    Text(n).font(.app(16, .mittel)).lineLimit(1).minimumScaleFactor(0.75).padding(.horizontal, 6)
                        .foregroundStyle(w == aktiv ? f.knopfschrift : f.schrift)
                        .frame(maxWidth: .infinity, minHeight: 44).background(w == aktiv ? f.knopf : .clear, in: Capsule())
                }
                .buttonStyle(Tippen()).accessibilityAddTraits(w == aktiv ? .isSelected : [])
            }
        }
        .padding(4).background(f.glas, in: Capsule())
    }
}

/// Zeile mit Trennlinie oben
struct Zeile<Rechts: View>: View {
    let t: String
    var unter: String?
    var hoehe: CGFloat = 51
    @ViewBuilder var rechts: Rechts
    @Environment(\.farben) private var f
    var body: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 1) {
                Text(t).font(.app(17))
                if let unter { Ruhig(unter, 14) }
            }
            Spacer(minLength: 8)
            rechts
        }
        .padding(.vertical, unter == nil ? 0 : 6)
        .frame(minHeight: hoehe)
        .overlay(alignment: .top) { Rectangle().fill(f.trenner).frame(height: 1) }
    }
}
struct Wertzeile: View {
    let t: String, v: String
    var hoehe: CGFloat = 42
    @Environment(\.farben) private var f
    var body: some View {
        HStack(spacing: 8) { Text(t).lineLimit(1).minimumScaleFactor(0.8); Spacer(minLength: 8); Text(v).font(.app(16, .halbfett)).lineLimit(1) }
            .font(.app(16)).frame(minHeight: hoehe)
            .overlay(alignment: .top) { Rectangle().fill(f.trenner).frame(height: 1) }
            .accessibilityElement(children: .combine)
    }
}

/// Minus, Wert, Plus
struct Stufen: View {
    let name: String, wert: String
    let weniger: () -> Void, mehr: () -> Void
    var body: some View {
        HStack(spacing: 0) {
            Rundknopf(.minus, name + " weniger", 20, tun: weniger)
            Text(wert).font(.app(17, .fett)).monospacedDigit().frame(minWidth: 46).lineLimit(1)
            Rundknopf(.plus, name + " mehr", 20, tun: mehr)
        }
        .padding(.trailing, -12)
    }
}

struct Schalter: View {
    let t: String
    var unter: String?
    let an: Bool
    let setzen: (Bool) -> Void
    @Environment(\.farben) private var f
    var body: some View {
        Zeile(t: t, unter: unter, hoehe: 58) {
            Button { setzen(!an) } label: {
                Capsule().fill(an ? f.knopf : f.feld).frame(width: 56, height: 32)
                    .overlay(alignment: an ? .trailing : .leading) { Circle().fill(an ? f.knopfschrift : .white).frame(width: 26, height: 26).padding(3) }
                    .frame(height: 44).animation(.snappy(duration: 0.2), value: an)
            }
            .buttonStyle(Tippen())
            .accessibilityLabel(t).accessibilityValue(an ? "ein" : "aus").accessibilityAddTraits(.isToggle)
        }
    }
}

/// Fenster in der Mitte auf abgedunkeltem Grund
struct Fenster<Inhalt: View>: View {
    @ViewBuilder var inhalt: Inhalt
    @Environment(\.farben) private var f
    var body: some View {
        ZStack {
            f.schleier.ignoresSafeArea().contentShape(Rectangle())
            VStack(spacing: 18) { inhalt }
                .padding(.horizontal, 20).padding(.top, 28).padding(.bottom, 20).frame(maxWidth: 420)
                .background(f.fenster, in: RoundedRectangle(cornerRadius: 34, style: .continuous))
                .overlay { RoundedRectangle(cornerRadius: 34, style: .continuous).strokeBorder(f.rand, lineWidth: 1) }
                .shadow(color: .black.opacity(0.4), radius: 30, y: 20)
                .padding(.horizontal, 16)
        }
        .accessibilityAddTraits(.isModal)
        .transition(.opacity)
    }
}
struct Fenstertitel: View {
    let t: String
    init(_ t: String) { self.t = t }
    var body: some View { Text(t).font(.app(27, .fett, zu: .title)).tracking(-0.8).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader) }
}

// MARK: Kurven

struct Linie: Shape {
    let werte: [Double]
    var rand: CGFloat = 5
    static func punkte(_ w: [Double], _ r: CGRect, _ rand: CGFloat) -> [CGPoint] {
        guard let lo = w.min(), let hi = w.max() else { return [] }
        return w.enumerated().map { i, y in
            CGPoint(x: w.count < 2 ? r.midX : r.minX + rand + (r.width - 2 * rand) * CGFloat(i) / CGFloat(w.count - 1),
                    y: hi - lo < 1e-9 ? r.midY : r.maxY - rand - (r.height - 2 * rand) * CGFloat((y - lo) / (hi - lo)))
        }
    }
    func path(in r: CGRect) -> Path { var p = Path(); p.addLines(Self.punkte(werte, r, rand)); return p }
}
struct Minikurve: View {
    let werte: [Double]
    var allePunkte = false
    @Environment(\.farben) private var f
    var body: some View {
        GeometryReader { g in
            let r = CGRect(origin: .zero, size: g.size), p = Linie.punkte(werte, r, 5)
            Linie(werte: werte).stroke(f.linie, style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))
            ForEach(Array((allePunkte ? p : Array(p.suffix(1))).enumerated()), id: \.offset) { _, q in Circle().fill(f.linie).frame(width: 8, height: 8).position(q) }
        }
        .accessibilityHidden(true)
    }
}

struct Pulskurve: View {
    let p: Pulsverlauf, von: Date, bis: Date
    var achsen = false
    @Environment(\.farben) private var f
    var body: some View {
        VStack(spacing: 6) {
            GeometryReader { g in
                let b = g.size.width - (achsen ? 32 : 0), h = g.size.height
                let lo = min(80, (p.werte.map(\.puls).min() ?? 80) - 5), hi = max(170, (p.hoechster?.puls ?? 170) + 5), dauer = max(1, bis.timeIntervalSince(von))
                let ort: (Pulswert) -> CGPoint = { w in CGPoint(x: b * min(1, max(0, w.zeit.timeIntervalSince(von) / dauer)), y: h - (w.puls - lo) / (hi - lo) * h) }
                if achsen {
                    ForEach([100.0, 130, 160], id: \.self) { v in
                        let y = h - (v - lo) / (hi - lo) * h
                        Path { $0.move(to: CGPoint(x: 0, y: y)); $0.addLine(to: CGPoint(x: b, y: y)) }.stroke(f.trenner, lineWidth: 1)
                        Ruhig("\(Int(v))", 13).position(x: g.size.width - 12, y: y)
                    }
                }
                Path { $0.addLines(p.werte.map(ort)) }.stroke(f.linie, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                ForEach(achsen ? p.spitzen() : Array(p.spitzen(1)), id: \.self) { w in Circle().fill(f.schrift).frame(width: 9, height: 9).position(ort(w)) }
            }
            if achsen {
                HStack { Ruhig(Format.uhr(von), 13); Spacer(); Ruhig(Format.uhr(von.addingTimeInterval(bis.timeIntervalSince(von) / 2)), 13); Spacer(); Ruhig(Format.uhr(bis), 13) }.padding(.trailing, 32)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Pulsverlauf, im Schnitt \(p.schnitt), höchstens \(Int(p.hoechster?.puls ?? 0))")
    }
}

/// Zeilen, die umbrechen
struct Raster<Inhalt: View>: View {
    var spalten = 2
    var abstand: CGFloat = 10
    @ViewBuilder var inhalt: Inhalt
    var body: some View { LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: abstand), count: spalten), spacing: abstand) { inhalt } }
}
