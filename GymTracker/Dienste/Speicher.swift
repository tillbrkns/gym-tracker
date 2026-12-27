import SwiftUI

/// Seiten, die sich über einen Bereich schieben
enum Seite: Hashable {
    case liste, satz(String), geschafft(UUID)
    case plan, anpassen(Trainingstag, String), hinzufuegen(Trainingstag), gyms, verbindungen
    case uebung(String), trainings, training(UUID)
    case puls(UUID)
}

enum Bereich: String, CaseIterable { case training = "Training", verlauf = "Verlauf", koerper = "Körper", erfolge = "Erfolge" }

/// Hält alle Daten und schreibt jede Änderung sofort auf das iPhone.
@MainActor final class Speicher: ObservableObject {
    static let shared = Speicher()

    @Published private(set) var daten: Daten
    @Published var bereich = Bereich.training
    @Published var pfad: [Seite] = []
    @Published var meldung: String?
    private(set) var auswertung: Auswertung

    private let sicherung: Sicherung?
    private let reihe = DispatchQueue(label: "gymtracker.speichern", qos: .userInitiated)

    init() {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-beispiel") || ProcessInfo.processInfo.arguments.contains("-leer") {
            let d = ProcessInfo.processInfo.arguments.contains("-leer") ? Daten() : Beispiel.daten()
            sicherung = nil
            daten = d
            auswertung = Auswertung(trainings: d.trainings, plan: d.plan)
            return
        }
        #endif
        let s = Sicherung(ordner: URL.applicationSupportDirectory.appendingPathComponent("GymTracker"))
        var d = s.laden() ?? Daten()
        d.einstellungen.pose = (d.einstellungen.pose + 1) % 3
        sicherung = s
        daten = d
        auswertung = Auswertung(trainings: d.trainings, plan: d.plan)
        /// Nach Schließen oder Absturz geht es an derselben Stelle weiter.
        if d.laufend != nil, d.laufend?.ende == nil, !d.vergessen() {
            pfad = [.liste]
            if let u = d.offeneUebung, d.eintrag(u) != nil { pfad.append(.satz(u)) }
        }
        schreiben()
    }

    func aendern(_ f: (inout Daten) -> Void) {
        var neu = daten
        f(&neu)
        guard neu != daten else { return }
        let alt = daten
        daten = neu
        if alt.trainings != neu.trainings || alt.plan != neu.plan { auswertung = Auswertung(trainings: neu.trainings, plan: neu.plan) }
        schreiben()
    }

    private func schreiben() {
        guard let sicherung else { return }
        let d = daten
        reihe.async {
            do { try sicherung.schreiben(d) } catch {
                Task { @MainActor in Speicher.shared.meldung = "Speichern hat nicht geklappt: \(error.localizedDescription)" }
            }
        }
    }
    /// Wartet, bis alles auf dem iPhone liegt
    func abwarten() { reihe.sync {} }

    var farben: Farben { Farben(daten.farbe, intensitaet: daten.einstellungen.intensitaet) }
    var mehrereGyms: Bool { daten.gyms.count > 1 }
    func gymName(_ id: String) -> String { daten.gyms.first { $0.id == id }?.name ?? (id.isEmpty ? "Ohne Gym" : "Früheres Gym") }

    /// „Gym 1“, „Gym 1, Hammer“ oder „Freie Gewichte“
    func maschinenName(_ reihe: String, _ schluessel: String) -> String {
        if schluessel == "frei" { return "Freie Gewichte" }
        let t = schluessel.split(separator: "#", omittingEmptySubsequences: false).map(String.init)
        let nummer = Int(t.last ?? "1") ?? 1, eigen = daten.maschinen[reihe + "|" + schluessel]
        let teile = [daten.gyms.count > 1 || !(t.first ?? "").isEmpty ? gymName(t.first ?? "") : nil, eigen ?? (nummer > 1 ? "Maschine \(nummer)" : nil)].compactMap { $0 }
        return teile.isEmpty ? "Wie immer" : teile.joined(separator: ", ")
    }

    // MARK: Training abschließen

    func abschliessen(gefuehl: Int) {
        var id: UUID?
        aendern { d in
            id = d.abschliessen(gefuehl: gefuehl)
            if let id, d.einstellungen.habits, Habitsdienst.eingerichtet, let t = d.trainings.first(where: { $0.id == id }) {
                let tag = Habitsdienst.tag(t.start)
                if !d.habitsOffen.contains(tag) { d.habitsOffen.append(tag) }
            }
        }
        guard let id else { return }
        pfad = [.geschafft(id)]
        abgleichen()
        Task { await Healthdienst.shared.beenden(id) }
    }

    /// Holt alles nach, was offline oder verspätet war
    func abgleichen() {
        Task {
            await Habitsdienst.nachholen()
            await Healthdienst.shared.pulsNachholen()
        }
    }

    // MARK: Backup

    func backupDatei() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Gym-Tracker \(Format.datum(Date(), "yyyy-MM-dd")).json")
        try Sicherung.kodieren(daten).write(to: url, options: .atomic)
        return url
    }
    func einlesen(_ d: Daten) {
        pfad = []
        aendern { $0 = d }
    }
}
