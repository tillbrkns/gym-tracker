import CoreLocation
import SwiftUI
import UniformTypeIdentifiers

struct PlanView: View {
    @EnvironmentObject private var s: AppStore
    @Environment(\.palette) private var f
    @State private var day = WorkoutDay.upper
    @State private var isSorting = false

    var body: some View {
        let l = s.data.plan[day]
        Screen {
            BackRow("Home")
            TitleText("My plan")
            SegmentedSwitch(values: WorkoutDay.allCases.map { ($0, $0.name) }, selected: day) { day = $0 }
            VStack(spacing: 0) {
                ForEach(Array(l.enumerated()), id: \.element.id) { i, u in
                    if isSorting {
                        Row(t: u.name, rowHeight: 46) {
                            arrow(true, "Move \(u.name) up") { move(i, -1) }.disabled(i == 0).opacity(i == 0 ? 0.3 : 1)
                            arrow(false, "Move \(u.name) down") { move(i, 1) }.disabled(i == l.count - 1).opacity(i == l.count - 1 ? 0.3 : 1)
                        }
                    } else {
                        Button { s.path.append(.editExercise(day, u.id)) } label: { Row(t: u.name, rowHeight: 46) { MutedText("\(u.sets) × \(u.min)–\(u.max)"); Icon(.forward, 18) } }.buttonStyle(PressStyle())
                    }
                }
                HStack {
                    Button { s.path.append(.addExercise(day)) } label: { HStack(spacing: 12) { Icon(.plus, 20); Text("Add exercise").font(.app(17)) }.frame(minHeight: 48) }.buttonStyle(PressStyle())
                    Spacer()
                    if l.count > 1 { TextButton(isSorting ? "Done" : "Reorder") { withAnimation { isSorting.toggle() } } }
                }
                .overlay(alignment: .top) { Rectangle().fill(f.divider).frame(height: 1) }
            }
            VStack(spacing: 0) {
                Button { s.path.append(.gyms) } label: { Row(t: "Gyms and colors", subtitle: "Color per gym, color intensity", rowHeight: 58) { Icon(.forward, 20) } }
                Button { s.path.append(.connections) } label: { Row(t: "Connections and backup", subtitle: "Apple Health, Habits, heart rate sensor", rowHeight: 58) { Icon(.forward, 20) } }
                Row(t: "Weekly goal for your streak") {
                    StepperControl(name: "Weekly goal", value: "\(s.data.settings.weeklyGoal)", decrease: { s.update { $0.settings.weeklyGoal = max(1, $0.settings.weeklyGoal - 1) } }, increase: { s.update { $0.settings.weeklyGoal = min(7, $0.settings.weeklyGoal + 1) } })
                }
            }
            .buttonStyle(PressStyle())
        }
    }
    private func arrow(_ up: Bool, _ n: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) { Icon(.forward, 20).rotationEffect(.degrees(up ? -90 : 90)).frame(width: 44, height: 44) }.buttonStyle(PressStyle()).accessibilityLabel(n)
    }
    private func move(_ i: Int, _ r: Int) { withAnimation { s.update { d in if d.plan[day].indices.contains(i + r) { d.plan[day].swapAt(i, i + r) } } } }
}

struct AddExerciseView: View {
    let day: WorkoutDay
    @EnvironmentObject private var s: AppStore
    @Environment(\.palette) private var f
    @State private var name = ""

    var body: some View {
        let existing = s.data.plan.all.map(\.id)
        Screen {
            BackRow("My plan")
            TitleText("Add exercise")
            CardGrid {
                ForEach((Catalog.exercises(day) + Catalog.exercises(day == .upper ? .lower : .upper)).filter { !existing.contains($0.id) }) { u in
                    Button { add(u) } label: {
                        VStack(alignment: .leading, spacing: 0) {
                            MuscleImage(image: u.image, isPulsing: false).frame(height: 110).frame(maxWidth: .infinity)
                            Text(u.name).font(.app(16, .bold)).lineLimit(1).minimumScaleFactor(0.7).padding([.horizontal, .bottom], 12)
                        }
                        .padding(.top, 6).glass(24)
                    }
                    .buttonStyle(PressStyle())
                }
            }
            SectionTitle("Custom exercise")
            TextField("", text: $name, prompt: Text("Exercise name").foregroundStyle(f.muted)).font(.app(17)).submitLabel(.done).padding(.horizontal, 18).frame(minHeight: 50).background(f.glass, in: Capsule()).onSubmit(customExercise)
                .onChange(of: name) { _, n in if n.count > 30 { name = String(n.prefix(30)) } }
            SecondaryButton("Create custom exercise", action: customExercise).disabled(cleaned.isEmpty).opacity(cleaned.isEmpty ? 0.5 : 1)
        }
    }
    private var cleaned: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    private func customExercise() { if !cleaned.isEmpty { add(Catalog.customExercise(name: cleaned)) } }
    private func add(_ u: Exercise) {
        s.update { $0.plan[day].append(u) }
        s.path.removeLast()
        if u.image == nil { s.path.append(.editExercise(day, u.id)) }
    }
}

struct EditExerciseView: View {
    let day: WorkoutDay, id: String
    @EnvironmentObject private var s: AppStore
    @Environment(\.palette) private var f

    var body: some View {
        Screen {
            BackRow("My plan")
            if let u = s.data.plan[day].first(where: { $0.id == id }) {
                HStack { TitleText(u.name); Spacer(minLength: 0); MuscleImage(image: u.image).frame(width: 84, height: 84).padding(.vertical, -8) }
                if u.kind != .bodyweight && u.variants.isEmpty {
                    SegmentedSwitch(values: [(.machine, "Machine"), (.freeWeight, "Free weights")], selected: u.kind) { a in apply { $0.kind = a } }
                    MutedText(u.kind == .machine ? "Separate weight in each gym, converted for your history." : "One weight for all gyms.")
                }
                VStack(spacing: 0) {
                    Row(t: "Working sets") { StepperControl(name: "Working sets", value: "\(u.sets)", decrease: { apply { $0.sets = max(1, $0.sets - 1) } }, increase: { apply { $0.sets = min(AppData.maxSets, $0.sets + 1) } }) }
                    Row(t: "Reps from") { StepperControl(name: "Reps from", value: "\(u.min)", decrease: { apply { $0.min = max(1, $0.min - 1) } }, increase: { apply { $0.min = min(50, $0.min + 1); $0.max = max($0.max, $0.min) } }) }
                    Row(t: "Reps to") { StepperControl(name: "Reps to", value: "\(u.max)", decrease: { apply { $0.max = max(1, $0.max - 1); $0.min = min($0.min, $0.max) } }, increase: { apply { $0.max = min(50, $0.max + 1) } }) }
                    Row(t: "Warm-up sets") { StepperControl(name: "Warm-up sets", value: "\(u.warmups)", decrease: { apply { $0.warmups = max(0, $0.warmups - 1) } }, increase: { apply { $0.warmups = min(AppData.maxWarmups, $0.warmups + 1) } }) }
                    Row(t: "Weight step") { StepperControl(name: "Weight step", value: Format.decimal(u.step) + " kg", decrease: { step(u, -1) }, increase: { step(u, 1) }) }
                }
                MutedText("Once all sets reach \(u.max) reps, the app suggests one weight step more for next time.", 14)
                if u.kind != .bodyweight {
                    SectionTitle(s.data.gyms.isEmpty ? "Note" : "Note per gym")
                    ForEach(s.data.gyms.isEmpty ? [Gym(id: "", name: "", color: 0)] : s.data.gyms) { g in
                        HStack(spacing: 10) {
                            if !g.name.isEmpty { Text(g.name).font(.app(16)).frame(width: 96, alignment: .leading).lineLimit(1) }
                            TextField("", text: Binding(get: { u.notes[g.id] ?? "" }, set: { t in apply { $0.notes[g.id] = t.isEmpty ? nil : String(t.prefix(60)) } }), prompt: Text("e.g. seat 4, wide grip").foregroundStyle(f.muted))
                                .font(.app(16)).submitLabel(.done).padding(.horizontal, 16).frame(minHeight: 46).background(f.glass, in: Capsule())
                        }
                    }
                }
                TextButton("Remove from plan") {
                    s.path.removeLast()
                    s.update { d in d.plan[day].removeAll { $0.id == id } }
                }
                .frame(maxWidth: .infinity)
                MutedText("Your history is kept.", 14).frame(maxWidth: .infinity)
            }
        }
    }
    private func step(_ u: Exercise, _ r: Int) {
        let l = [0.5, 1, 1.25, 2, 2.5, 5, 10], i = l.firstIndex { $0 >= u.step } ?? 4
        apply { $0.step = l[min(l.count - 1, max(0, i + r))] }
    }
    private func apply(_ action: (inout Exercise) -> Void) {
        s.update { d in if let i = d.plan[day].firstIndex(where: { $0.id == id }) { action(&d.plan[day][i]) } }
    }
}

struct GymsView: View {
    @EnvironmentObject private var s: AppStore
    @Environment(\.palette) private var f
    @State private var locating: String?
    @State private var removing: Gym?

    var body: some View {
        Screen {
            BackRow("My plan")
            TitleText("Gyms and colors")
            if s.data.gyms.isEmpty {
                Card { colorRow("App color", s.data.settings.color) { n in s.update { $0.settings.color = n } } }
                MutedText("Add your own gyms to give each one its color and its weights. Up to three are possible.")
            }
            ForEach(s.data.gyms) { g in gym(g) }
            if s.data.gyms.count < AppData.maxGyms { SecondaryButton("Add gym") { s.update { d in let former = d.gym, isFirstGym = d.gyms.isEmpty; d.addGym(""); if !isFirstGym { d.selectGym(former) } } } }
            VStack(alignment: .leading, spacing: 4) {
                HStack { Text("Color intensity").font(.app(17)); Spacer(); if f.theme.isAdjustable { MutedText("\(Int(s.data.settings.intensity))%") } }
                Slider(value: Binding(get: { s.data.settings.intensity }, set: { v in s.update { $0.settings.intensity = v } }), in: 40...100, step: 5).disabled(!f.theme.isAdjustable).accessibilityLabel("Color intensity")
                HStack { MutedText(f.theme.isAdjustable ? "soft" : "Black & white has no color to adjust", 14); Spacer(); if f.theme.isAdjustable { MutedText("vivid", 14) } }
            }
            if s.data.gyms.count > 1 {
                ToggleRow(t: "Detect gym automatically", subtitle: "By location, when you open the app", isOn: s.data.settings.detectGym) { isOn in
                    s.update { $0.settings.detectGym = isOn }
                    if isOn { Task { await LocationService.shared.detectGym() } }
                }
            }
        }
        .alert("Remove \(removing?.name ?? "gym")?", isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } })) {
            Button("Remove", role: .destructive) { if let g = removing { s.update { $0.removeGym(g.id) } } }
            Button("Keep", role: .cancel) {}
        } message: { Text("Your workouts there stay saved.") }
    }

    private func gym(_ g: Gym) -> some View {
        Card {
            HStack {
                TextField("", text: Binding(get: { s.data.gyms.first { $0.id == g.id }?.name ?? "" }, set: { t in apply(g.id) { $0.name = String(t.prefix(16)) } }), prompt: Text("Name").foregroundStyle(f.muted)).font(.app(20, .medium)).submitLabel(.done).accessibilityLabel("Gym name").frame(minHeight: 44)
                    .onSubmit { if g.name.trimmingCharacters(in: .whitespaces).isEmpty { apply(g.id) { $0.name = "Gym \((s.data.gyms.firstIndex(of: g) ?? 0) + 1)" } } }
                IconButton(.cross, "Remove \(g.name)", 18) { if s.data.activeWorkout != nil { s.notice = "End your workout first." } else { removing = g } }.padding(.trailing, -10)
            }
            .overlay(alignment: .bottom) { Rectangle().fill(f.outline).frame(height: 1) }
            colorRow("Color", g.color) { n in s.update { d in d.selectGym(d.activeWorkout == nil ? g.id : d.gym); if let i = d.gyms.firstIndex(where: { $0.id == g.id }) { d.gyms[i].color = n } } }
            Button { saveLocation(g) } label: {
                HStack(spacing: 8) { Icon(.pin, 18); Text(locating == g.id ? "Finding location" : g.latitude == nil ? "I'm here right now" : "Location saved, set again").font(.app(15)) }.foregroundStyle(f.muted).frame(minHeight: 40)
            }
            .buttonStyle(PressStyle()).disabled(locating != nil)
        }
    }
    private func colorRow(_ t: String, _ selected: Int, _ onSelect: @escaping (Int) -> Void) -> some View {
        HStack(spacing: 0) {
            MutedText(t)
            Spacer()
            ForEach(ColorTheme.allCases) { w in
                Button { onSelect(w.rawValue) } label: {
                    Circle().fill(w.swatch).overlay(Circle().strokeBorder(.white.opacity(0.75), lineWidth: 1.5)).frame(width: 24, height: 24)
                        .padding(4).overlay { if w.rawValue == selected { Circle().strokeBorder(f.line, lineWidth: 2) } }.frame(width: 44, height: 44)
                }
                .buttonStyle(PressStyle()).accessibilityLabel(w.name).accessibilityAddTraits(w.rawValue == selected ? .isSelected : [])
            }
        }
        .padding(.trailing, -8)
    }
    private func apply(_ id: String, _ action: (inout Gym) -> Void) { s.update { d in if let i = d.gyms.firstIndex(where: { $0.id == id }) { action(&d.gyms[i]) } } }
    private func saveLocation(_ g: Gym) {
        locating = g.id
        Task {
            if let l = await LocationService.shared.currentLocation() {
                apply(g.id) { $0.latitude = l.coordinate.latitude; $0.longitude = l.coordinate.longitude }
                if s.data.gyms.filter({ $0.latitude != nil }).count > 1 { s.update { $0.settings.detectGym = true } }
            } else { s.notice = LocationService.shared.isDenied ? "Allow location access in the iPhone settings under Gym-Tracker." : "Your location could not be found. Please try again." }
            locating = nil
        }
    }
}

struct BackupFile: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data
    init(_ d: Data) { data = d }
    init(configuration c: ReadConfiguration) throws { data = c.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: data) }
}

struct ConnectionsView: View {
    @EnvironmentObject private var s: AppStore
    @EnvironmentObject private var health: HealthService
    @Environment(\.palette) private var f
    @State private var exportFile: BackupFile?
    @State private var restore = false
    @State private var loaded: AppData?

    var body: some View {
        let e = s.data.settings
        Screen {
            BackRow("My plan")
            TitleText("Connections")
            SectionTitle("Apple Health")
            VStack(spacing: 0) {
                ToggleRow(t: "Read heart rate", subtitle: "Curve and recovery", isOn: e.readHeartRate) { v in toggleHealth { $0.readHeartRate = v } }
                ToggleRow(t: "Read resting heart rate and sleep", subtitle: "Also HRV and cardio fitness", isOn: e.readRecovery) { v in toggleHealth { $0.readRecovery = v } }
                ToggleRow(t: "Read body weight", isOn: e.readWeight) { v in toggleHealth { $0.readWeight = v } }
                ToggleRow(t: "Save workouts", subtitle: "Counts towards your activity", isOn: e.saveWorkouts) { v in toggleHealth { $0.saveWorkouts = v } }
            }
            SectionTitle("Heart rate sensor")
            VStack(spacing: 0) {
                ForEach(HeartRateSensor.allCases, id: \.self) { p in
                    Button { s.update { $0.settings.heartRateSensor = p } } label: {
                        Row(t: p.rawValue) { Circle().strokeBorder(p == e.heartRateSensor ? f.line : f.muted, lineWidth: p == e.heartRateSensor ? 7 : 2).frame(width: 24, height: 24) }
                    }
                    .buttonStyle(PressStyle()).accessibilityAddTraits(p == e.heartRateSensor ? .isSelected : [])
                }
            }
            MutedText(e.heartRateSensor == .watch ? "Also start a strength workout on your watch, otherwise it only measures your heart rate every few minutes." : "The iPhone records your heart rate during the workout. “Read heart rate” and “Save workouts” must be on for this.", 14)
            SectionTitle("Habits")
            if HabitsService.isConfigured {
                ToggleRow(t: "Tick workouts automatically", subtitle: s.data.pendingHabits.isEmpty ? "Ticks “Gym” for the day" : "Will be sent once you are online", isOn: e.habits) { v in s.update { $0.settings.habits = v }; s.syncPending() }
            } else { MutedText("Not set up yet.") }
            SectionTitle("Backup")
            HStack(spacing: 8) {
                button("Back up now") { do { exportFile = BackupFile(try DataFile.encode(s.data)) } catch { s.notice = error.localizedDescription } }
                button("Restore") { restore = true }
            }
            MutedText(e.lastBackup.map { "All workouts as a file, last saved on \(Format.date($0))" } ?? "All workouts as one file. iCloud Drive is a good place for it.", 14)
        }
        .fileExporter(isPresented: Binding(get: { exportFile != nil }, set: { if !$0 { exportFile = nil } }), document: exportFile, contentType: .json, defaultFilename: "Gym-Tracker \(Format.date(Date(), "yyyy-MM-dd"))") { r in
            if case .success = r { s.update { $0.settings.lastBackup = Date() } }
        }
        .fileImporter(isPresented: $restore, allowedContentTypes: [.json]) { r in
            guard case .success(let url) = r else { return }
            let hasAccess = url.startAccessingSecurityScopedResource()
            defer { if hasAccess { url.stopAccessingSecurityScopedResource() } }
            do { loaded = try DataFile.read(Data(contentsOf: url)) } catch { s.notice = "This file is not a Gym-Tracker backup." }
        }
        .alert("Restore backup with \(Format.workouts(loaded?.workouts.count ?? 0))?", isPresented: Binding(get: { loaded != nil }, set: { if !$0 { loaded = nil } })) {
            Button("Replace", role: .destructive) { if let g = loaded { s.restore(g); s.notice = "Backup restored, \(Format.workouts(g.workouts.count))." } }
            Button("Cancel", role: .cancel) {}
        } message: { Text("This replaces the workouts currently on your iPhone (\(s.data.workouts.count)).") }
    }
    private func toggleHealth(_ action: (inout AppSettings) -> Void) {
        s.update { action(&$0.settings) }
        Task {
            if await !health.requestAccess() { s.notice = "Apple Health did not respond." }
            await health.load()
            await health.fetchMissingHeartRate()
        }
    }
    private func button(_ t: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) { Text(t).font(.app(16, .semibold)).frame(maxWidth: .infinity, minHeight: 46).background(f.glass, in: Capsule()) }.buttonStyle(PressStyle())
    }
}
