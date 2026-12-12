# Tomato for iOS (experimental)

Uses the original shared Compose UI and Kotlin timer/Room database via TomatoKit.
On an Apple Silicon Mac with Xcode, JDK 25 and XcodeGen installed:

```sh
bash iosApp/build.sh ipa
bash iosApp/build.sh test
```

The first command creates iosApp/build/Tomato-iOS-unsigned.ipa for arm64 iPhones/iPads, targeting iOS 16+. Sign using your own Apple development identity or compatible sideloading tool before installing. The second launches a simulator and captures a screenshot.

Background expiry uses local notifications; custom sounds are foreground-only. Android widgets, DND controls and paid billing are not provided. Backup/restore requires device testing; restore applies at cold launch and retains the previous database in Library.

Licensed under GPL-3.0-or-later like the original project.

The default IPA build uses Debug configuration to reduce Kotlin/Native optimizer memory on standard 7 GB macOS CI runners. On a Mac with sufficient RAM, use TOMATO_CONFIGURATION=Release bash iosApp/build.sh ipa for an optimized build.

The iOS settings card uses shared Material 3 components and English/Korean resources. Unsupported DND, secure AOD and Android alarm-volume controls are hidden on iOS only. Core Haptics waveform previews and foreground alarms use the configured duration, gap and strength on supported hardware. Background alarms still depend on iOS local notifications.

## Dynamic Island & Lock Screen

Start a finite Pomodoro with Tomato in the foreground. Allow Live Activities for Tomato in Settings.
The app still supports iOS 16.0. The bundled TomatoIsland WidgetKit extension requires iOS 16.2 or later.
Keep and sign the embedded extension when installing the IPA. Its identifier must remain a child of the app identifier.
On iOS 17+, Reset, Pause/Resume and Skip use LiveActivityIntent in the app process. Earlier releases open Tomato on tap.
Reset resets the entire session, as it does in the app. Infinite focus does not start a countdown activity.

The extension uses Google Sans Flex from the app resources. Custom focus colours come from the Compose theme.
The countdown uses the system timer. During foreground use, snapshots refresh on commands and about every 30 seconds.
After 42 seconds without a new snapshot, the stale presentation uses system time-based progress.
WidgetKit controls when to render changes. Continuous waves and press animations in the [interactive HTML](Design/Tomato-Island-Live-v5.html)
are a design reference. The native widget draws the wave at each update. When the app is suspended, iOS can show
zero until Tomato runs again and ends the activity. Local notification delivery is independent of the widget.

### Verification

On a disposable simulator, the test script checks that the app remains running, then launches it with
`--test-island` to exercise the shared timer and inspect ActivityKit state after start, pause, resume, skip and reset.
This invokes the intents directly. For real-device testing, long-press the island, tap each control, check the
Lock Screen after 45 seconds, then confirm expiry, sound and dismissal after reopening the app.
