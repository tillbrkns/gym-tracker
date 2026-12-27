import SwiftUI

struct Startseite: View {
    @EnvironmentObject private var s: Speicher
    @EnvironmentObject private var health: Healthdienst
    @Environment(\.farben) private var f
    @State private var frage: Trainingstag?
    @State private var leichter = false
    @State private var vergessenZu = false

    private var d: Daten { s.daten }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Ruhig(Format.datum(Date(), "EEEE, d. MMMM"))
                    Titel("Was ist heute dran?")
                }
                Spacer(minLength: 0)
                Rundknopf(.regler, "Plan und Einstellungen", 24) { s.pfad = [.plan] }.padding(.trailing, -10)
            }
            Gymauswahl()
            Spacer(minLength: 0)
            karte(.ok)
            karte(.uk)
        }
        .padding(.horizontal, 22).padding(.top, 8).padding(.bottom, 14)
        .safeAreaInset(edge: .bottom, spacing: 0) { Bereichsleiste(aktiv: .training) }
        .background {
            ZStack {
                Hintergrund()
                GeometryReader { g in
                    Figur(pose: d.einstellungen.pose).frame(width: g.size.width * 1.28).position(x: g.size.width / 2, y: g.size.height * 0.56)
                }
                .ignoresSafeArea()
            }
        }
        .overlay {
            if let t = frage {
                Fenster {
                    Fenstertitel("Wie fühlst du dich vor dem Training?")
                    Gefuehlsskala { n in antwort(t, n) }
                    Textknopf("Zurück") { withAnimation { frage = nil } }
                }
            } else if leichter {
                Fenster {
                    Fenstertitel("Heute leichter?")
                    Text("Du hast nur \(Format.stunden(Int(((health.letzteNacht ?? 0) * 60).rounded()))) geschlafen. Weniger Gewicht oder ein Satz weniger ist heute völlig okay.")
                        .font(.app(17)).multilineTextAlignment(.center).lineSpacing(3)
                    Hauptknopf("Weiter") { leichter = false; s.pfad = [.liste] }
                }
            } else if d.vergessen(), !vergessenZu, let t = d.laufend {
                vergessen(t)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: frage)
    }

    private func karte(_ t: Trainingstag) -> some View {
        let laeuft = d.laufend?.tag == t, hell = d.alsNaechstes == t
        return Button { tippen(t) } label: {
            HStack {
                VStack(alignment: .leading, spacing: 5) {
                    Text(t.name).font(.app(33, .fett, zu: .title)).tracking(-1.1).lineLimit(1).minimumScaleFactor(0.8)
                    Ruhig(laeuft ? "Training fortsetzen, \(d.fertigeUebungen) von \(d.heutige.count) fertig" : d.laufend != nil ? "nach diesem Training" : zuletzt(t), 16).lineLimit(1).minimumScaleFactor(0.8)
                }
                Spacer(minLength: 0)
                Zeichen(.weiter, 22).opacity(0.7)
            }
            .padding(.horizontal, 28).frame(height: 118)
            .background {
                let form = RoundedRectangle(cornerRadius: 38, style: .continuous)
                ZStack {
                    form.fill(t == .ok ? f.ober : f.unter).opacity(0.6)
                    if hell { form.fill(.white.opacity(0.13)); form.strokeBorder(.white.opacity(0.5), lineWidth: 22).blur(radius: 16) }
                    form.strokeBorder(.white.opacity(0.6), lineWidth: 6).blur(radius: 6)
                    form.strokeBorder(LinearGradient(stops: [.init(color: .white, location: 0), .init(color: .white.opacity(0.35), location: 0.3), .init(color: .white.opacity(0.12), location: 0.55), .init(color: .white.opacity(0.9), location: 1)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1.5)
                }
                .clipShape(form)
                .background { if hell { form.strokeBorder(.white.opacity(0.5), lineWidth: 6).blur(radius: 14) } }
            }
        }
        .buttonStyle(Tippen())
        .accessibilityHint(hell && !laeuft ? "Als Nächstes dran" : "")
    }

    private func zuletzt(_ t: Trainingstag) -> String {
        s.auswertung.trainings.last { $0.tag == t }.map { Format.zuletzt($0.start) } ?? "noch kein Training"
    }

    private func tippen(_ t: Trainingstag) {
        if let l = d.laufend {
            if l.tag == t { s.aendern { $0.offeneUebung = nil }; s.pfad = [.liste] } else { s.meldung = "Dein \(l.tag.name)-Training läuft noch. Beende es zuerst." }
        } else if d.plan[t].isEmpty { s.meldung = "Dein Plan für \(t.name) ist noch leer. Füge zuerst Übungen hinzu."; s.pfad = [.plan, .hinzufuegen(t)] }
        else { frage = t }
    }

    private func antwort(_ t: Trainingstag, _ n: Int) {
        guard frage != nil else { return }
        s.aendern { $0.beginnen(t, gefuehl: n) }
        frage = nil
        if let start = s.daten.laufend?.start { Task { await health.beginnen(start) } }
        if n < 3, let schlaf = health.letzteNacht, schlaf < 6 { leichter = true } else { s.pfad = [.liste] }
    }

    private func vergessen(_ t: Training) -> some View {
        Fenster {
            Fenstertitel("Training vergessen?")
            Text("\(t.tag.name) von \(Format.datum(t.start, "EEEE, d. MMMM")) läuft noch.").font(.app(17)).multilineTextAlignment(.center)
            if let l = t.letzterSatz, d.hatSaetze {
                Hauptknopf("Um \(Format.uhr(t.ende ?? l)) Uhr beenden") {
                    s.aendern { d in _ = d.enden(jetzt: t.ende ?? l) }
                    s.pfad = [.liste]
                }
                Textknopf("Weitertrainieren") { vergessenZu = true; s.pfad = [.liste] }
            } else {
                Hauptknopf("Neu anfangen") { s.aendern { $0.verwerfen() }; Task { await health.verwerfen() } }
            }
        }
    }
}

/// 1 bis 5, ohne Smileys
struct Gefuehlsskala: View {
    let waehlen: (Int) -> Void
    static let worte = ["", "schlecht", "mäßig", "okay", "gut", "sehr gut"]
    @Environment(\.farben) private var f
    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                ForEach(1...5, id: \.self) { n in
                    Button { waehlen(n) } label: {
                        Text("\(n)").font(.app(27, .mittel)).frame(maxWidth: .infinity, minHeight: 66).background(f.feld, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    }
                    .buttonStyle(Tippen()).accessibilityLabel("\(n) von 5, \(Self.worte[n])")
                }
            }
            HStack { Ruhig("1 = schlecht"); Spacer(); Ruhig("5 = sehr gut") }
        }
    }
}

/// Bis zu drei Gyms, freiwillig
private struct Gymauswahl: View {
    @EnvironmentObject private var s: Speicher
    @Environment(\.farben) private var f
    @State private var neu = false
    @State private var name = ""
    @FocusState private var tippt: Bool

    var body: some View {
        Group {
            if neu {
                HStack(spacing: 4) {
                    TextField("Name des Gyms", text: $name, prompt: Text("Name des Gyms").foregroundStyle(f.ruhig)).font(.app(17)).focused($tippt).submitLabel(.done).onSubmit(sichern)
                        .onChange(of: name) { _, n in if n.count > 16 { name = String(n.prefix(16)) } }
                    Rundknopf(.kreuz, "Abbrechen") { neu = false }
                    Rundknopf(.haken, "Gym speichern", tun: sichern).foregroundStyle(f.knopfschrift).background(f.knopf, in: Circle())
                }
                .padding(.leading, 18).padding([.vertical, .trailing], 4).background(f.glas, in: Capsule())
            } else if s.daten.gyms.isEmpty {
                Button { anfangen() } label: { HStack(spacing: 8) { Zeichen(.plus, 20); Text("Gym hinzufügen").font(.app(16)) }.foregroundStyle(f.ruhig).frame(minHeight: 52) }.buttonStyle(Tippen())
            } else {
                HStack(spacing: 0) {
                    ForEach(s.daten.gyms) { g in
                        Button { s.aendern { $0.gymWaehlen(g.id) } } label: {
                            Text(g.name).font(.app(16, .mittel)).lineLimit(1).foregroundStyle(g.id == s.daten.gym ? f.knopfschrift : f.schrift).padding(.horizontal, 8)
                                .frame(maxWidth: .infinity, minHeight: 44).background(g.id == s.daten.gym ? f.knopf : .clear, in: Capsule())
                        }
                        .buttonStyle(Tippen()).accessibilityAddTraits(g.id == s.daten.gym ? .isSelected : [])
                    }
                    if s.daten.gyms.count < Daten.hoechstensGyms { Rundknopf(.plus, "Weiteres Gym hinzufügen") { anfangen() } }
                }
                .padding(4).background(f.glas, in: Capsule())
            }
        }
        .frame(minHeight: 52)
    }
    private func anfangen() { name = ""; neu = true; tippt = true }
    private func sichern() { s.aendern { $0.gymHinzu(name) }; neu = false }
}
