import Foundation

enum Format {
    static let deutsch = Locale(identifier: "de_DE")

    static func zahl(_ n: Double, stellen: Int = 2) -> String {
        let f = pow(10.0, Double(stellen)), r = (n * f).rounded() / f
        var s = String(format: "%.\(stellen)f", r)
        if stellen > 0 { while s.hasSuffix("0") { s.removeLast() }; if s.hasSuffix(".") { s.removeLast() } }
        return s.replacingOccurrences(of: ".", with: ",").replacingOccurrences(of: "-", with: "−")
    }
    /// 24900 → 24.900
    static func gross(_ n: Double) -> String {
        let s = String(Int(n.rounded()))
        var out = ""
        for (i, c) in s.enumerated() { if i > 0 && (s.count - i) % 3 == 0 && out != "-" { out.append(".") }; out.append(c) }
        return out
    }
    static func prozent(_ p: Double) -> String {
        let r = p.rounded()
        return (r > 0 ? "+" : r < 0 ? "−" : "±") + zahl(abs(r), stellen: 0) + " %"
    }
    static func satz(_ s: Satz, extra: Bool = false) -> String {
        s.kilo > 0 ? zahl(s.kilo) + " kg" + (extra ? " extra" : "") + " × \(s.wdh)" : "\(s.wdh) Wdh."
    }
    static func kurz(_ s: Satz) -> String { s.kilo > 0 ? zahl(s.kilo) + " × \(s.wdh)" : "\(s.wdh) Wdh." }
    static func stunden(_ min: Int) -> String { min < 60 ? "\(min) min" : "\(min / 60):" + String(format: "%02d", min % 60) + " h" }

    private static func form(_ muster: String) -> DateFormatter {
        let f = DateFormatter(); f.locale = deutsch; f.dateFormat = muster; return f
    }
    static func datum(_ d: Date, _ muster: String = "d. MMMM") -> String { form(muster).string(from: d) }
    static func uhr(_ d: Date) -> String { datum(d, "H:mm") }

    /// „heute“, „gestern“, „Montag“, sonst „12. Dezember“
    static func zuletzt(_ d: Date, heute: Date = Date(), kalender: Calendar = .montags) -> String {
        let t = kalender.dateComponents([.day], from: kalender.startOfDay(for: d), to: kalender.startOfDay(for: heute)).day ?? 0
        switch t {
        case ...0: return "zuletzt heute"
        case 1: return "zuletzt gestern"
        case 2...6: return "zuletzt " + datum(d, "EEEE")
        default: return "zuletzt am " + datum(d)
        }
    }

    /// Eingabe wie „62,5“ lesen. Höchstens 999.
    static func gewicht(_ s: String) -> Double? {
        let t = s.replacingOccurrences(of: ",", with: ".").trimmingCharacters(in: .whitespaces)
        guard let n = Double(t), n.isFinite, n >= 0 else { return nil }
        return min(999, (n * 100).rounded() / 100)
    }
    /// Nur Ziffern und ein Komma, höchstens drei Stellen davor und zwei danach
    static func eingabe(_ s: String, komma: Bool = true) -> String {
        var vor = "", nach: String?
        for c in s {
            if c.isASCII && c.isNumber { if nach != nil { if nach!.count < 2 { nach!.append(c) } } else if vor.count < 3 { vor.append(c) } }
            else if (c == "," || c == ".") && komma && nach == nil { nach = "" }
        }
        return nach.map { (vor.isEmpty ? "0" : vor) + "," + $0 } ?? vor
    }
}
