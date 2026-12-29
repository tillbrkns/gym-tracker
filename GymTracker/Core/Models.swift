import Foundation

/// Data model. Deliberately free of SwiftUI so it can be reused in other apps.

enum WorkoutDay: String, Codable, CaseIterable, Hashable {
    case upper, lower
    var name: String { self == .upper ? "Upper body" : "Lower body" }
}

enum ExerciseKind: String, Codable, Hashable {
    /// Weight differs per gym and machine
    case machine
    /// Dumbbells and barbells: one weight for all gyms
    case freeWeight
    /// Bodyweight, added weight possible
    case bodyweight
}

struct WorkoutSet: Codable, Hashable {
    /// nil = nothing entered yet
    var weight: Double?
    var reps: Int
    var done = false

    var kilo: Double { weight ?? 0 }
}

struct WarmupSet: Codable, Hashable {
    var weight: Double?
    var reps: Int?
    var isBlank: Bool { weight == nil && reps == nil }
}

/// One exercise on a specific machine within a workout.
struct ExerciseEntry: Codable, Hashable, Identifiable {
    var id = UUID()
    var exercise: String
    var name: String
    var variant: String?
    var gym: String
    var machine: Int = 1
    var kind: ExerciseKind
    var isCore = false
    var sets: [WorkoutSet]
    var warmups: [WarmupSet] = []

    var doneSets: [WorkoutSet] { sets.filter(\.done) }
    var isComplete: Bool { !sets.isEmpty && sets.allSatisfy(\.done) }
    /// Exercise plus variant. Variants are tracked separately.
    var series: String { SeriesKey.key(exercise, variant) }
}

enum SeriesKey {
    static func key(_ exercise: String, _ variant: String?) -> String { exercise + "|" + (variant ?? "") }
}

struct Workout: Codable, Hashable, Identifiable {
    var id = UUID()
    var day: WorkoutDay
    var gym: String
    var start: Date
    var end: Date?
    /// Time of the last completed set. Internal only, used to end a forgotten workout sensibly.
    var lastSetAt: Date?
    var moodBefore: Int?
    var moodAfter: Int?
    var entries: [ExerciseEntry] = []

    var minutes: Int { max(1, Int(((end ?? lastSetAt ?? start).timeIntervalSince(start) / 60).rounded())) }
    var volume: Double { entries.reduce(0) { $0 + $1.doneSets.reduce(0) { $0 + $1.kilo * Double($1.reps) } } }
    var setCount: Int { entries.reduce(0) { $0 + $1.doneSets.count } }
}

struct Variant: Codable, Hashable {
    var name: String
    var kind: ExerciseKind
}

struct Exercise: Codable, Hashable, Identifiable {
    var id: String
    var name: String
    /// Name of the muscle image, nil for custom exercises
    var image: String?
    var kind: ExerciseKind
    var isCore = false
    var sets = 2
    var min = 8
    var max = 12
    var warmups = 0
    var step = 2.5
    var muscles: [String] = []
    var variants: [Variant] = []
    /// Note per gym, e.g. "Seat 4, wide grip"
    var notes: [String: String] = [:]

    func kind(variant: String?) -> ExerciseKind { variants.first { $0.name == variant }?.kind ?? kind }
}

struct Gym: Codable, Hashable, Identifiable {
    var id: String
    var name: String
    var color: Int
    var latitude: Double?
    var longitude: Double?
}

struct TimeOff: Codable, Hashable, Identifiable {
    enum Reason: String, Codable, CaseIterable { case vacation = "Vacation", illness = "Illness" }
    var id = UUID()
    var from: Date
    var until: Date
    var reason: Reason
}

enum HeartRateSensor: String, Codable, CaseIterable {
    case watch = "Apple Watch", airpods = "AirPods Pro 3", chestStrap = "Chest strap"
}

struct AppSettings: Codable, Hashable {
    /// Color while no gym has been added
    var color = 0
    /// 40 to 100
    var intensity = 100.0
    var detectGym = false
    var weeklyGoal = 4
    var readHeartRate = false
    var readRecovery = false
    var readWeight = false
    var saveWorkouts = false
    var heartRateSensor = HeartRateSensor.watch
    var habits = true
    var pose = 0
    var lastBackup: Date?
}

struct Plan: Codable, Hashable {
    var upper: [Exercise]
    var lower: [Exercise]
    subscript(day: WorkoutDay) -> [Exercise] {
        get { day == .upper ? upper : lower }
        set { if day == .upper { upper = newValue } else { lower = newValue } }
    }
    var all: [Exercise] { upper + lower }
    func exercise(_ id: String) -> Exercise? { all.first { $0.id == id } }
}

struct AppData: Codable, Hashable {
    /// Version 1 stored German keys and names, see LegacyFormat.
    static let version = 2
    var version = AppData.version
    var workouts: [Workout] = []
    var activeWorkout: Workout?
    var openExerciseID: String?
    var plan = Catalog.startingPlan
    var gyms: [Gym] = []
    var gym = ""
    /// Names of additional machines, keyed by series + "|" + machine
    var machines: [String: String] = [:]
    var timesOff: [TimeOff] = []
    var settings = AppSettings()
    /// Heart rate per workout, fetched from Apple Health and kept here
    var heartRate: [UUID: HeartRateCurve] = [:]
    /// Days (YYYY-MM-DD) that still have to be ticked in Habits
    var pendingHabits: [String] = []
    /// Workouts already saved to Apple Health
    var inHealth: Set<UUID> = []
}
