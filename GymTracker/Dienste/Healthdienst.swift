import HealthKit

/// Liest Puls, Schlaf und Co. aus Apple Health und speichert dort die Trainings.
@MainActor final class Healthdienst: ObservableObject {
    static let shared = Healthdienst()
    private let store = HKHealthStore()

    @Published private(set) var ruhepuls: Messreihe?
    @Published private(set) var hrv: Messreihe?
    @Published private(set) var ausdauer: Messreihe?
    @Published private(set) var gewicht: Messreihe?
    /// Schlafdauer der letzten sieben Nächte
    @Published private(set) var schlaf: Messreihe?
    /// Schlaf vor einem Training, Schlüssel ist der Tagesbeginn
    @Published private(set) var naechte: [Date: Double] = [:]

    private var sitzung: AnyObject?

    static let puls = HKQuantityType(.heartRate)
    private static let proMinute = HKUnit.count().unitDivided(by: .minute())

    var moeglich: Bool { HKHealthStore.isHealthDataAvailable() }

    func erlauben() async -> Bool {
        guard moeglich else { return false }
        let e = Speicher.shared.daten.einstellungen
        var lesen: Set<HKObjectType> = []
        if e.pulsLesen { lesen.insert(Self.puls) }
        if e.ruheLesen { lesen.formUnion([HKQuantityType(.restingHeartRate), HKQuantityType(.heartRateVariabilitySDNN), HKQuantityType(.vo2Max), HKCategoryType(.sleepAnalysis)] as [HKObjectType]) }
        if e.gewichtLesen { lesen.insert(HKQuantityType(.bodyMass)) }
        /// Eigene und fremde Trainings lesen verhindert doppelte Einträge.
        if e.trainingSpeichern { lesen.insert(HKObjectType.workoutType()) }
        let schreiben: Set<HKSampleType> = e.trainingSpeichern ? [HKObjectType.workoutType()] : []
        guard !lesen.isEmpty || !schreiben.isEmpty else { return true }
        do { try await store.requestAuthorization(toShare: schreiben, read: lesen); return true } catch { return false }
    }

    // MARK: Werte für „Körper“

    func laden() async {
        guard moeglich else { return }
        let e = Speicher.shared.daten.einstellungen
        if e.ruheLesen {
            ruhepuls = await wochen(.restingHeartRate, Self.proMinute)
            hrv = await wochen(.heartRateVariabilitySDNN, .secondUnit(with: .milli))
            ausdauer = await wochen(.vo2Max, HKUnit(from: "ml/kg*min"))
            await schlafLaden()
        } else { ruhepuls = nil; hrv = nil; ausdauer = nil; schlaf = nil; naechte = [:] }
        gewicht = e.gewichtLesen ? await wochen(.bodyMass, .gramUnit(with: .kilo)) : nil
    }

    private func wochen(_ art: HKQuantityTypeIdentifier, _ einheit: HKUnit) async -> Messreihe? {
        let typ = HKQuantityType(art), k = Calendar.montags, jetzt = Date()
        let von = k.date(byAdding: .day, value: -49, to: k.startOfDay(for: jetzt))!
        let q = HKStatisticsCollectionQueryDescriptor(predicate: .quantitySample(type: typ, predicate: HKQuery.predicateForSamples(withStart: von, end: jetzt)),
                                                      options: .discreteAverage, anchorDate: von, intervalComponents: DateComponents(day: 7))
        guard let r = try? await q.result(for: store) else { return nil }
        var w: [Double] = []
        r.enumerateStatistics(from: von, to: jetzt) { s, _ in if let m = s.averageQuantity() { w.append(m.doubleValue(for: einheit)) } }
        return w.isEmpty ? nil : Messreihe(werte: w)
    }

    private func schlafLaden() async {
        let k = Calendar.montags, heute = k.startOfDay(for: Date()), von = k.date(byAdding: .day, value: -90, to: heute)!
        let q = HKSampleQueryDescriptor(predicates: [.categorySample(type: HKCategoryType(.sleepAnalysis), predicate: HKQuery.predicateForSamples(withStart: von, end: Date()))],
                                        sortDescriptors: [SortDescriptor(\.startDate)])
        guard let l = try? await q.result(for: store) else { return }
        let wach = Set(HKCategoryValueSleepAnalysis.allAsleepValues.map(\.rawValue))
        var nacht: [Date: [DateInterval]] = [:]
        for s in l where wach.contains(s.value) {
            /// Schlaf nach 18 Uhr gehört zum nächsten Tag.
            nacht[k.startOfDay(for: s.endDate.addingTimeInterval(6 * 3600)), default: []].append(DateInterval(start: s.startDate, end: s.endDate))
        }
        naechte = nacht.mapValues(Schlaf.stunden)
        let woche = (0..<7).reversed().compactMap { naechte[k.date(byAdding: .day, value: -$0, to: heute)!] }
        schlaf = woche.isEmpty ? nil : Messreihe(werte: woche)
    }

    var letzteNacht: Double? { naechte[Calendar.montags.startOfDay(for: Date())] }

    // MARK: Puls im Training

    private func pulsLesen(von: Date, bis: Date) async -> Pulsverlauf? {
        let q = HKSampleQueryDescriptor(predicates: [.quantitySample(type: Self.puls, predicate: HKQuery.predicateForSamples(withStart: von, end: bis, options: .strictStartDate))],
                                        sortDescriptors: [SortDescriptor(\.startDate)])
        guard let l = try? await q.result(for: store), l.count > 1 else { return nil }
        return Pulsverlauf(werte: l.map { Pulswert(zeit: $0.startDate, puls: $0.quantity.doubleValue(for: Self.proMinute).rounded()) }).ausgeduennt()
    }

    /// Die Watch liefert Werte oft erst Minuten später. Deshalb wird bei den letzten Trainings immer wieder nachgesehen.
    func pulsNachholen() async {
        let s = Speicher.shared
        guard moeglich, s.daten.einstellungen.pulsLesen else { return }
        for t in s.daten.trainings where t.ende != nil && t.start > Date().addingTimeInterval(-14 * 86400) {
            let da = s.daten.puls[t.id]
            guard da == nil || t.ende! > Date().addingTimeInterval(-86400), let p = await pulsLesen(von: t.start, bis: t.ende!) else { continue }
            if p != da { s.aendern { $0.puls[t.id] = p } }
        }
    }

    // MARK: Training aufzeichnen und speichern

    /// AirPods und Brustgurt liefern dem iPhone nur während einer laufenden Aufzeichnung Puls. Die Watch zeichnet selbst auf.
    func beginnen(_ start: Date) async {
        let e = Speicher.shared.daten.einstellungen
        guard moeglich, e.trainingSpeichern, e.pulsLesen, e.pulsmesser != .watch else { return }
        if #available(iOS 26.0, *) {
            let a = Aufzeichnung(store)
            if await a.los(start) { sitzung = a }
        }
    }

    func verwerfen() async {
        if #available(iOS 26.0, *), let a = sitzung as? Aufzeichnung { await a.verwerfen() }
        sitzung = nil
    }

    func beenden(_ id: UUID) async {
        let s = Speicher.shared
        guard moeglich, let t = s.daten.trainings.first(where: { $0.id == id }), let ende = t.ende, ende > t.start else { return }
        if s.daten.einstellungen.trainingSpeichern {
            var fertig = false
            if #available(iOS 26.0, *), let a = sitzung as? Aufzeichnung { fertig = await a.ende(ende) }
            if !fertig { fertig = await speichern(t, ende) }
            if fertig { s.aendern { $0.inHealth.insert(id) } }
        } else { await verwerfen() }
        sitzung = nil
        await pulsNachholen()
    }

    /// Hat die Watch dieses Training schon aufgezeichnet, wird es nicht noch einmal gespeichert.
    private func speichern(_ t: Training, _ ende: Date) async -> Bool {
        guard store.authorizationStatus(for: HKObjectType.workoutType()) == .sharingAuthorized else { return false }
        let q = HKSampleQueryDescriptor(predicates: [.workout(HKQuery.predicateForSamples(withStart: t.start, end: ende))], sortDescriptors: [SortDescriptor(\.startDate)])
        if let da = try? await q.result(for: store), da.contains(where: { min($0.endDate, ende).timeIntervalSince(max($0.startDate, t.start)) > ende.timeIntervalSince(t.start) / 2 }) { return true }
        let k = HKWorkoutConfiguration()
        k.activityType = .traditionalStrengthTraining
        k.locationType = .indoor
        let b = HKWorkoutBuilder(healthStore: store, configuration: k, device: .local())
        do {
            try await b.beginCollection(at: t.start)
            try await b.addMetadata([HKMetadataKeyWorkoutBrandName: "Gym-Tracker " + t.tag.name])
            try await b.endCollection(at: ende)
            return try await b.finishWorkout() != nil
        } catch { return false }
    }
}

@available(iOS 26.0, *)
@MainActor private final class Aufzeichnung {
    private let store: HKHealthStore
    private var s: HKWorkoutSession?
    private var b: HKLiveWorkoutBuilder?
    init(_ store: HKHealthStore) { self.store = store }

    func los(_ start: Date) async -> Bool {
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
    func ende(_ d: Date) async -> Bool {
        guard let s, let b else { return false }
        s.end()
        do {
            try await b.endCollection(at: d)
            return try await b.finishWorkout() != nil
        } catch { return false }
    }
    func verwerfen() async { s?.end(); b?.discardWorkout() }
}
