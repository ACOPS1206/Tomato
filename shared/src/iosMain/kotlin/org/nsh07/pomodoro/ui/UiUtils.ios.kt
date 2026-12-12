package org.nsh07.pomodoro.ui

import androidx.compose.runtime.*
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.WindowInfo
import androidx.compose.ui.text.AnnotatedString
import androidx.compose.ui.unit.Density
import io.github.vinceglb.filekit.*
import io.github.vinceglb.filekit.dialogs.*
import kotlinx.coroutines.*
import org.nsh07.pomodoro.host
import org.jetbrains.compose.resources.stringResource
import tomato.shared.generated.resources.Res
import tomato.shared.generated.resources.ios_default_alarm
import org.nsh07.pomodoro.ui.settingsScreen.viewModel.SettingsAction

@Composable
actual fun AodSystemBarsHandler(density: Density, windowInfo: WindowInfo, secureAod: Boolean) {
    DisposableEffect(Unit) {
        host.keepAwake(true)
        onDispose { host.keepAwake(false) }
    }
}

actual fun Modifier.androidSystemGestureExclusion(): Modifier = this
actual fun Modifier.hideCursor(): Modifier = this
actual fun htmlToAnnotatedString(html: String) = AnnotatedString(html.replace(Regex("<[^>]+>"), ""))

@Composable
actual fun rememberRequestDndPermissionCallback(): (Boolean) -> Unit = {}

@Composable
actual fun rememberRequestNotificationPermissionCallback(): () -> Unit = { host.requestNotifications() }

@Composable
actual fun rememberRingtonePickerLauncherCallback(
    alarmSoundFilePath: String?, onResult: (SettingsAction) -> Unit
): suspend () -> Unit = {
    withContext(Dispatchers.Main) {
        val picked = FileKit.openFilePicker(type = FileKitType.File("mp3", "m4a", "wav"))
        picked?.let { host.importSound(it.path) }?.let { onResult(SettingsAction.SaveAlarmSound(it)) }
        Unit
    }
}

@Composable
actual fun rememberRingtoneNameProviderCallback(): suspend (String?) -> String {
    val defaultName = stringResource(Res.string.ios_default_alarm)
    return { uri ->
        if (uri == null || uri == "default") defaultName
        else uri.substringAfterLast('/').replace(Regex("^[0-9a-fA-F-]{36}-"), "")
    }
}
