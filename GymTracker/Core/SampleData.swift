#if DEBUG
import Foundation

/// Sample data for tests and screenshots. Launch with the argument "-sample"; nothing is saved.
enum SampleData {
    static func data(today: Date = Date()) -> AppData {
        var d = AppData()
        d.addGym("Gym 1"); d.addGym("Gym 2")
        let secondGym = d.gyms[1].id
        let k = Calendar.mondayFirst, a = Analysis(workouts: [], plan: d.plan)
        let start: [String: Double] = ["incline": 50, "butterfly": 45, "pulldown": 60, "row": 55, "reversefly": 30, "lateral": 8, "triceps": 22.5, "biceps": 12, "crunch": 30,
                                       "legpress": 140, "legextension": 45, "legcurl": 35, "rdl": 65, "calf": 50, "legraise": 0]
        var counts: [WorkoutDay: Int] = [:]
        for w in -6...0 {
            for (i, day) in [0, 1, 3, 4].enumerated() {
                let baseDay = k.date(byAdding: .day, value: day, to: a.monday(today, plus: w))!
                let startTime = k.date(bySettingHour: 17, minute: 32, second: 0, of: baseDay)!
                guard startTime < today.addingTimeInterval(-7200) else { continue }
                let t: WorkoutDay = i % 2 == 0 ? .upper : .lower, n = counts[t, default: 0]
                counts[t] = n + 1
                let atOtherGym = n % 5 == 3
                d.gym = atOtherGym ? secondGym : ""
                d.startWorkout(t, mood: [3, 4, 2, 3, 4][n % 5], now: startTime)
                for (j, u) in d.plan[t].enumerated() {
                    d.openExercise(u.id, a)
                    let e = d.entry(u.id)!, level = Double((n + j % 3) / 4)
                    let f = atOtherGym && e.kind == .machine ? (u.id == "pulldown" ? 0.5 : 0.8) : 1
                    let kilo = ((start[u.id]! + level * u.step) * f * 2).rounded() / 2
                    let reps = u.min + (n + j % 3) % 4
                    d.update(e.id) { $0.sets = [WorkoutSet(weight: kilo, reps: reps), WorkoutSet(weight: kilo, reps: reps - 1 + n % 2)] }
                    d.checkOff(e.id, workoutSet: 0, now: startTime.addingTimeInterval(Double(j) * 380 + 120))
                    d.checkOff(e.id, workoutSet: 1, now: startTime.addingTimeInterval(Double(j) * 380 + 330))
                }
                d.markEnd(now: startTime.addingTimeInterval(3720 + Double(n % 3) * 240))
                if let id = d.finish(mood: [4, 4, 5, 3][n % 4]) { d.heartRate[id] = heartRate(startTime) }
            }
        }
        d.gym = ""
        return d
    }

    static func heartRate(_ startTime: Date) -> HeartRateCurve {
        let peaks: [(Double, Double)] = [138, 146, 128, 131, 136, 141, 139, 158, 122, 126, 125, 129, 121, 124, 126, 130, 128, 133].enumerated()
            .map { ($1, 3.5 + Double($0 / 2) * 6.5 + ($0 % 2 == 1 ? 5 : 2)) }
        return HeartRateCurve(values: (0...248).map { i in
            let t = Double(i) / 4, g = 92 + min(t, 12) * 1.6
            return HeartRateSample(time: startTime.addingTimeInterval(t * 60), heartRate: peaks.map { g + ($0.0 - g) * exp(-pow((t - $0.1) / 0.9, 2)) }.reduce(g, max).rounded())
        })
    }
}
#endif
