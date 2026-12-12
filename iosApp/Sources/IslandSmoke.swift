#if targetEnvironment(simulator)
import ActivityKit
import TomatoKit
import UIKit

// Only run on a disposable simulator explicitly launched by build.sh.
@available(iOS 17.0, *)
@MainActor
enum IslandSmoke {
    static var started = false

    static func run() {
        guard !started, ProcessInfo.processInfo.arguments.contains("--test-island") else { return }
        started = true
        Task { @MainActor in
            do {
                try await RootKt.controlTimer(command: "start")
                let token = try await waitFor("FOCUS", running: true)
                try await Task.sleep(nanoseconds: 1_200_000_000)
                for (command, mode, running) in [
                    ("pause", "FOCUS", false), ("resume", "FOCUS", true),
                    ("skip", "SHORT_BREAK", true), ("reset", "", false)
                ] {
                    _ = try await TimerControl(command, token).perform()
                    _ = try await waitFor(mode, running: running)
                }
                record("PASS")
            } catch { record("FAIL: \(error)") }
        }
    }

    static func record(_ result: String) {
        let path = NSHomeDirectory() + "/Documents/island-test.txt"
        try? result.write(toFile: path, atomically: true, encoding: .utf8)
    }

    static func waitFor(_ mode: String, running: Bool) async throws -> String {
        for _ in 0..<60 {
            let list = Activity<TomatoSession>.activities
            if mode.isEmpty && list.isEmpty { return "" }
            if let activity = list.first, list.count == 1,
               activity.content.state.mode == mode, activity.content.state.running == running {
                let state = activity.content.state
                let receivedDeadline = activity.content.staleDate
                let validStaleDate = receivedDeadline.map { $0 <= state.deadline } ?? false
                let consistentState = running
                    ? validStaleDate && abs(state.deadline.timeIntervalSinceNow - state.remaining) < 2
                    : receivedDeadline == nil
                guard state.remaining > 0, state.remaining <= state.duration,
                      consistentState else {
                    throw NSError(domain: "IslandSmoke", code: 2,
                        userInfo: [NSLocalizedDescriptionKey: "Invalid countdown snapshot for \(mode)"])
                }
                return activity.attributes.token
            }
            try await Task.sleep(nanoseconds: 150_000_000)
        }
        throw NSError(domain: "IslandSmoke", code: 1,
            userInfo: [NSLocalizedDescriptionKey: "Missing state \(mode), running \(running)"])
    }
}
#endif
