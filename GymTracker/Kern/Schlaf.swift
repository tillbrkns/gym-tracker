import Foundation

enum Schlaf {
    /// Gesamtdauer in Stunden. Überlappende Abschnitte, etwa von iPhone und Watch, zählen nur einmal.
    static func stunden(_ l: [DateInterval]) -> Double {
        var summe = 0.0, ende = Date.distantPast
        for i in l.sorted(by: { $0.start < $1.start }) where i.end > ende {
            summe += i.end.timeIntervalSince(max(i.start, ende))
            ende = i.end
        }
        return summe / 3600
    }
}

struct Messreihe: Hashable {
    /// Wochenwerte, älteste zuerst
    var werte: [Double]
    var jetzt: Double? { werte.last }
    var damals: Double? { werte.count > 1 ? werte.first : nil }
}
