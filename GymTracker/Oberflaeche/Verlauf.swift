import SwiftUI

struct Verlaufseite: View {
    @EnvironmentObject private var s: Speicher
    @Environment(\.farben) private var f
    @State private var woche = false
    @State private var tag = Trainingstag.ok
    @State private var versatz = 0

    var body: some View {
        Rahmen(leiste: .verlauf) {
            Titel("Verlauf")
            Umschalter(werte: [(false, "Übungen"), (true, "Woche")], aktiv: woche) { woche = $0 }
            if s.auswertung.trainings.isEmpty { Text("Nach dem ersten Training siehst du hier, wie du stärker wirst.").font(.app(17)).lineSpacing(3) }
            else if woche { rueckblick } else { uebungen }
        }
    }

    /// Reihen des Plans in ihrer Reihenfolge, danach alles, was früher einmal trainiert wurde
    private var reihen: [(id: String, name: String)] {
        var l: [(id: String, name: String, tag: Trainingstag, rang: Int)] = []
        for t in s.auswertung.trainings { for e in t.eintraege where !l.contains(where: { $0.id == e.reihe }) {
            let imPlan = Trainingstag.allCases.first { d in s.daten.plan[d].contains { $0.id == e.uebung } }
            l.append((e.reihe, e.name, imPlan ?? t.tag, s.daten.plan[imPlan ?? t.tag].firstIndex { $0.id == e.uebung } ?? 99))
        } }
        return l.filter { $0.tag == tag }.sorted { ($0.rang, $0.id) < ($1.rang, $1.id) }.map { ($0.id, $0.name) }
    }

    @ViewBuilder private var uebungen: some View {
        HStack(spacing: 4) {
            ForEach(Trainingstag.allCases, id: \.self) { t in
                Button { tag = t } label: { Text(t.name).font(.app(16)).padding(.horizontal, 14).frame(minHeight: 44).background(t == tag ? f.hervor : .clear, in: Capsule()) }.buttonStyle(Tippen()).accessibilityAddTraits(t == tag ? .isSelected : [])
            }
        }
        if reihen.isEmpty { Text("Noch kein \(tag.name)-Training.").font(.app(17)) }
        Raster {
            ForEach(reihen, id: \.id) { r in
                if let l = s.auswertung.verlauf(r.id).last {
                    Button { s.pfad = [.uebung(r.id)] } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(r.name).font(.app(16, .fett)).tracking(-0.3).lineLimit(1).minimumScaleFactor(0.75)
                            Minikurve(werte: s.auswertung.kurve(r.id))
                            HStack(spacing: 4) { Text(Format.satz(l.satz)).lineLimit(1).layoutPriority(1); if fremd(r.id, l) { Ruhig(s.gymName(l.eintrag.gym), 13).lineLimit(1) }; Spacer(minLength: 0); Ruhig(s.auswertung.steigerung(r.id).map(Format.prozent) ?? "Start") .lineLimit(1) }.font(.app(15)).minimumScaleFactor(0.75)
                        }
                        .padding(.horizontal, 13).padding(.vertical, 10).frame(height: 102).glas(20)
                    }
                    .buttonStyle(Tippen())
                }
            }
        }
        Button { s.pfad = [.trainings] } label: { Zeile(t: "Alle Trainings", unter: "Ansehen und korrigieren") { Zeichen(.weiter, 20) } }.buttonStyle(Tippen())
    }

    /// Kam der letzte Wert aus einem anderen Gym als üblich, steht es dabei.
    private func fremd(_ reihe: String, _ l: Auswertung.Trainingswert) -> Bool {
        s.mehrereGyms && l.maschine != "frei" && s.auswertung.faktoren(reihe)[l.maschine]?.haupt == false
    }

    @ViewBuilder private var rueckblick: some View {
        let w = s.auswertung.woche(versatz), v = s.auswertung.woche(versatz - 1), letzter = w.bis.addingTimeInterval(-3600)
        HStack {
            Rundknopf(.zurueck, "Woche davor") { versatz -= 1 }.disabled(w.von <= (s.auswertung.trainings.first?.start ?? w.von)).opacity(w.von <= (s.auswertung.trainings.first?.start ?? w.von) ? 0.35 : 1)
            Spacer()
            Text("\(Format.datum(w.von, Calendar.montags.isDate(w.von, equalTo: letzter, toGranularity: .month) ? "d." : "d. MMM")) bis \(Format.datum(letzter))").font(.app(17, .mittel))
            Spacer()
            Rundknopf(.weiter, "Woche danach") { versatz += 1 }.disabled(versatz >= 0).opacity(versatz >= 0 ? 0.35 : 1)
        }
        if w.trainings.isEmpty { Text("In dieser Woche gibt es kein Training.").font(.app(17)) } else {
            Karte {
                HStack(alignment: .top, spacing: 12) {
                    vergleich(Format.gross(w.bewegt) + " kg", "bewegt", Format.gross(v.bewegt))
                    vergleich("\(w.saetze)", "Sätze", "\(v.saetze)")
                    vergleich(Format.stunden(w.minuten), "trainiert", Format.stunden(v.minuten))
                }
            }
            Abschnitt("Sätze pro Muskel")
            let m = s.auswertung.saetzeJeMuskel(w), hoch = max(1, m.map(\.saetze).max() ?? 1)
            VStack(spacing: 0) {
                ForEach(m, id: \.muskel) { q in
                    HStack(spacing: 10) {
                        Text(q.muskel).frame(width: 96, alignment: .leading).lineLimit(1)
                        GeometryReader { g in Capsule().fill(f.trenner).overlay(alignment: .leading) { Capsule().fill(f.linie).frame(width: g.size.width * CGFloat(q.saetze) / CGFloat(hoch)) } }.frame(height: 8)
                        Text("\(q.saetze)").frame(width: 28, alignment: .trailing).monospacedDigit()
                    }
                    .font(.app(15)).frame(minHeight: 28).accessibilityElement(children: .combine)
                }
            }
            let st = s.auswertung.staerker(w)
            if !st.isEmpty {
                Abschnitt("Stärker geworden")
                VStack(spacing: 0) { ForEach(st, id: \.name) { Wertzeile(t: $0.name, v: $0.text) } }
            }
        }
    }
    private func vergleich(_ n: String, _ t: String, _ vorher: String) -> some View {
        VStack(alignment: .leading, spacing: 1) { Text(n).font(.app(22, .fett)).lineLimit(1).minimumScaleFactor(0.6); Ruhig(t, 14); Ruhig("vorher " + vorher, 14).lineLimit(1).minimumScaleFactor(0.7) }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// Eine Übung groß
struct Uebungsverlauf: View {
    let reihe: String
    @EnvironmentObject private var s: Speicher
    @Environment(\.farben) private var f

    var body: some View {
        let v = s.auswertung.verlauf(reihe), top = v.max { $0.leistung < $1.leistung }, gleich = s.auswertung.gleichSchwer(reihe)
        Rahmen {
            Zurueckzeile("Verlauf")
            if let l = v.last, let top, let erste = v.first {
                HStack { Titel(l.eintrag.name); Spacer(minLength: 0); Muskelbild(bild: bild(l.eintrag.uebung)).frame(width: 84, height: 84).padding(.vertical, -8) }
                HStack(alignment: .top, spacing: 8) {
                    Kennzahl(n: Format.satz(top.satz), t: gleich.isEmpty ? "Bestwert" : "Bestwert, " + s.maschinenName(reihe, top.maschine))
                    Kennzahl(n: s.auswertung.steigerung(reihe).map(Format.prozent) ?? "Start", t: "seit \(Format.datum(erste.datum))")
                }
                Karte {
                    Minikurve(werte: s.auswertung.kurve(reihe), allePunkte: v.count < 25).frame(height: 150)
                    HStack { Ruhig(Format.datum(erste.datum), 13); Spacer(); Ruhig(Format.datum(l.datum), 13) }
                }
                Abschnitt("Letzte Trainings")
                VStack(spacing: 0) {
                    ForEach(v.suffix(6).reversed(), id: \.training) { t in
                        Zeile(t: t.eintrag.fertige.map { Format.satz($0) }.joined(separator: ", "), unter: Format.datum(t.datum, "EE, d. MMMM") + (gleich.isEmpty ? "" : ", " + s.maschinenName(reihe, t.maschine))) { EmptyView() }
                    }
                }
                if !gleich.isEmpty {
                    Abschnitt("Fühlt sich gleich schwer an")
                    VStack(spacing: 0) { ForEach(gleich) { g in Zeile(t: s.maschinenName(reihe, g.id), unter: g.messungen < 3 ? "Wird noch genauer" : nil) { Text(Format.zahl(g.gewicht) + " kg").font(.app(17, .halbfett)) } } }
                }
                Ruhig("Die Kurve rechnet Gewicht und Wiederholungen zusammen und zeigt den besten Wert deiner letzten drei Trainings. Mehr Gewicht mit weniger Wiederholungen kann also Fortschritt sein.", 14)
            }
        }
    }
    private func bild(_ id: String) -> String? { s.daten.plan.uebung(id)?.bild ?? (Katalog.ok + Katalog.uk).first { $0.id == id }?.bild }
}

struct AlleTrainings: View {
    @EnvironmentObject private var s: Speicher
    var body: some View {
        Rahmen {
            Zurueckzeile("Verlauf")
            Titel("Alle Trainings")
            LazyVStack(spacing: 0) {
                ForEach(s.auswertung.trainings.reversed()) { t in
                    Button { s.pfad.append(.training(t.id)) } label: {
                        Zeile(t: "\(t.tag.name), \(Format.datum(t.start, "EE, d. MMMM"))", unter: (s.daten.gyms.isEmpty ? "" : s.gymName(t.gym) + ", ") + "\(t.minuten) min, \(t.satzzahl) Sätze", hoehe: 58) { Zeichen(.weiter, 20) }
                    }
                    .buttonStyle(Tippen())
                }
            }
        }
    }
}

/// Alte Sätze korrigieren. Beginn, Ende und Gefühl ändern sich dabei nie.
struct TrainingBearbeiten: View {
    let id: UUID
    @EnvironmentObject private var s: Speicher
    @Environment(\.farben) private var f
    @State private var loeschen = false
    @FocusState private var feld: Eingabe?

    var body: some View {
        Rahmen {
            Zurueckzeile("Alle Trainings")
            if let n = s.daten.trainings.firstIndex(where: { $0.id == id }) {
                let t = s.daten.trainings[n]
                VStack(alignment: .leading, spacing: 2) {
                    Titel(t.tag.name)
                    Ruhig("\(Format.datum(t.start, "EEEE, d. MMMM yyyy")), \(Format.uhr(t.start)) bis \(Format.uhr(t.ende ?? t.start))")
                    if let v = t.gefuehlVorher, let h = t.gefuehlNachher { Ruhig("Gefühl: vorher \(v), nachher \(h)") }
                }
                if s.daten.puls[id] != nil { Button { s.pfad.append(.puls(id)) } label: { Zeile(t: "Puls ansehen") { Zeichen(.weiter, 20) } }.buttonStyle(Tippen()) }
                ForEach(Array(t.eintraege.enumerated()), id: \.element.id) { k, e in
                    Abschnitt(e.name)
                    ForEach(e.saetze.indices, id: \.self) { i in
                        HStack(spacing: 6) {
                            Text("Satz \(i + 1)").font(.app(16)).frame(maxWidth: .infinity, alignment: .leading)
                            Zahlenfeld(wert: Format.zahl(e.saetze[i].kilo), platz: "kg", komma: true, name: "\(e.name), Satz \(i + 1), Gewicht", ort: .warm(k * 100 + i), tippt: $feld) { x in if let g = Format.gewicht(x) { aendern(e.id) { if $0.saetze.indices.contains(i) { $0.saetze[i].gewicht = g } } } }
                            Ruhig("kg ×")
                            Zahlenfeld(wert: "\(e.saetze[i].wdh)", platz: "Wdh.", komma: false, name: "\(e.name), Satz \(i + 1), Wiederholungen", ort: .warmWdh(k * 100 + i), tippt: $feld) { x in if let w = Int(x), w > 0 { aendern(e.id) { if $0.saetze.indices.contains(i) { $0.saetze[i].wdh = w } } } }
                        }
                        .id("\(e.id)-\(i)")
                    }
                }
                Textknopf("Training löschen") { loeschen = true }.frame(maxWidth: .infinity)
            }
        }
        /// Platz für den Knopf „Fertig“ über der Tastatur
        .safeAreaInset(edge: .bottom, spacing: 0) { if feld != nil { Color.clear.frame(height: 56) } }
        .toolbar { ToolbarItemGroup(placement: .keyboard) { Button("Fertig") { feld = nil }; Spacer() } }
        .alert("Dieses Training endgültig löschen?", isPresented: $loeschen) {
            Button("Löschen", role: .destructive) {
                s.pfad.removeLast()
                s.aendern { d in d.trainings.removeAll { $0.id == id }; d.puls[id] = nil }
            }
            Button("Behalten", role: .cancel) {}
        } message: { Text("In Apple Health und Habits bleibt es stehen.") }
    }
    private func aendern(_ e: UUID, _ tun: (inout Eintrag) -> Void) {
        s.aendern { d in
            guard let n = d.trainings.firstIndex(where: { $0.id == id }), let k = d.trainings[n].eintraege.firstIndex(where: { $0.id == e }) else { return }
            tun(&d.trainings[n].eintraege[k])
        }
    }
}
