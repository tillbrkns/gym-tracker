import SwiftUI

struct BodyView: View {
    @EnvironmentObject private var s: AppStore
    @EnvironmentObject private var health: HealthService
    @Environment(\.palette) private var f

    private var isConnected: Bool { let e = s.data.settings; return e.readHeartRate || e.readRecovery || e.readWeight }

    var body: some View {
        Screen(tabBar: .body) {
            TitleText("Body")
            if let t = s.analysis.workouts.last(where: { s.data.heartRate[$0.id] != nil }), let p = s.data.heartRate[t.id], let end = t.end {
                Button { s.path = [.heartRate(t.id)] } label: {
                    Card {
                        HStack { Text("Heart rate in your last workout").font(.app(17, .medium)); Spacer(); Icon(.forward, 20) }
                        HeartRateChart(p: p, from: t.start, until: end).frame(height: 50)
                        MutedText("\(t.day.name), \(Format.date(t.start, "EEEE")), average \(p.average)", 14)
                    }
                }
                .buttonStyle(PressStyle())
            }
            if !isConnected {
                Text("With Apple Health you can see here how your heart rate develops during workouts and whether you are getting fitter.").font(.app(17)).lineSpacing(3)
                PrimaryButton("Connect Apple Health") {
                    s.update { $0.settings.readHeartRate = true; $0.settings.readRecovery = true; $0.settings.readWeight = true; $0.settings.saveWorkouts = true }
                    Task {
                        if await !health.requestAccess() { s.notice = "Apple Health is not available here." }
                        await health.load()
                        await health.fetchMissingHeartRate()
                    }
                }
            }
            CardGrid { measurements }
            if isConnected && hasNoValues { MutedText("No values yet. Check in the Health app under Sharing, Apps, Gym-Tracker whether reading is allowed.") }
            if !correlations.isEmpty {
                SectionTitle("Correlations")
                VStack(spacing: 0) { ForEach(correlations, id: \.0) { ValueRow(t: $0.0, v: $0.1) } }
                MutedText("Compared with your other workouts.", 14)
            }
        }
        .task { await health.load() }
        .refreshable { await health.load(); await health.fetchMissingHeartRate() }
    }

    private var hasNoValues: Bool { health.restingHeartRate == nil && health.sleep == nil && health.weight == nil && health.hrv == nil && health.cardioFitness == nil && s.data.heartRate.isEmpty }

    @ViewBuilder private var measurements: some View {
        let recovery = Trend(values: s.analysis.workouts.compactMap { s.data.heartRate[$0.id]?.recovery }.suffix(12).map(Double.init))
        value("Resting heart rate", health.restingHeartRate) { Format.decimal($0, digits: 0) }
        value("Recovery after sets", recovery.values.isEmpty ? nil : recovery, unit: " in 1 min") { "−" + Format.decimal($0, digits: 0) }
        if let sl = health.sleep {
            tile("Sleep", Format.hours(Int((sl.values.reduce(0, +) / Double(sl.values.count) * 60).rounded())), "weekly average", sl.values)
        }
        value("Body weight", health.weight, unit: " kg") { Format.decimal($0, digits: 1) }
        value("Recovery (HRV)", health.hrv, unit: " ms") { Format.decimal($0, digits: 0) }
        value("Cardio (VO₂max)", health.cardioFitness) { Format.decimal($0, digits: 1) }
    }
    @ViewBuilder private func value(_ n: String, _ m: Trend?, unit: String = "", _ text: @escaping (Double) -> String) -> some View {
        if let m, let j = m.current { tile(n, text(j) + unit, m.baseline.map { "started at " + text($0) } ?? "first value", m.values) }
    }
    private func tile(_ n: String, _ v: String, _ subtitle: String, _ w: [Double]) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            MutedText(n, 14).lineLimit(1).minimumScaleFactor(0.8)
            Text(v).font(.app(21, .bold)).lineLimit(1).minimumScaleFactor(0.7)
            Sparkline(values: w).frame(height: 24)
            MutedText(subtitle, 14).lineLimit(1).minimumScaleFactor(0.8)
        }
        .padding(.horizontal, 13).padding(.vertical, 9).frame(maxWidth: .infinity, alignment: .leading).glass(20).accessibilityElement(children: .combine)
    }

    private var correlations: [(String, String)] {
        let a = s.analysis, k = Calendar.mondayFirst
        var l: [(String, String)] = []
        if let p = a.difference({ t in health.nights[k.startOfDay(for: t.start)].map { $0 >= 7 } }) { l.append(("After more than 7 hours of sleep", Format.percent(p) + " strength")) }
        if let p = a.difference({ t in t.moodBefore.map { $0 >= 4 } }) { l.append(("Feeling good beforehand", Format.percent(p) + " strength")) }
        return l
    }
}

struct HeartRateView: View {
    let id: UUID
    @EnvironmentObject private var s: AppStore
    @EnvironmentObject private var health: HealthService
    @State private var shownID: UUID?

    var body: some View {
        let withPulse = s.analysis.workouts.filter { s.data.heartRate[$0.id] != nil && $0.end != nil }
        let n = withPulse.firstIndex { $0.id == shownID ?? id }
        Screen {
            BackRow("Back")
            if let n, let p = s.data.heartRate[withPulse[n].id], let end = withPulse[n].end {
                let t = withPulse[n]
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        TitleText("Workout heart rate")
                        MutedText("\(t.day.name), \(Format.date(t.start, "EEEE, d MMMM")), \(Format.clock(t.start)) to \(Format.clock(end))")
                    }
                    Spacer(minLength: 0)
                }
                Card { HeartRateChart(p: p, from: t.start, until: end, showsAxes: true).frame(height: 190) }
                HStack(alignment: .top, spacing: 8) {
                    Stat(n: "\(p.average)", t: "average")
                    Stat(n: "\(Int(p.peak?.heartRate ?? 0))", t: "peak")
                    if let e = p.recovery { Stat(n: "−\(e)", t: "in 1 min rest") }
                }
                SectionTitle("Highest heart rate")
                VStack(spacing: 0) { ForEach(p.peaks(), id: \.self) { ValueRow(t: "at \(Format.clock($0.time))", v: "\(Int($0.heartRate))") } }
                HStack {
                    if n > 0 { TextButton("Previous workout") { shownID = withPulse[n - 1].id } }
                    Spacer()
                    if n + 1 < withPulse.count { TextButton("Next workout") { shownID = withPulse[n + 1].id } }
                }
                let fitter = comparison(withPulse)
                if !fitter.isEmpty {
                    SectionTitle("Are you getting fitter?")
                    VStack(spacing: 0) { ForEach(fitter, id: \.0) { ValueRow(t: $0.0, v: $0.1) } }
                    MutedText("From the first to the latest value.", 14)
                }
            } else { Text("There is no heart rate for this workout.").font(.app(17)) }
        }
    }
    private func comparison(_ withPulse: [Workout]) -> [(String, String)] {
        var l: [(String, String)] = []
        let e = withPulse.compactMap { s.data.heartRate[$0.id]?.recovery }
        if e.count > 1 { l.append(("Recovery in 1 minute", "−\(e.first!) → −\(e.last!)")) }
        if let r = health.restingHeartRate, let a = r.baseline, let b = r.current { l.append(("Resting heart rate", "\(Int(a.rounded())) → \(Int(b.rounded()))")) }
        return l
    }
}
