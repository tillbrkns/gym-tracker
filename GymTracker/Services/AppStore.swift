import SwiftUI

/// Pages that are pushed on top of a tab
enum Page: Hashable {
    case list, logExercise(String), summary(UUID)
    case plan, editExercise(WorkoutDay, String), addExercise(WorkoutDay), gyms, connections
    case exercise(String), workouts, workout(UUID)
    case heartRate(UUID)
}

enum AppTab: String, CaseIterable { case workout = "Workout", history = "History", body = "Body", awards = "Awards" }

/// Holds all data and writes every change to the iPhone right away.
@MainActor final class AppStore: ObservableObject {
    static let shared = AppStore()

    @Published private(set) var data: AppData
    @Published var tab = AppTab.workout
    @Published var path: [Page] = []
    @Published var notice: String?
    private(set) var analysis: Analysis

    private let dataFile: DataFile?
    private let queue = DispatchQueue(label: "gymtracker.save", qos: .userInitiated)

    init() {
        #if DEBUG
        if ProcessInfo.processInfo.arguments.contains("-sample") || ProcessInfo.processInfo.arguments.contains("-empty") {
            let d = ProcessInfo.processInfo.arguments.contains("-empty") ? AppData() : SampleData.data()
            dataFile = nil
            data = d
            analysis = Analysis(workouts: d.workouts, plan: d.plan)
            return
        }
        #endif
        let s = DataFile(folder: URL.applicationSupportDirectory.appendingPathComponent("GymTracker"))
        var d = s.load() ?? AppData()
        d.settings.pose = (d.settings.pose + 1) % 3
        dataFile = s
        data = d
        analysis = Analysis(workouts: d.workouts, plan: d.plan)
        /// After closing or a crash, the app continues at the same place.
        if d.activeWorkout != nil, d.activeWorkout?.end == nil, !d.isForgotten() {
            path = [.list]
            if let u = d.openExerciseID, d.entry(u) != nil { path.append(.logExercise(u)) }
        }
        write()
    }

    func update(_ f: (inout AppData) -> Void) {
        var new = data
        f(&new)
        guard new != data else { return }
        let previous = data
        data = new
        if previous.workouts != new.workouts || previous.plan != new.plan { analysis = Analysis(workouts: new.workouts, plan: new.plan) }
        write()
    }

    private func write() {
        guard let dataFile else { return }
        let d = data
        queue.async {
            do { try dataFile.write(d) } catch {
                Task { @MainActor in AppStore.shared.notice = "Saving failed: \(error.localizedDescription)" }
            }
        }
    }
    /// Waits until everything is written to disk
    func waitUntilSaved() { queue.sync {} }

    var palette: Palette { Palette(data.color, intensity: data.settings.intensity) }
    var hasSeveralGyms: Bool { data.gyms.count > 1 }
    func gymName(_ id: String) -> String { data.gyms.first { $0.id == id }?.name ?? (id.isEmpty ? "No gym" : "Former gym") }

    /// "Gym 1", "Gym 1, Hammer" or "Free weights"
    func machineName(_ series: String, _ key: String) -> String {
        if key == "free" { return "Free weights" }
        let t = key.split(separator: "#", omittingEmptySubsequences: false).map(String.init)
        let number = Int(t.last ?? "1") ?? 1, customName = data.machines[series + "|" + key]
        let parts = [data.gyms.count > 1 || !(t.first ?? "").isEmpty ? gymName(t.first ?? "") : nil, customName ?? (number > 1 ? "Machine \(number)" : nil)].compactMap { $0 }
        return parts.isEmpty ? "Usual machine" : parts.joined(separator: ", ")
    }

    // MARK: Finishing a workout

    func finish(mood: Int) {
        var id: UUID?
        update { d in
            id = d.finish(mood: mood)
            if let id, d.settings.habits, HabitsService.isConfigured, let t = d.workouts.first(where: { $0.id == id }) {
                let day = HabitsService.day(t.start)
                if !d.pendingHabits.contains(day) { d.pendingHabits.append(day) }
            }
        }
        guard let id else { return }
        path = [.summary(id)]
        syncPending()
        Task { await HealthService.shared.endWorkout(id) }
    }

    /// Catches up on everything that was offline or late
    func syncPending() {
        Task {
            await HabitsService.sendPending()
            await HealthService.shared.fetchMissingHeartRate()
        }
    }

    // MARK: Backup

    func backupFile() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Gym-Tracker \(Format.date(Date(), "yyyy-MM-dd")).json")
        try DataFile.encode(data).write(to: url, options: .atomic)
        return url
    }
    func restore(_ d: AppData) {
        path = []
        update { $0 = d }
    }
}
