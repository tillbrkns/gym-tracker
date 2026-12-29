import SwiftUI

struct AwardsView: View {
    @EnvironmentObject private var s: AppStore
    @Environment(\.palette) private var f
    @State private var isAddingTimeOff = false
    @State private var reason = TimeOff.Reason.vacation
    @State private var weeks = 1

    private var currentTimeOff: TimeOff? { s.data.timesOff.first { $0.from <= Date() && $0.until >= Date() } }

    var body: some View {
        let streak = s.analysis.streak(goal: s.data.settings.weeklyGoal, timesOff: s.data.timesOff)
        Screen(tabBar: .awards) {
            TitleText("Awards")
            VStack(spacing: 2) {
                HStack(spacing: 6) {
                    Text("\(streak.current)").font(.app(104, .medium)).tracking(-4)
                    Flame(isOn: streak.current > 0).frame(width: 76, height: 96)
                }
                Text(streak.current == 1 ? "week in a row" : "weeks in a row").font(.app(19, .medium))
                MutedText(currentTimeOff.map { "Time off until \(Format.date($0.until)), your streak is safe" } ?? (streak.record > streak.current ? "Your record is \(streak.record)" : "Counts weeks with at least \(Format.workouts(s.data.settings.weeklyGoal))"))
            }
            .frame(maxWidth: .infinity).accessibilityElement(children: .combine)
            Button {
                if let l = currentTimeOff { s.update { d in if let i = d.timesOff.firstIndex(where: { $0.id == l.id }) { d.timesOff[i].until = Date() } } } else { weeks = 1; withAnimation { isAddingTimeOff = true } }
            } label: { Text(currentTimeOff == nil ? "Add time off" : "End time off").font(.app(16, .semibold)).padding(.horizontal, 20).frame(minHeight: 44).background(f.glass, in: Capsule()) }
                .buttonStyle(PressStyle()).frame(maxWidth: .infinity)
            SectionTitle("Badges")
            CardGrid(columns: 3, gap: 9) { ForEach(Array(s.analysis.badges(streak: streak).enumerated()), id: \.offset) { badgeView($0.element) } }
            if !s.analysis.personalBests.isEmpty {
                SectionTitle("Latest personal bests")
                VStack(spacing: 0) {
                    ForEach(s.analysis.personalBests.suffix(5).reversed()) { b in
                        Row(t: b.entry.name, subtitle: b.kind.rawValue + (s.hasSeveralGyms && s.analysis.kind(b.entry) == .machine ? ", " + s.gymName(b.entry.gym) : "")) { Text(Format.workoutSet(b.workoutSet)).font(.app(16, .semibold)) }
                    }
                }
            }
        }
        .overlay {
            if isAddingTimeOff {
                Dialog {
                    DialogTitle("Time off")
                    Text("Your streak is paused for that time.").font(.app(16))
                    SegmentedSwitch(values: TimeOff.Reason.allCases.map { ($0, $0.rawValue) }, selected: reason) { reason = $0 }
                    HStack {
                        stepButton(.minus, "One week less") { weeks = max(1, weeks - 1) }
                        Spacer()
                        VStack(spacing: 1) { Text(weeks == 1 ? "1 week" : "\(weeks) weeks").font(.app(24, .bold)); MutedText("until \(Format.date(end))") }
                        Spacer()
                        stepButton(.plus, "One week more") { weeks = min(8, weeks + 1) }
                    }
                    PrimaryButton("Add time off") {
                        s.update { $0.timesOff.append(TimeOff(from: Calendar.mondayFirst.startOfDay(for: Date()), until: end, reason: reason)) }
                        isAddingTimeOff = false
                    }
                    TextButton("Cancel") { withAnimation { isAddingTimeOff = false } }
                }
            }
        }
    }
    private var end: Date { Calendar.mondayFirst.date(byAdding: .day, value: weeks * 7, to: Calendar.mondayFirst.startOfDay(for: Date()))! }
    private func stepButton(_ z: Symbol, _ n: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) { Icon(z).frame(width: 54, height: 54).background(f.field, in: RoundedRectangle(cornerRadius: 20, style: .continuous)) }.buttonStyle(PressStyle()).accessibilityLabel(n)
    }
    private func badgeView(_ a: Analysis.Badge) -> some View {
        VStack(spacing: 6) {
            Text(a.value).font(.app(21, .semibold)).lineLimit(1).minimumScaleFactor(0.6).padding(8).frame(width: 76, height: 76)
                .foregroundStyle(a.isEarned ? f.buttonText : f.muted)
                .background { if a.isEarned { Circle().fill(f.button); Circle().strokeBorder(f.shadow.opacity(0.16), lineWidth: 2).padding(4) } else { Circle().strokeBorder(f.outline, style: StrokeStyle(lineWidth: 1.5, dash: [4, 3])) } }
            Text(a.text).font(.app(14)).foregroundStyle(a.isEarned ? f.text : f.muted)
        }
        .frame(maxWidth: .infinity).accessibilityElement(children: .combine).accessibilityValue(a.isEarned ? "earned" : "not earned yet")
    }
}

private struct Flame: View {
    let isOn: Bool
    @Environment(\.palette) private var f
    var body: some View {
        ZStack {
            FlameShape(start: CGPoint(x: 31, y: 2), curves: [[35, 15, 52, 24, 55, 43], [58, 62, 46, 74, 30, 74], [14, 74, 3, 63, 5, 47], [6, 37, 12, 31, 15, 23], [19, 27, 21, 31, 22, 35], [28, 27, 32, 15, 31, 2]])
                .fill(isOn ? f.line : f.line.opacity(0.35))
            FlameShape(start: CGPoint(x: 31, y: 36), curves: [[34, 45, 43, 49, 42, 59], [41, 67, 36, 70, 30, 70], [23, 70, 18, 66, 18, 59], [18, 53, 22, 50, 24, 45], [26, 47, 27, 49, 28, 51], [30, 47, 31, 42, 31, 36]])
                .fill(f.w.middle.color)
        }
        .accessibilityHidden(true)
    }
}
private struct FlameShape: Shape {
    let start: CGPoint, curves: [[CGFloat]]
    func path(in r: CGRect) -> Path {
        var p = Path()
        p.move(to: start)
        for b in curves { p.addCurve(to: CGPoint(x: b[4], y: b[5]), control1: CGPoint(x: b[0], y: b[1]), control2: CGPoint(x: b[2], y: b[3])) }
        p.closeSubpath()
        return p.applying(CGAffineTransform(scaleX: r.width / 60, y: r.height / 76))
    }
}
