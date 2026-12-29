import SwiftUI

struct HomeView: View {
    @EnvironmentObject private var s: AppStore
    @EnvironmentObject private var health: HealthService
    @Environment(\.palette) private var f
    @State private var askingFor: WorkoutDay?
    @State private var suggestsLighter = false
    @State private var dismissedForgotten = false

    private var d: AppData { s.data }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    MutedText(Format.date(Date(), "EEEE, d MMMM"))
                    TitleText("What's on today?")
                }
                Spacer(minLength: 0)
                IconButton(.sliders, "Plan and settings", 24) { s.path = [.plan] }.padding(.trailing, -10)
            }
            GymPicker()
            Spacer(minLength: 0)
            card(.upper)
            card(.lower)
        }
        .padding(.horizontal, 22).padding(.top, 8).padding(.bottom, 14)
        .safeAreaInset(edge: .bottom, spacing: 0) { AppTabBar(selected: .workout) }
        .background {
            ZStack {
                ThemeBackground()
                GeometryReader { g in
                    FloatingFigure(pose: d.settings.pose).frame(width: g.size.width * 1.28).position(x: g.size.width / 2, y: g.size.height * 0.56)
                }
                .ignoresSafeArea()
            }
        }
        .overlay {
            if let t = askingFor {
                Dialog {
                    DialogTitle("How do you feel before your workout?")
                    MoodScale { n in answer(t, n) }
                    TextButton("Back") { withAnimation { askingFor = nil } }
                }
            } else if suggestsLighter {
                Dialog {
                    DialogTitle("Go lighter today?")
                    Text("You only slept \(Format.hours(Int(((health.lastNight ?? 0) * 60).rounded()))). Less weight or one set fewer is perfectly fine today.")
                        .font(.app(17)).multilineTextAlignment(.center).lineSpacing(3)
                    PrimaryButton("Continue") { suggestsLighter = false; s.path = [.list] }
                }
            } else if d.isForgotten(), !dismissedForgotten, let t = d.activeWorkout {
                forgottenDialog(t)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: askingFor)
    }

    private func card(_ t: WorkoutDay) -> some View {
        let isRunning = d.activeWorkout?.day == t, isBright = d.nextDay == t
        return Button { tap(t) } label: {
            HStack {
                VStack(alignment: .leading, spacing: 5) {
                    Text(t.name).font(.app(33, .bold, relativeTo: .title)).tracking(-1.1).lineLimit(1).minimumScaleFactor(0.8)
                    MutedText(isRunning ? "Continue workout, \(d.doneExercises) of \(d.todaysExercises.count) done" : d.activeWorkout != nil ? "after this workout" : lastDone(t), 16).lineLimit(1).minimumScaleFactor(0.8)
                }
                Spacer(minLength: 0)
                Icon(.forward, 22).opacity(0.7)
            }
            .padding(.horizontal, 28).frame(height: 118)
            .background {
                let shape = RoundedRectangle(cornerRadius: 38, style: .continuous)
                ZStack {
                    shape.fill(t == .upper ? f.upperTint : f.lowerTint).opacity(0.6)
                    if isBright { shape.fill(.white.opacity(0.13)); shape.strokeBorder(.white.opacity(0.5), lineWidth: 22).blur(radius: 16) }
                    shape.strokeBorder(.white.opacity(0.6), lineWidth: 6).blur(radius: 6)
                    shape.strokeBorder(LinearGradient(stops: [.init(color: .white, location: 0), .init(color: .white.opacity(0.35), location: 0.3), .init(color: .white.opacity(0.12), location: 0.55), .init(color: .white.opacity(0.9), location: 1)], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1.5)
                }
                .clipShape(shape)
                .background { if isBright { shape.strokeBorder(.white.opacity(0.5), lineWidth: 6).blur(radius: 14) } }
            }
        }
        .buttonStyle(PressStyle())
        .accessibilityHint(isBright && !isRunning ? "Up next" : "")
    }

    private func lastDone(_ t: WorkoutDay) -> String {
        s.analysis.workouts.last { $0.day == t }.map { Format.lastDone($0.start) } ?? "no workout yet"
    }

    private func tap(_ t: WorkoutDay) {
        if let l = d.activeWorkout {
            if l.day == t { s.update { $0.openExerciseID = nil }; s.path = [.list] } else { s.notice = "Your \(l.day.name.lowercased()) workout is still running. End it first." }
        } else if d.plan[t].isEmpty { s.notice = "Your \(t.name.lowercased()) plan is still empty. Add some exercises first."; s.path = [.plan, .addExercise(t)] }
        else { askingFor = t }
    }

    private func answer(_ t: WorkoutDay, _ n: Int) {
        guard askingFor != nil else { return }
        s.update { $0.startWorkout(t, mood: n) }
        askingFor = nil
        if let start = s.data.activeWorkout?.start { Task { await health.startWorkout(start) } }
        if n < 3, let sleep = health.lastNight, sleep < 6 { suggestsLighter = true } else { s.path = [.list] }
    }

    private func forgottenDialog(_ t: Workout) -> some View {
        Dialog {
            DialogTitle("Forgot to end your workout?")
            Text("\(t.day.name) from \(Format.date(t.start, "EEEE, d MMMM")) is still running.").font(.app(17)).multilineTextAlignment(.center)
            if let l = t.lastSetAt, d.hasSets {
                PrimaryButton("End at \(Format.clock(t.end ?? l))") {
                    s.update { d in _ = d.markEnd(now: t.end ?? l) }
                    s.path = [.list]
                }
                TextButton("Keep training") { dismissedForgotten = true; s.path = [.list] }
            } else {
                PrimaryButton("Start over") { s.update { $0.discard() }; Task { await health.discard() } }
            }
        }
    }
}

/// 1 to 5, without smileys
struct MoodScale: View {
    let onSelect: (Int) -> Void
    static let words = ["", "bad", "so-so", "okay", "good", "great"]
    @Environment(\.palette) private var f
    var body: some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                ForEach(1...5, id: \.self) { n in
                    Button { onSelect(n) } label: {
                        Text("\(n)").font(.app(27, .medium)).frame(maxWidth: .infinity, minHeight: 66).background(f.field, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    }
                    .buttonStyle(PressStyle()).accessibilityLabel("\(n) of 5, \(Self.words[n])")
                }
            }
            HStack { MutedText("1 = bad"); Spacer(); MutedText("5 = great") }
        }
    }
}

/// Up to three gyms, optional
private struct GymPicker: View {
    @EnvironmentObject private var s: AppStore
    @Environment(\.palette) private var f
    @State private var new = false
    @State private var name = ""
    @FocusState private var focus: Bool

    var body: some View {
        Group {
            if new {
                HStack(spacing: 4) {
                    TextField("Gym name", text: $name, prompt: Text("Gym name").foregroundStyle(f.muted)).font(.app(17)).focused($focus).submitLabel(.done).onSubmit(save)
                        .onChange(of: name) { _, n in if n.count > 16 { name = String(n.prefix(16)) } }
                    IconButton(.cross, "Cancel") { new = false }
                    IconButton(.check, "Save gym", action: save).foregroundStyle(f.buttonText).background(f.button, in: Circle())
                }
                .padding(.leading, 18).padding([.vertical, .trailing], 4).background(f.glass, in: Capsule())
            } else if s.data.gyms.isEmpty {
                Button { startAdding() } label: { HStack(spacing: 8) { Icon(.plus, 20); Text("Add gym").font(.app(16)) }.foregroundStyle(f.muted).frame(minHeight: 52) }.buttonStyle(PressStyle())
            } else {
                HStack(spacing: 0) {
                    ForEach(s.data.gyms) { g in
                        Button { s.update { $0.selectGym(g.id) } } label: {
                            Text(g.name).font(.app(16, .medium)).lineLimit(1).foregroundStyle(g.id == s.data.gym ? f.buttonText : f.text).padding(.horizontal, 8)
                                .frame(maxWidth: .infinity, minHeight: 44).background(g.id == s.data.gym ? f.button : .clear, in: Capsule())
                        }
                        .buttonStyle(PressStyle()).accessibilityAddTraits(g.id == s.data.gym ? .isSelected : [])
                    }
                    if s.data.gyms.count < AppData.maxGyms { IconButton(.plus, "Add another gym") { startAdding() } }
                }
                .padding(4).background(f.glass, in: Capsule())
            }
        }
        .frame(minHeight: 52)
    }
    private func startAdding() { name = ""; new = true; focus = true }
    private func save() { s.update { $0.addGym(name) }; new = false }
}
