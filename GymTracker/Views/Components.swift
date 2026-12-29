import SwiftUI

struct ThemeBackground: View {
    @Environment(\.palette) private var f
    var body: some View {
        GeometryReader { g in
            ZStack {
                LinearGradient(stops: [.init(color: f.w.top.color, location: 0), .init(color: f.w.middle.color, location: 0.48), .init(color: f.w.bottom.color, location: 1)], startPoint: .top, endPoint: .bottom)
                RadialGradient(colors: [f.w.aura.color, f.w.aura.withAlpha(0).color], center: .center, startRadius: 0, endRadius: 330)
                    .frame(width: 660, height: 660).scaleEffect(x: 0.82)
                    .position(x: g.size.width / 2, y: g.size.height * 0.46)
            }
            .clipped()
        }
        .ignoresSafeArea()
    }
}

/// A page: background, margins and optional scrolling
struct Screen<Content: View>: View {
    var scrolls = true
    var tabBar: AppTab?
    @ViewBuilder var content: Content

    var body: some View {
        VStack(spacing: 0) {
            if scrolls {
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) { content }
                        .padding(.horizontal, 22).padding(.top, 8).padding(.bottom, 24)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .scrollIndicators(.hidden)
                .scrollDismissesKeyboard(.interactively)
                /// Content fades out softly above the tab bar.
                .mask {
                    VStack(spacing: 0) {
                        Color.black
                        if tabBar != nil { LinearGradient(colors: [.black, .clear], startPoint: .top, endPoint: .bottom).frame(height: 22) }
                    }
                    /// Without a tab bar the content runs to the edge of the screen.
                    .ignoresSafeArea(edges: tabBar == nil ? .vertical : .top)
                }
            } else {
                VStack(alignment: .leading, spacing: 14) { content }
                    .padding(.horizontal, 22).padding(.top, 8).padding(.bottom, 10)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
            if let tabBar { AppTabBar(selected: tabBar) }
        }
        .background(ThemeBackground())
    }
}

struct AppTabBar: View {
    let selected: AppTab
    @EnvironmentObject private var s: AppStore
    @Environment(\.palette) private var f
    private let icons: [AppTab: Symbol] = [.workout: .house, .history: .curve, .body: .heart, .awards: .trophy]
    var body: some View {
        HStack(spacing: 0) {
            ForEach(AppTab.allCases, id: \.self) { b in
                Button { s.tab = b } label: {
                    VStack(spacing: 3) { Icon(icons[b]!, 22); Text(b.rawValue).font(.app(13)).lineLimit(1) }
                        .foregroundStyle(b == selected ? f.text : f.muted)
                        .frame(maxWidth: .infinity, minHeight: 54)
                        .background(b == selected ? f.highlight : .clear, in: RoundedRectangle(cornerRadius: 20))
                        .contentShape(Rectangle())
                }
                .accessibilityAddTraits(b == selected ? .isSelected : [])
            }
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16).padding(.bottom, 4)
    }
}

// MARK: Icons

/// Line icons drawn on a 24 × 24 grid
enum Symbol {
    case house, curve, heart, trophy, back, forward, sliders, plus, minus, check, cross, pin

    func path() -> Path {
        var p = Path()
        func l(_ q: [(Double, Double)], closed: Bool = false) { p.addLines(q.map { CGPoint(x: $0.0, y: $0.1) }); if closed { p.closeSubpath() } }
        func k(_ x: Double, _ y: Double, _ r: Double) { p.addEllipse(in: CGRect(x: x - r, y: y - r, width: 2 * r, height: 2 * r)) }
        switch self {
        case .house: l([(4, 10.5), (12, 4), (20, 10.5), (20, 20), (4, 20)], closed: true)
        case .curve: l([(4, 18), (9, 12), (13, 15), (20, 6)])
        case .heart:
            p.move(to: CGPoint(x: 12, y: 20))
            p.addCurve(to: CGPoint(x: 3, y: 8.5), control1: CGPoint(x: 5, y: 15), control2: CGPoint(x: 3, y: 11.5))
            p.addCurve(to: CGPoint(x: 12, y: 7), control1: CGPoint(x: 3, y: 4), control2: CGPoint(x: 9.5, y: 2.8))
            p.addCurve(to: CGPoint(x: 21, y: 8.5), control1: CGPoint(x: 14.5, y: 2.8), control2: CGPoint(x: 21, y: 4))
            p.addCurve(to: CGPoint(x: 12, y: 20), control1: CGPoint(x: 21, y: 11.5), control2: CGPoint(x: 19, y: 15))
            p.closeSubpath()
        case .trophy:
            p.move(to: CGPoint(x: 8, y: 4)); p.addLine(to: CGPoint(x: 16, y: 4)); p.addLine(to: CGPoint(x: 16, y: 9))
            p.addArc(center: CGPoint(x: 12, y: 9), radius: 4, startAngle: .degrees(0), endAngle: .degrees(180), clockwise: false)
            p.closeSubpath()
            for m in [1.0, -1.0] {
                p.move(to: CGPoint(x: 12 - 4 * m, y: 5)); p.addLine(to: CGPoint(x: 12 - 8 * m, y: 5))
                p.addCurve(to: CGPoint(x: 12 - 4 * m, y: 10), control1: CGPoint(x: 12 - 8 * m, y: 9), control2: CGPoint(x: 12 - 6 * m, y: 10))
            }
            l([(12, 13), (12, 20)]); l([(8, 20), (16, 20)])
        case .back: l([(15, 5), (8, 12), (15, 19)])
        case .forward: l([(9, 5), (16, 12), (9, 19)])
        case .sliders:
            l([(4, 7), (13, 7)]); l([(17, 7), (20, 7)]); l([(4, 17), (7, 17)]); l([(11, 17), (20, 17)]); k(15, 7, 2); k(9, 17, 2)
        case .plus: l([(12, 5), (12, 19)]); l([(5, 12), (19, 12)])
        case .minus: l([(5, 12), (19, 12)])
        case .check: l([(5, 13), (10, 18), (19, 7)])
        case .cross: l([(6, 6), (18, 18)]); l([(18, 6), (6, 18)])
        case .pin:
            p.move(to: CGPoint(x: 12, y: 21))
            p.addCurve(to: CGPoint(x: 19, y: 9), control1: CGPoint(x: 17, y: 15), control2: CGPoint(x: 19, y: 12.5))
            p.addArc(center: CGPoint(x: 12, y: 9), radius: 7, startAngle: .degrees(0), endAngle: .degrees(180), clockwise: true)
            p.addCurve(to: CGPoint(x: 12, y: 21), control1: CGPoint(x: 5, y: 12.5), control2: CGPoint(x: 7, y: 15))
            p.closeSubpath(); k(12, 9, 2.5)
        }
        return p
    }
}

struct Icon: View {
    let s: Symbol, g: CGFloat
    init(_ s: Symbol, _ g: CGFloat = 24) { self.s = s; self.g = g }
    var body: some View {
        s.path().applying(CGAffineTransform(scaleX: g / 24, y: g / 24))
            .stroke(style: StrokeStyle(lineWidth: 1.8 * g / 24, lineCap: .round, lineJoin: .round))
            .frame(width: g, height: g)
            .accessibilityHidden(true)
    }
}

// MARK: Text

struct TitleText: View {
    let t: String
    var g: CGFloat = 36
    init(_ t: String, _ g: CGFloat = 36) { self.t = t; self.g = g }
    var body: some View {
        Text(t).font(.app(g, .bold, relativeTo: .largeTitle)).tracking(-g * 0.035).lineLimit(2).minimumScaleFactor(0.7).accessibilityAddTraits(.isHeader)
    }
}
struct SectionTitle: View {
    let t: String
    init(_ t: String) { self.t = t }
    var body: some View { Text(t).font(.app(18, .bold, relativeTo: .headline)).tracking(-0.36).padding(.top, 4).accessibilityAddTraits(.isHeader) }
}
struct MutedText: View {
    let t: String, g: CGFloat
    @Environment(\.palette) private var f
    init(_ t: String, _ g: CGFloat = 15) { self.t = t; self.g = g }
    var body: some View { Text(t).font(.app(g)).foregroundStyle(f.muted) }
}
struct Stat: View {
    let n: String, t: String
    var g: CGFloat = 26
    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(n).font(.app(g, .bold)).tracking(-0.7).lineLimit(1).minimumScaleFactor(0.6)
            MutedText(t, 14).lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

// MARK: Buttons and surfaces

struct PressStyle: ButtonStyle {
    func makeBody(configuration c: Configuration) -> some View { c.label.opacity(c.isPressed ? 0.6 : 1).contentShape(Rectangle()) }
}

struct PrimaryButton: View {
    let t: String
    let action: () -> Void
    @Environment(\.palette) private var f
    init(_ t: String, action: @escaping () -> Void) { self.t = t; self.action = action }
    var body: some View {
        Button(action: action) {
            Text(t).font(.app(18, .bold)).lineLimit(1).minimumScaleFactor(0.7).foregroundStyle(f.buttonText)
                .padding(.horizontal, 12).frame(maxWidth: .infinity, minHeight: 56).background(f.button, in: Capsule())
        }
        .buttonStyle(PressStyle())
    }
}
struct SecondaryButton: View {
    let t: String
    let action: () -> Void
    @Environment(\.palette) private var f
    init(_ t: String, action: @escaping () -> Void) { self.t = t; self.action = action }
    var body: some View {
        Button(action: action) {
            Text(t).font(.app(17, .bold)).lineLimit(1).minimumScaleFactor(0.7)
                .padding(.horizontal, 12).frame(maxWidth: .infinity, minHeight: 54).overlay(Capsule().strokeBorder(f.outline, lineWidth: 1))
        }
        .buttonStyle(PressStyle())
    }
}
struct TextButton: View {
    let t: String
    let action: () -> Void
    @Environment(\.palette) private var f
    init(_ t: String, action: @escaping () -> Void) { self.t = t; self.action = action }
    var body: some View {
        Button(action: action) { Text(t).font(.app(16)).foregroundStyle(f.muted).frame(minHeight: 44) }.buttonStyle(PressStyle())
    }
}
struct IconButton: View {
    let s: Symbol, name: String
    var g: CGFloat = 22
    let action: () -> Void
    init(_ s: Symbol, _ name: String, _ g: CGFloat = 22, action: @escaping () -> Void) { self.s = s; self.name = name; self.g = g; self.action = action }
    var body: some View {
        Button(action: action) { Icon(s, g).frame(width: 44, height: 44) }.buttonStyle(PressStyle()).accessibilityLabel(name)
    }
}

struct BackRow<Accessory: View>: View {
    let t: String
    @ViewBuilder var accessory: Accessory
    @EnvironmentObject private var s: AppStore
    var body: some View {
        HStack(spacing: 8) {
            Button { if !s.path.isEmpty { s.path.removeLast() } } label: {
                HStack(spacing: 4) { Icon(.back); Text(t).font(.app(16)).lineLimit(1) }.frame(minHeight: 44)
            }
            .buttonStyle(PressStyle()).accessibilityLabel(t == "Back" ? t : "Back to \(t)")
            Spacer(minLength: 0)
            accessory
        }
        .padding(.leading, -8)
    }
}
extension BackRow where Accessory == EmptyView { init(_ t: String) { self.init(t: t) { EmptyView() } } }

private struct GlassCard: ViewModifier {
    @Environment(\.palette) private var f
    let r: CGFloat, highlight: Bool
    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: r, style: .continuous)
        content
            .background { if highlight { shape.fill(f.highlight) } else { shape.fill(f.card) } }
            .overlay { shape.strokeBorder(LinearGradient(colors: [.white.opacity(0.5), .white.opacity(0.05), .clear], startPoint: .topLeading, endPoint: .center), lineWidth: 3).blur(radius: 3).clipShape(shape).allowsHitTesting(false) }
            .overlay { shape.strokeBorder(highlight ? f.line : f.edge, lineWidth: 1).allowsHitTesting(false) }
            .background { shape.fill(f.shadow.opacity(0.35)).blur(radius: 11).offset(y: 10).padding(.horizontal, 10)
                .mask { Rectangle().padding(-40).overlay { shape.blendMode(.destinationOut) }.compositingGroup() } }
    }
}
extension View {
    func glass(_ r: CGFloat = 22, highlight: Bool = false) -> some View { modifier(GlassCard(r: r, highlight: highlight)) }
}

struct Card<Content: View>: View {
    var insets = EdgeInsets(top: 14, leading: 16, bottom: 14, trailing: 16)
    @ViewBuilder var content: Content
    var body: some View { VStack(alignment: .leading, spacing: 8) { content }.padding(insets).frame(maxWidth: .infinity, alignment: .leading).glass() }
}

/// Segmented control with a white active segment
struct SegmentedSwitch<W: Hashable>: View {
    let values: [(W, String)]
    let selected: W
    let onSelect: (W) -> Void
    @Environment(\.palette) private var f
    var body: some View {
        HStack(spacing: 0) {
            ForEach(values, id: \.0) { w, n in
                Button { onSelect(w) } label: {
                    Text(n).font(.app(16, .medium)).lineLimit(1).minimumScaleFactor(0.75).padding(.horizontal, 6)
                        .foregroundStyle(w == selected ? f.buttonText : f.text)
                        .frame(maxWidth: .infinity, minHeight: 44).background(w == selected ? f.button : .clear, in: Capsule())
                }
                .buttonStyle(PressStyle()).accessibilityAddTraits(w == selected ? .isSelected : [])
            }
        }
        .padding(4).background(f.glass, in: Capsule())
    }
}

/// Row with a divider on top
struct Row<Accessory: View>: View {
    let t: String
    var subtitle: String?
    var rowHeight: CGFloat = 51
    @ViewBuilder var accessory: Accessory
    @Environment(\.palette) private var f
    var body: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 1) {
                Text(t).font(.app(17))
                if let subtitle { MutedText(subtitle, 14) }
            }
            Spacer(minLength: 8)
            accessory
        }
        .padding(.vertical, subtitle == nil ? 0 : 6)
        .frame(minHeight: rowHeight)
        .overlay(alignment: .top) { Rectangle().fill(f.divider).frame(height: 1) }
    }
}
struct ValueRow: View {
    let t: String, v: String
    var rowHeight: CGFloat = 42
    @Environment(\.palette) private var f
    var body: some View {
        HStack(spacing: 8) { Text(t).lineLimit(1).minimumScaleFactor(0.8); Spacer(minLength: 8); Text(v).font(.app(16, .semibold)).lineLimit(1) }
            .font(.app(16)).frame(minHeight: rowHeight)
            .overlay(alignment: .top) { Rectangle().fill(f.divider).frame(height: 1) }
            .accessibilityElement(children: .combine)
    }
}

/// Minus, value, plus
struct StepperControl: View {
    let name: String, value: String
    let decrease: () -> Void, increase: () -> Void
    var body: some View {
        HStack(spacing: 0) {
            IconButton(.minus, name + ", decrease", 20, action: decrease)
            Text(value).font(.app(17, .bold)).monospacedDigit().frame(minWidth: 46).lineLimit(1)
            IconButton(.plus, name + ", increase", 20, action: increase)
        }
        .padding(.trailing, -12)
    }
}

struct ToggleRow: View {
    let t: String
    var subtitle: String?
    let isOn: Bool
    let apply: (Bool) -> Void
    @Environment(\.palette) private var f
    var body: some View {
        Row(t: t, subtitle: subtitle, rowHeight: 58) {
            Button { apply(!isOn) } label: {
                Capsule().fill(isOn ? f.button : f.field).frame(width: 56, height: 32)
                    .overlay(alignment: isOn ? .trailing : .leading) { Circle().fill(isOn ? f.buttonText : .white).frame(width: 26, height: 26).padding(3) }
                    .frame(height: 44).animation(.snappy(duration: 0.2), value: isOn)
            }
            .buttonStyle(PressStyle())
            .accessibilityLabel(t).accessibilityValue(isOn ? "on" : "off").accessibilityAddTraits(.isToggle)
        }
    }
}

/// Centered dialog on a dimmed background
struct Dialog<Content: View>: View {
    @ViewBuilder var content: Content
    @Environment(\.palette) private var f
    var body: some View {
        ZStack {
            f.scrim.ignoresSafeArea().contentShape(Rectangle())
            VStack(spacing: 18) { content }
                .padding(.horizontal, 20).padding(.top, 28).padding(.bottom, 20).frame(maxWidth: 420)
                .background(f.dialog, in: RoundedRectangle(cornerRadius: 34, style: .continuous))
                .overlay { RoundedRectangle(cornerRadius: 34, style: .continuous).strokeBorder(f.edge, lineWidth: 1) }
                .shadow(color: .black.opacity(0.4), radius: 30, y: 20)
                .padding(.horizontal, 16)
        }
        .accessibilityAddTraits(.isModal)
        .transition(.opacity)
    }
}
struct DialogTitle: View {
    let t: String
    init(_ t: String) { self.t = t }
    var body: some View { Text(t).font(.app(27, .bold, relativeTo: .title)).tracking(-0.8).multilineTextAlignment(.center).fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader) }
}

// MARK: Charts

struct LineShape: Shape {
    let values: [Double]
    var edge: CGFloat = 5
    static func points(_ w: [Double], _ r: CGRect, _ edge: CGFloat) -> [CGPoint] {
        guard let lo = w.min(), let hi = w.max() else { return [] }
        return w.enumerated().map { i, y in
            CGPoint(x: w.count < 2 ? r.midX : r.minX + edge + (r.width - 2 * edge) * CGFloat(i) / CGFloat(w.count - 1),
                    y: hi - lo < 1e-9 ? r.midY : r.maxY - edge - (r.height - 2 * edge) * CGFloat((y - lo) / (hi - lo)))
        }
    }
    func path(in r: CGRect) -> Path { var p = Path(); p.addLines(Self.points(values, r, edge)); return p }
}
struct Sparkline: View {
    let values: [Double]
    var showsAllPoints = false
    @Environment(\.palette) private var f
    var body: some View {
        GeometryReader { g in
            let r = CGRect(origin: .zero, size: g.size), p = LineShape.points(values, r, 5)
            LineShape(values: values).stroke(f.line, style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))
            ForEach(Array((showsAllPoints ? p : Array(p.suffix(1))).enumerated()), id: \.offset) { _, q in Circle().fill(f.line).frame(width: 8, height: 8).position(q) }
        }
        .accessibilityHidden(true)
    }
}

struct HeartRateChart: View {
    let p: HeartRateCurve, from: Date, until: Date
    var showsAxes = false
    @Environment(\.palette) private var f
    var body: some View {
        VStack(spacing: 6) {
            GeometryReader { g in
                let b = g.size.width - (showsAxes ? 32 : 0), h = g.size.height
                let lo = min(80, (p.values.map(\.heartRate).min() ?? 80) - 5), hi = max(170, (p.peak?.heartRate ?? 170) + 5), duration = max(1, until.timeIntervalSince(from))
                let point: (HeartRateSample) -> CGPoint = { w in CGPoint(x: b * min(1, max(0, w.time.timeIntervalSince(from) / duration)), y: h - (w.heartRate - lo) / (hi - lo) * h) }
                if showsAxes {
                    ForEach([100.0, 130, 160], id: \.self) { v in
                        let y = h - (v - lo) / (hi - lo) * h
                        Path { $0.move(to: CGPoint(x: 0, y: y)); $0.addLine(to: CGPoint(x: b, y: y)) }.stroke(f.divider, lineWidth: 1)
                        MutedText("\(Int(v))", 13).position(x: g.size.width - 12, y: y)
                    }
                }
                Path { $0.addLines(p.values.map(point)) }.stroke(f.line, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                ForEach(showsAxes ? p.peaks() : Array(p.peaks(1)), id: \.self) { w in Circle().fill(f.text).frame(width: 9, height: 9).position(point(w)) }
            }
            if showsAxes {
                HStack { MutedText(Format.clock(from), 13); Spacer(); MutedText(Format.clock(from.addingTimeInterval(until.timeIntervalSince(from) / 2)), 13); Spacer(); MutedText(Format.clock(until), 13) }.padding(.trailing, 32)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Heart rate, average \(p.average), peak \(Int(p.peak?.heartRate ?? 0))")
    }
}

/// Rows that wrap
struct CardGrid<Content: View>: View {
    var columns = 2
    var gap: CGFloat = 10
    @ViewBuilder var content: Content
    var body: some View { LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: gap), count: columns), spacing: gap) { content } }
}
