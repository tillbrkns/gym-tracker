import Foundation

/// Ticks "gym" in the Habits app as soon as a workout is finished. Without internet this is retried later.
@MainActor enum HabitsService {
    static var isConfigured: Bool { !HabitsCredentials.url.isEmpty && !HabitsCredentials.secret.isEmpty }
    private static var isRunning = false

    static func day(_ d: Date) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.calendar = Calendar(identifier: .gregorian)
        f.timeZone = TimeZone(identifier: "Europe/Berlin")
        f.dateFormat = "yyyy-MM-dd"
        return f.string(from: d)
    }

    static func sendPending() async {
        guard isConfigured, !isRunning, AppStore.shared.data.settings.habits else { return }
        isRunning = true
        defer { isRunning = false }
        for t in AppStore.shared.data.pendingHabits {
            guard await checkOff(t) else { return }
            AppStore.shared.update { $0.pendingHabits.removeAll { $0 == t } }
        }
    }

    /// `habits_patch_day` only adds this one tick and leaves the rest of the day untouched.
    private static func checkOff(_ day: String) async -> Bool {
        guard let url = URL(string: HabitsCredentials.url + "/rest/v1/rpc/habits_patch_day") else { return false }
        var r = URLRequest(url: url, timeoutInterval: 15)
        r.httpMethod = "POST"
        r.setValue("application/json", forHTTPHeaderField: "Content-Type")
        r.setValue(HabitsCredentials.anonKey, forHTTPHeaderField: "apikey")
        if HabitsCredentials.anonKey.hasPrefix("eyJ") { r.setValue("Bearer " + HabitsCredentials.anonKey, forHTTPHeaderField: "Authorization") }
        r.httpBody = try? JSONSerialization.data(withJSONObject: ["p_secret": HabitsCredentials.secret, "p_day": day, "p_patch": ["c": ["gym": true]]])
        guard let (_, response) = try? await URLSession.shared.data(for: r), let h = response as? HTTPURLResponse else { return false }
        return (200..<300).contains(h.statusCode)
    }
}
