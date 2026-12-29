import Foundation

/// Derives history, conversion between machines, personal bests and streaks from all workouts.
/// Recreated on every change; caches intermediate results.
final class Analysis {
    /// oldest first
    let workouts: [Workout]
    let plan: Plan
    let calendar: Calendar
    private var factorCache: [String: [String: MachineFactor]] = [:]
    private var resultCache: [String: [WorkoutResult]] = [:]

    struct MachineFactor { var value: Double; var samples: Int; var isMain: Bool }
    /// Best set of a workout, converted to the main machine
    struct WorkoutResult { var workout: UUID; var date: Date; var entry: ExerciseEntry; var workoutSet: WorkoutSet; var machine: String; var strength: Double }

    init(workouts: [Workout], plan: Plan, calendar: Calendar = .mondayFirst) {
        self.workouts = workouts.sorted { $0.start < $1.start }
        self.plan = plan
        self.calendar = calendar
    }

    // MARK: Strength

    /// Weight × (1 + reps ÷ 30). Without weight the reps count, always ranked below any weighted set.
    static func strength(_ s: WorkoutSet) -> Double {
        guard s.kilo > 0 else { return Double(s.reps) / 1000 }
        return s.reps > 1 ? s.kilo * (1 + Double(s.reps) / 30) : s.kilo
    }
    /// Bodyweight exercises include a fixed base value (roughly the weight of the legs).
    /// That way "no weight" and "added weight" fit on the same curve.
    static let bodyweightBase = 30.0
    private func strength(_ s: WorkoutSet, _ e: ExerciseEntry) -> Double {
        kind(e) == .bodyweight ? Self.strength(WorkoutSet(weight: s.kilo + Self.bodyweightBase, reps: s.reps)) : Self.strength(s)
    }
    /// Only compare like with like: weighted sets never with sets logged at 0 kg
    private static func isComparable(_ a: Double, _ b: Double) -> Bool { (a < 0.1) == (b < 0.1) }
    static func bestSet(_ l: [WorkoutSet]) -> WorkoutSet? { l.max { strength($0) < strength($1) } }

    // MARK: Machines

    static func machine(gym: String, number: Int, kind: ExerciseKind) -> String {
        kind == .machine || number > 1 ? gym + "#" + String(number) : "free"
    }
    /// The kind comes from the current plan, so changing it there also applies to old workouts.
    func kind(_ e: ExerciseEntry) -> ExerciseKind { plan.exercise(e.exercise)?.kind(variant: e.variant) ?? e.kind }
    func machine(_ e: ExerciseEntry) -> String { Self.machine(gym: e.gym, number: e.machine, kind: kind(e)) }

    /// Every machine has a factor relative to the first machine ever used for this exercise.
    /// When switching, strength is assumed to be the same as last time. Anything above that is real progress.
    /// Up to three switches are averaged. If another machine was used earlier the same day,
    /// the value only counts until a better one exists, because of fatigue.
    func factors(_ series: String) -> [String: MachineFactor] {
        if let f = factorCache[series] { return f }
        struct Sample { var machine: String; var strength: Double; var fresh: Bool }
        var list: [Sample] = [], rank: [String] = []
        for t in workouts {
            var isFirst = true
            for e in t.entries where e.series == series {
                guard let b = Self.bestSet(e.doneSets) else { continue }
                let m = machine(e)
                if !rank.contains(m) { rank.append(m) }
                list.append(Sample(machine: m, strength: b.kilo > 0 ? Self.strength(b) : 0, fresh: isFirst))
                isFirst = false
            }
        }
        var f: [String: MachineFactor] = [:]
        for (r, m) in rank.enumerated() {
            if r == 0 { f[m] = MachineFactor(value: 1, samples: 3, isMain: true); continue }
            var values: [(log: Double, fresh: Bool)] = []
            for (i, q) in list.enumerated() where q.machine == m && q.strength > 0 {
                guard let p = list[..<i].last(where: { $0.fresh }), p.machine != m, p.strength > 0,
                      let pr = rank.firstIndex(of: p.machine), pr < r, let pf = f[p.machine] else { continue }
                values.append((log(q.strength / (p.strength / pf.value)), q.fresh))
            }
            let freshValues = values.filter(\.fresh)
            let counted = Array((freshValues.isEmpty ? values : freshValues).prefix(3))
            let mean = counted.isEmpty ? 0 : counted.reduce(0) { $0 + $1.log } / Double(counted.count)
            f[m] = MachineFactor(value: exp(mean), samples: freshValues.isEmpty ? 0 : counted.count, isMain: false)
        }
        factorCache[series] = f
        return f
    }

    /// Strength of a set, converted to the main machine
    func normalized(_ s: WorkoutSet, _ e: ExerciseEntry) -> Double {
        guard s.kilo > 0 else { return strength(s, e) }
        return strength(s, e) / (factors(e.series)[machine(e)]?.value ?? 1)
    }

    // MARK: History

    /// One value per workout, oldest first
    func history(_ series: String) -> [WorkoutResult] {
        if let t = resultCache[series] { return t }
        var l: [WorkoutResult] = []
        for t in workouts {
            var top: WorkoutResult?
            for e in t.entries where e.series == series {
                for s in e.doneSets {
                    let w = normalized(s, e)
                    if w > (top?.strength ?? -1) {
                        top = WorkoutResult(workout: t.id, date: t.start, entry: e, workoutSet: s, machine: machine(e), strength: w)
                    }
                }
            }
            if let top { l.append(top) }
        }
        resultCache[series] = l
        return l
    }

    /// Best value of the last three workouts, so a new weight with fewer reps does not look like a setback.
    static func smoothed(_ w: [Double]) -> [Double] { w.indices.map { i in w[Swift.max(0, i - 2)...i].max()! } }
    func curve(_ series: String) -> [Double] {
        let w = history(series).map(\.strength)
        return Self.smoothed(w.filter { Self.isComparable($0, w.last!) })
    }
    /// Improvement since the first workout in percent
    func improvement(_ series: String) -> Double? {
        let k = curve(series)
        guard k.count > 1, let a = k.first, let b = k.last, a > 0 else { return nil }
        return (b / a - 1) * 100
    }

    /// Last entry on exactly this machine, for "last time"
    func lastEntry(_ series: String, machine m: String) -> ExerciseEntry? {
        for t in workouts.reversed() {
            if let e = t.entries.last(where: { $0.series == series && !$0.doneSets.isEmpty && machine($0) == m }) { return e }
        }
        return nil
    }

    func machines(_ exercise: String, _ variant: String?, gym: String) -> [Int] {
        var n: Set<Int> = [1]
        for t in workouts { for e in t.entries where e.series == SeriesKey.key(exercise, variant) && e.gym == gym { n.insert(e.machine) } }
        return n.sorted()
    }

    /// After improving elsewhere: what does that roughly mean on this machine?
    func hint(_ series: String, machine m: String, step: Double) -> WorkoutSet? {
        guard let new = history(series).last, new.machine != m, new.workoutSet.kilo > 0, step > 0,
              let f = factors(series)[m], let here = lastEntry(series, machine: m), let l = Self.bestSet(here.doneSets), l.kilo > 0 else { return nil }
        let weight = ((new.strength * f.value / (l.reps > 1 ? 1 + Double(l.reps) / 30 : 1)) / step + 1e-6).rounded(.down) * step
        return weight > l.kilo ? WorkoutSet(weight: weight, reps: l.reps) : nil
    }

    struct EquivalentWeight: Identifiable { var id: String; var weight: Double; var samples: Int }
    /// Which weights feel equally heavy across machines, based on the personal best
    func equivalentWeights(_ series: String) -> [EquivalentWeight] {
        let f = factors(series)
        guard f.count > 1, let b = history(series).max(by: { $0.strength < $1.strength }), b.workoutSet.kilo > 0, let bf = f[b.machine] else { return [] }
        let mainWeight = b.workoutSet.kilo / bf.value
        return f.map { EquivalentWeight(id: $0.key, weight: (mainWeight * $0.value.value * 2).rounded() / 2, samples: $0.value.samples) }
            .sorted { (f[$0.id]!.isMain ? 0 : 1, $0.id) < (f[$1.id]!.isMain ? 0 : 1, $1.id) }
    }

    // MARK: Personal bests

    enum PersonalBestKind: String { case weight = "heaviest weight", workoutSet = "strongest set", reps = "most reps" }
    struct PersonalBest: Identifiable {
        var id: String { workout.uuidString + series }
        var workout: UUID; var date: Date; var series: String; var entry: ExerciseEntry; var workoutSet: WorkoutSet; var kind: PersonalBestKind
    }

    private(set) lazy var personalBests: [PersonalBest] = {
        var previous: [String: [(workoutSet: WorkoutSet, machine: String, value: Double)]] = [:], out: [PersonalBest] = []
        for t in workouts {
            var new: [String: [(workoutSet: WorkoutSet, machine: String, value: Double)]] = [:], entry: [String: [ExerciseEntry]] = [:]
            for e in t.entries {
                new[e.series, default: []] += e.doneSets.map { ($0, machine(e), normalized($0, e)) }
                entry[e.series, default: []].append(e)
            }
            for (r, l) in new.sorted(by: { $0.key < $1.key }) {
                if let earlier = previous[r], !earlier.isEmpty, let found = Self.personalBest(l, earlier) {
                    let e = entry[r]!.first { machine($0) == found.machine } ?? entry[r]![0]
                    out.append(PersonalBest(workout: t.id, date: t.start, series: r, entry: e, workoutSet: found.workoutSet, kind: found.kind))
                }
                previous[r, default: []] += l
            }
        }
        return out
    }()

    private static func personalBest(_ new: [(workoutSet: WorkoutSet, machine: String, value: Double)], _ previous: [(workoutSet: WorkoutSet, machine: String, value: Double)])
        -> (workoutSet: WorkoutSet, machine: String, kind: PersonalBestKind)? {
        /// Heaviest weight counts per machine, otherwise an easy-running machine would always be a record.
        let heaviest = new.filter { n in
            let here = previous.filter { $0.machine == n.machine }
            return n.workoutSet.kilo > 0 && !here.isEmpty && n.workoutSet.kilo > here.map(\.workoutSet.kilo).max()!
        }.max { $0.workoutSet.kilo < $1.workoutSet.kilo }
        if let s = heaviest { return (s.workoutSet, s.machine, .weight) }
        if let top = new.max(by: { $0.value < $1.value }), top.value > previous.map(\.value).max()! * (1 + 1e-9) { return (top.workoutSet, top.machine, top.workoutSet.kilo > 0 ? .workoutSet : .reps) }
        for n in new where n.workoutSet.kilo > 0 {
            let equivalent = previous.filter { $0.machine == n.machine && $0.workoutSet.kilo == n.workoutSet.kilo }
            if let m = equivalent.map(\.workoutSet.reps).max(), n.workoutSet.reps > m { return (n.workoutSet, n.machine, .reps) }
        }
        return nil
    }

    /// Quiet tip on the summary: all sets at the top of the range, more weight next time
    func tips(_ t: Workout) -> [(name: String, weight: Double, extra: Bool)] {
        t.entries.compactMap { e in
            guard let u = plan.exercise(e.exercise), e.doneSets.count >= u.sets, e.doneSets.allSatisfy({ $0.reps >= u.max }) else { return nil }
            let k = e.doneSets.map(\.kilo)
            guard k.max() == k.min() || e.doneSets.count > 1 else { return nil }
            return (e.name, k.max()! + u.step, u.kind(variant: e.variant) == .bodyweight)
        }
    }

    // MARK: Weeks

    func monday(_ d: Date, plus weeks: Int = 0) -> Date {
        let m = calendar.dateInterval(of: .weekOfYear, for: d)!.start
        return calendar.date(byAdding: .weekOfYear, value: weeks, to: m)!
    }

    struct Week {
        var from: Date, until: Date
        var workouts: [Workout]
        var volume: Double { workouts.reduce(0) { $0 + $1.volume } }
        var sets: Int { workouts.reduce(0) { $0 + $1.setCount } }
        var minutes: Int { workouts.reduce(0) { $0 + $1.minutes } }
    }
    func week(_ weekOffset: Int, today: Date = Date()) -> Week {
        let from = monday(today, plus: weekOffset), until = monday(today, plus: weekOffset + 1)
        return Week(from: from, until: until, workouts: workouts.filter { $0.start >= from && $0.start < until })
    }

    func setsPerMuscle(_ w: Week) -> [(muscle: String, sets: Int)] {
        var z: [String: Int] = [:]
        for t in w.workouts { for e in t.entries {
            for m in plan.exercise(e.exercise)?.muscles ?? Catalog.upper.first(where: { $0.id == e.exercise })?.muscles ?? Catalog.lower.first(where: { $0.id == e.exercise })?.muscles ?? [] { z[m, default: 0] += e.doneSets.count }
        } }
        return Catalog.muscleGroups.map { ($0, z[$0] ?? 0) }
    }

    /// Exercises that were stronger this week than in the last workout before it
    func improved(_ w: Week) -> [(name: String, text: String)] {
        var seriesList: [String] = []
        for t in w.workouts { for e in t.entries where !seriesList.contains(e.series) { seriesList.append(e.series) } }
        return seriesList.compactMap { r -> (String, String, Double)? in
            let v = history(r)
            guard let new = v.filter({ $0.date >= w.from && $0.date < w.until }).max(by: { $0.strength < $1.strength }),
                  let previous = v.last(where: { $0.date < w.from }), previous.strength > 0, Self.isComparable(previous.strength, new.strength) else { return nil }
            let p = (new.strength / previous.strength - 1) * 100
            guard p > 0.05 else { return nil }
            let sameMachine = new.machine == previous.machine, dw = new.workoutSet.kilo - previous.workoutSet.kilo, dr = new.workoutSet.reps - previous.workoutSet.reps
            let text = sameMachine && dw > 0 ? "+" + Format.decimal(dw) + " kg" : sameMachine && dw == 0 && dr > 0 ? "+" + Format.reps(dr) : Format.percent(p)
            return (new.entry.name, text, p)
        }.sorted { $0.2 > $1.2 }.map { ($0.0, $0.1) }
    }

    // MARK: Streak and badges

    struct Streak { var current: Int; var record: Int }
    /// Consecutive weeks that reached the weekly goal. Weeks with time off do not break the streak, but only count if the goal was reached.
    func streak(goal: Int, timesOff: [TimeOff], today: Date = Date()) -> Streak {
        guard let firstStart = workouts.first?.start else { return Streak(current: 0, record: 0) }
        var counts: [Date: Int] = [:]
        for t in workouts { counts[monday(t.start), default: 0] += 1 }
        let currentWeek = monday(today)
        var w = monday(firstStart), run = 0, record = 0
        while w <= currentWeek {
            let next = monday(w, plus: 1)
            if (counts[w] ?? 0) >= goal { run += 1 }
            else if w < currentWeek && !timesOff.contains(where: { $0.from < next && $0.until >= w }) { run = 0 }
            record = Swift.max(record, run)
            w = next
        }
        return Streak(current: run, record: record)
    }

    struct Badge: Identifiable { var id: String { text + value }; var value: String; var text: String; var isEarned: Bool }
    /// The highest earned and the next badge of each category
    func badges(streak: Streak) -> [Badge] {
        let weight = workouts.reduce(0) { $0 + $1.volume } / 1000
        let categories: [(text: String, progress: Double, tiers: [Double], unit: String)] = [
            ("lifted", weight, [1, 10, 25, 50, 100, 250, 500, 1000], " t"),
            ("bests", Double(personalBests.count), [1, 10, 25, 50, 100, 250, 500], ""),
            ("in a row", Double(streak.record), [1, 4, 8, 12, 26, 52, 104], " wk")]
        let pairs = categories.map { a -> (Badge, Badge) in
            let i = Swift.min(a.tiers.lastIndex { a.progress >= $0 } ?? 0, a.tiers.count - 2)
            func badge(_ j: Int) -> Badge { Badge(value: Format.decimal(a.tiers[j]) + a.unit, text: a.text, isEarned: a.progress >= a.tiers[j]) }
            return (badge(i), badge(i + 1))
        }
        return pairs.map(\.0) + pairs.map(\.1)
    }

    // MARK: Correlations

    /// Average strength of a workout compared with the three workouts before it, in percent
    func dayForm(_ t: Workout) -> Double? {
        var values: [Double] = []
        for r in Set(t.entries.map(\.series)) {
            let v = history(r)
            guard let i = v.firstIndex(where: { $0.workout == t.id }), i > 0 else { continue }
            let before = v[Swift.max(0, i - 3)..<i].map(\.strength).filter { Self.isComparable($0, v[i].strength) }
            guard !before.isEmpty else { continue }
            let average = before.reduce(0, +) / Double(before.count)
            if average > 0 { values.append((v[i].strength / average - 1) * 100) }
        }
        return values.isEmpty ? nil : values.reduce(0, +) / Double(values.count)
    }

    /// Difference in form between two groups. Needs three workouts each, otherwise it is chance.
    func difference(_ group: (Workout) -> Bool?) -> Double? {
        var yes: [Double] = [], no: [Double] = []
        for t in workouts { if let g = group(t), let f = dayForm(t) { if g { yes.append(f) } else { no.append(f) } } }
        guard yes.count >= 3, no.count >= 3 else { return nil }
        return yes.reduce(0, +) / Double(yes.count) - no.reduce(0, +) / Double(no.count)
    }
}

extension Calendar {
    static let mondayFirst: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.locale = Locale(identifier: "en_GB")
        c.firstWeekday = 2
        c.minimumDaysInFirstWeek = 4
        return c
    }()
}
