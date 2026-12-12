import UIKit
import AVFoundation
import AudioToolbox
import CoreHaptics
import UserNotifications
import TomatoKit

final class IOSHost: NSObject, NativeHost {
    private static let notificationID = "tomato.timer.expiry"
    private static let library = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask)[0]
    private static let pendingRestore = library.appendingPathComponent("tomato-pending-restore.sqlite")
    private static let db = library.appendingPathComponent("app_database")
    private static let sounds = library.appendingPathComponent("AlarmSounds", isDirectory: true)
    private var player: AVAudioPlayer?
    private var alarmTimer: Timer?
    private var scheduleToken = UUID()
    private let alarmHaptics = TomatoHaptics()
    private let preview = TomatoHaptics()

    private func onMain(_ action: @escaping () -> Void) {
        if Thread.isMainThread { action() } else { DispatchQueue.main.async(execute: action) }
    }
    func requestNotifications() {
        #if targetEnvironment(simulator)
        if ProcessInfo.processInfo.arguments.contains("--test-island") { return }
        #endif
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
    }
    func schedule(seconds: Double, sound: Bool) {
        #if targetEnvironment(simulator)
        if ProcessInfo.processInfo.arguments.contains("--test-island") { return }
        #endif
        onMain {
            let center = UNUserNotificationCenter.current()
            let token = UUID()
            self.scheduleToken = token
            center.removePendingNotificationRequests(withIdentifiers: [Self.notificationID])
            guard seconds.isFinite, seconds > 0 else { return }
            let deadline = Date().addingTimeInterval(seconds)
            center.getNotificationSettings { settings in
                let submit = {
                    self.onMain {
                        guard self.scheduleToken == token else { return }
                        let content = UNMutableNotificationContent()
                        content.title = "Tomato"
                        content.body = NSLocalizedString("timer_finished", value: "Your timer has finished.", comment: "")
                        if sound { content.sound = .default }
                        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(1, deadline.timeIntervalSinceNow), repeats: false)
                        center.add(UNNotificationRequest(identifier: Self.notificationID, content: content, trigger: trigger)) { error in
                            if let error = error { NSLog("Tomato notification: %@", error.localizedDescription) }
                        }
                    }
                }
                switch settings.authorizationStatus {
                case .notDetermined:
                    center.requestAuthorization(options: [.alert, .sound, .badge]) { granted, _ in if granted { submit() } }
                case .authorized, .provisional, .ephemeral: submit()
                default: break
                }
            }
        }
    }
    func supportsHaptics() -> Bool { CHHapticEngine.capabilitiesForHardware().supportsHaptics }
    func previewHaptics(onDuration: Int64, offDuration: Int64, amplitude: Int32) {
        onMain { self.preview.play(on: onDuration, off: offDuration, amplitude: amplitude) }
    }
    func stopPreviewHaptics() { onMain { self.preview.stop() } }
    func ring(sound: String?, vibrate: Bool, onDuration: Int64, offDuration: Int64, amplitude: Int32) {
        onMain {
            self.stopSound()
            self.preview.stop()
            if vibrate { self.alarmHaptics.play(on: onDuration, off: offDuration, amplitude: amplitude) }
            var useSystem = sound != nil
            if let sound = sound, sound != "default" {
                let url = Self.sounds.appendingPathComponent(URL(fileURLWithPath: sound).lastPathComponent)
                do {
                    try AVAudioSession.sharedInstance().setCategory(.playback)
                    try AVAudioSession.sharedInstance().setActive(true)
                    let player = try AVAudioPlayer(contentsOf: url)
                    player.numberOfLoops = -1
                    self.player = player
                    useSystem = !player.play()
                } catch { NSLog("Tomato sound: %@", error.localizedDescription) }
            }
            let tick = {
                if useSystem { AudioServicesPlaySystemSound(1005) }
            }
            tick()
            if useSystem {
                self.alarmTimer = Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { _ in tick() }
            }
        }
    }
    private func stopSound() {
        alarmHaptics.stop()
        alarmTimer?.invalidate()
        alarmTimer = nil
        if player != nil {
            player?.stop()
            player = nil
            try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        }
    }
    func silence() { onMain { self.stopSound() } }
    func openSettings() {
        onMain { if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) } }
    }
    func keepAwake(enabled: Bool) {
        onMain { UIApplication.shared.isIdleTimerDisabled = enabled }
    }
    func backup(path: String, directory: String) -> Bool {
        let folder = URL(fileURLWithPath: directory, isDirectory: true)
        let scoped = folder.startAccessingSecurityScopedResource()
        defer { if scoped { folder.stopAccessingSecurityScopedResource() } }
        let name = "Tomato-\(Int(Date().timeIntervalSince1970))-\(UUID().uuidString.prefix(6)).sqlite"
        do {
            try FileManager.default.copyItem(at: URL(fileURLWithPath: path), to: folder.appendingPathComponent(name))
            return true
        } catch { NSLog("Tomato backup: %@", error.localizedDescription); return false }
    }
    func stageRestore(path: String) -> Bool {
        let source = URL(fileURLWithPath: path)
        let scoped = source.startAccessingSecurityScopedResource()
        defer { if scoped { source.stopAccessingSecurityScopedResource() } }
        do {
            let data = try Data(contentsOf: source, options: .mappedIfSafe)
            guard data.starts(with: Data("SQLite format 3\u{0}".utf8)) else { return false }
            try data.write(to: Self.pendingRestore, options: .atomic)
            return true
        } catch { NSLog("Tomato restore: %@", error.localizedDescription); return false }
    }
    static func applyPendingRestore() {
        let fm = FileManager.default
        guard fm.fileExists(atPath: pendingRestore.path) else { return }
        let previous = library.appendingPathComponent("Tomato-PreRestore-\(UUID().uuidString)", isDirectory: true)
        let originals = [db, URL(fileURLWithPath: db.path + "-wal"), URL(fileURLWithPath: db.path + "-shm")]
        var moved: [(URL, URL)] = []
        do {
            try fm.createDirectory(at: previous, withIntermediateDirectories: true)
            for original in originals where fm.fileExists(atPath: original.path) {
                let saved = previous.appendingPathComponent(original.lastPathComponent)
                try fm.moveItem(at: original, to: saved)
                moved.append((saved, original))
            }
            try fm.moveItem(at: pendingRestore, to: db)
            UserDefaults.standard.removeObject(forKey: "tomato.session.v1")
        } catch {
            for (saved, original) in moved.reversed() { try? fm.moveItem(at: saved, to: original) }
            NSLog("Tomato restore: %@", error.localizedDescription)
        }
    }
    func showRestartMessage() {
        onMain {
            guard let scene = UIApplication.shared.connectedScenes.compactMap({ $0 as? UIWindowScene }).first(where: { $0.activationState == .foregroundActive }),
                  var root = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController else { return }
            while let presented = root.presentedViewController { root = presented }
            let alert = UIAlertController(title: NSLocalizedString("restart_title", value: "Restart Tomato", comment: ""), message: NSLocalizedString("restart_body", value: "Close and reopen Tomato to apply your backup.", comment: ""), preferredStyle: .alert)
            alert.addAction(UIAlertAction(title: NSLocalizedString("confirm", value: "OK", comment: ""), style: .default))
            root.present(alert, animated: true)
        }
    }
    func importSound(path: String) -> String? {
        let source = URL(fileURLWithPath: path)
        let scoped = source.startAccessingSecurityScopedResource()
        defer { if scoped { source.stopAccessingSecurityScopedResource() } }
        do {
            _ = try AVAudioPlayer(contentsOf: source)
            try FileManager.default.createDirectory(at: Self.sounds, withIntermediateDirectories: true)
            let destination = Self.sounds.appendingPathComponent(UUID().uuidString + "-" + source.lastPathComponent)
            try FileManager.default.copyItem(at: source, to: destination)
            return destination.lastPathComponent
        } catch { NSLog("Tomato sound import: %@", error.localizedDescription); return nil }
    }
}
