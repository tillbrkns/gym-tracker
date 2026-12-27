import Foundation

/// Alle Übungen mit Bild. Die Auswahl der Bilder stammt von Till.
enum Katalog {
    static let startplan = Plan(
        ok: ["schraeg", "butterfly", "latzug", "rudern", "reverse", "seitheben", "trizeps", "bizeps", "crunch"].map(uebung),
        uk: ["presse", "strecker", "beuger", "rdl", "waden", "beinheben"].map(uebung))

    static func fuer(_ tag: Trainingstag) -> [Uebung] { tag == .ok ? ok : uk }

    static let ok: [Uebung] = [
        Uebung(id: "schraeg", name: "Schrägbank", bild: "schraeg", art: .frei, muskeln: ["Brust"]),
        Uebung(id: "butterfly", name: "Butterfly", bild: "butterfly", art: .geraet, muskeln: ["Brust"]),
        Uebung(id: "latzug", name: "Latzug", bild: "latzug", art: .geraet, muskeln: ["Rücken"]),
        Uebung(id: "rudern", name: "Rudern", bild: "rudern", art: .geraet, muskeln: ["Rücken"], varianten: [
            Variante(name: "Rudern am Kabel", art: .geraet), Variante(name: "Rudern an der Maschine", art: .geraet),
            Variante(name: "Rudern mit T-Bar", art: .geraet), Variante(name: "Rudern mit Langhantel", art: .frei)]),
        Uebung(id: "reverse", name: "Butterfly reverse", bild: "reverse", art: .geraet, muskeln: ["Schultern"]),
        Uebung(id: "seitheben", name: "Seitheben", bild: "seitheben", art: .frei, schritt: 1, muskeln: ["Schultern"]),
        Uebung(id: "trizeps", name: "Trizeps am Kabel", bild: "trizeps", art: .geraet, muskeln: ["Arme"]),
        Uebung(id: "bizeps", name: "Bizeps", bild: "bizeps", art: .frei, schritt: 1, muskeln: ["Arme"]),
        Uebung(id: "crunch", name: "Crunches", bild: "crunch", art: .geraet, bauch: true, min: 15, max: 20, muskeln: ["Bauch"]),
        Uebung(id: "bank", name: "Bankdrücken", bild: "bank", art: .frei, muskeln: ["Brust"]),
        Uebung(id: "schulter", name: "Schulterdrücken", bild: "schulter", art: .geraet, muskeln: ["Schultern"]),
    ]

    static let uk: [Uebung] = [
        Uebung(id: "presse", name: "Beinpresse", bild: "presse", art: .geraet, muskeln: ["Beine vorn"]),
        Uebung(id: "strecker", name: "Beinstrecker", bild: "strecker", art: .geraet, muskeln: ["Beine vorn"]),
        Uebung(id: "beuger", name: "Beinbeuger", bild: "beuger", art: .geraet, muskeln: ["Beine hinten"]),
        Uebung(id: "rdl", name: "Rumänisches Kreuzheben", bild: "rdl", art: .frei, muskeln: ["Beine hinten"]),
        Uebung(id: "waden", name: "Wadenheben", bild: "waden", art: .geraet, muskeln: ["Waden"]),
        Uebung(id: "beinheben", name: "Leg Raises", bild: "beinheben", art: .koerper, bauch: true, min: 15, max: 20, muskeln: ["Bauch"]),
    ]

    static func uebung(_ id: String) -> Uebung { (ok + uk).first { $0.id == id }! }
    static let muskelgruppen = ["Rücken", "Brust", "Schultern", "Arme", "Beine vorn", "Beine hinten", "Waden", "Bauch"]

    static func eigene(name: String) -> Uebung {
        Uebung(id: "eigen-" + UUID().uuidString.prefix(8).lowercased(), name: name, bild: nil, art: .geraet)
    }
}
