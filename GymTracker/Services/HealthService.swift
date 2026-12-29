import HealthKit

/// Reads heart rate, sleep and more from Apple Health and saves workouts there.
@MainActor final class HealthService: ObservableObject {
    static let shared = HealthService()
    private let store = HKHealthStore()

    @Published private(set) var restingHeartRate: Trend?
    @Published private(set) var hrv: Trend?
    @Published private(set) var cardioFitness: Trend?
    @Published private(set) var weight: Trend?
    /// Sleep duration of the last seven nights
    @Published private(set) var sleep: Trend?
    /// Sleep before a workout, keyed by the start of the day
    @Published private(set) var nights: [Date: Double] = [:]

    private var session: AnyObject?

    static let heartRate = HKQuantityType(.heartRate)
    private static let perMinute = HKUnit.count().unitDivided(by: .minute())

    var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    func requestAccess() async -> Bool {
        guard isAvailable else { return false }
        let e = AppStore.shared.data.settings
        var read: Set<HKObjectType> = []
        if e.readHeartRate { read.insert(Self.heartRate) }
        if e.readRecovery { read.formUnion([HKQuantityType(.restingHeartRate), HKQuantityType(.heartRateVariabilitySDNN), HKQuantityType(.vo2Max), HKCategoryType(.sleepAnalysis)] as [HKObjectType]) }
        if e.readWeight { read.insert(HKQuantityType(.bodyMass)) }
        /// Reading existing workouts prevents duplicates.
        if e.saveWorkouts { read.insert(HKObjectType.workoutType()) }
        let write: Set<HKSampleType> = e.saveWorkouts ? [HKObjectType.workoutType()] : []
        guard !read.isEmpty || !write.isEmpty else { return true }
        do { try await store.requestAuthorization(toShare: write, read: read); return true } catch { return false }
    }

    // MARK: Values for the "Body" tab

    func load() async {
        guard isAvailable else { return }
        let e = AppStore.shared.data.settings
        if e.readRecovery {
            restingHeartRate = await weeklyTrend(.restingHeartRate, Self.perMinute)
            hrv = await weeklyTrend(.heartRateVariabilitySDNN, .secondUnit(with: .milli))
            cardioFitness = await weeklyTrend(.vo2Max, HKUnit(from: "ml/kg*min"))
            await loadSleep()
        } else { restingHeartRate = nil; hrv = nil; cardioFitness = nil; sleep = nil; nights = [:] }
        weight = e.readWeight ? await weeklyTrend(.bodyMass, .gramUnit(with: .kilo)) : nil
    }

    private func weeklyTrend(_ kind: HKQuantityTypeIdentifier, _ unit: HKUnit) async -> Trend? {
        let type = HKQuantityType(kind), k = Calendar.mondayFirst, now = Date()
        let from = k.date(byAdding: .day, value: -49, to: k.startOfDay(for: now))!
        let q = HKStatisticsCollectionQueryDescriptor(predicate: .quantitySample(type: type, predicate: HKQuery.predicateForSamples(withStart: from, end: now)),
                                                      options: .discreteAverage, anchorDate: from, intervalComponents: DateComponents(day: 7))
        guard let r = try? await q.result(for: store) else { return nil }
        var w: [Double] = []
        r.enumerateStatistics(from: from, to: now) { s, _ in if let m = s.averageQuantity() { w.append(m.doubleValue(for: unit)) } }
        return w.isEmpty ? nil : Trend(values: w)
    }

    private func loadSleep() async {
        let k = Calendar.mondayFirst, today = k.startOfDay(for: Date()), from = k.date(byAdding: .day, value: -90, to: today)!
        let q = HKSampleQueryDescriptor(predicates: [.categorySample(type: HKCategoryType(.sleepAnalysis), predicate: HKQuery.predicateForSamples(withStart: from, end: Date()))],
                                        sortDescriptors: [SortDescriptor(\.startDate)])
        guard let l = try? await q.result(for: store) else { return }
        let asleep = Set(HKCategoryValueSleepAnalysis.allAsleepValues.map(\.rawValue))
        var perNight: [Date: [DateInterval]] = [:]
        for s in l where asleep.contains(s.value) {
            /// Sleep after 6 pm belongs to the next day.
            perNight[k.startOfDay(for: s.endDate.addingTimeInterval(6 * 3600)), default: []].append(DateInterval(start: s.startDate, end: s.endDate))
        }
        nights = perNight.mapValues(SleepMath.hours)
        let week = (0..<7).reversed().compactMap { nights[k.date(byAdding: .day, value: -$0, to: today)!] }
        sleep = week.isEmpty ? nil : Trend(values: week)
    }

    var lastNight: Double? { nights[Calendar.mondayFirst.startOfDay(for: Date())] }

    // MARK: Heart rate during a workout

    private func readHeartRate(from: Date, until: Date) async -> HeartRateCurve? {
        let q = HKSampleQueryDescriptor(predicates: [.quantitySample(type: Self.heartRate, predicate: HKQuery.predicateForSamples(withStart: from, end: until, options: .strictStartDate))],
                                        sortDescriptors: [SortDescriptor(\.startDate)])
        guard let l = try? await q.result(for: store), l.count > 1 else { return nil }
        return HeartRateCurve(values: l.map { HeartRateSample(time: $0.startDate, heartRate: $0.quantity.doubleValue(for: Self.perMinute).rounded()) }).thinned()
    }

    /// The watch often delivers samples minutes later, so recent workouts are checked again and again.
    func fetchMissingHeartRate() async {
        let s = AppStore.shared
        guard isAvailable, s.data.settings.readHeartRate else { return }
        for t in s.data.workouts where t.end != nil && t.start > Date().addingTimeInterval(-14 * 86400) {
            let existing = s.data.heartRate[t.id]
            guard existing == nil || t.end! > Date().addingTimeInterval(-86400), let p = await readHeartRate(from: t.start, until: t.end!) else { continue }
            if p != existing { s.update { $0.heartRate[t.id] = p } }
        }
    }

    // MARK: Recording and saving workouts

    /// AirPods and chest straps only send heart rate to the iPhone during an active recording. The watch records on its own.
    func startWorkout(_ start: Date) async {
        let e = AppStore.shared.data.settings
        guard isAvailable, e.saveWorkouts, e.readHeartRate, e.heartRateSensor != .watch else { return }
        if #available(iOS 26.0, *) {
            let a = Recording(store)
            if await a.begin(start) { session = a }
        }
    }

    func discard() async {
        if #available(iOS 26.0, *), let a = session as? Recording { await a.discard() }
        session = nil
    }

    func endWorkout(_ id: UUID) async {
        let s = AppStore.shared
        guard isAvailable, let t = s.data.workouts.first(where: { $0.id == id }), let end = t.end, end > t.start else { return }
        if s.data.settings.saveWorkouts {
            var done = false
            if #available(iOS 26.0, *), let a = session as? Recording { done = await a.end(end) }
            if !done { done = await saveWorkout(t, end) }
            if done { s.update { $0.inHealth.insert(id) } }
        } else { await discard() }
        session = nil
        await fetchMissingHeartRate()
    }

    /// If the watch already recorded this workout, it is not saved a second time.
    private func saveWorkout(_ t: Workout, _ end: Date) async -> Bool {
        guard store.authorizationStatus(for: HKObjectType.workoutType()) == .sharingAuthorized else { return false }
        let q = HKSampleQueryDescriptor(predicates: [.workout(HKQuery.predicateForSamples(withStart: t.start, end: end))], sortDescriptors: [SortDescriptor(\.startDate)])
        if let existing = try? await q.result(for: store), existing.contains(where: { min($0.endDate, end).timeIntervalSince(max($0.startDate, t.start)) > end.timeIntervalSince(t.start) / 2 }) { return true }
        let k = HKWorkoutConfiguration()
        k.activityType = .traditionalStrengthTraining
        k.locationType = .indoor
        let b = HKWorkoutBuilder(healthStore: store, configuration: k, device: .local())
        do {
            try await b.beginCollection(at: t.start)
            try await b.addMetadata([HKMetadataKeyWorkoutBrandName: "Gym-Tracker " + t.day.name])
            try await b.endCollection(at: end)
            return try await b.finishWorkout() != nil
        } catch { return false }
    }
}

@available(iOS 26.0, *)
@MainActor private final class Recording {
    private let store: HKHealthStore
    private var s: HKWorkoutSession?
    private var b: HKLiveWorkoutBuilder?
    init(_ store: HKHealthStore) { self.store = store }

    func begin(_ start: Date) async -> Bool {
        let k = HKWorkoutConfiguration()
        k.activityType = .traditionalStrengthTraining
        k.locationType = .indoor
        do {
            let s = try HKWorkoutSession(healthStore: store, configuration: k), b = s.associatedWorkoutBuilder()
            b.dataSource = HKLiveWorkoutDataSource(healthStore: store, workoutConfiguration: k)
            s.startActivity(with: start)
            try await b.beginCollection(at: start)
            self.s = s
            self.b = b
            return true
        } catch { return false }
    }
    func end(_ d: Date) async -> Bool {
        guard let s, let b else { return false }
        s.end()
        do {
            try await b.endCollection(at: d)
            return try await b.finishWorkout() != nil
        } catch { return false }
    }
    func discard() async { s?.end(); b?.discardWorkout() }
}
