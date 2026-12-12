import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

private typealias TimerSnapshot = TomatoSession.ContentState

private extension Color {
    init(rgb: Int) {
        self.init(red: Double((rgb >> 16) & 255) / 255,
                  green: Double((rgb >> 8) & 255) / 255,
                  blue: Double(rgb & 255) / 255)
    }
}

private struct Display {
    let state: TimerSnapshot
    let token: String
    let stale: Bool
    let korean = Locale.preferredLanguages.first?.hasPrefix("ko") == true
    init(_ context: ActivityViewContext<TomatoSession>) {
        state = context.state
        token = context.attributes.token
        stale = context.isStale
    }
    var finished: Bool { state.running && state.deadline <= Date() }
    var liveFallback: Bool { stale && state.running && !finished }
    var interval: ClosedRange<Date> {
        state.deadline.addingTimeInterval(-max(1, state.duration))...state.deadline
    }
    var label: String {
        if finished { return korean ? "완료" : "Done" }
        if !state.running { return korean ? "일시정지" : "Paused" }
        switch state.mode {
        case "SHORT_BREAK": return korean ? "짧은 휴식" : "Short break"
        case "LONG_BREAK": return korean ? "긴 휴식" : "Long break"
        default: return korean ? "집중" : "Focus"
        }
    }
    var symbol: String {
        if finished { return "checkmark" }
        if !state.running { return "pause.fill" }
        switch state.mode {
        case "SHORT_BREAK": return "cup.and.saucer.fill"
        case "LONG_BREAK": return "moon.fill"
        default: return "scope"
        }
    }
    var color: Color {
        if !state.running { return Color(rgb: 0xffc394) }
        switch state.mode {
        case "SHORT_BREAK": return Color(rgb: 0x9edcff)
        case "LONG_BREAK": return Color(rgb: 0xd5baff)
        default: return Color(rgb: state.accent == 0 ? 0xbcfa80 : state.accent)
        }
    }
    var custom: Bool { state.accent != 0 && state.running && state.mode == "FOCUS" }
    var progress: Double { finished ? 1 : state.progress }
    var amplitude: CGFloat { state.running && progress > 0.10 && progress < 0.95 ? 1 : 0 }
}

private struct Countdown: View {
    let d: Display
    let size: CGFloat
    var body: some View {
        Group {
            if d.state.running {
                Text(timerInterval: d.interval, countsDown: true, showsHours: true)
            } else {
                let seconds = max(0, Int(ceil(d.state.remaining)))
                let clock = seconds >= 3600
                    ? String(format: "%d:%02d:%02d", seconds / 3600, seconds / 60 % 60, seconds % 60)
                    : String(format: "%02d:%02d", seconds / 60, seconds % 60)
                Text(verbatim: clock)
            }
        }
        .font(.custom("GoogleSansFlex-Regular", fixedSize: size).weight(.heavy))
        .monospacedDigit().lineLimit(1).minimumScaleFactor(0.52)
    }
}

private struct PetalStroke: Shape {
    var progress: Double
    var amplitude: CGFloat

    var animatableData: AnimatablePair<Double, CGFloat> {
        get { AnimatablePair(progress, amplitude) }
        set { progress = newValue.first; amplitude = newValue.second }
    }

    func path(in rect: CGRect) -> Path {
        var path = Path()
        let fraction = min(1, max(0, progress))
        guard fraction > 0 else { return path }
        let samples = max(2, Int(ceil(180 * fraction)))
        for index in 0...samples {
            let angle = CGFloat(index) / CGFloat(samples) * CGFloat(fraction) * 2 * .pi
            let radius = rect.width / 2 - 3 - amplitude * 1.25 * cos(10 * angle)
            let point = CGPoint(x: rect.midX + radius * sin(angle), y: rect.midY - radius * cos(angle))
            if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        return path
    }
}

private struct PetalIndicator: View {
    let d: Display

    var body: some View {
        ZStack {
            if d.liveFallback {
                ProgressView(timerInterval: d.interval, countsDown: false) {
                    EmptyView()
                } currentValueLabel: {
                    EmptyView()
                }
                .progressViewStyle(.circular)
                .labelsHidden()
            } else {
                Circle().trim(from: min(1, d.progress + 0.065), to: 1)
                    .stroke(d.color.opacity(0.32), style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                    .padding(3)
                    .rotationEffect(.degrees(-90))
                PetalStroke(progress: d.progress, amplitude: d.amplitude)
                    .stroke(d.color, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))
                    .animation(.timingCurve(0.2, 0, 0, 1, duration: 0.5), value: d.amplitude)
            }
            Image(systemName: d.symbol)
                .resizable()
                .scaledToFit()
                .frame(width: 9, height: 9)
                .fontWeight(.bold)
                .foregroundStyle(d.color)
        }
        .tint(d.color)
        .frame(width: 27, height: 27)
        .accessibilityLabel(d.label)
    }
}

private struct RemainingProgress: View {
    let d: Display

    var body: some View {
        Group {
            if d.state.running {
                ProgressView(timerInterval: d.interval, countsDown: true) {
                    EmptyView()
                } currentValueLabel: {
                    EmptyView()
                }
            } else {
                ProgressView(value: 1 - d.progress)
            }
        }
        .progressViewStyle(.linear)
        .labelsHidden()
        .tint(d.color)
        .environment(\.colorScheme, .dark)
        .accessibilityLabel("Remaining time")
    }
}

private struct Sessions: View {
    let d: Display
    var body: some View {
        HStack(spacing: 5) {
            if d.state.count > 6 {
                Text("\(d.state.current)/\(d.state.count)").font(.caption.bold())
            } else {
                ForEach(0..<max(1, d.state.count), id: \.self) { i in
                    Circle().fill(i < d.state.current ? d.color : .clear)
                        .overlay(Circle().strokeBorder(d.color, lineWidth: 1.6)).frame(width: 9, height: 9)
                }
            }
        }.foregroundStyle(d.color)
    }
}

@available(iOS 17.0, *)
private struct ConnectedStyle: ButtonStyle {
    let index: Int
    let fill: Color
    let ink: Color
    @Binding var pressed: Int?
    func makeBody(configuration: Configuration) -> some View {
        let inner: CGFloat = configuration.isPressed ? 20 : 6.5
        let left: CGFloat = index == 0 ? 20 : inner
        let right: CGFloat = index == 2 ? 20 : inner
        return configuration.label
            .font(.system(size: 16, weight: .bold)).lineLimit(1).minimumScaleFactor(0.7)
            .foregroundStyle(ink).frame(maxWidth: .infinity).frame(height: 40)
            .background(fill, in: UnevenRoundedRectangle(topLeadingRadius: left,
                bottomLeadingRadius: left, bottomTrailingRadius: right, topTrailingRadius: right))
            .brightness(configuration.isPressed ? -0.1 : 0)
            .animation(.timingCurve(0.2, 1.45, 0.4, 1, duration: configuration.isPressed ? 0.14 : 0.34), value: configuration.isPressed)
            .frame(height: 44).contentShape(Rectangle())
            .onChange(of: configuration.isPressed) { _, down in
                if down { pressed = index }
                else if pressed == index { pressed = nil }
            }
    }
}

private struct Controls: View {
    @State private var pressed: Int?
    private func width(_ index: Int, _ available: CGFloat) -> CGFloat {
        // Same normalized flex weights as the v4 connected controls.
        let leading: CGFloat = pressed == 0 ? 1.32 : 1
        let center: CGFloat = pressed == 1 ? 3.15 : 2.65
        let trailing: CGFloat = pressed == 2 ? 1.32 : 1
        let weight = index == 0 ? leading : (index == 1 ? center : trailing)
        return available * weight / (leading + center + trailing)
    }
    let d: Display
    var body: some View {
        if #available(iOS 17.0, *), !d.finished {
            let side = d.custom ? Color(rgb: d.state.secondary) : d.color.opacity(0.82)
            let sideInk = d.custom ? Color(rgb: d.state.onSecondary) : Color.black
            GeometryReader { geometry in
                let available = max(0, geometry.size.width - 4)
                HStack(spacing: 2) {
                    Button(intent: TimerControl("reset", d.token)) { Image(systemName: "arrow.counterclockwise") }
                        .buttonStyle(ConnectedStyle(index: 0, fill: side, ink: sideInk, pressed: $pressed))
                        .frame(width: width(0, available))
                        .accessibilityLabel(d.korean ? "초기화" : "Reset")
                    Button(intent: TimerControl(d.state.running ? "pause" : "resume", d.token)) {
                        HStack(spacing: 6) {
                            Image(systemName: d.state.running ? "pause.fill" : "play.fill")
                            Text(d.state.running ? (d.korean ? "일시정지" : "Pause") : (d.korean ? "계속" : "Resume"))
                        }
                    }
                    .buttonStyle(ConnectedStyle(index: 1, fill: d.color, ink: d.custom ? Color(rgb: d.state.foreground) : .black, pressed: $pressed))
                    .frame(width: width(1, available))
                    Button(intent: TimerControl("skip", d.token)) { Image(systemName: "forward.end.fill") }
                        .buttonStyle(ConnectedStyle(index: 2, fill: side, ink: sideInk, pressed: $pressed))
                        .frame(width: width(2, available))
                        .accessibilityLabel(d.korean ? "건너뛰기" : "Skip")
                }.animation(.timingCurve(0.2, 1.4, 0.4, 1, duration: pressed == nil ? 0.34 : 0.14), value: pressed)
            }.frame(height: 44)
        } else {
            Text(d.korean ? "Tomato 열기" : "Open Tomato").font(.headline).foregroundStyle(d.color)
        }
    }
}

private struct Details: View {
    let d: Display
    var body: some View {
        VStack(spacing: 9) {
            HStack(spacing: 14) {
                Countdown(d: d, size: 37).frame(width: 130, alignment: .leading).foregroundStyle(Color.white)
                RemainingProgress(d: d)
            }.frame(height: 49)
            Controls(d: d)
        }
    }
}

@main
struct TomatoIsland: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: TomatoSession.self) { context in
            let d = Display(context)
            VStack(spacing: 5) {
                HStack {
                    Text(d.label).font(.headline).foregroundStyle(d.color)
                    Spacer()
                    Sessions(d: d)
                }
                Details(d: d)
            }
            .padding(.horizontal, 18).padding(.vertical, 10)
            .activityBackgroundTint(.black).activitySystemActionForegroundColor(d.color)
        } dynamicIsland: { context in
            let d = Display(context)
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Text(d.label).font(.headline).lineLimit(1).minimumScaleFactor(0.65).foregroundStyle(d.color)
                }
                DynamicIslandExpandedRegion(.trailing) { Sessions(d: d).padding(.top, 5) }
                DynamicIslandExpandedRegion(.bottom) { Details(d: d).padding(.top, 5) }
            } compactLeading: {
                PetalIndicator(d: d)
            } compactTrailing: {
                Countdown(d: d, size: 16).frame(width: 52).foregroundStyle(d.color)
            } minimal: {
                PetalIndicator(d: d)
            }.keylineTint(d.color)
        }
    }
}
