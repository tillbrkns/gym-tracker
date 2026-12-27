import SwiftUI

struct Koerperseite: View {
    @EnvironmentObject private var s: Speicher
    @EnvironmentObject private var health: Healthdienst
    @Environment(\.farben) private var f

    private var verbunden: Bool { let e = s.daten.einstellungen; return e.pulsLesen || e.ruheLesen || e.gewichtLesen }

    var body: some View {
        Rahmen(leiste: .koerper) {
            Titel("Körper")
            if let t = s.auswertung.trainings.last(where: { s.daten.puls[$0.id] != nil }), let p = s.daten.puls[t.id], let ende = t.ende {
                Button { s.pfad = [.puls(t.id)] } label: {
                    Karte {
                        HStack { Text("Puls im letzten Training").font(.app(17, .mittel)); Spacer(); Zeichen(.weiter, 20) }
                        Pulskurve(p: p, von: t.start, bis: ende).frame(height: 50)
                        Ruhig("\(t.tag.name), \(Format.datum(t.start, "EEEE")), im Schnitt \(p.schnitt)", 14)
                    }
                }
                .buttonStyle(Tippen())
            }
            if !verbunden {
                Text("Mit Apple Health siehst du hier, wie sich dein Puls im Training entwickelt und ob du fitter wirst.").font(.app(17)).lineSpacing(3)
                Hauptknopf("Mit Apple Health verbinden") {
                    s.aendern { $0.einstellungen.pulsLesen = true; $0.einstellungen.ruheLesen = true; $0.einstellungen.gewichtLesen = true; $0.einstellungen.trainingSpeichern = true }
                    Task {
                        if await !health.erlauben() { s.meldung = "Apple Health ist hier nicht verfügbar." }
                        await health.laden()
                        await health.pulsNachholen()
                    }
                }
            }
            Raster { messwerte }
            if verbunden && keineWerte { Ruhig("Noch keine Werte. Prüfe in der Health-App unter Teilen, Apps, Gym-Tracker, ob das Lesen erlaubt ist.") }
            if !zusammenhaenge.isEmpty {
                Abschnitt("Zusammenhänge")
                VStack(spacing: 0) { ForEach(zusammenhaenge, id: \.0) { Wertzeile(t: $0.0, v: $0.1) } }
                Ruhig("Verglichen mit deinen übrigen Trainings.", 14)
            }
        }
        .task { await health.laden() }
        .refreshable { await health.laden(); await health.pulsNachholen() }
    }

    private var keineWerte: Bool { health.ruhepuls == nil && health.schlaf == nil && health.gewicht == nil && health.hrv == nil && health.ausdauer == nil && s.daten.puls.isEmpty }

    @ViewBuilder private var messwerte: some View {
        let erholung = Messreihe(werte: s.auswertung.trainings.compactMap { s.daten.puls[$0.id]?.erholung }.suffix(12).map(Double.init))
        wert("Ruhepuls", health.ruhepuls) { Format.zahl($0, stellen: 0) }
        wert("Erholung nach Sätzen", erholung.werte.isEmpty ? nil : erholung, einheit: " in 1 min") { "−" + Format.zahl($0, stellen: 0) }
        if let sl = health.schlaf {
            kachel("Schlaf", Format.stunden(Int((sl.werte.reduce(0, +) / Double(sl.werte.count) * 60).rounded())), "im Schnitt der Woche", sl.werte)
        }
        wert("Körpergewicht", health.gewicht, einheit: " kg") { Format.zahl($0, stellen: 1) }
        wert("Tageserholung (HRV)", health.hrv, einheit: " ms") { Format.zahl($0, stellen: 0) }
        wert("Ausdauer (VO₂max)", health.ausdauer) { Format.zahl($0, stellen: 1) }
    }
    @ViewBuilder private func wert(_ n: String, _ m: Messreihe?, einheit: String = "", _ text: @escaping (Double) -> String) -> some View {
        if let m, let j = m.jetzt { kachel(n, text(j) + einheit, m.damals.map { "am Anfang " + text($0) } ?? "erster Wert", m.werte) }
    }
    private func kachel(_ n: String, _ v: String, _ unter: String, _ w: [Double]) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Ruhig(n, 14).lineLimit(1).minimumScaleFactor(0.8)
            Text(v).font(.app(21, .fett)).lineLimit(1).minimumScaleFactor(0.7)
            Minikurve(werte: w).frame(height: 24)
            Ruhig(unter, 14).lineLimit(1).minimumScaleFactor(0.8)
        }
        .padding(.horizontal, 13).padding(.vertical, 9).frame(maxWidth: .infinity, alignment: .leading).glas(20).accessibilityElement(children: .combine)
    }

    private var zusammenhaenge: [(String, String)] {
        let a = s.auswertung, k = Calendar.montags
        var l: [(String, String)] = []
        if let p = a.unterschied({ t in health.naechte[k.startOfDay(for: t.start)].map { $0 >= 7 } }) { l.append(("Nach über 7 Stunden Schlaf", Format.prozent(p) + " Kraft")) }
        if let p = a.unterschied({ t in t.gefuehlVorher.map { $0 >= 4 } }) { l.append(("Mit gutem Gefühl vorher", Format.prozent(p) + " Kraft")) }
        return l
    }
}

struct Pulsseite: View {
    let id: UUID
    @EnvironmentObject private var s: Speicher
    @EnvironmentObject private var health: Healthdienst
    @State private var gezeigt: UUID?

    var body: some View {
        let mit = s.auswertung.trainings.filter { s.daten.puls[$0.id] != nil && $0.ende != nil }
        let n = mit.firstIndex { $0.id == gezeigt ?? id }
        Rahmen {
            Zurueckzeile("Zurück")
            if let n, let p = s.daten.puls[mit[n].id], let ende = mit[n].ende {
                let t = mit[n]
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Titel("Puls im Training")
                        Ruhig("\(t.tag.name), \(Format.datum(t.start, "EEEE, d. MMMM")), \(Format.uhr(t.start)) bis \(Format.uhr(ende))")
                    }
                    Spacer(minLength: 0)
                }
                Karte { Pulskurve(p: p, von: t.start, bis: ende, achsen: true).frame(height: 190) }
                HStack(alignment: .top, spacing: 8) {
                    Kennzahl(n: "\(p.schnitt)", t: "im Schnitt")
                    Kennzahl(n: "\(Int(p.hoechster?.puls ?? 0))", t: "höchster Wert")
                    if let e = p.erholung { Kennzahl(n: "−\(e)", t: "in 1 min Pause") }
                }
                Abschnitt("Hier war der Puls am höchsten")
                VStack(spacing: 0) { ForEach(p.spitzen(), id: \.self) { Wertzeile(t: "um \(Format.uhr($0.zeit)) Uhr", v: "\(Int($0.puls))") } }
                HStack {
                    if n > 0 { Textknopf("Training davor") { gezeigt = mit[n - 1].id } }
                    Spacer()
                    if n + 1 < mit.count { Textknopf("Training danach") { gezeigt = mit[n + 1].id } }
                }
                let fitter = vergleich(mit)
                if !fitter.isEmpty {
                    Abschnitt("Wirst du fitter?")
                    VStack(spacing: 0) { ForEach(fitter, id: \.0) { Wertzeile(t: $0.0, v: $0.1) } }
                    Ruhig("Vom ersten bis zum letzten Wert.", 14)
                }
            } else { Text("Zu diesem Training gibt es keinen Puls.").font(.app(17)) }
        }
    }
    private func vergleich(_ mit: [Training]) -> [(String, String)] {
        var l: [(String, String)] = []
        let e = mit.compactMap { s.daten.puls[$0.id]?.erholung }
        if e.count > 1 { l.append(("Erholung in 1 Minute", "−\(e.first!) → −\(e.last!)")) }
        if let r = health.ruhepuls, let a = r.damals, let b = r.jetzt { l.append(("Ruhepuls", "\(Int(a.rounded())) → \(Int(b.rounded()))")) }
        return l
    }
}
