import Foundation

/// Datenmodell. Bewusst ohne SwiftUI, damit es später unverändert in die Habits-App passt.

enum Trainingstag: String, Codable, CaseIterable, Hashable {
    case ok, uk
    var name: String { self == .ok ? "Oberkörper" : "Unterkörper" }
}

enum Uebungsart: String, Codable, Hashable {
    /// Gewicht unterscheidet sich je Gym und Maschine
    case geraet
    /// Hanteln: ein Gewicht für alle Gyms
    case frei
    /// Körpergewicht, Zusatzgewicht möglich
    case koerper
}

struct Satz: Codable, Hashable {
    /// nil = noch nichts eingetragen
    var gewicht: Double?
    var wdh: Int
    var fertig = false

    var kilo: Double { gewicht ?? 0 }
}

struct Aufwaermsatz: Codable, Hashable {
    var gewicht: Double?
    var wdh: Int?
    var leer: Bool { gewicht == nil && wdh == nil }
}

/// Eine Übung an einer bestimmten Maschine innerhalb eines Trainings.
struct Eintrag: Codable, Hashable, Identifiable {
    var id = UUID()
    var uebung: String
    var name: String
    var variante: String?
    var gym: String
    var maschine: Int = 1
    var art: Uebungsart
    var bauch = false
    var saetze: [Satz]
    var aufwaermen: [Aufwaermsatz] = []

    var fertige: [Satz] { saetze.filter(\.fertig) }
    var allesFertig: Bool { !saetze.isEmpty && saetze.allSatisfy(\.fertig) }
    /// Übung samt Variante. Varianten haben getrennte Werte.
    var reihe: String { Reihe.schluessel(uebung, variante) }
}

enum Reihe {
    static func schluessel(_ uebung: String, _ variante: String?) -> String { uebung + "|" + (variante ?? "") }
}

struct Training: Codable, Hashable, Identifiable {
    var id = UUID()
    var tag: Trainingstag
    var gym: String
    var start: Date
    var ende: Date?
    /// Zeitpunkt des letzten abgehakten Satzes. Nur intern, um ein vergessenes Training sinnvoll zu beenden.
    var letzterSatz: Date?
    var gefuehlVorher: Int?
    var gefuehlNachher: Int?
    var eintraege: [Eintrag] = []

    var minuten: Int { max(1, Int(((ende ?? letzterSatz ?? start).timeIntervalSince(start) / 60).rounded())) }
    var bewegt: Double { eintraege.reduce(0) { $0 + $1.fertige.reduce(0) { $0 + $1.kilo * Double($1.wdh) } } }
    var satzzahl: Int { eintraege.reduce(0) { $0 + $1.fertige.count } }
}

struct Variante: Codable, Hashable {
    var name: String
    var art: Uebungsart
}

struct Uebung: Codable, Hashable, Identifiable {
    var id: String
    var name: String
    /// Name des Muskelbilds, nil bei eigenen Übungen
    var bild: String?
    var art: Uebungsart
    var bauch = false
    var saetze = 2
    var min = 8
    var max = 12
    var aufwaermen = 0
    var schritt = 2.5
    var muskeln: [String] = []
    var varianten: [Variante] = []
    /// Notiz je Gym, z. B. „Sitz 4, breiter Griff“
    var notizen: [String: String] = [:]

    func art(variante: String?) -> Uebungsart { varianten.first { $0.name == variante }?.art ?? art }
}

struct Gym: Codable, Hashable, Identifiable {
    var id: String
    var name: String
    var farbe: Int
    var breite: Double?
    var laenge: Double?
}

struct Auszeit: Codable, Hashable, Identifiable {
    enum Grund: String, Codable, CaseIterable { case urlaub = "Urlaub", krankheit = "Krankheit" }
    var id = UUID()
    var von: Date
    var bis: Date
    var grund: Grund
}

enum Pulsmesser: String, Codable, CaseIterable {
    case watch = "Apple Watch", airpods = "AirPods Pro 3", brustgurt = "Brustgurt"
}

struct Einstellungen: Codable, Hashable {
    /// Farbe, solange kein Gym angelegt ist
    var farbe = 0
    /// 40 bis 100
    var intensitaet = 100.0
    var gymErkennen = false
    var wochenziel = 4
    var pulsLesen = false
    var ruheLesen = false
    var gewichtLesen = false
    var trainingSpeichern = false
    var pulsmesser = Pulsmesser.watch
    var habits = true
    var pose = 0
    var letztesBackup: Date?
}

struct Plan: Codable, Hashable {
    var ok: [Uebung]
    var uk: [Uebung]
    subscript(tag: Trainingstag) -> [Uebung] {
        get { tag == .ok ? ok : uk }
        set { if tag == .ok { ok = newValue } else { uk = newValue } }
    }
    var alle: [Uebung] { ok + uk }
    func uebung(_ id: String) -> Uebung? { alle.first { $0.id == id } }
}

struct Daten: Codable, Hashable {
    static let version = 1
    var version = Daten.version
    var trainings: [Training] = []
    var laufend: Training?
    var offeneUebung: String?
    var plan = Katalog.startplan
    var gyms: [Gym] = []
    var gym = ""
    /// Namen für weitere Maschinen, Schlüssel: Reihe + „|“ + Maschine
    var maschinen: [String: String] = [:]
    var auszeiten: [Auszeit] = []
    var einstellungen = Einstellungen()
    /// Puls je Training, aus Apple Health geholt und hier behalten
    var puls: [UUID: Pulsverlauf] = [:]
    /// Tage (JJJJ-MM-TT), die noch in Habits abgehakt werden müssen
    var habitsOffen: [String] = []
    /// Trainings, die schon in Apple Health stehen
    var inHealth: Set<UUID> = []
}
