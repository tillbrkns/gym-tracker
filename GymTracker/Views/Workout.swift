import SwiftUI

struct GymButton: View {
    @EnvironmentObject private var s: AppStore
    @Environment(\.palette) private var f
    var body: some View {
        if let g = s.data.activeGym {
            Button {
                let l = s.data.gyms, i = l.firstIndex(of: g) ?? 0
                if l.count > 1 { s.update { $0.selectGym(l[(i + 1) % l.count].id) } }
            } label: {
                HStack(spacing: 6) { Icon(.pin, 18); Text(g.name).font(.app(15)).lineLimit(1) }.padding(.horizontal, 14).frame(minHeight: 44).background(f.glass, in: Capsule())
            }
            .buttonStyle(PressStyle()).accessibilityLabel(s.hasSeveralGyms ? "Switch gym, currently \(g.name)" : g.name)
        }
    }
}

struct ExerciseListView: View {
    @EnvironmentObject private var s: AppStore
    @EnvironmentObject private var health: HealthService
    @Environment(\.palette) private var f
    @State private var isBlank = false

    var body: some View {
        let l = s.data.todaysExercises
        Screen(scrolls: false) {
            BackRow(t: "Home") { GymButton() }
            TitleText(s.data.activeWorkout?.day.name ?? "Workout")
            GeometryReader { g in
                let rows = max(1, (l.count + 1) / 2), h = max(104, (g.size.height - CGFloat(rows - 1) * 10) / CGFloat(rows))
                ScrollView {
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible())], spacing: 10) { ForEach(l) { u in tile(u).frame(height: min(h, 190)) } }
                }
                .scrollIndicators(.hidden).scrollBounceBehavior(.basedOnSize)
            }
            SecondaryButton("End workout") { endWorkout() }
        }
        .overlay {
            if s.data.activeWorkout?.end != nil {
                Dialog {
                    DialogTitle("How do you feel after your workout?")
                    MoodScale { n in s.finish(mood: n) }
                    TextButton("Keep training after all") { s.update { $0.keepTraining() } }
                }
            } else if isBlank {
                Dialog {
                    DialogTitle("No set logged yet")
                    Text("Without a set there is nothing to save.").font(.app(17)).multilineTextAlignment(.center)
                    PrimaryButton("Keep training") { isBlank = false }
                    TextButton("Discard workout") {
                        isBlank = false
                        s.path = []
                        s.update { $0.discard() }
                        Task { await health.discard() }
                    }
                }
            }
        }
    }

    private func endWorkout() {
        var succeeded = false
        /// After a long gap the last set counts as the end.
        let end = s.data.isForgotten() ? s.data.activeWorkout?.lastSetAt ?? Date() : Date()
        s.update { succeeded = $0.markEnd(now: end) }
        isBlank = !succeeded
    }

    private func tile(_ u: Exercise) -> some View {
        let done = s.data.done(u.id), name = s.data.entry(u.id)?.name ?? u.variants.first?.name ?? u.name
        return Button {
            s.update { $0.openExercise(u.id, s.analysis) }
            s.path = [.list, .logExercise(u.id)]
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                MuscleImage(image: u.image, isPulsing: false).frame(maxWidth: .infinity, maxHeight: .infinity).padding(.top, 6)
                    .mask(LinearGradient(stops: [.init(color: .black, location: 0.58), .init(color: .black.opacity(0.3), location: 0.88)], startPoint: .top, endPoint: .bottom))
                Text(name).font(.app(17, .bold)).tracking(-0.34).lineLimit(1).minimumScaleFactor(0.7).padding(.horizontal, 14).padding(.top, 2).padding(.bottom, 11)
            }
            .glass(24, highlight: done)
            .overlay(alignment: .topTrailing) {
                if done { Icon(.check, 18).foregroundStyle(f.buttonText).frame(width: 28, height: 28).background(f.button, in: Circle()).padding(10) }
            }
        }
        .buttonStyle(PressStyle()).accessibilityLabel(name + (done ? ", done" : ""))
    }
}

// MARK: Exercise

enum InputField: Hashable { case weight, warm(Int), warmReps(Int) }

struct SetView: View {
    let exercise: String
    @EnvironmentObject private var s: AppStore
    @Environment(\.palette) private var f
    @State private var i = 0
    @State private var warm = false
    @State private var lockedUntil = Date.distantPast
    @State private var machines = false
    @FocusState private var field: InputField?
    private var isTyping: Bool { field != nil }

    private var u: Exercise? { s.data.todaysExercises.first { $0.id == exercise } }

    var body: some View {
        Screen(scrolls: false) {
            if let u, let e = s.data.entry(exercise) { content(u, e, min(i, e.sets.count - 1)) } else { BackRow("All exercises"); Spacer() }
        }
        .onAppear { jumpToOpenSet() }
        .onChange(of: s.data.gym) { _, _ in
            /// After switching gyms the values of the new gym apply.
            s.update { $0.openExercise(exercise, s.analysis) }
            jumpToOpenSet()
        }
        .sheet(isPresented: $machines) {
            if let u, let e = s.data.entry(exercise) {
                MachinePicker(u: u, e: e) { jumpToOpenSet() }.environment(\.palette, f).environmentObject(s).foregroundStyle(f.text).tint(f.line).presentationDetents([.medium, .large]).presentationBackground(f.dialog)
            }
        }
        .toolbar { ToolbarItemGroup(placement: .keyboard) { Button("Done") { field = nil }; Spacer() } }
    }

    private func jumpToOpenSet() {
        guard let e = s.data.entry(exercise) else { return }
        i = e.sets.firstIndex { !$0.done } ?? 0
        warm = false
        field = nil
    }

    @ViewBuilder private func content(_ u: Exercise, _ e: ExerciseEntry, _ i: Int) -> some View {
        let workoutSet = e.sets[i], extra = e.kind == .bodyweight
        let lastSets = s.analysis.lastEntry(e.series, machine: s.analysis.machine(e))?.doneSets ?? []

        BackRow(t: "All exercises") { GymButton() }
        HStack(alignment: .bottom, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                TitleText(e.name, 32)
                MutedText("Goal: \(u.sets) \(u.sets == 1 ? "set" : "sets") of \(u.min) to \(u.max) reps")
            }
            Spacer(minLength: 0)
        }
        if !isTyping { image(u) }
        setTabs(e, i)
        if warm { warmups(e) } else {
            HStack(spacing: 14) {
                Text(lastTimeText(e, i, lastSets, extra)).font(.app(16)).lineLimit(2).minimumScaleFactor(0.8).fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                if workoutSet.done { TextButton("Undo") { s.update { $0.uncheck(e.id, workoutSet: i) } } }
                else if e.sets.count > 1 { TextButton("Remove") { s.update { $0.removeSet(e.id, workoutSet: i) }; self.i = max(0, i - 1) }.accessibilityLabel("Remove set \(i + 1)") }
            }
            .frame(minHeight: 44)
            WeightField(weight: workoutSet.weight, step: u.step, unit: extra ? "kg extra" : "kg", focus: $field) { g in s.update { $0.update(e.id) { $0.sets[i].weight = g } } }
                .id("\(e.id)-\(i)")
            if !isTyping { repsPicker(e, i, workoutSet, lastSets) }
        }
        if !isTyping { PrimaryButton(buttonTitle(e, i)) { save(e, i) } } else { Spacer(minLength: 0) }
    }

    private func lastTimeText(_ e: ExerciseEntry, _ i: Int, _ l: [WorkoutSet], _ extra: Bool) -> String {
        if l.indices.contains(i) {
            let t = "Set \(i + 1) last time: " + Format.workoutSet(l[i], extra: extra)
            if i == 0, !e.sets[i].done, let h = s.analysis.hint(e.series, machine: s.analysis.machine(e), step: u?.step ?? 2.5) { return t + "\nYou got stronger since: about " + Format.workoutSet(h) }
            return t
        }
        if !l.isEmpty { return "Set \(i + 1) is new, not done last time" }
        return s.analysis.history(e.series).isEmpty ? "No value from last time yet" : "New on this machine. Pick what feels as heavy as usual."
    }

    private func image(_ u: Exercise) -> some View {
        MuscleImage(image: u.image).frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay(alignment: .bottomTrailing) {
                Button { machines = true } label: {
                    Text(u.variants.isEmpty ? "Other machine" : "Other variant").font(.app(14)).foregroundStyle(f.muted).padding(.horizontal, 12).frame(minHeight: 44)
                }
                .buttonStyle(PressStyle()).padding(.trailing, -12).opacity(u.kind == .bodyweight || (u.kind == .freeWeight && u.variants.isEmpty) ? 0 : 1).disabled(u.kind == .bodyweight || (u.kind == .freeWeight && u.variants.isEmpty))
            }
            .frame(minHeight: 60)
    }

    // MARK: Set tabs

    private func setTabs(_ e: ExerciseEntry, _ i: Int) -> some View {
        let w = e.warmups.filter { !$0.isBlank }
        return CardGrid(columns: 4, gap: 6) {
            setTab(w.count > 1 ? "\(w.count) × warm" : "Warm-up", w.last.map { ($0.weight.map { Format.decimal($0) } ?? "–") + " × " + ($0.reps.map(String.init) ?? "–") } ?? "add", isOn: warm, filled: !w.isEmpty) { field = nil; warm = true }
            ForEach(e.sets.indices, id: \.self) { j in
                let q = e.sets[j]
                setTab("Set \(j + 1)", q.weight == nil ? "open" : Format.short(q), isOn: !warm && j == i, filled: q.done) { field = nil; warm = false; self.i = j }
                    .accessibilityValue(q.done ? "done" : "")
            }
            if e.sets.count < AppData.maxSets {
                Button { s.update { $0.addSet(e.id, s.analysis) }; warm = false; self.i = e.sets.count } label: {
                    HStack(spacing: 3) { Icon(.plus, 18); Text("Set").font(.app(15)) }.frame(maxWidth: .infinity, minHeight: 52)
                        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(f.outline, style: StrokeStyle(lineWidth: 1, dash: [4, 3])))
                }
                .buttonStyle(PressStyle()).accessibilityLabel("Add set")
            }
        }
    }
    private func setTab(_ title: String, _ detail: String, isOn: Bool, filled: Bool, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 0) {
                Text(title).font(.app(14)).lineLimit(1)
                Text(detail).font(.app(16, .bold)).lineLimit(1).minimumScaleFactor(0.65)
            }
            .foregroundStyle(filled || isOn ? f.text : f.muted).padding(.horizontal, 3).frame(maxWidth: .infinity, minHeight: 52)
            .background(filled ? f.highlight : f.glass, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(isOn ? f.line : .clear, lineWidth: 1))
        }
        .buttonStyle(PressStyle()).accessibilityAddTraits(isOn ? .isSelected : [])
    }

    // MARK: Warm-up

    private func warmups(_ e: ExerciseEntry) -> some View {
        let l = e.warmups.isEmpty ? [WarmupSet()] : e.warmups
        return VStack(alignment: .leading, spacing: 8) {
            MutedText("Warm-up sets don't count towards the goal")
            ForEach(l.indices, id: \.self) { j in
                HStack(spacing: 6) {
                    Text("Warm-up \(j + 1)").font(.app(16)).frame(maxWidth: .infinity, alignment: .leading)
                    NumberField(value: l[j].weight.map { Format.decimal($0) } ?? "", placeholder: "kg", allowsDecimals: true, name: "Warm-up set \(j + 1), weight in kg", field: .warm(j), focus: $field) { t in apply(e, l) { $0[j].weight = Format.weight(t) } }
                    MutedText("×")
                    NumberField(value: l[j].reps.map(String.init) ?? "", placeholder: "reps", allowsDecimals: false, name: "Warm-up set \(j + 1), reps", field: .warmReps(j), focus: $field) { t in apply(e, l) { $0[j].reps = Int(t) } }
                    Group {
                        if j > 0 { IconButton(.minus, "Remove warm-up set \(j + 1)", 18) { field = nil; apply(e, l) { $0.remove(at: j) } }.background(f.glass, in: Circle()) }
                        else if l.count < AppData.maxWarmups { IconButton(.plus, "Add warm-up set", 18) { apply(e, l) { $0.append(WarmupSet()) } }.background(f.glass, in: Circle()) }
                        else { Color.clear }
                    }
                    .frame(width: 44, height: 44)
                }
                .id("\(e.id)-\(j)-\(l.count)")
            }
        }
        /// As tall as weight and reps, so the set tabs don't jump
        .frame(minHeight: isTyping ? 0 : 211, alignment: .topLeading)
    }
    private func apply(_ e: ExerciseEntry, _ l: [WarmupSet], _ action: (inout [WarmupSet]) -> Void) {
        var l = l
        action(&l)
        s.update { $0.update(e.id) { $0.warmups = l } }
    }

    // MARK: Reps

    private func repsPicker(_ e: ExerciseEntry, _ i: Int, _ workoutSet: WorkoutSet, _ lastSets: [WorkoutSet]) -> some View {
        /// Usually 7 to 13. For core exercises centered on the last value.
        let lowest: Int = {
            if !e.isCore { return workoutSet.reps < 7 ? workoutSet.reps : workoutSet.reps > 13 ? workoutSet.reps - 6 : 7 }
            let middle = (lastSets.indices.contains(i) ? lastSets[i].reps : u?.min ?? 15) - 3
            return workoutSet.reps < middle || workoutSet.reps > middle + 6 ? workoutSet.reps - 3 : middle
        }()
        let from = max(1, lowest)
        func new(_ n: Int) { s.update { $0.update(e.id) { $0.sets[i].reps = min(50, max(1, n)) } } }
        return VStack(alignment: .leading, spacing: 6) {
            MutedText("Reps")
            HStack(spacing: 4) {
                Button { new(workoutSet.reps - 1) } label: { Icon(.minus, 18).foregroundStyle(f.muted).frame(width: 30, height: 46) }.buttonStyle(PressStyle()).accessibilityLabel("One rep less")
                ForEach(from..<(from + 7), id: \.self) { n in
                    Button { new(n) } label: {
                        Text("\(n)").font(.app(18, .medium)).foregroundStyle(n == workoutSet.reps ? f.buttonText : f.text).frame(maxWidth: .infinity, minHeight: 46)
                            .background(n == workoutSet.reps ? f.button : f.glass, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(PressStyle()).accessibilityLabel(Format.reps(n)).accessibilityAddTraits(n == workoutSet.reps ? .isSelected : [])
                }
                Button { new(workoutSet.reps + 1) } label: { Icon(.plus, 18).foregroundStyle(f.muted).frame(width: 30, height: 46) }.buttonStyle(PressStyle()).accessibilityLabel("One rep more")
            }
            .padding(.horizontal, -13)
        }
    }

    // MARK: Completing sets

    private func buttonTitle(_ e: ExerciseEntry, _ i: Int) -> String {
        if warm { return e.isComplete ? "Back to sets" : "Continue to set \(i + 1)" }
        if e.isComplete { return "Back to all exercises" }
        return e.sets[i].done ? "Continue" : "Set \(i + 1) done"
    }

    private func save(_ e: ExerciseEntry, _ i: Int) {
        /// A double tap must not complete two sets.
        guard Date() >= lockedUntil else { return }
        if warm { warm = false; return }
        if e.isComplete { backToList(); return }
        if !e.sets[i].done {
            var succeeded = false
            s.update { succeeded = $0.checkOff(e.id, workoutSet: i) }
            guard succeeded else { field = .weight; return }
            UIImpactFeedbackGenerator(style: .soft).impactOccurred()
            lockedUntil = Date().addingTimeInterval(0.6)
        }
        guard let new = s.data.entry(exercise) else { return }
        if new.isComplete { backToList() } else { self.i = new.sets.indices.first { $0 > i && !new.sets[$0].done } ?? new.sets.firstIndex { !$0.done } ?? i }
    }
    private func backToList() {
        s.update { $0.openExerciseID = nil }
        s.path = [.list]
    }
}

/// Minus, a number to type in, plus
private struct WeightField: View {
    let weight: Double?, step: Double, unit: String
    var focus: FocusState<InputField?>.Binding
    let apply: (Double?) -> Void
    @Environment(\.palette) private var f
    @State private var text = ""

    var body: some View {
        HStack(spacing: 4) {
            button(.minus, "Less weight", -1)
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                TextField("", text: $text, prompt: Text("–").foregroundStyle(f.muted)).keyboardType(.decimalPad).focused(focus, equals: .weight)
                    .font(.app(42, .bold)).tracking(-1.2).multilineTextAlignment(.trailing).fixedSize().frame(minWidth: 40, alignment: .trailing)
                    .accessibilityLabel("Weight in kg")
                MutedText(unit, 16)
            }
            .frame(maxWidth: .infinity, minHeight: 54).contentShape(Rectangle()).onTapGesture { focus.wrappedValue = .weight }
            button(.plus, "More weight", 1)
        }
        .padding(7).background(f.glass, in: RoundedRectangle(cornerRadius: 26, style: .continuous))
        .onAppear { text = weight.map { Format.decimal($0) } ?? "" }
        .onChange(of: weight) { _, g in if g != Format.weight(text) { text = g.map { Format.decimal($0) } ?? "" } }
        .onChange(of: text) { _, t in
            let cleaned = Format.sanitized(t)
            if cleaned != t { text = cleaned; return }
            if Format.weight(t) != weight { apply(Format.weight(t)) }
        }
        .onChange(of: focus.wrappedValue) { _, isOn in if isOn != .weight { text = weight.map { Format.decimal($0) } ?? "" } }
    }
    private func button(_ z: Symbol, _ name: String, _ r: Double) -> some View {
        Button { apply(min(999, max(0, (weight ?? 0) + r * step))) } label: { Icon(z).frame(width: 54, height: 54).background(f.field, in: RoundedRectangle(cornerRadius: 20, style: .continuous)) }
            .buttonStyle(PressStyle()).buttonRepeatBehavior(.enabled).accessibilityLabel(name)
    }
}

struct NumberField: View {
    let value: String, placeholder: String, allowsDecimals: Bool, name: String, field: InputField
    var focus: FocusState<InputField?>.Binding
    let apply: (String) -> Void
    @Environment(\.palette) private var f
    @State private var text = ""
    var body: some View {
        TextField("", text: $text, prompt: Text(placeholder).foregroundStyle(f.muted)).keyboardType(allowsDecimals ? .decimalPad : .numberPad).focused(focus, equals: field)
            .font(.app(16, .semibold)).multilineTextAlignment(.center).frame(width: 74, height: 44).background(f.field, in: RoundedRectangle(cornerRadius: 15, style: .continuous))
            .onAppear { text = value }
            .onChange(of: text) { _, t in
                let cleaned = Format.sanitized(t, allowsDecimals: allowsDecimals)
                if cleaned != t { text = cleaned } else { apply(t) }
            }
            .accessibilityLabel(name)
    }
}

/// "Different machine than usual" and the variants of rows
private struct MachinePicker: View {
    let u: Exercise, e: ExerciseEntry
    let afterChange: () -> Void
    @EnvironmentObject private var s: AppStore
    @Environment(\.palette) private var f
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""

    var body: some View {
        let numbers = Set(s.analysis.machines(u.id, e.variant, gym: s.data.gym) + (s.data.activeWorkout?.entries.filter { $0.series == e.series && $0.gym == s.data.gym }.map(\.machine) ?? [])).sorted()
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                if !u.variants.isEmpty {
                    SectionTitle("Variant")
                    ForEach(u.variants, id: \.name) { v in row(v.name, isOn: v.name == e.variant) { switchMachine(v.name, 1) } }
                }
                if e.kind == .machine {
                    SectionTitle("Machine")
                    ForEach(numbers, id: \.self) { n in row(title(n), isOn: n == e.machine) { switchMachine(e.variant, n) } }
                    if numbers.count < 5 {
                        Button { switchMachine(e.variant, (numbers.last ?? 1) + 1) } label: { HStack(spacing: 10) { Icon(.plus, 20); Text("Different machine than usual").font(.app(17)) }.frame(minHeight: 48) }.buttonStyle(PressStyle())
                    }
                    if e.machine > 1 {
                        MutedText("A name so you recognize it", 14)
                        TextField("", text: $name, prompt: Text("e.g. Hammer Strength").foregroundStyle(f.muted)).font(.app(17)).submitLabel(.done).padding(.horizontal, 16).frame(minHeight: 48).background(f.field, in: Capsule())
                            .onChange(of: name) { _, n in s.update { let t = String(n.prefix(30)); $0.machines[key(e.machine)] = t.isEmpty ? nil : t } }
                    }
                    MutedText("Just train as usual. The app converts the weight for your history.", 14)
                }
            }
            .padding(22)
        }
        .onAppear { name = s.data.machines[key(e.machine)] ?? "" }
    }
    private func key(_ n: Int) -> String { e.series + "|" + Analysis.machine(gym: s.data.gym, number: n, kind: .machine) }
    private func title(_ n: Int) -> String { s.data.machines[key(n)] ?? (n == 1 ? "Usual machine" : "Machine \(n)") }
    private func switchMachine(_ v: String?, _ n: Int) {
        s.update { $0.switchMachine(u.id, variant: v, machine: n, s.analysis) }
        afterChange()
        dismiss()
    }
    private func row(_ t: String, isOn: Bool, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack { Text(t).font(.app(17, isOn ? .bold : .regular)); Spacer(); if isOn { Icon(.check, 20) } }.frame(minHeight: 48).overlay(alignment: .top) { Rectangle().fill(f.divider).frame(height: 1) }
        }
        .buttonStyle(PressStyle()).accessibilityAddTraits(isOn ? .isSelected : [])
    }
}

// MARK: Summary

struct SummaryView: View {
    let id: UUID
    @EnvironmentObject private var s: AppStore
    @Environment(\.palette) private var f

    var body: some View {
        Group {
            if let t = s.data.workouts.first(where: { $0.id == id }), let end = t.end { content(t, end) } else { Color.clear }
        }
        .background {
            ZStack {
                ThemeBackground()
                GeometryReader { g in FloatingFigure(pose: s.data.settings.pose + 1).frame(width: g.size.width * 1.28).position(x: g.size.width / 2, y: g.size.height * 0.36) }.ignoresSafeArea()
                LinearGradient(stops: [.init(color: .clear, location: 0.16), .init(color: f.w.middle.withAlpha(0.78).color, location: 0.36), .init(color: f.w.middle.color, location: 0.54)], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            }
        }
    }

    private func content(_ t: Workout, _ end: Date) -> some View {
        let new = s.analysis.personalBests.filter { $0.workout == id }, tips = s.analysis.tips(t), isSynced = !s.data.pendingHabits.contains(HabitsService.day(t.start))
        let habits = s.data.settings.habits && HabitsService.isConfigured
        return VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Color.clear.frame(height: 150)
                    VStack(alignment: .leading, spacing: 2) {
                        TitleText("Well done", 45)
                        Text(t.day.name + (s.data.gyms.isEmpty ? "" : " at " + s.gymName(t.gym)) + (habits ? (isSynced ? ", ticked in Habits" : ", Habits follows once online") : "")).font(.app(16))
                    }
                    HStack(alignment: .top, spacing: 8) {
                        Stat(n: "\(t.minutes) min", t: "\(Format.clock(t.start)) to \(Format.clock(end))")
                        Stat(n: Format.grouped(t.volume) + " kg", t: "lifted")
                        Stat(n: "\(new.count)", t: new.count == 1 ? "new personal best" : "new personal bests")
                    }
                    if !new.isEmpty {
                        VStack(spacing: 0) {
                            ForEach(new.prefix(3)) { b in
                                HStack(alignment: .firstTextBaseline, spacing: 7) {
                                    Text(b.entry.name).lineLimit(1); MutedText(b.kind.rawValue, 14).lineLimit(1)
                                    Spacer(minLength: 4)
                                    Text(Format.workoutSet(b.workoutSet)).font(.app(16, .bold)).lineLimit(1)
                                }
                                .font(.app(16)).minimumScaleFactor(0.8).frame(minHeight: 36).overlay(alignment: .top) { Rectangle().fill(f.divider).frame(height: 1) }
                            }
                        }
                    }
                    HStack(spacing: 10) { mood("Feeling before", t.moodBefore); mood("Feeling after", t.moodAfter) }
                    if !tips.isEmpty {
                        VStack(alignment: .leading, spacing: 1) {
                            MutedText("Tip for next time", 14)
                            Text(tips.prefix(2).map { "\($0.name) at \(Format.decimal($0.weight)) kg" + ($0.extra ? " extra" : "") }.joined(separator: " and ")).font(.app(16, .bold))
                        }
                    }
                    if let p = s.data.heartRate[id] {
                        Button { s.path.append(.heartRate(id)) } label: {
                            Card {
                                HStack { Text("Heart rate: average \(p.average), peak \(Int(p.peak?.heartRate ?? 0))").font(.app(15)); Spacer(); Icon(.forward, 18) }
                                HeartRateChart(p: p, from: t.start, until: end).frame(height: 38)
                            }
                        }
                        .buttonStyle(PressStyle())
                    } else if s.data.settings.readHeartRate { MutedText("Your heart rate appears here as soon as Apple Health has it.", 14) }
                }
                .padding(.horizontal, 22).padding(.bottom, 12)
            }
            .scrollIndicators(.hidden).scrollBounceBehavior(.basedOnSize)
            PrimaryButton("Done") { s.update { $0.settings.pose = ($0.settings.pose + 1) % 3 }; s.path = [] }.padding(.horizontal, 22).padding(.bottom, 10)
        }
    }

    private func mood(_ t: String, _ n: Int?) -> some View {
        Card(insets: EdgeInsets(top: 11, leading: 16, bottom: 11, trailing: 16)) {
            VStack(alignment: .leading, spacing: 0) {
                MutedText(t, 14)
                HStack(alignment: .firstTextBaseline, spacing: 8) { Text(n.map(String.init) ?? "–").font(.app(34, .bold)); Text(MoodScale.words[n ?? 0]).font(.app(16)).lineLimit(1).minimumScaleFactor(0.8) }
            }
        }
        .accessibilityElement(children: .combine)
    }
}
