import SwiftUI

/// Die ganze App als eine Ansicht. So lässt sie sich später als eigener Bereich in die Habits-App setzen.
struct GymTrackerAnsicht: View {
    @StateObject private var speicher = Speicher.shared
    @StateObject private var health = Healthdienst.shared
    @Environment(\.scenePhase) private var phase

    var body: some View {
        NavigationStack(path: $speicher.pfad) {
            Bereiche()
                .toolbar(.hidden, for: .navigationBar)
                .navigationDestination(for: Seite.self) { s in ziel(s).toolbar(.hidden, for: .navigationBar) }
        }
        .environmentObject(speicher)
        .environmentObject(health)
        .environment(\.farben, speicher.farben)
        .environment(\.locale, Format.deutsch)
        .foregroundStyle(speicher.farben.schrift)
        .tint(speicher.farben.linie)
        .font(.app(16))
        .preferredColorScheme(speicher.farben.w.warm ? .light : .dark)
        /// Große Schrift wird unterstützt, bis die Trainingsseite nicht mehr auf einen Blick passt.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .alert("Hinweis", isPresented: Binding(get: { speicher.meldung != nil }, set: { if !$0 { speicher.meldung = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(speicher.meldung ?? "") }
        /// Beim Antippen einer Zahl ist sie markiert, damit Tippen sie ersetzt.
        .onReceive(NotificationCenter.default.publisher(for: UITextField.textDidBeginEditingNotification)) { n in
            guard let t = n.object as? UITextField, t.keyboardType == .decimalPad || t.keyboardType == .numberPad else { return }
            DispatchQueue.main.async { t.selectAll(nil) }
        }
        .onChange(of: phase, initial: true) { _, p in
            if p == .active {
                Task {
                    await Standortdienst.shared.gymErkennen()
                    await health.laden()
                }
                speicher.abgleichen()
            } else if p == .background { speicher.abwarten() }
        }
    }

    @ViewBuilder private func ziel(_ s: Seite) -> some View {
        switch s {
        case .liste: Uebungsliste()
        case .satz(let u): Satzseite(uebung: u)
        case .geschafft(let id): Geschafft(id: id)
        case .plan: Planseite()
        case .anpassen(let t, let u): UebungAnpassen(tag: t, id: u)
        case .hinzufuegen(let t): UebungHinzufuegen(tag: t)
        case .gyms: Gymseite()
        case .verbindungen: Verbindungen()
        case .uebung(let r): Uebungsverlauf(reihe: r)
        case .trainings: AlleTrainings()
        case .training(let id): TrainingBearbeiten(id: id)
        case .puls(let id): Pulsseite(id: id)
        }
    }
}

/// Die vier Bereiche mit der Leiste unten
private struct Bereiche: View {
    @EnvironmentObject private var s: Speicher
    var body: some View {
        switch s.bereich {
        case .training: Startseite()
        case .verlauf: Verlaufseite()
        case .koerper: Koerperseite()
        case .erfolge: Erfolgeseite()
        }
    }
}

/// Wischen vom Rand geht zurück, auch ohne die Leiste von Apple.
extension UINavigationController: @retroactive UIGestureRecognizerDelegate {
    override open func viewDidLoad() {
        super.viewDidLoad()
        interactivePopGestureRecognizer?.delegate = self
    }
    public func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool { viewControllers.count > 1 }
}
