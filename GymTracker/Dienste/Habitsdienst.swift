import Foundation

/// Hakt „gym“ in der Habits-App ab, sobald ein Training fertig ist. Ohne Internet wird es später nachgeholt.
@MainActor enum Habitsdienst {
    static var eingerichtet: Bool { !HabitsZugang.url.isEmpty && !HabitsZugang.secret.isEmpty }
    private static var laeuft = false

    static func tag(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.calendar = Calendar(identifier: .gregorian)
        f.timeZone = TimeZone(identifier: "Europe/Berlin")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: d)
    }

    static func nachholen() async {
        guard eingerichtet, !laeuft, Speicher.shared.daten.einstellungen.habits else { return }
        laeuft = true
        defer { laeuft = false }
        for t in Speicher.shared.daten.habitsOffen {
            guard await abhaken(t) else { return }
            Speicher.shared.aendern { $0.habitsOffen.removeAll { $0 == t } }
        }
    }

    /// `habits_patch_day` ergänzt nur dieses eine Häkchen, alle anderen des Tages bleiben.
    private static func abhaken(_ tag: String) async -> Bool {
        guard let url = URL(string: HabitsZugang.url + "/rest/v1/rpc/habits_patch_day") else { return false }
        var r = URLRequest(url: url, timeoutInterval: 15)
        r.httpMethod = "POST"
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        r.setValue(HabitsZugang.anonKey, forHTTPHeaderField: "apikey")
        if HabitsZugang.anonKey.hasPrefix("eyJ") { r.setValue("Bearer " + HabitsZugang.anonKey, forHTTPHeaderField: "Authorization") }
        r.httpBody = try? JSONSerialization.data(withJSONObject: ["p_secret": HabitsZugang.secret, "p_day": tag, "p_patch": ["c": ["gym": true]]])
        guard let (_, antwort) = try? await URLSession.shared.data(for: r), let h = antwort as? HTTPURLResponse else { return false }
        return (200..<300).contains(h.statusCode)
    }
}
