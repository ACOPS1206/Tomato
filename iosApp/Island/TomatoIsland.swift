import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

private extension Color {
    init(rgb: Int) {
        self.init(red: Double((rgb >> 16) & 255) / 255,
                  green: Double((rgb >> 8) & 255) / 255,
                  blue: Double(rgb & 255) / 255)
    }
}

private struct TimerDisplay {
    let state: TomatoSession.ContentState
    let token: String
    let finished: Bool

    init(_ context: ActivityViewContext<TomatoSession>) {
        state = context.state
        token = context.attributes.token
        finished = context.state.running && (context.isStale || context.state.deadline <= Date())
    }

    var interval: ClosedRange<Date> {
        state.deadline.addingTimeInterval(-max(1, state.duration))...state.deadline
    }

    var label: LocalizedStringKey {
        if finished { return "Timer complete" }
        switch state.mode {
        case "SHORT_BREAK": return "Short break"
        case "LONG_BREAK": return "Long break"
        default: return "Focus"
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

    var accent: Color { Color(rgb: state.accent == 0 ? 0xc9ec9c : state.accent) }
    var onAccent: Color { state.accent == 0 ? .black : Color(rgb: state.foreground) }
}

private struct TimerStatus: View {
    let timer: TimerDisplay

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: timer.symbol)
                .accessibilityHidden(true)
            Text(timer.label)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(timer.accent)
        .accessibilityLabel(timer.state.running || timer.finished ? timer.label : "Timer paused")
    }
}

private struct Countdown: View {
    let timer: TimerDisplay
    let size: CGFloat

    var body: some View {
        Group {
            if timer.state.running {
                Text(timerInterval: timer.interval, countsDown: true, showsHours: true)
            } else {
                let seconds = max(0, Int(ceil(timer.state.remaining)))
                let clock = seconds >= 3600
                    ? String(format: "%d:%02d:%02d", seconds / 3600, seconds / 60 % 60, seconds % 60)
                    : String(format: "%02d:%02d", seconds / 60, seconds % 60)
                Text(verbatim: clock)
            }
        }
        .font(.system(size: size, weight: .semibold))
        .monospacedDigit()
        .lineLimit(1)
        .minimumScaleFactor(0.6)
    }
}

private struct RemainingProgress: View {
    let timer: TimerDisplay

    var body: some View {
        Group {
            if timer.state.running {
                ProgressView(timerInterval: timer.interval, countsDown: true) {
                    EmptyView()
                } currentValueLabel: {
                    EmptyView()
                }
            } else {
                ProgressView(value: min(1, max(0, timer.state.remaining / max(1, timer.state.duration))))
            }
        }
        .progressViewStyle(.linear)
        .tint(timer.accent)
        .accessibilityLabel("Remaining time")
    }
}

private struct TimerControls: View {
    let timer: TimerDisplay

    var body: some View {
        if #available(iOS 17.0, *), !timer.finished {
            HStack(spacing: 6) {
                Button(intent: TimerControl(timer.state.running ? "pause" : "resume", timer.token)) {
                    Label {
                        if timer.state.running { Text("Pause") } else { Text("Resume") }
                    } icon: {
                        Image(systemName: timer.state.running ? "pause.fill" : "play.fill")
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                }
                .buttonStyle(.borderedProminent)
                .buttonBorderShape(.capsule)
                .tint(timer.accent)
                .foregroundStyle(timer.onAccent)

                Button(intent: TimerControl("skip", timer.token)) {
                    Image(systemName: "forward.end.fill")
                        .frame(minWidth: 20)
                }
                .buttonStyle(.bordered)
                .buttonBorderShape(.capsule)
                .tint(.white)
                .accessibilityLabel("Skip")
            }
            .font(.subheadline.weight(.semibold))
            .controlSize(.regular)
        } else {
            Text("Open Tomato")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(timer.accent)
        }
    }
}

private struct TimerDetails: View {
    let timer: TimerDisplay

    var body: some View {
        VStack(spacing: 9) {
            HStack(spacing: 10) {
                Countdown(timer: timer, size: 34)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, alignment: .leading)
                TimerControls(timer: timer)
            }
            RemainingProgress(timer: timer)
        }
        .environment(\.colorScheme, .dark)
    }
}

@main
struct TomatoIsland: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: TomatoSession.self) { context in
            let timer = TimerDisplay(context)
            VStack(spacing: 9) {
                HStack(spacing: 8) {
                    Text("Tomato").font(.caption.weight(.semibold)).foregroundStyle(.white)
                    TimerStatus(timer: timer)
                    Spacer()
                    counter(timer)
                }
                TimerDetails(timer: timer)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .activityBackgroundTint(Color(rgb: 0x151c17))
            .activitySystemActionForegroundColor(timer.accent)
        } dynamicIsland: { context in
            let timer = TimerDisplay(context)
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    TimerStatus(timer: timer)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    counter(timer)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    TimerDetails(timer: timer).padding(.horizontal, 4).padding(.top, 4)
                }
            } compactLeading: {
                Image(systemName: timer.symbol)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(timer.accent)
                    .accessibilityLabel(timer.label)
            } compactTrailing: {
                Countdown(timer: timer, size: 14)
                    .frame(width: 50, alignment: .trailing)
                    .foregroundStyle(timer.accent)
            } minimal: {
                Image(systemName: timer.symbol)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(timer.accent)
                    .accessibilityLabel(timer.label)
            }
        }
    }

    private func counter(_ timer: TimerDisplay) -> some View {
        Text(verbatim: "\(timer.state.current) / \(timer.state.count)")
            .font(.caption.weight(.semibold).monospacedDigit())
            .foregroundStyle(.white.opacity(0.72))
    }
}
