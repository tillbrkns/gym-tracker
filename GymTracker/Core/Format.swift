import Foundation

enum Format {
    static let locale = Locale(identifier: "en_GB")

    static func decimal(_ n: Double, digits: Int = 2) -> String {
        let f = pow(10.0, Double(digits)), r = (n * f).rounded() / f
        var s = String(format: "%.\(digits)f", r)
        if digits > 0 { while s.hasSuffix("0") { s.removeLast() }; if s.hasSuffix(".") { s.removeLast() } }
        return s.replacingOccurrences(of: "-", with: "−")
    }
    /// 24900 → 24,900
    static func grouped(_ n: Double) -> String {
        let s = String(Int(n.rounded()))
        var out = ""
        for (i, c) in s.enumerated() { if i > 0 && (s.count - i) % 3 == 0 && out != "-" { out.append(",") }; out.append(c) }
        return out
    }
    static func percent(_ p: Double) -> String {
        let r = p.rounded()
        return (r > 0 ? "+" : r < 0 ? "−" : "±") + decimal(abs(r), digits: 0) + "%"
    }
    static func workoutSet(_ s: WorkoutSet, extra: Bool = false) -> String {
        s.kilo > 0 ? decimal(s.kilo) + " kg" + (extra ? " extra" : "") + " × \(s.reps)" : Format.reps(s.reps)
    }
    static func reps(_ n: Int) -> String { n == 1 ? "1 rep" : "\(n) reps" }
    static func workouts(_ n: Int) -> String { n == 1 ? "1 workout" : "\(n) workouts" }
    static func short(_ s: WorkoutSet) -> String { s.kilo > 0 ? decimal(s.kilo) + " × \(s.reps)" : Format.reps(s.reps) }
    static func hours(_ min: Int) -> String { min < 60 ? "\(min) min" : "\(min / 60):" + String(format: "%02d", min % 60) + " h" }

    private static func formatter(_ pattern: String) -> DateFormatter {
        let f = DateFormatter(); f.locale = locale; f.dateFormat = pattern; return f
    }
    static func date(_ d: Date, _ pattern: String = "d MMMM") -> String { formatter(pattern).string(from: d) }
    static func clock(_ d: Date) -> String { date(d, "H:mm") }

    /// "today", "yesterday", "Monday", otherwise "12 December"
    static func lastDone(_ d: Date, today: Date = Date(), calendar: Calendar = .mondayFirst) -> String {
        let t = calendar.dateComponents([.day], from: calendar.startOfDay(for: d), to: calendar.startOfDay(for: today)).day ?? 0
        switch t {
        case ...0: return "last done today"
        case 1: return "last done yesterday"
        case 2...6: return "last done " + date(d, "EEEE")
        default: return "last done " + date(d)
        }
    }

    /// Reads input such as "62.5" or "62,5". At most 999.
    static func weight(_ s: String) -> Double? {
        let t = s.replacingOccurrences(of: ",", with: ".").trimmingCharacters(in: .whitespaces)
        guard let n = Double(t), n.isFinite, n >= 0 else { return nil }
        return min(999, (n * 100).rounded() / 100)
    }
    /// Digits and one decimal separator only, at most three digits before and two after it.
    /// Keeps a typed comma as it is, because rewriting the text while typing can swallow the next digit.
    static func sanitized(_ s: String, allowsDecimals: Bool = true) -> String {
        var whole = "", fraction: String?, separator = "."
        for c in s {
            if c.isASCII && c.isNumber { if fraction != nil { if fraction!.count < 2 { fraction!.append(c) } } else if whole.count < 3 { whole.append(c) } }
            else if (c == "," || c == ".") && allowsDecimals && fraction == nil { fraction = ""; separator = String(c) }
        }
        return fraction.map { (whole.isEmpty ? "0" : whole) + separator + $0 } ?? whole
    }
}
