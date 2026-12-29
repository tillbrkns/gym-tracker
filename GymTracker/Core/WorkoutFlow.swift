import Foundation

/// Everything that happens to the data during a workout. Pure logic without any UI, covered by tests.
extension AppData {
    static let maxSets = 6
    static let maxWarmups = 3
    static let maxGyms = 3

    // MARK: Gyms

    var activeGym: Gym? { gyms.first { $0.id == gym } }
    var color: Int { activeGym?.color ?? settings.color }

    /// The first gym takes over all previous workouts, including a running one.
    @discardableResult
    mutating func addGym(_ name: String) -> Bool {
        guard gyms.count < Self.maxGyms else { return false }
        let n = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let id = gyms.isEmpty ? "" : UUID().uuidString.prefix(8).lowercased()
        let color = gyms.isEmpty ? settings.color : (0..<4).first { f in !gyms.contains { $0.color == f } } ?? 0
        gyms.append(Gym(id: String(id), name: n.isEmpty ? "Gym \(gyms.count + 1)" : String(n.prefix(16)), color: color))
        selectGym(String(id))
        return true
    }

    /// Completed sets stay with the gym they were done in. Only untouched exercises move.
    mutating func selectGym(_ id: String) {
        guard gyms.contains(where: { $0.id == id }) else { return }
        gym = id
        guard var t = activeWorkout else { return }
        t.entries.removeAll { $0.gym != id && $0.doneSets.isEmpty && $0.warmups.allSatisfy(\.isBlank) && $0.kind == .machine }
        if t.entries.allSatisfy({ $0.doneSets.isEmpty }) { t.gym = id }
        activeWorkout = t
    }

    mutating func removeGym(_ id: String) {
        guard activeWorkout == nil else { return }
        gyms.removeAll { $0.id == id }
        if !gyms.contains(where: { $0.id == gym }) { gym = gyms.first?.id ?? "" }
    }

    // MARK: Workout

    mutating func startWorkout(_ day: WorkoutDay, mood: Int, now: Date = Date()) {
        guard activeWorkout == nil else { return }
        activeWorkout = Workout(day: day, gym: gym, start: now, moodBefore: mood)
        openExerciseID = nil
    }

    /// The exercises shown today: the plan plus everything already started
    var todaysExercises: [Exercise] {
        guard let t = activeWorkout else { return [] }
        let p = plan[t.day]
        var others: [Exercise] = []
        for e in t.entries where !e.doneSets.isEmpty && !p.contains(where: { $0.id == e.exercise }) && !others.contains(where: { $0.id == e.exercise }) {
            others.append(plan.exercise(e.exercise) ?? (Catalog.upper + Catalog.lower).first { $0.id == e.exercise } ?? Exercise(id: e.exercise, name: e.name, image: nil, kind: e.kind))
        }
        return p + others
    }

    func done(_ exercise: String) -> Bool {
        activeWorkout?.entries.contains { $0.exercise == exercise && $0.isComplete } ?? false
    }
    var doneExercises: Int { todaysExercises.filter { done($0.id) }.count }
    var hasSets: Bool { activeWorkout?.entries.contains { !$0.doneSets.isEmpty } ?? false }

    private func matches(_ e: ExerciseEntry, _ u: Exercise) -> Bool {
        e.exercise == u.id && (e.gym == gym || u.kind(variant: e.variant) != .machine)
    }

    /// The entry that currently belongs to an exercise. After switching gyms, the one in the current gym counts.
    func entry(_ exercise: String) -> ExerciseEntry? {
        guard let u = todaysExercises.first(where: { $0.id == exercise }), let l = activeWorkout?.entries else { return nil }
        return l.last { matches($0, u) } ?? l.last { $0.exercise == exercise && $0.isComplete }
    }

    mutating func openExercise(_ exercise: String, _ a: Analysis) {
        guard activeWorkout != nil, let u = todaysExercises.first(where: { $0.id == exercise }) else { return }
        openExerciseID = exercise
        if entry(exercise) == nil {
            let lastVariant = a.workouts.reversed().lazy.flatMap(\.entries).first { $0.exercise == exercise }?.variant
            let v = u.variants.first { $0.name == lastVariant }?.name ?? u.variants.first?.name
            activeWorkout!.entries.append(newEntry(u, variant: v, machine: 1, a))
        }
    }

    func newEntry(_ u: Exercise, variant: String?, machine: Int, _ a: Analysis) -> ExerciseEntry {
        let kind = u.kind(variant: variant), series = SeriesKey.key(u.id, variant)
        let previous = a.lastEntry(series, machine: Analysis.machine(gym: gym, number: machine, kind: kind))?.doneSets ?? []
        /// Sets already done today in another gym count, so nobody has to start over.
        let alreadyDone = activeWorkout?.entries.filter { $0.exercise == u.id && $0.series == series && $0.gym != gym }.reduce(0) { $0 + $1.doneSets.count } ?? 0
        let sets = (0..<max(1, u.sets - alreadyDone)).map { i -> WorkoutSet in
            guard let l = previous.isEmpty ? nil : previous[min(i, previous.count - 1)] else { return WorkoutSet(weight: kind == .bodyweight ? 0 : nil, reps: u.min) }
            return WorkoutSet(weight: l.weight, reps: l.reps)
        }
        return ExerciseEntry(exercise: u.id, name: variant ?? u.name, variant: variant, gym: gym, machine: machine, kind: kind, isCore: u.isCore, sets: sets,
                       warmups: Array(repeating: WarmupSet(), count: min(Self.maxWarmups, u.warmups)))
    }

    mutating func update(_ id: UUID, _ f: (inout ExerciseEntry) -> Void) {
        guard let i = activeWorkout?.entries.firstIndex(where: { $0.id == id }) else { return }
        f(&activeWorkout!.entries[i])
    }

    /// Completes a set. Returns false while the weight is missing.
    @discardableResult
    mutating func checkOff(_ id: UUID, workoutSet i: Int, now: Date = Date()) -> Bool {
        guard let e = activeWorkout?.entries.first(where: { $0.id == id }), e.sets.indices.contains(i), !e.sets[i].done,
              e.sets[i].weight != nil, e.kind == .bodyweight || e.sets[i].kilo > 0, e.sets[i].reps > 0 else { return false }
        update(id) { e in
            e.sets[i].done = true
            for j in e.sets.indices where j > i && !e.sets[j].done && e.sets[j].weight == nil { e.sets[j].weight = e.sets[i].weight }
        }
        activeWorkout!.lastSetAt = now
        return true
    }

    mutating func uncheck(_ id: UUID, workoutSet i: Int) {
        update(id) { if $0.sets.indices.contains(i) { $0.sets[i].done = false } }
    }

    mutating func addSet(_ id: UUID, _ a: Analysis) {
        update(id) { e in
            guard e.sets.count < Self.maxSets, let l = e.sets.last else { return }
            let previous = a.lastEntry(e.series, machine: a.machine(e))?.doneSets ?? []
            let n = e.sets.count
            e.sets.append(previous.indices.contains(n) ? WorkoutSet(weight: previous[n].weight, reps: previous[n].reps) : WorkoutSet(weight: l.weight, reps: l.reps))
        }
    }
    mutating func removeSet(_ id: UUID, workoutSet i: Int) {
        update(id) { if $0.sets.count > 1, $0.sets.indices.contains(i) { $0.sets.remove(at: i) } }
    }

    /// Another machine or variant. Sets already done stay with their machine.
    mutating func switchMachine(_ exercise: String, variant: String?, machine: Int, _ a: Analysis) {
        guard let u = todaysExercises.first(where: { $0.id == exercise }), let previous = entry(exercise) else { return }
        guard previous.variant != variant || previous.machine != machine else { return }
        if previous.doneSets.isEmpty { activeWorkout!.entries.removeAll { $0.id == previous.id } }
        let kind = u.kind(variant: variant)
        if let i = activeWorkout!.entries.firstIndex(where: { $0.exercise == exercise && $0.variant == variant && $0.machine == machine && ($0.gym == gym || kind != .machine) }) {
            /// The chosen entry moves to the end so that it becomes the current one.
            activeWorkout!.entries.append(activeWorkout!.entries.remove(at: i))
        } else {
            activeWorkout!.entries.append(newEntry(u, variant: variant, machine: machine, a))
        }
    }

    // MARK: Ending

    /// A workout counts as forgotten when nothing has happened for four hours.
    func isForgotten(now: Date = Date()) -> Bool {
        guard let t = activeWorkout else { return false }
        return now.timeIntervalSince(t.end ?? t.lastSetAt ?? t.start) > 4 * 3600
    }

    /// Records the end time. Without a single set there is nothing to end.
    @discardableResult
    mutating func markEnd(now: Date = Date()) -> Bool {
        guard hasSets else { return false }
        activeWorkout!.end = now
        return true
    }
    mutating func keepTraining() { activeWorkout?.end = nil }

    mutating func finish(mood: Int, now: Date = Date()) -> UUID? {
        guard hasSets, var t = activeWorkout else { return nil }
        t.moodAfter = mood
        t.end = t.end ?? now
        t.entries = t.entries.compactMap { e in
            var e = e
            e.sets = e.doneSets
            e.warmups.removeAll(where: \.isBlank)
            return e.sets.isEmpty ? nil : e
        }
        workouts.append(t)
        discard()
        return t.id
    }

    mutating func discard() { activeWorkout = nil; openExerciseID = nil }

    /// What is up next: the running workout, otherwise the opposite of the last one
    var nextDay: WorkoutDay {
        if let t = activeWorkout { return t.day }
        return workouts.max { $0.start < $1.start }?.day == .upper ? .lower : .upper
    }
}
