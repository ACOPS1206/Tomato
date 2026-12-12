import ActivityKit
import AppIntents
import Foundation

@available(iOS 16.2, *)
struct TomatoSession: ActivityAttributes {
    let token: String
    struct ContentState: Codable, Hashable {
        var mode: String
        var running: Bool
        var duration: Double
        var remaining: Double
        var deadline: Date
        var current: Int
        var count: Int
        var accent: Int
        var secondary: Int
        var foreground: Int
        var onSecondary: Int

        var progress: Double {
            min(1, max(0, 1 - remaining / max(1, duration)))
        }
    }
}

@available(iOS 17.0, *)
struct TimerControl: LiveActivityIntent {
    static var title: LocalizedStringResource = "Control Tomato timer"
    static var openAppWhenRun: Bool = false
    @Parameter(title: "Command") var command: String
    @Parameter(title: "Session") var session: String

    init() {}
    init(_ action: String, _ id: String) {
        command = action
        session = id
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        #if !TOMATO_WIDGET
        if Activity<TomatoSession>.activities.contains(where: { $0.attributes.token == session }) {
            await IslandCoordinator.shared.perform(command)
        }
        #endif
        return .result()
    }
}
