import XCTest
@testable import GymTracker

final class CoreTests: XCTestCase {
    let t0 = Date(timeIntervalSince1970: 1_797_000_000) // Friday, 11 December 2026

    func workout(_ day: Double, _ gym: String, _ l: [(String, Int, Double, Int)]) -> Workout {
        Workout(day: .upper, gym: gym, start: t0.addingTimeInterval(day * 86400), end: t0.addingTimeInterval(day * 86400 + 3600), entries: l.map { u, m, kg, w in
            ExerciseEntry(exercise: u, name: u, gym: gym, machine: m, kind: Catalog.exercise(u).kind, sets: [WorkoutSet(weight: kg, reps: w, done: true)])
        })
    }
    func analyze(_ d: AppData) -> Analysis { Analysis(workouts: d.workouts, plan: d.plan) }

    // MARK: Conversion

    func testPulldownInTwoGyms() {
        let a = Analysis(workouts: [workout(0, "", [("pulldown", 1, 70, 10)]), workout(2, "b", [("pulldown", 1, 35, 10)]), workout(4, "b", [("pulldown", 1, 37.5, 10)])], plan: Catalog.startingPlan)
        XCTAssertEqual(a.factors("pulldown|")["b#1"]!.value, 0.5, accuracy: 1e-9)
        XCTAssertEqual(a.improvement("pulldown|")!, 7.142857, accuracy: 1e-4)
        XCTAssertEqual(a.hint("pulldown|", machine: "#1", step: 2.5), WorkoutSet(weight: 75, reps: 10))
        XCTAssertEqual(a.equivalentWeights("pulldown|").map(\.weight), [75, 37.5])
    }
    func testTiredSwitchCountsOnlyUntilBetterExists() {
        let a1 = Analysis(workouts: [workout(0, "", [("pulldown", 1, 70, 10), ("pulldown", 2, 40, 8)])], plan: Catalog.startingPlan)
        XCTAssertEqual(a1.factors("pulldown|")["#2"]!.samples, 0)
        let a2 = Analysis(workouts: a1.workouts + [workout(2, "", [("pulldown", 2, 40, 10)])], plan: Catalog.startingPlan)
        XCTAssertEqual(a2.factors("pulldown|")["#2"]!.value, 40.0 / 70, accuracy: 1e-9)
    }
    func testFreeWeightsApplyEverywhere() {
        let a = Analysis(workouts: [workout(0, "", [("biceps", 1, 12, 10)]), workout(2, "b", [("biceps", 1, 14, 10)])], plan: Catalog.startingPlan)
        XCTAssertEqual(a.factors("biceps|").count, 1)
        XCTAssertEqual(a.lastEntry("biceps|", machine: "free")!.sets[0].weight, 14)
    }
    func testStrength() {
        XCTAssertEqual(Analysis.strength(WorkoutSet(weight: 50, reps: 11)), 68.33, accuracy: 0.01)
        XCTAssertEqual(Analysis.strength(WorkoutSet(weight: 55, reps: 8)), 69.67, accuracy: 0.01)
    }

    // MARK: Regressions

    func testSwitchingGymMidWorkoutKeepsSets() {
        var d = AppData(); d.startWorkout(.upper, mood: 3, now: t0)
        d.openExercise("pulldown", analyze(d)); var e = d.entry("pulldown")!
        d.update(e.id) { $0.sets = [WorkoutSet(weight: 70, reps: 10), WorkoutSet(weight: 75, reps: 7)] }
        d.checkOff(e.id, workoutSet: 0); d.checkOff(e.id, workoutSet: 1)
        XCTAssertTrue(d.done("pulldown"))
        d.addGym("Downtown"); XCTAssertTrue(d.done("pulldown")) // the first gym takes over everything
        XCTAssertEqual(d.activeGym?.name, "Downtown")
        d.openExercise("butterfly", analyze(d)); e = d.entry("butterfly")!
        d.update(e.id) { $0.sets[0].weight = 50 }; d.checkOff(e.id, workoutSet: 0)
        d.addGym("Campus")
        XCTAssertTrue(d.done("pulldown")); XCTAssertFalse(d.done("butterfly"))
        d.openExercise("butterfly", analyze(d)); let new = d.entry("butterfly")!
        XCTAssertNotEqual(new.id, e.id); XCTAssertEqual(new.sets.count, 1); XCTAssertNil(new.sets[0].weight)
        d.update(new.id) { $0.sets[0].weight = 40 }; d.checkOff(new.id, workoutSet: 0)
        XCTAssertTrue(d.done("butterfly"))
        d.openExercise("pulldown", analyze(d)); XCTAssertEqual(d.entry("pulldown")?.gym, "")
        d.markEnd(now: t0.addingTimeInterval(3600)); XCTAssertNotNil(d.finish(mood: 4))
        XCTAssertEqual(d.workouts[0].volume, 1945)
        XCTAssertEqual(Set(d.workouts[0].entries.map(\.gym)).count, 2)
    }
    func testForgottenWorkout() {
        var d = AppData(); d.startWorkout(.upper, mood: 3, now: t0); d.openExercise("biceps", analyze(d)); let e = d.entry("biceps")!
        d.update(e.id) { $0.sets[0].weight = 12 }
        d.checkOff(e.id, workoutSet: 0, now: t0.addingTimeInterval(1800))
        XCTAssertFalse(d.isForgotten(now: t0.addingTimeInterval(7200)))
        XCTAssertTrue(d.isForgotten(now: t0.addingTimeInterval(86400)))
        d.markEnd(now: d.activeWorkout!.lastSetAt!); _ = d.finish(mood: 3, now: t0.addingTimeInterval(86400))
        XCTAssertEqual(d.workouts[0].minutes, 30)
    }
    func testDoubleTapAndUncheck() {
        var d = AppData(); d.startWorkout(.upper, mood: 3); d.openExercise("biceps", analyze(d)); let e = d.entry("biceps")!
        XCTAssertFalse(d.checkOff(e.id, workoutSet: 0)) // weight is missing
        d.update(e.id) { $0.sets[0].weight = 12 }
        XCTAssertTrue(d.checkOff(e.id, workoutSet: 0)); XCTAssertFalse(d.checkOff(e.id, workoutSet: 0))
        XCTAssertEqual(d.entry("biceps")!.doneSets.count, 1); XCTAssertEqual(d.entry("biceps")!.sets[1].weight, 12)
        d.uncheck(e.id, workoutSet: 0); XCTAssertEqual(d.entry("biceps")!.doneSets.count, 0)
    }
    func testEmptyWorkoutDoesNotEnd() {
        var d = AppData(); d.startWorkout(.lower, mood: 3)
        XCTAssertFalse(d.markEnd()); XCTAssertNil(d.finish(mood: 3)); XCTAssertNotNil(d.activeWorkout)
    }

    // MARK: Workout flow

    func testLastTimePerSet() {
        var d = AppData()
        d.workouts = [Workout(day: .upper, gym: "", start: t0, entries: [ExerciseEntry(exercise: "pulldown", name: "Lat pulldown", gym: "", kind: .machine, sets: [WorkoutSet(weight: 70, reps: 10, done: true), WorkoutSet(weight: 75, reps: 7, done: true), WorkoutSet(weight: 60, reps: 12, done: true)])])]
        let a = analyze(d); d.startWorkout(.upper, mood: 3); d.openExercise("pulldown", a)
        let e = d.entry("pulldown")!
        XCTAssertEqual(e.sets, [WorkoutSet(weight: 70, reps: 10), WorkoutSet(weight: 75, reps: 7)])
        d.addSet(e.id, a); XCTAssertEqual(d.entry("pulldown")!.sets[2], WorkoutSet(weight: 60, reps: 12))
        for _ in 0..<9 { d.addSet(e.id, a) }; XCTAssertEqual(d.entry("pulldown")!.sets.count, 6)
    }
    func testOtherMachineAndVariants() {
        var d = AppData(); d.startWorkout(.upper, mood: 3); let a = analyze(d)
        d.openExercise("row", a); XCTAssertEqual(d.entry("row")!.name, "Cable row")
        let e = d.entry("row")!; d.update(e.id) { $0.sets[0].weight = 60 }; d.checkOff(e.id, workoutSet: 0)
        d.switchMachine("row", variant: "Barbell row", machine: 1, a)
        XCTAssertEqual(d.entry("row")!.kind, .freeWeight); XCTAssertEqual(d.activeWorkout!.entries.count, 2)
        d.switchMachine("row", variant: "Cable row", machine: 1, a)
        XCTAssertEqual(d.entry("row")!.id, e.id); XCTAssertEqual(d.activeWorkout!.entries.count, 1)
        d.switchMachine("row", variant: "Cable row", machine: 2, a)
        XCTAssertNil(d.entry("row")!.sets[0].weight)
    }

    // MARK: Analysis

    func testPersonalBests() {
        let a = Analysis(workouts: [workout(0, "", [("pulldown", 1, 70, 10)]), workout(2, "", [("pulldown", 1, 72.5, 8)]), workout(4, "", [("pulldown", 1, 70, 12)]), workout(6, "", [("pulldown", 1, 60, 5)])], plan: Catalog.startingPlan)
        XCTAssertEqual(a.personalBests.map(\.kind), [.weight, .workoutSet])
    }
    func testStreakWithTimeOff() {
        let m = Analysis(workouts: [], plan: Catalog.startingPlan).monday(t0)
        func t(_ w: Int, _ d: Int) -> Workout { Workout(day: .upper, gym: "", start: m.addingTimeInterval(Double(w * 7 + d) * 86400 + 60000)) }
        let l = [t(0, 0), t(0, 2), t(1, 0), t(1, 2), t(3, 0), t(3, 1)], a = Analysis(workouts: l, plan: Catalog.startingPlan)
        let today = m.addingTimeInterval(4 * 7 * 86400 + 3600)
        XCTAssertEqual(a.streak(goal: 2, timesOff: [], today: today).current, 1)
        XCTAssertEqual(a.streak(goal: 2, timesOff: [], today: today).record, 2)
        let pause = TimeOff(from: m.addingTimeInterval(14 * 86400), until: m.addingTimeInterval(20 * 86400), reason: .vacation)
        XCTAssertEqual(a.streak(goal: 2, timesOff: [pause], today: today).current, 3)
    }
    /// Leg raises first without, then with added weight: percentages must stay sensible.
    func testWithoutAndWithWeight() {
        let a = Analysis(workouts: [workout(0, "", [("legraise", 1, 0, 15)]), workout(7, "", [("legraise", 1, 0, 18)]), workout(14, "", [("legraise", 1, 2.5, 18)])], plan: Catalog.startingPlan)
        XCTAssertEqual(a.improvement("legraise|")!, 15.6, accuracy: 0.1)
        XCTAssertEqual(a.dayForm(a.workouts[2])!, 11.83, accuracy: 0.05)
        let b = Analysis(workouts: [workout(0, "", [("pulldown", 1, 0, 10)]), workout(7, "", [("pulldown", 1, 50, 10)])], plan: Catalog.startingPlan)
        XCTAssertNil(b.improvement("pulldown|")); XCTAssertNil(b.dayForm(b.workouts[1]))
        let d = SampleData.data(today: t0.addingTimeInterval(86400 * 50)), c = Analysis(workouts: d.workouts, plan: d.plan)
        for u in d.plan.all { if let p = c.improvement(SeriesKey.key(u.id, u.variants.first?.name)) { XCTAssertLessThan(abs(p), 60, u.id) } }
        for t in c.workouts { if let f = c.dayForm(t) { XCTAssertLessThan(abs(f), 30) } }
    }
    func testTip() {
        var t = workout(0, "", [("butterfly", 1, 55, 12)]); t.entries[0].sets.append(WorkoutSet(weight: 55, reps: 12, done: true))
        let a = Analysis(workouts: [t], plan: Catalog.startingPlan)
        XCTAssertEqual(a.tips(t).map(\.weight), [57.5])
        t.entries[0].sets[1].reps = 11; XCTAssertTrue(a.tips(t).isEmpty)
    }
    func testHeartRate() {
        let p = SampleData.heartRate(t0)
        XCTAssertEqual(p.peak?.heartRate, 158); XCTAssertEqual(p.peaks().count, 3); XCTAssertNotNil(p.recovery)
        XCTAssertEqual(p.thinned(50).peak?.heartRate, 158)
    }

    // MARK: Storage

    func testSaveLoadAndBrokenFile() throws {
        let s = DataFile(folder: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
        var d = SampleData.data(today: t0.addingTimeInterval(86400 * 14)); d.startWorkout(.upper, mood: 2, now: t0)
        XCTAssertGreaterThan(d.workouts.count, 20)
        try s.write(d); XCTAssertEqual(s.load(), d)
        try Data("broken".utf8).write(to: s.fileURL); XCTAssertEqual(s.load(), d)
        XCTAssertTrue(try FileManager.default.contentsOfDirectory(atPath: s.folder.path).contains { $0.hasPrefix("unreadable") })
        XCTAssertThrowsError(try DataFile.read(Data(#"{"version":99}"#.utf8)))
    }
    func testUpgradeFromVersion1() throws {
        let json = #"""
        {"version":1,"gym":"","gyms":[{"id":"","name":"Latzug","farbe":2,"breite":50.5,"laenge":8.25}],"maschinen":{"rudern|Rudern am Kabel|#2":"Hammer"},
        "auszeiten":[{"id":"00000000-0000-0000-0000-000000000001","von":"2026-12-01T00:00:00.000Z","bis":"2026-12-08T00:00:00.000Z","grund":"Krankheit"}],
        "einstellungen":{"farbe":1,"intensitaet":70,"gymErkennen":true,"wochenziel":3,"pulsLesen":true,"ruheLesen":false,"gewichtLesen":false,"trainingSpeichern":true,"pulsmesser":"Brustgurt","habits":true,"pose":2},
        "habitsOffen":["2026-12-02"],"inHealth":[],"offeneUebung":"rudern",
        "plan":{"ok":[{"id":"rudern","name":"Rudern","bild":"rudern","art":"geraet","bauch":false,"saetze":2,"min":8,"max":12,"aufwaermen":1,"schritt":2.5,"muskeln":["Rücken"],"varianten":[{"name":"Rudern am Kabel","art":"geraet"}],"notizen":{"":"ok"}}],
                "uk":[{"id":"presse","name":"My press","bild":"presse","art":"geraet","bauch":false,"saetze":3,"min":8,"max":12,"aufwaermen":0,"schritt":5,"muskeln":["Beine vorn"],"varianten":[],"notizen":{}}]},
        "puls":["00000000-0000-0000-0000-000000000002",{"werte":[{"zeit":"2026-12-02T17:00:00.000Z","puls":120}]}],
        "trainings":[{"id":"00000000-0000-0000-0000-000000000002","tag":"ok","gym":"","start":"2026-12-02T17:00:00.000Z","ende":"2026-12-02T18:00:00.000Z","gefuehlVorher":3,"gefuehlNachher":4,"eintraege":[
          {"id":"00000000-0000-0000-0000-000000000003","uebung":"rudern","name":"Rudern am Kabel","variante":"Rudern am Kabel","gym":"","maschine":2,"art":"geraet","bauch":false,"saetze":[{"gewicht":62.5,"wdh":10,"fertig":true}],"aufwaermen":[{"gewicht":30}]}]}]}
        """#
        let d = try DataFile.read(Data(json.utf8)), w = d.workouts[0], e = w.entries[0]
        XCTAssertEqual(d.version, AppData.version)
        XCTAssertEqual(d.gyms[0], Gym(id: "", name: "Latzug", color: 2, latitude: 50.5, longitude: 8.25))
        XCTAssertEqual(d.machines, ["row|Cable row|#2": "Hammer"])
        XCTAssertEqual(d.timesOff[0].reason, .illness)
        XCTAssertEqual(d.settings.heartRateSensor, .chestStrap); XCTAssertEqual(d.settings.intensity, 70); XCTAssertTrue(d.settings.saveWorkouts)
        XCTAssertEqual(d.pendingHabits, ["2026-12-02"]); XCTAssertEqual(d.openExerciseID, "row")
        XCTAssertEqual(d.plan.upper[0].id, "row"); XCTAssertEqual(d.plan.upper[0].muscles, ["Back"]); XCTAssertEqual(d.plan.upper[0].notes, ["": "ok"])
        XCTAssertEqual(d.plan.lower[0].name, "My press"); XCTAssertEqual(d.plan.lower[0].image, "legpress")
        XCTAssertEqual(w.day, .upper); XCTAssertEqual(w.minutes, 60); XCTAssertEqual(w.moodAfter, 4)
        XCTAssertEqual(e.series, "row|Cable row"); XCTAssertEqual(e.machine, 2); XCTAssertEqual(e.warmups, [WarmupSet(weight: 30)])
        XCTAssertEqual(e.doneSets, [WorkoutSet(weight: 62.5, reps: 10, done: true)])
        XCTAssertEqual(d.heartRate[w.id]?.peak?.heartRate, 120)

        let s = DataFile(folder: FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString))
        try FileManager.default.createDirectory(at: s.folder, withIntermediateDirectories: true)
        try Data(json.utf8).write(to: s.fileURL)
        let loaded = try XCTUnwrap(s.load()); XCTAssertEqual(loaded, d)
        try s.write(loaded); XCTAssertEqual(s.load(), d)
        XCTAssertEqual(try Data(contentsOf: s.folder.appendingPathComponent("gym-tracker-version-1.json")), Data(json.utf8))
    }
    func testFormat() {
        XCTAssertEqual(Format.decimal(62.5), "62.5"); XCTAssertEqual(Format.decimal(70), "70"); XCTAssertEqual(Format.grouped(24900), "24,900")
        XCTAssertEqual(Format.sanitized("12345,678"), "123,67"); XCTAssertEqual(Format.weight("62.5"), 62.5); XCTAssertNil(Format.weight(""))
        XCTAssertEqual(Format.percent(7.14), "+7%"); XCTAssertEqual(Format.hours(245), "4:05 h")
        XCTAssertEqual(Format.weight("62.5"), 62.5); XCTAssertEqual(Format.sanitized("62,"), "62,"); XCTAssertEqual(Format.sanitized("62.5.1"), "62.51"); XCTAssertEqual(Format.weight(Format.sanitized("62,5")), 62.5); XCTAssertEqual(Format.reps(1), "1 rep")
    }
}
