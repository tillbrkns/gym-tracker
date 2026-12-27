import Foundation

struct Pulswert: Codable, Hashable { var zeit: Date; var puls: Double }

/// Puls eines Trainings, zugeordnet nur über Beginn und Ende.
struct Pulsverlauf: Codable, Hashable {
    /// nach Zeit sortiert
    var werte: [Pulswert]

    var schnitt: Int {
        guard werte.count > 1 else { return Int(werte.first?.puls ?? 0) }
        var summe = 0.0, dauer = 0.0
        for (a, b) in zip(werte, werte.dropFirst()) {
            let d = min(120, b.zeit.timeIntervalSince(a.zeit))
            summe += (a.puls + b.puls) / 2 * d; dauer += d
        }
        return Int((dauer > 0 ? summe / dauer : werte.reduce(0) { $0 + $1.puls } / Double(werte.count)).rounded())
    }
    var hoechster: Pulswert? { werte.max { $0.puls < $1.puls } }

    /// Die höchsten Stellen, mindestens fünf Minuten auseinander
    func spitzen(_ n: Int = 3) -> [Pulswert] {
        var out: [Pulswert] = []
        for w in werte.sorted(by: { ($0.puls, $1.zeit) > ($1.puls, $0.zeit) }) where out.allSatisfy({ abs($0.zeit.timeIntervalSince(w.zeit)) >= 300 }) {
            out.append(w)
            if out.count == n { break }
        }
        return out
    }

    func bei(_ d: Date) -> Double? {
        guard let i = werte.firstIndex(where: { $0.zeit >= d }) else { return nil }
        if i == 0 { return werte[0].zeit.timeIntervalSince(d) < 1 ? werte[0].puls : nil }
        let a = werte[i - 1], b = werte[i], l = b.zeit.timeIntervalSince(a.zeit)
        /// Bei großen Lücken wäre der Wert geraten.
        guard l <= 45 else { return nil }
        return l > 0 ? a.puls + (b.puls - a.puls) * d.timeIntervalSince(a.zeit) / l : b.puls
    }

    /// Wie weit der Puls nach den Spitzen in einer Minute sinkt, im Schnitt
    var erholung: Int? {
        let l = spitzen(5).compactMap { s in bei(s.zeit.addingTimeInterval(60)).map { s.puls - $0 } }.filter { $0 > 0 }
        return l.count < 2 ? nil : Int((l.reduce(0, +) / Double(l.count)).rounded())
    }

    /// Für die Speicherung auf höchstens n Werte ausdünnen, Spitzen bleiben erhalten
    func ausgeduennt(_ n: Int = 400) -> Pulsverlauf {
        guard werte.count > n else { return self }
        let g = Double(werte.count) / Double(n)
        return Pulsverlauf(werte: (0..<n).compactMap { i in werte[Int(Double(i) * g)..<min(werte.count, Int(Double(i + 1) * g))].max { $0.puls < $1.puls } })
    }
}
