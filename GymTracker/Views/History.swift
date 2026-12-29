import SwiftUI

struct HistoryView: View {
    @EnvironmentObject private var s: AppStore
    @Environment(\.palette) private var f
    @State private var week = false
    @State private var day = WorkoutDay.upper
    @State private var weekOffset = 0

    var body: some View {
        Screen(tabBar: .history) {
            TitleText("History")
            SegmentedSwitch(values: [(false, "Exercises"), (true, "Week")], selected: week) { week = $0 }
            if s.analysis.workouts.isEmpty { Text("After your first workout you can see here how you get stronger.").font(.app(17)).lineSpacing(3) }
            else if week { weekReview } else { exerciseGrid }
        }
    }

    /// Series from the plan in their order, followed by everything trained in the past
    private var seriesList: [(id: String, name: String)] {
        var l: [(id: String, name: String, day: WorkoutDay, rank: Int)] = []
        for t in s.analysis.workouts { for e in t.entries where !l.contains(where: { $0.id == e.series }) {
            let plannedDay = WorkoutDay.allCases.first { d in s.data.plan[d].contains { $0.id == e.exercise } }
            l.append((e.series, e.name, plannedDay ?? t.day, s.data.plan[plannedDay ?? t.day].firstIndex { $0.id == e.exercise } ?? 99))
        } }
        return l.filter { $0.day == day }.sorted { ($0.rank, $0.id) < ($1.rank, $1.id) }.map { ($0.id, $0.name) }
    }

    @ViewBuilder private var exerciseGrid: some View {
        HStack(spacing: 4) {
            ForEach(WorkoutDay.allCases, id: \.self) { t in
                Button { day = t } label: { Text(t.name).font(.app(16)).padding(.horizontal, 14).frame(minHeight: 44).background(t == day ? f.highlight : .clear, in: Capsule()) }.buttonStyle(PressStyle()).accessibilityAddTraits(t == day ? .isSelected : [])
            }
        }
        if seriesList.isEmpty { Text("No \(day.name.lowercased()) workout yet.").font(.app(17)) }
        CardGrid {
            ForEach(seriesList, id: \.id) { r in
                if let l = s.analysis.history(r.id).last {
                    Button { s.path = [.exercise(r.id)] } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(r.name).font(.app(16, .bold)).tracking(-0.3).lineLimit(1).minimumScaleFactor(0.75)
                            Sparkline(values: s.analysis.curve(r.id))
                            HStack(spacing: 4) { Text(Format.workoutSet(l.workoutSet)).lineLimit(1).layoutPriority(1); if isFromOtherGym(r.id, l) { MutedText(s.gymName(l.entry.gym), 13).lineLimit(1) }; Spacer(minLength: 0); MutedText(s.analysis.improvement(r.id).map(Format.percent) ?? "Start") .lineLimit(1) }.font(.app(15)).minimumScaleFactor(0.75)
                        }
                        .padding(.horizontal, 13).padding(.vertical, 10).frame(height: 102).glass(20)
                    }
                    .buttonStyle(PressStyle())
                }
            }
        }
        Button { s.path = [.workouts] } label: { Row(t: "All workouts", subtitle: "View and edit") { Icon(.forward, 20) } }.buttonStyle(PressStyle())
    }

    /// If the last value came from a different gym than usual, its name is shown.
    private func isFromOtherGym(_ series: String, _ l: Analysis.WorkoutResult) -> Bool {
        s.hasSeveralGyms && l.machine != "free" && s.analysis.factors(series)[l.machine]?.isMain == false
    }

    @ViewBuilder private var weekReview: some View {
        let w = s.analysis.week(weekOffset), v = s.analysis.week(weekOffset - 1), lastDay = w.until.addingTimeInterval(-3600)
        HStack {
            IconButton(.back, "Previous week") { weekOffset -= 1 }.disabled(w.from <= (s.analysis.workouts.first?.start ?? w.from)).opacity(w.from <= (s.analysis.workouts.first?.start ?? w.from) ? 0.35 : 1)
            Spacer()
            Text("\(Format.date(w.from, Calendar.mondayFirst.isDate(w.from, equalTo: lastDay, toGranularity: .month) ? "d" : "d MMM")) to \(Format.date(lastDay))").font(.app(17, .medium))
            Spacer()
            IconButton(.forward, "Next week") { weekOffset += 1 }.disabled(weekOffset >= 0).opacity(weekOffset >= 0 ? 0.35 : 1)
        }
        if w.workouts.isEmpty { Text("No workout this week.").font(.app(17)) } else {
            Card {
                HStack(alignment: .top, spacing: 12) {
                    comparison(Format.grouped(w.volume) + " kg", "lifted", Format.grouped(v.volume))
                    comparison("\(w.sets)", "sets", "\(v.sets)")
                    comparison(Format.hours(w.minutes), "trained", Format.hours(v.minutes))
                }
            }
            SectionTitle("Sets per muscle")
            let m = s.analysis.setsPerMuscle(w), highest = max(1, m.map(\.sets).max() ?? 1)
            VStack(spacing: 0) {
                ForEach(m, id: \.muscle) { q in
                    HStack(spacing: 10) {
                        Text(q.muscle).frame(width: 96, alignment: .leading).lineLimit(1)
                        GeometryReader { g in Capsule().fill(f.divider).overlay(alignment: .leading) { Capsule().fill(f.line).frame(width: g.size.width * CGFloat(q.sets) / CGFloat(highest)) } }.frame(height: 8)
                        Text("\(q.sets)").frame(width: 28, alignment: .trailing).monospacedDigit()
                    }
                    .font(.app(15)).frame(minHeight: 28).accessibilityElement(children: .combine)
                }
            }
            let st = s.analysis.improved(w)
            if !st.isEmpty {
                SectionTitle("Got stronger")
                VStack(spacing: 0) { ForEach(st, id: \.name) { ValueRow(t: $0.name, v: $0.text) } }
            }
        }
    }
    private func comparison(_ n: String, _ t: String, _ former: String) -> some View {
        VStack(alignment: .leading, spacing: 1) { Text(n).font(.app(22, .bold)).lineLimit(1).minimumScaleFactor(0.6); MutedText(t, 14); MutedText("before " + former, 14).lineLimit(1).minimumScaleFactor(0.7) }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// One exercise in detail
struct ExerciseHistoryView: View {
    let series: String
    @EnvironmentObject private var s: AppStore
    @Environment(\.palette) private var f

    var body: some View {
        let v = s.analysis.history(series), top = v.max { $0.strength < $1.strength }, equivalent = s.analysis.equivalentWeights(series)
        Screen {
            BackRow("History")
            if let l = v.last, let top, let oldest = v.first {
                HStack { TitleText(l.entry.name); Spacer(minLength: 0); MuscleImage(image: image(l.entry.exercise)).frame(width: 84, height: 84).padding(.vertical, -8) }
                HStack(alignment: .top, spacing: 8) {
                    Stat(n: Format.workoutSet(top.workoutSet), t: equivalent.isEmpty ? "Best" : "Best, " + s.machineName(series, top.machine))
                    Stat(n: s.analysis.improvement(series).map(Format.percent) ?? "Start", t: "since \(Format.date(oldest.date))")
                }
                Card {
                    Sparkline(values: s.analysis.curve(series), showsAllPoints: v.count < 25).frame(height: 150)
                    HStack { MutedText(Format.date(oldest.date), 13); Spacer(); MutedText(Format.date(l.date), 13) }
                }
                SectionTitle("Recent workouts")
                VStack(spacing: 0) {
                    ForEach(v.suffix(6).reversed(), id: \.workout) { t in
                        Row(t: t.entry.doneSets.map { Format.workoutSet($0) }.joined(separator: ", "), subtitle: Format.date(t.date, "EE, d MMMM") + (equivalent.isEmpty ? "" : ", " + s.machineName(series, t.machine))) { EmptyView() }
                    }
                }
                if !equivalent.isEmpty {
                    SectionTitle("Feels equally heavy")
                    VStack(spacing: 0) { ForEach(equivalent) { g in Row(t: s.machineName(series, g.id), subtitle: g.samples < 3 ? "Still getting more accurate" : nil) { Text(Format.decimal(g.weight) + " kg").font(.app(17, .semibold)) } } }
                }
                MutedText("The curve combines weight and reps and shows the best value of your last three workouts. So more weight with fewer reps can still be progress.", 14)
            }
        }
    }
    private func image(_ id: String) -> String? { s.data.plan.exercise(id)?.image ?? (Catalog.upper + Catalog.lower).first { $0.id == id }?.image }
}

struct AllWorkoutsView: View {
    @EnvironmentObject private var s: AppStore
    var body: some View {
        Screen {
            BackRow("History")
            TitleText("All workouts")
            LazyVStack(spacing: 0) {
                ForEach(s.analysis.workouts.reversed()) { t in
                    Button { s.path.append(.workout(t.id)) } label: {
                        Row(t: "\(t.day.name), \(Format.date(t.start, "EE, d MMMM"))", subtitle: (s.data.gyms.isEmpty ? "" : s.gymName(t.gym) + ", ") + "\(t.minutes) min, \(t.setCount) \(t.setCount == 1 ? "set" : "sets")", rowHeight: 58) { Icon(.forward, 20) }
                    }
                    .buttonStyle(PressStyle())
                }
            }
        }
    }
}

/// Correct old sets. Start, end and feeling never change here.
struct EditWorkoutView: View {
    let id: UUID
    @EnvironmentObject private var s: AppStore
    @Environment(\.palette) private var f
    @State private var confirmsDelete = false
    @FocusState private var field: InputField?

    var body: some View {
        Screen {
            BackRow("All workouts")
            if let n = s.data.workouts.firstIndex(where: { $0.id == id }) {
                let t = s.data.workouts[n]
                VStack(alignment: .leading, spacing: 2) {
                    TitleText(t.day.name)
                    MutedText("\(Format.date(t.start, "EEEE, d MMMM yyyy")), \(Format.clock(t.start)) to \(Format.clock(t.end ?? t.start))")
                    if let v = t.moodBefore, let h = t.moodAfter { MutedText("Feeling: \(v) before, \(h) after") }
                }
                if s.data.heartRate[id] != nil { Button { s.path.append(.heartRate(id)) } label: { Row(t: "View heart rate") { Icon(.forward, 20) } }.buttonStyle(PressStyle()) }
                ForEach(Array(t.entries.enumerated()), id: \.element.id) { k, e in
                    SectionTitle(e.name)
                    ForEach(e.sets.indices, id: \.self) { i in
                        HStack(spacing: 6) {
                            Text("Set \(i + 1)").font(.app(16)).frame(maxWidth: .infinity, alignment: .leading)
                            NumberField(value: Format.decimal(e.sets[i].kilo), placeholder: "kg", allowsDecimals: true, name: "\(e.name), set \(i + 1), weight", field: .warm(k * 100 + i), focus: $field) { x in if let g = Format.weight(x) { update(e.id) { if $0.sets.indices.contains(i) { $0.sets[i].weight = g } } } }
                            MutedText("kg ×")
                            NumberField(value: "\(e.sets[i].reps)", placeholder: "reps", allowsDecimals: false, name: "\(e.name), set \(i + 1), reps", field: .warmReps(k * 100 + i), focus: $field) { x in if let w = Int(x), w > 0 { update(e.id) { if $0.sets.indices.contains(i) { $0.sets[i].reps = w } } } }
                        }
                        .id("\(e.id)-\(i)")
                    }
                }
                TextButton("Delete workout") { confirmsDelete = true }.frame(maxWidth: .infinity)
            }
        }
        /// Room for the "Done" button above the keyboard
        .safeAreaInset(edge: .bottom, spacing: 0) { if field != nil { Color.clear.frame(height: 56) } }
        .toolbar { ToolbarItemGroup(placement: .keyboard) { Button("Done") { field = nil }; Spacer() } }
        .alert("Delete this workout for good?", isPresented: $confirmsDelete) {
            Button("Delete", role: .destructive) {
                s.path.removeLast()
                s.update { d in d.workouts.removeAll { $0.id == id }; d.heartRate[id] = nil }
            }
            Button("Keep", role: .cancel) {}
        } message: { Text("It stays in Apple Health and Habits.") }
    }
    private func update(_ e: UUID, _ action: (inout ExerciseEntry) -> Void) {
        s.update { d in
            guard let n = d.workouts.firstIndex(where: { $0.id == id }), let k = d.workouts[n].entries.firstIndex(where: { $0.id == e }) else { return }
            action(&d.workouts[n].entries[k])
        }
    }
}
