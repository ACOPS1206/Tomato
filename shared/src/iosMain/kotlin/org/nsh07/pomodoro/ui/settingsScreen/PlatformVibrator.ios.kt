package org.nsh07.pomodoro.ui.settingsScreen

import androidx.compose.runtime.*
import org.nsh07.pomodoro.host

private object Haptics : PlatformVibrator {
    override val hasVibrator = true
    override val hasAmplitudeControl = false
    override fun playWaveform(onDuration: Long, offDuration: Long, amplitude: Int) = host.ring(null, true)
    override fun cancel() = host.silence()
}
@Composable
actual fun rememberPlatformVibrator(): PlatformVibrator = Haptics
