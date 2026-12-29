import Foundation

/// Access to the Habits backend. The values come from `Config/Local.xcconfig`, which is ignored by git.
/// Without them the Habits connection is simply switched off.
enum HabitsCredentials {
    static let url = value("HabitsHost").isEmpty ? "" : "https://" + value("HabitsHost")
    static let anonKey = value("HabitsAnonKey")
    static let secret = value("HabitsSecret")

    private static func value(_ key: String) -> String { Bundle.main.object(forInfoDictionaryKey: key) as? String ?? "" }
}
