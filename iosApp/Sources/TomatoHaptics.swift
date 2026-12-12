import CoreHaptics
import Foundation

// Each instance owns its player so preview cancellation cannot silence a running alarm.
// All calls originate on the main queue.
final class TomatoHaptics {
    private var engine: CHHapticEngine?
    private var player: CHHapticAdvancedPatternPlayer?
    private var stopTimer: Timer?

    func play(on: Int64, off: Int64, amplitude: Int32) {
        stop()
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        let duration = Double(max(10, min(5000, on))) / 1000
        let gap = Double(max(10, min(5000, off))) / 1000
        let intensity: Float = amplitude < 0 ? 0.5 : Float(max(2, min(255, amplitude))) / 255
        do {
            let engine = try CHHapticEngine()
            engine.playsHapticsOnly = true
            try engine.start()
            let event = CHHapticEvent(eventType: .hapticContinuous,
                parameters: [.init(parameterID: .hapticIntensity, value: intensity),
                             .init(parameterID: .hapticSharpness, value: 0.5)],
                relativeTime: 0, duration: duration)
            let pattern = try CHHapticPattern(events: [event], parameters: [])
            let player = try engine.makeAdvancedPlayer(with: pattern)
            self.engine = engine
            self.player = player
            // Replay using a timer, preserving the requested silent gap.
            try player.start(atTime: CHHapticTimeImmediate)
            let timer = Timer(timeInterval: duration + gap, repeats: true) { [weak self] _ in
                guard let self = self else { return }
                do { try self.player?.start(atTime: CHHapticTimeImmediate) }
                catch { self.stop() }
            }
            RunLoop.main.add(timer, forMode: .common)
            self.stopTimer = timer
        } catch {
            stop()
            NSLog("Tomato haptics: %@", error.localizedDescription)
        }
    }

    func stop() {
        stopTimer?.invalidate()
        stopTimer = nil
        try? player?.stop(atTime: CHHapticTimeImmediate)
        player = nil
        engine?.stop(completionHandler: nil)
        engine = nil
    }
}
