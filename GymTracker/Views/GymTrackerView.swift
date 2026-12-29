import SwiftUI

/// The whole app as a single view, so it can be embedded in another app.
struct GymTrackerView: View {
    @StateObject private var store = AppStore.shared
    @StateObject private var health = HealthService.shared
    @Environment(\.scenePhase) private var phase

    var body: some View {
        NavigationStack(path: $store.path) {
            TabContent()
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: Page.self) { s in destination(s).toolbar(.hidden, for: .navigationBar) }
        }
        .environmentObject(store)
        .environmentObject(health)
        .environment(\.palette, store.palette)
        .environment(\.locale, Format.locale)
        .foregroundStyle(store.palette.text)
        .tint(store.palette.line)
        .font(.app(16))
        .preferredColorScheme(store.palette.w.warm ? .light : .dark)
        /// Larger text is supported up to the point where the workout page no longer fits on one screen.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .alert("Note", isPresented: Binding(get: { store.notice != nil }, set: { if !$0 { store.notice = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(store.notice ?? "") }
        /// Tapping a number selects it so that typing replaces it.
        .onReceive(NotificationCenter.default.publisher(for: UITextField.textDidBeginEditingNotification)) { n in
            guard let t = n.object as? UITextField, t.keyboardType == .decimalPad || t.keyboardType == .numberPad else { return }
            DispatchQueue.main.async { t.selectAll(nil) }
        }
        .onChange(of: phase, initial: true) { _, p in
            if p == .active {
                Task {
                    await LocationService.shared.detectGym()
                    await health.load()
                }
                store.syncPending()
            } else if p == .background { store.waitUntilSaved() }
        }
    }

    @ViewBuilder private func destination(_ s: Page) -> some View {
        switch s {
        case .list: ExerciseListView()
        case .logExercise(let u): SetView(exercise: u)
        case .summary(let id): SummaryView(id: id)
        case .plan: PlanView()
        case .editExercise(let t, let u): EditExerciseView(day: t, id: u)
        case .addExercise(let t): AddExerciseView(day: t)
        case .gyms: GymsView()
        case .connections: ConnectionsView()
        case .exercise(let r): ExerciseHistoryView(series: r)
        case .workouts: AllWorkoutsView()
        case .workout(let id): EditWorkoutView(id: id)
        case .heartRate(let id): HeartRateView(id: id)
        }
    }
}

/// The four tabs with the bar at the bottom
private struct TabContent: View {
    @EnvironmentObject private var s: AppStore
    var body: some View {
        switch s.tab {
        case .workout: HomeView()
        case .history: HistoryView()
        case .body: BodyView()
        case .awards: AwardsView()
        }
    }
}

/// Swiping from the edge goes back even without Apple's navigation bar.
extension UINavigationController: @retroactive UIGestureRecognizerDelegate {
    override open func viewDidLoad() {
        super.viewDidLoad()
        interactivePopGestureRecognizer?.delegate = self
    }
    public func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool { viewControllers.count > 1 }
}
