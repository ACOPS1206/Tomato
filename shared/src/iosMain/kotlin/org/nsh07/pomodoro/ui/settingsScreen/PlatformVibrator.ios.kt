package org.nsh07.pomodoro.ui.settingsScreen

import androidx.compose.runtime.Composable
import org.nsh07.pomodoro.host

private object Haptics : PlatformVibrator {
    override val hasVibrator get() = host.supportsHaptics()
    override val hasAmplitudeControl get() = host.supportsHaptics()
    override fun playWaveform(onDuration: Long, offDuration: Long, amplitude: Int) =
        host.previewHaptics(onDuration, offDuration, amplitude)
    override fun cancel() = host.stopPreviewHaptics()
}

@Composable
actual fun rememberPlatformVibrator(): PlatformVibrator = Haptics
