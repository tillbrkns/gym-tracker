import SwiftUI

struct Gymknopf: View {
    @EnvironmentObject private var s: Speicher
    @Environment(\.farben) private var f
    var body: some View {
        if let g = s.daten.aktivesGym {
            Button {
                let l = s.daten.gyms, i = l.firstIndex(of: g) ?? 0
                if l.count > 1 { s.aendern { $0.gymWaehlen(l[(i + 1) % l.count].id) } }
            } label: {
                HStack(spacing: 6) { Zeichen(.ort, 18); Text(g.name).font(.app(15)).lineLimit(1) }.padding(.horizontal, 14).frame(minHeight: 44).background(f.glas, in: Capsule())
            }
            .buttonStyle(Tippen()).accessibilityLabel(s.mehrereGyms ? "Gym wechseln, jetzt \(g.name)" : g.name)
        }
    }
}

struct Uebungsliste: View {
    @EnvironmentObject private var s: Speicher
    @EnvironmentObject private var health: Healthdienst
    @Environment(\.farben) private var f
    @State private var leer = false

    var body: some View {
        let l = s.daten.heutige
        Rahmen(scrollen: false) {
            Zurueckzeile(t: "Start") { Gymknopf() }
            Titel(s.daten.laufend?.tag.name ?? "Training")
            GeometryReader { g in
                let reihen = max(1, (l.count + 1) / 2), h = max(104, (g.size.height - CGFloat(reihen - 1) * 10) / CGFloat(reihen))
                ScrollView {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) { ForEach(l) { u in kachel(u).frame(height: min(h, 190)) } }
                }
                .scrollIndicators(.hidden).scrollBounceBehavior(.basedOnSize)
            }
            Nebenknopf("Training beenden") { beenden() }
        }
        .overlay {
            if s.daten.laufend?.ende != nil {
                Fenster {
                    Fenstertitel("Wie geht es dir nach dem Training?")
                    Gefuehlsskala { n in s.abschliessen(gefuehl: n) }
                    Textknopf("Doch noch weitertrainieren") { s.aendern { $0.dochWeiter() } }
                }
            } else if leer {
                Fenster {
                    Fenstertitel("Noch kein Satz eingetragen")
                    Text("Ohne Satz gibt es nichts zu speichern.").font(.app(17)).multilineTextAlignment(.center)
                    Hauptknopf("Weitertrainieren") { leer = false }
                    Textknopf("Training verwerfen") {
                        leer = false
                        s.pfad = []
                        s.aendern { $0.verwerfen() }
                        Task { await health.verwerfen() }
                    }
                }
            }
        }
    }

    private func beenden() {
        var geht = false
        /// Nach langer Lücke zählt der letzte Satz als Ende.
        let ende = s.daten.vergessen() ? s.daten.laufend?.letzterSatz ?? Date() : Date()
        s.aendern { geht = $0.enden(jetzt: ende) }
        leer = !geht
    }

    private func kachel(_ u: Uebung) -> some View {
        let fertig = s.daten.fertig(u.id), name = s.daten.eintrag(u.id)?.name ?? u.varianten.first?.name ?? u.name
        return Button {
            s.aendern { $0.oeffnen(u.id, s.auswertung) }
            s.pfad = [.liste, .satz(u.id)]
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                Muskelbild(bild: u.bild, pulsieren: false).frame(maxWidth: .infinity, maxHeight: .infinity).padding(.top, 6)
                    .mask(LinearGradient(stops: [.init(color: .black, location: 0.58), .init(color: .black.opacity(0.3), location: 0.88)], startPoint: .top, endPoint: .bottom))
                Text(name).font(.app(17, .fett)).tracking(-0.34).lineLimit(1).minimumScaleFactor(0.7).padding(.horizontal, 14).padding(.top, 2).padding(.bottom, 11)
            }
            .glas(24, hervor: fertig)
            .overlay(alignment: .topTrailing) {
                if fertig { Zeichen(.haken, 18).foregroundStyle(f.knopfschrift).frame(width: 28, height: 28).background(f.knopf, in: Circle()).padding(10) }
            }
        }
        .buttonStyle(Tippen()).accessibilityLabel(name + (fertig ? ", fertig" : ""))
    }
}

// MARK: Übung

enum Eingabe: Hashable { case gewicht, warm(Int), warmWdh(Int) }

struct Satzseite: View {
    let uebung: String
    @EnvironmentObject private var s: Speicher
    @Environment(\.farben) private var f
    @State private var i = 0
    @State private var warm = false
    @State private var gesperrtBis = Date.distantPast
    @State private var maschinen = false
    @FocusState private var feld: Eingabe?
    private var tippt: Bool { feld != nil }

    private var u: Uebung? { s.daten.heutige.first { $0.id == uebung } }

    var body: some View {
        Rahmen(scrollen: false) {
            if let u, let e = s.daten.eintrag(uebung) { inhalt(u, e, min(i, e.saetze.count - 1)) } else { Zurueckzeile("Alle Übungen"); Spacer() }
        }
        .onAppear { springen() }
        .onChange(of: s.daten.gym) { _, _ in
            /// Nach einem Gym-Wechsel gelten die Werte des neuen Gyms.
            s.aendern { $0.oeffnen(uebung, s.auswertung) }
            springen()
        }
        .sheet(isPresented: $maschinen) {
            if let u, let e = s.daten.eintrag(uebung) {
                Maschinenwahl(u: u, e: e) { springen() }.environment(\.farben, f).environmentObject(s).foregroundStyle(f.schrift).tint(f.linie).presentationDetents([.medium, .large]).presentationBackground(f.fenster)
            }
        }
        .toolbar { ToolbarItemGroup(placement: .keyboard) { Button("Fertig") { feld = nil }; Spacer() } }
    }

    private func springen() {
        guard let e = s.daten.eintrag(uebung) else { return }
        i = e.saetze.firstIndex { !$0.fertig } ?? 0
        warm = false
        feld = nil
    }

    @ViewBuilder private func inhalt(_ u: Uebung, _ e: Eintrag, _ i: Int) -> some View {
        let satz = e.saetze[i], extra = e.art == .koerper
        let letztes = s.auswertung.letzter(e.reihe, maschine: s.auswertung.maschine(e))?.fertige ?? []

        Zurueckzeile(t: "Alle Übungen") { Gymknopf() }
        HStack(alignment: .bottom, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Titel(e.name, 32)
                Ruhig("Ziel: \(u.saetze) \(u.saetze == 1 ? "Satz" : "Sätze") mit \(u.min) bis \(u.max) Wdh.")
            }
            Spacer(minLength: 0)
        }
        if !tippt { bild(u) }
        reiter(e, i)
        if warm { aufwaermen(e) } else {
            HStack(spacing: 14) {
                Text(letztesMal(e, i, letztes, extra)).font(.app(16)).lineLimit(2).minimumScaleFactor(0.8).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                if satz.fertig { Textknopf("Haken weg") { s.aendern { $0.hakenWeg(e.id, satz: i) } } }
                else if e.saetze.count > 1 { Textknopf("Entfernen") { s.aendern { $0.satzWeg(e.id, satz: i) }; self.i = max(0, i - 1) }.accessibilityLabel("Satz \(i + 1) entfernen") }
            }
            .frame(minHeight: 44)
            Gewichtsfeld(gewicht: satz.gewicht, schritt: u.schritt, einheit: extra ? "kg extra" : "kg", tippt: $feld) { g in s.aendern { $0.aendern(e.id) { $0.saetze[i].gewicht = g } } }
                .id("\(e.id)-\(i)")
            if !tippt { wiederholungen(e, i, satz, letztes) }
        }
        if !tippt { Hauptknopf(knopftext(e, i)) { sichern(e, i) } } else { Spacer(minLength: 0) }
    }

    private func letztesMal(_ e: Eintrag, _ i: Int, _ l: [Satz], _ extra: Bool) -> String {
        if l.indices.contains(i) {
            let t = "Satz \(i + 1) letztes Mal: " + Format.satz(l[i], extra: extra)
            if i == 0, !e.saetze[i].fertig, let h = s.auswertung.hinweis(e.reihe, maschine: s.auswertung.maschine(e), schritt: u?.schritt ?? 2.5) { return t + "\nDu bist seitdem stärker: hier etwa " + Format.satz(h) }
            return t
        }
        if !l.isEmpty { return "Satz \(i + 1) ist neu, letztes Mal nicht gemacht" }
        return s.auswertung.verlauf(e.reihe).isEmpty ? "Noch kein Wert vom letzten Mal" : "Neu an dieser Maschine. Nimm, was sich so schwer anfühlt wie sonst."
    }

    private func bild(_ u: Uebung) -> some View {
        Muskelbild(bild: u.bild).frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay(alignment: .bottomTrailing) {
                Button { maschinen = true } label: {
                    Text(u.varianten.isEmpty ? "Andere Maschine" : "Andere Variante").font(.app(14)).foregroundStyle(f.ruhig).padding(.horizontal, 12).frame(minHeight: 44)
                }
                .buttonStyle(Tippen()).padding(.trailing, -12).opacity(u.art == .koerper || (u.art == .frei && u.varianten.isEmpty) ? 0 : 1).disabled(u.art == .koerper || (u.art == .frei && u.varianten.isEmpty))
            }
            .frame(minHeight: 60)
    }

    // MARK: Reiter

    private func reiter(_ e: Eintrag, _ i: Int) -> some View {
        let w = e.aufwaermen.filter { !$0.leer }
        return Raster(spalten: 4, abstand: 6) {
            reiterfeld(w.count > 1 ? "\(w.count) × warm" : "Warm", w.last.map { ($0.gewicht.map { Format.zahl($0) } ?? "–") + " × " + ($0.wdh.map(String.init) ?? "–") } ?? "eintragen", an: warm, voll: !w.isEmpty) { feld = nil; warm = true }
            ForEach(e.saetze.indices, id: \.self) { j in
                let q = e.saetze[j]
                reiterfeld("Satz \(j + 1)", q.gewicht == nil ? "offen" : Format.kurz(q), an: !warm && j == i, voll: q.fertig) { feld = nil; warm = false; self.i = j }
                    .accessibilityValue(q.fertig ? "fertig" : "")
            }
            if e.saetze.count < Daten.hoechstensSaetze {
                Button { s.aendern { $0.satzDazu(e.id, s.auswertung) }; warm = false; self.i = e.saetze.count } label: {
                    HStack(spacing: 3) { Zeichen(.plus, 18); Text("Satz").font(.app(15)) }.frame(maxWidth: .infinity, minHeight: 52)
                        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(f.umriss, style: StrokeStyle(lineWidth: 1, dash: [4, 3])))
                }
                .buttonStyle(Tippen()).accessibilityLabel("Satz hinzufügen")
            }
        }
    }
    private func reiterfeld(_ oben: String, _ unten: String, an: Bool, voll: Bool, _ tun: @escaping () -> Void) -> some View {
        Button(action: tun) {
            VStack(spacing: 0) {
                Text(oben).font(.app(14)).lineLimit(1)
                Text(unten).font(.app(16, .fett)).lineLimit(1).minimumScaleFactor(0.65)
            }
            .foregroundStyle(voll || an ? f.schrift : f.ruhig).padding(.horizontal, 3).frame(maxWidth: .infinity, minHeight: 52)
            .background(voll ? f.hervor : f.glas, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(an ? f.linie : .clear, lineWidth: 1))
        }
        .buttonStyle(Tippen()).accessibilityAddTraits(an ? .isSelected : [])
    }

    // MARK: Aufwärmen

    private func aufwaermen(_ e: Eintrag) -> some View {
        let l = e.aufwaermen.isEmpty ? [Aufwaermsatz()] : e.aufwaermen
        return VStack(alignment: .leading, spacing: 8) {
            Ruhig("Aufwärmsätze zählen nicht zum Ziel")
            ForEach(l.indices, id: \.self) { j in
                HStack(spacing: 6) {
                    Text("Warm \(j + 1)").font(.app(16)).frame(maxWidth: .infinity, alignment: .leading)
                    Zahlenfeld(wert: l[j].gewicht.map { Format.zahl($0) } ?? "", platz: "kg", komma: true, name: "Aufwärmsatz \(j + 1), Gewicht in kg", ort: .warm(j), tippt: $feld) { t in setzen(e, l) { $0[j].gewicht = Format.gewicht(t) } }
                    Ruhig("×")
                    Zahlenfeld(wert: l[j].wdh.map(String.init) ?? "", platz: "Wdh.", komma: false, name: "Aufwärmsatz \(j + 1), Wiederholungen", ort: .warmWdh(j), tippt: $feld) { t in setzen(e, l) { $0[j].wdh = Int(t) } }
                    Group {
                        if j > 0 { Rundknopf(.minus, "Aufwärmsatz \(j + 1) entfernen", 18) { feld = nil; setzen(e, l) { $0.remove(at: j) } }.background(f.glas, in: Circle()) }
                        else if l.count < Daten.hoechstensAufwaermen { Rundknopf(.plus, "Noch ein Aufwärmsatz", 18) { setzen(e, l) { $0.append(Aufwaermsatz()) } }.background(f.glas, in: Circle()) }
                        else { Color.clear }
                    }
                    .frame(width: 44, height: 44)
                }
                .id("\(e.id)-\(j)-\(l.count)")
            }
        }
        /// So hoch wie Gewicht und Wiederholungen, damit die Satz-Knöpfe nicht springen
        .frame(minHeight: tippt ? 0 : 211, alignment: .topLeading)
    }
    private func setzen(_ e: Eintrag, _ l: [Aufwaermsatz], _ tun: (inout [Aufwaermsatz]) -> Void) {
        var l = l
        tun(&l)
        s.aendern { $0.aendern(e.id) { $0.aufwaermen = l } }
    }

    // MARK: Wiederholungen

    private func wiederholungen(_ e: Eintrag, _ i: Int, _ satz: Satz, _ letztes: [Satz]) -> some View {
        /// Normal 7 bis 13. Bei Bauchübungen rund um den letzten Wert.
        let ab: Int = {
            if !e.bauch { return satz.wdh < 7 ? satz.wdh : satz.wdh > 13 ? satz.wdh - 6 : 7 }
            let mitte = (letztes.indices.contains(i) ? letztes[i].wdh : u?.min ?? 15) - 3
            return satz.wdh < mitte || satz.wdh > mitte + 6 ? satz.wdh - 3 : mitte
        }()
        let von = max(1, ab)
        func neu(_ n: Int) { s.aendern { $0.aendern(e.id) { $0.saetze[i].wdh = min(50, max(1, n)) } } }
        return VStack(alignment: .leading, spacing: 6) {
            Ruhig("Wiederholungen")
            HStack(spacing: 4) {
                Button { neu(satz.wdh - 1) } label: { Zeichen(.minus, 18).foregroundStyle(f.ruhig).frame(width: 30, height: 46) }.buttonStyle(Tippen()).accessibilityLabel("Eine Wiederholung weniger")
                ForEach(von..<(von + 7), id: \.self) { n in
                    Button { neu(n) } label: {
                        Text("\(n)").font(.app(18, .mittel)).foregroundStyle(n == satz.wdh ? f.knopfschrift : f.schrift).frame(maxWidth: .infinity, minHeight: 46)
                            .background(n == satz.wdh ? f.knopf : f.glas, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(Tippen()).accessibilityLabel("\(n) Wiederholungen").accessibilityAddTraits(n == satz.wdh ? .isSelected : [])
                }
                Button { neu(satz.wdh + 1) } label: { Zeichen(.plus, 18).foregroundStyle(f.ruhig).frame(width: 30, height: 46) }.buttonStyle(Tippen()).accessibilityLabel("Eine Wiederholung mehr")
            }
            .padding(.horizontal, -13)
        }
    }

    // MARK: Abhaken

    private func knopftext(_ e: Eintrag, _ i: Int) -> String {
        if warm { return e.allesFertig ? "Zu den Sätzen" : "Weiter zu Satz \(i + 1)" }
        if e.allesFertig { return "Zu allen Übungen" }
        return e.saetze[i].fertig ? "Weiter" : "Satz \(i + 1) geschafft"
    }

    private func sichern(_ e: Eintrag, _ i: Int) {
        /// Ein Doppeltipp darf nicht zwei Sätze abhaken.
        guard Date() >= gesperrtBis else { return }
        if warm { warm = false; return }
        if e.allesFertig { zurListe(); return }
        if !e.saetze[i].fertig {
            var geht = false
            s.aendern { geht = $0.abhaken(e.id, satz: i) }
            guard geht else { feld = .gewicht; return }
            UIImpactFeedbackGenerator(style: .soft).impactOccurred()
            gesperrtBis = Date().addingTimeInterval(0.6)
        }
        guard let neu = s.daten.eintrag(uebung) else { return }
        if neu.allesFertig { zurListe() } else { self.i = neu.saetze.indices.first { $0 > i && !neu.saetze[$0].fertig } ?? neu.saetze.firstIndex { !$0.fertig } ?? i }
    }
    private func zurListe() {
        s.aendern { $0.offeneUebung = nil }
        s.pfad = [.liste]
    }
}

/// Minus, Zahl zum Eintippen, Plus
private struct Gewichtsfeld: View {
    let gewicht: Double?, schritt: Double, einheit: String
    var tippt: FocusState<Eingabe?>.Binding
    let setzen: (Double?) -> Void
    @Environment(\.farben) private var f
    @State private var text = ""

    var body: some View {
        HStack(spacing: 4) {
            knopf(.minus, "Gewicht weniger", -1)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                TextField("", text: $text, prompt: Text("–").foregroundStyle(f.ruhig)).keyboardType(.decimalPad).focused(tippt, equals: .gewicht)
                    .font(.app(42, .fett)).tracking(-1.2).multilineTextAlignment(.trailing).fixedSize().frame(minWidth: 40, alignment: .trailing)
                    .accessibilityLabel("Gewicht in kg")
                Ruhig(einheit, 16)
            }
            .frame(maxWidth: .infinity, minHeight: 54).contentShape(Rectangle()).onTapGesture { tippt.wrappedValue = .gewicht }
            knopf(.plus, "Gewicht mehr", 1)
        }
        .padding(7).background(f.glas, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .onAppear { text = gewicht.map { Format.zahl($0) } ?? "" }
        .onChange(of: gewicht) { _, g in if g != Format.gewicht(text) { text = g.map { Format.zahl($0) } ?? "" } }
        .onChange(of: text) { _, t in
            let sauber = Format.eingabe(t)
            if sauber != t { text = sauber; return }
            if Format.gewicht(t) != gewicht { setzen(Format.gewicht(t)) }
        }
        .onChange(of: tippt.wrappedValue) { _, an in if an != .gewicht { text = gewicht.map { Format.zahl($0) } ?? "" } }
    }
    private func knopf(_ z: Symbol, _ name: String, _ r: Double) -> some View {
        Button { setzen(min(999, max(0, (gewicht ?? 0) + r * schritt))) } label: { Zeichen(z).frame(width: 54, height: 54).background(f.feld, in: RoundedRectangle(cornerRadius: 20, style: .continuous)) }
            .buttonStyle(Tippen()).buttonRepeatBehavior(.enabled).accessibilityLabel(name)
    }
}

struct Zahlenfeld: View {
    let wert: String, platz: String, komma: Bool, name: String, ort: Eingabe
    var tippt: FocusState<Eingabe?>.Binding
    let setzen: (String) -> Void
    @Environment(\.farben) private var f
    @State private var text = ""
    var body: some View {
        TextField("", text: $text, prompt: Text(platz).foregroundStyle(f.ruhig)).keyboardType(komma ? .decimalPad : .numberPad).focused(tippt, equals: ort)
            .font(.app(16, .halbfett)).multilineTextAlignment(.center).frame(width: 74, height: 44).background(f.feld, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
            .onAppear { text = wert }
            .onChange(of: text) { _, t in
                let sauber = Format.eingabe(t, komma: komma)
                if sauber != t { text = sauber } else { setzen(t) }
            }
            .accessibilityLabel(name)
    }
}

/// „Andere Maschine als sonst“ und die Varianten beim Rudern
private struct Maschinenwahl: View {
    let u: Uebung, e: Eintrag
    let danach: () -> Void
    @EnvironmentObject private var s: Speicher
    @Environment(\.farben) private var f
    @Environment(\.dismiss) private var zu
    @State private var name = ""

    var body: some View {
        let nummern = Set(s.auswertung.maschinen(u.id, e.variante, gym: s.daten.gym) + (s.daten.laufend?.eintraege.filter { $0.reihe == e.reihe && $0.gym == s.daten.gym }.map(\.maschine) ?? [])).sorted()
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if !u.varianten.isEmpty {
                    Abschnitt("Variante")
                    ForEach(u.varianten, id: \.name) { v in zeile(v.name, an: v.name == e.variante) { wechseln(v.name, 1) } }
                }
                if e.art == .geraet {
                    Abschnitt("Maschine")
                    ForEach(nummern, id: \.self) { n in zeile(titel(n), an: n == e.maschine) { wechseln(e.variante, n) } }
                    if nummern.count < 5 {
                        Button { wechseln(e.variante, (nummern.last ?? 1) + 1) } label: { HStack(spacing: 10) { Zeichen(.plus, 20); Text("Andere Maschine als sonst").font(.app(17)) }.frame(minHeight: 48) }.buttonStyle(Tippen())
                    }
                    if e.maschine > 1 {
                        Ruhig("Name, damit du sie wiedererkennst", 14)
                        TextField("", text: $name, prompt: Text("z. B. Hammer Strength").foregroundStyle(f.ruhig)).font(.app(17)).submitLabel(.done).padding(.horizontal, 16).frame(minHeight: 48).background(f.feld, in: Capsule())
                            .onChange(of: name) { _, n in s.aendern { let t = String(n.prefix(30)); $0.maschinen[schluessel(e.maschine)] = t.isEmpty ? nil : t } }
                    }
                    Ruhig("Trainier dort ganz normal. Die App rechnet das Gewicht für deinen Verlauf um.", 14)
                }
            }
            .padding(22)
        }
        .onAppear { name = s.daten.maschinen[schluessel(e.maschine)] ?? "" }
    }
    private func schluessel(_ n: Int) -> String { e.reihe + "|" + Auswertung.maschine(gym: s.daten.gym, nummer: n, art: .geraet) }
    private func titel(_ n: Int) -> String { s.daten.maschinen[schluessel(n)] ?? (n == 1 ? "Wie immer" : "Maschine \(n)") }
    private func wechseln(_ v: String?, _ n: Int) {
        s.aendern { $0.wechseln(u.id, variante: v, maschine: n, s.auswertung) }
        danach()
        zu()
    }
    private func zeile(_ t: String, an: Bool, _ tun: @escaping () -> Void) -> some View {
        Button(action: tun) {
            HStack { Text(t).font(.app(17, an ? .fett : .normal)); Spacer(); if an { Zeichen(.haken, 20) } }.frame(minHeight: 48).overlay(alignment: .top) { Rectangle().fill(f.trenner).frame(height: 1) }
        }
        .buttonStyle(Tippen()).accessibilityAddTraits(an ? .isSelected : [])
    }
}

// MARK: Geschafft

struct Geschafft: View {
    let id: UUID
    @EnvironmentObject private var s: Speicher
    @Environment(\.farben) private var f

    var body: some View {
        Group {
            if let t = s.daten.trainings.first(where: { $0.id == id }), let ende = t.ende { inhalt(t, ende) } else { Color.clear }
        }
        .background {
            ZStack {
                Hintergrund()
                GeometryReader { g in Figur(pose: s.daten.einstellungen.pose + 1).frame(width: g.size.width * 1.28).position(x: g.size.width / 2, y: g.size.height * 0.36) }.ignoresSafeArea()
                LinearGradient(stops: [.init(color: .clear, location: 0.16), .init(color: f.w.mitte.mit(0.78).farbe, location: 0.36), .init(color: f.w.mitte.farbe, location: 0.54)], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            }
        }
    }

    private func inhalt(_ t: Training, _ ende: Date) -> some View {
        let neu = s.auswertung.bestwerte.filter { $0.training == id }, tipps = s.auswertung.tipps(t), uebertragen = !s.daten.habitsOffen.contains(Habitsdienst.tag(t.start))
        let habits = s.daten.einstellungen.habits && Habitsdienst.eingerichtet
        return VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Color.clear.frame(height: 150)
                    VStack(alignment: .leading, spacing: 2) {
                        Titel("Geschafft", 45)
                        Text(t.tag.name + (s.daten.gyms.isEmpty ? "" : " in " + s.gymName(t.gym)) + (habits ? (uebertragen ? ", in Habits eingetragen" : ", Habits folgt mit Internet") : "")).font(.app(16))
                    }
                    HStack(alignment: .top, spacing: 8) {
                        Kennzahl(n: "\(t.minuten) min", t: "\(Format.uhr(t.start)) bis \(Format.uhr(ende))")
                        Kennzahl(n: Format.gross(t.bewegt) + " kg", t: "bewegt")
                        Kennzahl(n: "\(neu.count)", t: neu.count == 1 ? "neuer Bestwert" : "neue Bestwerte")
                    }
                    if !neu.isEmpty {
                        VStack(spacing: 0) {
                            ForEach(neu.prefix(3)) { b in
                                HStack(alignment: .firstTextBaseline, spacing: 7) {
                                    Text(b.eintrag.name).lineLimit(1); Ruhig(b.art.rawValue, 14).lineLimit(1)
                                    Spacer(minLength: 4)
                                    Text(Format.satz(b.satz)).font(.app(16, .fett)).lineLimit(1)
                                }
                                .font(.app(16)).minimumScaleFactor(0.8).frame(minHeight: 36).overlay(alignment: .top) { Rectangle().fill(f.trenner).frame(height: 1) }
                            }
                        }
                    }
                    HStack(spacing: 10) { gefuehl("Gefühl vorher", t.gefuehlVorher); gefuehl("Gefühl nachher", t.gefuehlNachher) }
                    if !tipps.isEmpty {
                        VStack(alignment: .leading, spacing: 1) {
                            Ruhig("Tipp fürs nächste Mal", 14)
                            Text(tipps.prefix(2).map { "\($0.name) mit \(Format.zahl($0.gewicht)) kg" + ($0.extra ? " extra" : "") }.joined(separator: " und ")).font(.app(16, .fett))
                        }
                    }
                    if let p = s.daten.puls[id] {
                        Button { s.pfad.append(.puls(id)) } label: {
                            Karte {
                                HStack { Text("Puls: im Schnitt \(p.schnitt), höchstens \(Int(p.hoechster?.puls ?? 0))").font(.app(15)); Spacer(); Zeichen(.weiter, 18) }
                                Pulskurve(p: p, von: t.start, bis: ende).frame(height: 38)
                            }
                        }
                        .buttonStyle(Tippen())
                    } else if s.daten.einstellungen.pulsLesen { Ruhig("Deine Pulskurve erscheint hier, sobald Apple Health sie hat.", 14) }
                }
                .padding(.horizontal, 22).padding(.bottom, 12)
            }
            .scrollIndicators(.hidden).scrollBounceBehavior(.basedOnSize)
            Hauptknopf("Fertig") { s.aendern { $0.einstellungen.pose = ($0.einstellungen.pose + 1) % 3 }; s.pfad = [] }.padding(.horizontal, 22).padding(.bottom, 10)
        }
    }

    private func gefuehl(_ t: String, _ n: Int?) -> some View {
        Karte(innen: EdgeInsets(top: 11, leading: 16, bottom: 11, trailing: 16)) {
            VStack(alignment: .leading, spacing: 0) {
                Ruhig(t, 14)
                HStack(alignment: .firstTextBaseline, spacing: 8) { Text(n.map(String.init) ?? "–").font(.app(34, .fett)); Text(Gefuehlsskala.worte[n ?? 0]).font(.app(16)).lineLimit(1).minimumScaleFactor(0.8) }
            }
        }
        .accessibilityElement(children: .combine)
    }
}
