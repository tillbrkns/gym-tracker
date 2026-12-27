import CoreLocation
import SwiftUI
import UniformTypeIdentifiers

struct Planseite: View {
    @EnvironmentObject private var s: Speicher
    @Environment(\.farben) private var f
    @State private var tag = Trainingstag.ok
    @State private var sortieren = false

    var body: some View {
        let l = s.daten.plan[tag]
        Rahmen {
            Zurueckzeile("Start")
            Titel("Mein Plan")
            Umschalter(werte: Trainingstag.allCases.map { ($0, $0.name) }, aktiv: tag) { tag = $0 }
            VStack(spacing: 0) {
                ForEach(Array(l.enumerated()), id: \.element.id) { i, u in
                    if sortieren {
                        Zeile(t: u.name, hoehe: 46) {
                            pfeil(true, "\(u.name) nach oben") { schieben(i, -1) }.disabled(i == 0).opacity(i == 0 ? 0.3 : 1)
                            pfeil(false, "\(u.name) nach unten") { schieben(i, 1) }.disabled(i == l.count - 1).opacity(i == l.count - 1 ? 0.3 : 1)
                        }
                    } else {
                        Button { s.pfad.append(.anpassen(tag, u.id)) } label: { Zeile(t: u.name, hoehe: 46) { Ruhig("\(u.saetze) × \(u.min)–\(u.max)"); Zeichen(.weiter, 18) } }.buttonStyle(Tippen())
                    }
                }
                HStack {
                    Button { s.pfad.append(.hinzufuegen(tag)) } label: { HStack(spacing: 12) { Zeichen(.plus, 20); Text("Übung hinzufügen").font(.app(17)) }.frame(minHeight: 48) }.buttonStyle(Tippen())
                    Spacer()
                    if l.count > 1 { Textknopf(sortieren ? "Fertig" : "Sortieren") { withAnimation { sortieren.toggle() } } }
                }
                .overlay(alignment: .top) { Rectangle().fill(f.trenner).frame(height: 1) }
            }
            VStack(spacing: 0) {
                Button { s.pfad.append(.gyms) } label: { Zeile(t: "Gyms und Farben", unter: "Farbe je Gym, Farbintensität", hoehe: 58) { Zeichen(.weiter, 20) } }
                Button { s.pfad.append(.verbindungen) } label: { Zeile(t: "Verbindungen und Backup", unter: "Apple Health, Habits, Pulsmesser", hoehe: 58) { Zeichen(.weiter, 20) } }
                Zeile(t: "Wochenziel für die Serie") {
                    Stufen(name: "Wochenziel", wert: "\(s.daten.einstellungen.wochenziel)", weniger: { s.aendern { $0.einstellungen.wochenziel = max(1, $0.einstellungen.wochenziel - 1) } }, mehr: { s.aendern { $0.einstellungen.wochenziel = min(7, $0.einstellungen.wochenziel + 1) } })
                }
            }
            .buttonStyle(Tippen())
        }
    }
    private func pfeil(_ hoch: Bool, _ n: String, _ tun: @escaping () -> Void) -> some View {
        Button(action: tun) { Zeichen(.weiter, 20).rotationEffect(.degrees(hoch ? -90 : 90)).frame(width: 44, height: 44) }.buttonStyle(Tippen()).accessibilityLabel(n)
    }
    private func schieben(_ i: Int, _ r: Int) { withAnimation { s.aendern { d in if d.plan[tag].indices.contains(i + r) { d.plan[tag].swapAt(i, i + r) } } } }
}

struct UebungHinzufuegen: View {
    let tag: Trainingstag
    @EnvironmentObject private var s: Speicher
    @Environment(\.farben) private var f
    @State private var name = ""

    var body: some View {
        let da = s.daten.plan.alle.map(\.id)
        Rahmen {
            Zurueckzeile("Mein Plan")
            Titel("Übung hinzufügen")
            Raster {
                ForEach((Katalog.fuer(tag) + Katalog.fuer(tag == .ok ? .uk : .ok)).filter { !da.contains($0.id) }) { u in
                    Button { hinzu(u) } label: {
                        VStack(alignment: .leading, spacing: 0) {
                            Muskelbild(bild: u.bild, pulsieren: false).frame(height: 110).frame(maxWidth: .infinity)
                            Text(u.name).font(.app(16, .fett)).lineLimit(1).minimumScaleFactor(0.7).padding([.horizontal, .bottom], 12)
                        }
                        .padding(.top, 6).glas(24)
                    }
                    .buttonStyle(Tippen())
                }
            }
            Abschnitt("Eigene Übung")
            TextField("", text: $name, prompt: Text("Name der Übung").foregroundStyle(f.ruhig)).font(.app(17)).submitLabel(.done).padding(.horizontal, 18).frame(minHeight: 50).background(f.glas, in: Capsule()).onSubmit(eigene)
                .onChange(of: name) { _, n in if n.count > 30 { name = String(n.prefix(30)) } }
            Nebenknopf("Eigene Übung anlegen", tun: eigene).disabled(sauber.isEmpty).opacity(sauber.isEmpty ? 0.5 : 1)
        }
    }
    private var sauber: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private func eigene() { if !sauber.isEmpty { hinzu(Katalog.eigene(name: sauber)) } }
    private func hinzu(_ u: Uebung) {
        s.aendern { $0.plan[tag].append(u) }
        s.pfad.removeLast()
        if u.bild == nil { s.pfad.append(.anpassen(tag, u.id)) }
    }
}

struct UebungAnpassen: View {
    let tag: Trainingstag, id: String
    @EnvironmentObject private var s: Speicher
    @Environment(\.farben) private var f

    var body: some View {
        Rahmen {
            Zurueckzeile("Mein Plan")
            if let u = s.daten.plan[tag].first(where: { $0.id == id }) {
                HStack { Titel(u.name); Spacer(minLength: 0); Muskelbild(bild: u.bild).frame(width: 84, height: 84).padding(.vertical, -8) }
                if u.art != .koerper && u.varianten.isEmpty {
                    Umschalter(werte: [(.geraet, "Gerät"), (.frei, "Freie Gewichte")], aktiv: u.art) { a in setzen { $0.art = a } }
                    Ruhig(u.art == .geraet ? "Eigenes Gewicht in jedem Gym, im Verlauf umgerechnet." : "Ein Gewicht für alle Gyms.")
                }
                VStack(spacing: 0) {
                    Zeile(t: "Arbeitssätze") { Stufen(name: "Arbeitssätze", wert: "\(u.saetze)", weniger: { setzen { $0.saetze = max(1, $0.saetze - 1) } }, mehr: { setzen { $0.saetze = min(Daten.hoechstensSaetze, $0.saetze + 1) } }) }
                    Zeile(t: "Wiederholungen von") { Stufen(name: "Wiederholungen von", wert: "\(u.min)", weniger: { setzen { $0.min = max(1, $0.min - 1) } }, mehr: { setzen { $0.min = min(50, $0.min + 1); $0.max = max($0.max, $0.min) } }) }
                    Zeile(t: "Wiederholungen bis") { Stufen(name: "Wiederholungen bis", wert: "\(u.max)", weniger: { setzen { $0.max = max(1, $0.max - 1); $0.min = min($0.min, $0.max) } }, mehr: { setzen { $0.max = min(50, $0.max + 1) } }) }
                    Zeile(t: "Aufwärmsätze") { Stufen(name: "Aufwärmsätze", wert: "\(u.aufwaermen)", weniger: { setzen { $0.aufwaermen = max(0, $0.aufwaermen - 1) } }, mehr: { setzen { $0.aufwaermen = min(Daten.hoechstensAufwaermen, $0.aufwaermen + 1) } }) }
                    Zeile(t: "Gewichtsschritt") { Stufen(name: "Gewichtsschritt", wert: Format.zahl(u.schritt) + " kg", weniger: { schritt(u, -1) }, mehr: { schritt(u, 1) }) }
                }
                Ruhig("Haben alle Sätze \(u.max) Wdh., schlägt die App fürs nächste Mal einen Gewichtsschritt mehr vor.", 14)
                if u.art != .koerper {
                    Abschnitt(s.daten.gyms.isEmpty ? "Notiz" : "Notiz je Gym")
                    ForEach(s.daten.gyms.isEmpty ? [Gym(id: "", name: "", farbe: 0)] : s.daten.gyms) { g in
                        HStack(spacing: 10) {
                            if !g.name.isEmpty { Text(g.name).font(.app(16)).frame(width: 96, alignment: .leading).lineLimit(1) }
                            TextField("", text: Binding(get: { u.notizen[g.id] ?? "" }, set: { t in setzen { $0.notizen[g.id] = t.isEmpty ? nil : String(t.prefix(60)) } }), prompt: Text("z. B. Sitz 4, breiter Griff").foregroundStyle(f.ruhig))
                                .font(.app(16)).submitLabel(.done).padding(.horizontal, 16).frame(minHeight: 46).background(f.glas, in: Capsule())
                        }
                    }
                }
                Textknopf("Aus dem Plan entfernen") {
                    s.pfad.removeLast()
                    s.aendern { d in d.plan[tag].removeAll { $0.id == id } }
                }
                .frame(maxWidth: .infinity)
                Ruhig("Dein Verlauf bleibt erhalten.", 14).frame(maxWidth: .infinity)
            }
        }
    }
    private func schritt(_ u: Uebung, _ r: Int) {
        let l = [0.5, 1, 1.25, 2, 2.5, 5, 10], i = l.firstIndex { $0 >= u.schritt } ?? 4
        setzen { $0.schritt = l[min(l.count - 1, max(0, i + r))] }
    }
    private func setzen(_ tun: (inout Uebung) -> Void) {
        s.aendern { d in if let i = d.plan[tag].firstIndex(where: { $0.id == id }) { tun(&d.plan[tag][i]) } }
    }
}

struct Gymseite: View {
    @EnvironmentObject private var s: Speicher
    @Environment(\.farben) private var f
    @State private var sucht: String?
    @State private var weg: Gym?

    var body: some View {
        Rahmen {
            Zurueckzeile("Mein Plan")
            Titel("Gyms und Farben")
            if s.daten.gyms.isEmpty {
                Karte { farbzeile("Farbe der App", s.daten.einstellungen.farbe) { n in s.aendern { $0.einstellungen.farbe = n } } }
                Ruhig("Mit eigenen Gyms bekommt jedes seine Farbe und seine Gewichte. Bis zu drei sind möglich.")
            }
            ForEach(s.daten.gyms) { g in gym(g) }
            if s.daten.gyms.count < Daten.hoechstensGyms { Nebenknopf("Gym hinzufügen") { s.aendern { d in let vorher = d.gym, erstes = d.gyms.isEmpty; d.gymHinzu(""); if !erstes { d.gymWaehlen(vorher) } } } }
            VStack(alignment: .leading, spacing: 4) {
                HStack { Text("Farbintensität").font(.app(17)); Spacer(); if f.welt.regelbar { Ruhig("\(Int(s.daten.einstellungen.intensitaet)) %") } }
                Slider(value: Binding(get: { s.daten.einstellungen.intensitaet }, set: { v in s.aendern { $0.einstellungen.intensitaet = v } }), in: 40...100, step: 5).disabled(!f.welt.regelbar).accessibilityLabel("Farbintensität")
                HStack { Ruhig(f.welt.regelbar ? "sanft" : "Schwarz-Weiß hat keine Farbe zum Regeln", 14); Spacer(); if f.welt.regelbar { Ruhig("kräftig", 14) } }
            }
            if s.daten.gyms.count > 1 {
                Schalter(t: "Gym automatisch erkennen", unter: "Am Standort, sobald du die App öffnest", an: s.daten.einstellungen.gymErkennen) { an in
                    s.aendern { $0.einstellungen.gymErkennen = an }
                    if an { Task { await Standortdienst.shared.gymErkennen() } }
                }
            }
        }
        .alert("\(weg?.name ?? "Gym") entfernen?", isPresented: Binding(get: { weg != nil }, set: { if !$0 { weg = nil } })) {
            Button("Entfernen", role: .destructive) { if let g = weg { s.aendern { $0.gymEntfernen(g.id) } } }
            Button("Behalten", role: .cancel) {}
        } message: { Text("Deine Trainings dort bleiben gespeichert.") }
    }

    private func gym(_ g: Gym) -> some View {
        Karte {
            HStack {
                TextField("", text: Binding(get: { s.daten.gyms.first { $0.id == g.id }?.name ?? "" }, set: { t in setzen(g.id) { $0.name = String(t.prefix(16)) } }), prompt: Text("Name").foregroundStyle(f.ruhig)).font(.app(20, .mittel)).submitLabel(.done).accessibilityLabel("Name des Gyms").frame(minHeight: 44)
                    .onSubmit { if g.name.trimmingCharacters(in: .whitespaces).isEmpty { setzen(g.id) { $0.name = "Gym \((s.daten.gyms.firstIndex(of: g) ?? 0) + 1)" } } }
                Rundknopf(.kreuz, "\(g.name) entfernen", 18) { if s.daten.laufend != nil { s.meldung = "Beende zuerst dein Training." } else { weg = g } }.padding(.trailing, -10)
            }
            .overlay(alignment: .bottom) { Rectangle().fill(f.umriss).frame(height: 1) }
            farbzeile("Farbe", g.farbe) { n in s.aendern { d in d.gymWaehlen(d.laufend == nil ? g.id : d.gym); if let i = d.gyms.firstIndex(where: { $0.id == g.id }) { d.gyms[i].farbe = n } } }
            Button { merken(g) } label: {
                HStack(spacing: 8) { Zeichen(.ort, 18); Text(sucht == g.id ? "Standort wird gesucht" : g.breite == nil ? "Ich bin gerade hier" : "Standort gemerkt, neu setzen").font(.app(15)) }.foregroundStyle(f.ruhig).frame(minHeight: 40)
            }
            .buttonStyle(Tippen()).disabled(sucht != nil)
        }
    }
    private func farbzeile(_ t: String, _ aktiv: Int, _ waehlen: @escaping (Int) -> Void) -> some View {
        HStack(spacing: 0) {
            Ruhig(t)
            Spacer()
            ForEach(Farbwelt.allCases) { w in
                Button { waehlen(w.rawValue) } label: {
                    Circle().fill(w.punkt).overlay(Circle().strokeBorder(.white.opacity(0.75), lineWidth: 1.5)).frame(width: 24, height: 24)
                        .padding(4).overlay { if w.rawValue == aktiv { Circle().strokeBorder(f.linie, lineWidth: 2) } }.frame(width: 44, height: 44)
                }
                .buttonStyle(Tippen()).accessibilityLabel(w.name).accessibilityAddTraits(w.rawValue == aktiv ? .isSelected : [])
            }
        }
        .padding(.trailing, -8)
    }
    private func setzen(_ id: String, _ tun: (inout Gym) -> Void) { s.aendern { d in if let i = d.gyms.firstIndex(where: { $0.id == id }) { tun(&d.gyms[i]) } } }
    private func merken(_ g: Gym) {
        sucht = g.id
        Task {
            if let l = await Standortdienst.shared.ort() {
                setzen(g.id) { $0.breite = l.coordinate.latitude; $0.laenge = l.coordinate.longitude }
                if s.daten.gyms.filter({ $0.breite != nil }).count > 1 { s.aendern { $0.einstellungen.gymErkennen = true } }
            } else { s.meldung = Standortdienst.shared.verboten ? "Erlaube den Standort in den iPhone-Einstellungen unter Gym-Tracker." : "Der Standort wurde nicht gefunden. Versuch es noch einmal." }
            sucht = nil
        }
    }
}

struct Backupdatei: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data
    init(_ d: Data) { data = d }
    init(configuration c: ReadConfiguration) throws { data = c.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}

struct Verbindungen: View {
    @EnvironmentObject private var s: Speicher
    @EnvironmentObject private var health: Healthdienst
    @Environment(\.farben) private var f
    @State private var sichern: Backupdatei?
    @State private var einlesen = false
    @State private var gelesen: Daten?

    var body: some View {
        let e = s.daten.einstellungen
        Rahmen {
            Zurueckzeile("Mein Plan")
            Titel("Verbindungen")
            Abschnitt("Apple Health")
            VStack(spacing: 0) {
                Schalter(t: "Puls lesen", unter: "Verlauf und Erholung", an: e.pulsLesen) { v in umlegen { $0.pulsLesen = v } }
                Schalter(t: "Ruhepuls und Schlaf lesen", unter: "Auch HRV und Ausdauer", an: e.ruheLesen) { v in umlegen { $0.ruheLesen = v } }
                Schalter(t: "Körpergewicht lesen", an: e.gewichtLesen) { v in umlegen { $0.gewichtLesen = v } }
                Schalter(t: "Trainings speichern", unter: "Zählt dann für deine Aktivität", an: e.trainingSpeichern) { v in umlegen { $0.trainingSpeichern = v } }
            }
            Abschnitt("Pulsmesser")
            VStack(spacing: 0) {
                ForEach(Pulsmesser.allCases, id: \.self) { p in
                    Button { s.aendern { $0.einstellungen.pulsmesser = p } } label: {
                        Zeile(t: p.rawValue) { Circle().strokeBorder(p == e.pulsmesser ? f.linie : f.ruhig, lineWidth: p == e.pulsmesser ? 7 : 2).frame(width: 24, height: 24) }
                    }
                    .buttonStyle(Tippen()).accessibilityAddTraits(p == e.pulsmesser ? .isSelected : [])
                }
            }
            Ruhig(e.pulsmesser == .watch ? "Starte auf der Watch zusätzlich ein Krafttraining, sonst misst sie den Puls nur alle paar Minuten." : "Das iPhone zeichnet den Puls während des Trainings auf. Dafür müssen „Puls lesen“ und „Trainings speichern“ an sein.", 14)
            Abschnitt("Habits")
            if Habitsdienst.eingerichtet {
                Schalter(t: "Training automatisch abhaken", unter: s.daten.habitsOffen.isEmpty ? "Hakt „Gym“ für den Tag ab" : "Wird mit Internet nachgeholt", an: e.habits) { v in s.aendern { $0.einstellungen.habits = v }; s.abgleichen() }
            } else { Ruhig("Noch nicht eingerichtet.") }
            Abschnitt("Backup")
            HStack(spacing: 8) {
                knopf("Jetzt sichern") { do { sichern = Backupdatei(try Sicherung.kodieren(s.daten)) } catch { s.meldung = error.localizedDescription } }
                knopf("Einlesen") { einlesen = true }
            }
            Ruhig(e.letztesBackup.map { "Alle Trainings als Datei, zuletzt am \(Format.datum($0))" } ?? "Alle Trainings als eine Datei. Am besten in iCloud Drive ablegen.", 14)
        }
        .fileExporter(isPresented: Binding(get: { sichern != nil }, set: { if !$0 { sichern = nil } }), document: sichern, contentType: .json, defaultFilename: "Gym-Tracker \(Format.datum(Date(), "yyyy-MM-dd"))") { r in
            if case .success = r { s.aendern { $0.einstellungen.letztesBackup = Date() } }
        }
        .fileImporter(isPresented: $einlesen, allowedContentTypes: [.json]) { r in
            guard case .success(let url) = r else { return }
            let darf = url.startAccessingSecurityScopedResource()
            defer { if darf { url.stopAccessingSecurityScopedResource() } }
            do { gelesen = try Sicherung.lesen(Data(contentsOf: url)) } catch { s.meldung = "Diese Datei ist kein Backup vom Gym-Tracker." }
        }
        .alert("Backup mit \(gelesen?.trainings.count ?? 0) Trainings einlesen?", isPresented: Binding(get: { gelesen != nil }, set: { if !$0 { gelesen = nil } })) {
            Button("Ersetzen", role: .destructive) { if let g = gelesen { s.einlesen(g); s.meldung = "Backup eingelesen, \(g.trainings.count) Trainings." } }
            Button("Abbrechen", role: .cancel) {}
        } message: { Text("Deine \(s.daten.trainings.count) Trainings auf dem iPhone werden dadurch ersetzt.") }
    }
    private func umlegen(_ tun: (inout Einstellungen) -> Void) {
        s.aendern { tun(&$0.einstellungen) }
        Task {
            if await !health.erlauben() { s.meldung = "Apple Health hat nicht geantwortet." }
            await health.laden()
            await health.pulsNachholen()
        }
    }
    private func knopf(_ t: String, _ tun: @escaping () -> Void) -> some View {
        Button(action: tun) { Text(t).font(.app(16, .halbfett)).frame(maxWidth: .infinity, minHeight: 46).background(f.glas, in: Capsule()) }.buttonStyle(Tippen())
    }
}
