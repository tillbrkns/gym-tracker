import SwiftUI

struct Erfolgeseite: View {
    @EnvironmentObject private var s: Speicher
    @Environment(\.farben) private var f
    @State private var offen = false
    @State private var grund = Auszeit.Grund.urlaub
    @State private var wochen = 1

    private var laufende: Auszeit? { s.daten.auszeiten.first { $0.von <= Date() && $0.bis >= Date() } }

    var body: some View {
        let serie = s.auswertung.serie(ziel: s.daten.einstellungen.wochenziel, auszeiten: s.daten.auszeiten)
        Rahmen(leiste: .erfolge) {
            Titel("Erfolge")
            VStack(spacing: 2) {
                HStack(spacing: 6) {
                    Text("\(serie.jetzt)").font(.app(104, .mittel)).tracking(-4)
                    Flamme(an: serie.jetzt > 0).frame(width: 76, height: 96)
                }
                Text(serie.jetzt == 1 ? "Woche am Stück" : "Wochen am Stück").font(.app(19, .mittel))
                Ruhig(laufende.map { "Auszeit bis \(Format.datum($0.bis)), deine Serie bleibt" } ?? (serie.rekord > serie.jetzt ? "Dein Rekord sind \(serie.rekord)" : "Zählt Wochen mit mindestens \(s.daten.einstellungen.wochenziel) Trainings"))
            }
            .frame(maxWidth: .infinity).accessibilityElement(children: .combine)
            Button {
                if let l = laufende { s.aendern { d in if let i = d.auszeiten.firstIndex(where: { $0.id == l.id }) { d.auszeiten[i].bis = Date() } } } else { wochen = 1; withAnimation { offen = true } }
            } label: { Text(laufende == nil ? "Auszeit eintragen" : "Auszeit beenden").font(.app(16, .halbfett)).padding(.horizontal, 20).frame(minHeight: 44).background(f.glas, in: Capsule()) }
                .buttonStyle(Tippen()).frame(maxWidth: .infinity)
            Abschnitt("Abzeichen")
            Raster(spalten: 3, abstand: 9) { ForEach(Array(s.auswertung.abzeichen(serie: serie).enumerated()), id: \.offset) { abzeichen($0.element) } }
            if !s.auswertung.bestwerte.isEmpty {
                Abschnitt("Neueste Bestwerte")
                VStack(spacing: 0) {
                    ForEach(s.auswertung.bestwerte.suffix(5).reversed()) { b in
                        Zeile(t: b.eintrag.name, unter: b.art.rawValue + (s.mehrereGyms && s.auswertung.art(b.eintrag) == .geraet ? ", " + s.gymName(b.eintrag.gym) : "")) { Text(Format.satz(b.satz)).font(.app(16, .halbfett)) }
                    }
                }
            }
        }
        .overlay {
            if offen {
                Fenster {
                    Fenstertitel("Auszeit")
                    Text("Deine Serie bleibt so lange stehen.").font(.app(16))
                    Umschalter(werte: Auszeit.Grund.allCases.map { ($0, $0.rawValue) }, aktiv: grund) { grund = $0 }
                    HStack {
                        stufe(.minus, "Eine Woche weniger") { wochen = max(1, wochen - 1) }
                        Spacer()
                        VStack(spacing: 1) { Text(wochen == 1 ? "1 Woche" : "\(wochen) Wochen").font(.app(24, .fett)); Ruhig("bis \(Format.datum(ende))") }
                        Spacer()
                        stufe(.plus, "Eine Woche mehr") { wochen = min(8, wochen + 1) }
                    }
                    Hauptknopf("Auszeit eintragen") {
                        s.aendern { $0.auszeiten.append(Auszeit(von: Calendar.montags.startOfDay(for: Date()), bis: ende, grund: grund)) }
                        offen = false
                    }
                    Textknopf("Abbrechen") { withAnimation { offen = false } }
                }
            }
        }
    }
    private var ende: Date { Calendar.montags.date(byAdding: .day, value: wochen * 7, to: Calendar.montags.startOfDay(for: Date()))! }
    private func stufe(_ z: Symbol, _ n: String, _ tun: @escaping () -> Void) -> some View {
        Button(action: tun) { Zeichen(z).frame(width: 54, height: 54).background(f.feld, in: RoundedRectangle(cornerRadius: 20, style: .continuous)) }.buttonStyle(Tippen()).accessibilityLabel(n)
    }
    private func abzeichen(_ a: Auswertung.Abzeichen) -> some View {
        VStack(spacing: 6) {
            Text(a.wert).font(.app(21, .halbfett)).lineLimit(1).minimumScaleFactor(0.6).padding(8).frame(width: 76, height: 76)
                .foregroundStyle(a.erreicht ? f.knopfschrift : f.ruhig)
                .background { if a.erreicht { Circle().fill(f.knopf); Circle().strokeBorder(f.schatten.opacity(0.16), lineWidth: 2).padding(4) } else { Circle().strokeBorder(f.umriss, style: StrokeStyle(lineWidth: 1.5, dash: [4, 3])) } }
            Text(a.text).font(.app(14)).foregroundStyle(a.erreicht ? f.schrift : f.ruhig)
        }
        .frame(maxWidth: .infinity).accessibilityElement(children: .combine).accessibilityValue(a.erreicht ? "erreicht" : "noch offen")
    }
}

private struct Flamme: View {
    let an: Bool
    @Environment(\.farben) private var f
    var body: some View {
        ZStack {
            Flammenform(start: CGPoint(x: 31, y: 2), boegen: [[35, 15, 52, 24, 55, 43], [58, 62, 46, 74, 30, 74], [14, 74, 3, 63, 5, 47], [6, 37, 12, 31, 15, 23], [19, 27, 21, 31, 22, 35], [28, 27, 32, 15, 31, 2]])
                .fill(an ? f.linie : f.linie.opacity(0.35))
            Flammenform(start: CGPoint(x: 31, y: 36), boegen: [[34, 45, 43, 49, 42, 59], [41, 67, 36, 70, 30, 70], [23, 70, 18, 66, 18, 59], [18, 53, 22, 50, 24, 45], [26, 47, 27, 49, 28, 51], [30, 47, 31, 42, 31, 36]])
                .fill(f.w.mitte.farbe)
        }
        .accessibilityHidden(true)
    }
}
private struct Flammenform: Shape {
    let start: CGPoint, boegen: [[CGFloat]]
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: start)
        for b in boegen { p.addCurve(to: CGPoint(x: b[4], y: b[5]), control1: CGPoint(x: b[0], y: b[1]), control2: CGPoint(x: b[2], y: b[3])) }
        p.closeSubpath()
        return p.applying(CGAffineTransform(scaleX: r.width / 60, y: r.height / 76))
    }
}
