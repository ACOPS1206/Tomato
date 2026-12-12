import ActivityKit
import Foundation
import UIKit
import TomatoKit

extension IOSHost {
    func publishTimer(mode: String, running: Bool, duration: Double, remaining: Double,
                      current: Int32, count: Int32, active: Bool) {
        if #available(iOS 16.2, *) {
            IslandCoordinator.shared.receive(mode: mode, running: running, duration: duration,
                remaining: remaining, current: Int(current), count: Int(count), active: active)
        }
    }

    func publishPalette(primary: Int32, secondary: Int32, foreground: Int32, onSecondary: Int32) {
        if #available(iOS 16.2, *) {
            IslandCoordinator.shared.colors(Int(primary), Int(secondary), Int(foreground), Int(onSecondary))
        }
    }
}

// Called on the main thread by the Compose host and LiveActivityIntent.
@available(iOS 16.2, *)
final class IslandCoordinator {
    static let shared = IslandCoordinator()
    typealias State = TomatoSession.ContentState
    private var latest: State?
    private var palette = (0, 0, 0, 0)
    private var pending: Task<Void, Never>?
    private var dismissed = false

    @MainActor func perform(_ action: String) async {
        guard ["pause", "resume", "reset", "skip"].contains(action) else { return }
        do {
            try await RootKt.controlTimer(command: action)
            await pending?.value
        } catch { NSLog("Tomato timer intent: %@", error.localizedDescription) }
    }

    func colors(_ primary: Int, _ secondary: Int, _ foreground: Int, _ onSecondary: Int) {
        palette = (primary, secondary, foreground, onSecondary)
        guard var state = latest else { return }
        state.accent = primary
        state.secondary = secondary
        state.foreground = foreground
        state.onSecondary = onSecondary
        latest = state
        sync()
    }

    func receive(mode: String, running: Bool, duration: Double, remaining: Double,
                 current: Int, count: Int, active: Bool) {
        if !active {
            latest = nil
            dismissed = false
        } else {
            latest = State(mode: mode, running: running, duration: duration, remaining: remaining,
                deadline: Date().addingTimeInterval(remaining), current: current, count: count,
                accent: palette.0, secondary: palette.1, foreground: palette.2, onSecondary: palette.3)
        }
        sync()
    }

    func sync() {
        let previous = pending
        pending = Task { @MainActor [weak self] in
            await previous?.value
            guard let self else { return }
            let activities = Activity<TomatoSession>.activities
            guard let state = self.latest else {
                for activity in activities { await activity.end(nil, dismissalPolicy: .immediate) }
                return
            }
            let content = ActivityContent(state: state, staleDate: state.running ? min(state.deadline, Date().addingTimeInterval(42)) : nil)
            if let activity = activities.first {
                await activity.update(content)
                for duplicate in activities.dropFirst() { await duplicate.end(nil, dismissalPolicy: .immediate) }
            } else if !self.dismissed, state.running, state.deadline > Date(),
                      UIApplication.shared.applicationState == .active,
                      ActivityAuthorizationInfo().areActivitiesEnabled {
                do {
                    _ = try Activity.request(attributes: TomatoSession(token: UUID().uuidString),
                                             content: content, pushType: nil)
                    self.dismissed = true
                } catch { NSLog("Tomato Live Activity: %@", error.localizedDescription) }
            }
        }
    }
}
