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

The iOS settings card uses shared Material 3 components and English/Korean resources. Unsupported DND, secure AOD and Android alarm-volume controls are hidden on iOS only. Core Haptics waveform previews and foreground alarms use the configured duration, gap and strength on supported hardware. Background alarms still depend on iOS local notifications; Live Activities and widgets are not yet implemented.
