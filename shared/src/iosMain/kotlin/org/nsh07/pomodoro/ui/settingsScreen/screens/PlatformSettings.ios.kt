package org.nsh07.pomodoro.ui.settingsScreen.screens

import androidx.compose.runtime.Composable
import androidx.compose.material3.*
import org.nsh07.pomodoro.host

@Composable
actual fun PlatformSettings() {
    TextButton(onClick = { host.openSettings() }) { Text("iOS Settings ↗") }
}
