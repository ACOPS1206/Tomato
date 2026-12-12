package org.nsh07.pomodoro

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.runtime.*
import androidx.compose.material3.MaterialTheme
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.toArgb
import org.nsh07.pomodoro.service.IosTimer
import org.koin.core.Koin
import androidx.compose.ui.window.ComposeUIViewController
import org.koin.core.context.startKoin
import org.koin.compose.viewmodel.koinViewModel
import org.nsh07.pomodoro.di.*
import org.nsh07.pomodoro.ui.AppScreen
import org.nsh07.pomodoro.ui.settingsScreen.viewModel.SettingsViewModel
import org.nsh07.pomodoro.ui.theme.TomatoTheme
import platform.UIKit.UIViewController

interface NativeHost {
    fun publishTimer(mode: String, running: Boolean, duration: Double, remaining: Double,
                     current: Int, count: Int, active: Boolean)
    fun publishPalette(primary: Int, secondary: Int, foreground: Int, onSecondary: Int)
    fun requestNotifications()
    fun schedule(seconds: Double, sound: Boolean)
    fun ring(sound: String?, vibrate: Boolean, onDuration: Long, offDuration: Long, amplitude: Int)
    fun supportsHaptics(): Boolean
    fun previewHaptics(onDuration: Long, offDuration: Long, amplitude: Int)
    fun stopPreviewHaptics()
    fun silence()
    fun openSettings()
    fun keepAwake(enabled: Boolean)
    fun backup(path: String, directory: String): Boolean
    fun stageRestore(path: String): Boolean
    fun showRestartMessage()
    fun importSound(path: String): String?
}

internal lateinit var host: NativeHost

private lateinit var container: Koin

fun bootstrap(platform: NativeHost) {
    if (::container.isInitialized) return
    host = platform
    container = startKoin { modules(dbModule, viewModels, servicesModule, flavorModule, flavorUiModule) }.koin
    container.get<IosTimer>()
}

suspend fun controlTimer(command: String) {
    container.get<IosTimer>().control(command)
}

fun refreshActivity() = container.get<IosTimer>().refresh()

fun mainController(platform: NativeHost): UIViewController {
    bootstrap(platform)
    return ComposeUIViewController {
        val model = koinViewModel<SettingsViewModel>()
        val settings by model.settingsState.collectAsState()
        val dark = when (settings.theme) {
            "dark" -> true
            "light" -> false
            else -> isSystemInDarkTheme()
        }
        TomatoTheme(darkTheme = dark, seedColor = settings.colorScheme, blackTheme = settings.blackTheme) {
            val colors = MaterialTheme.colorScheme
            LaunchedEffect(colors.primary, colors.secondaryContainer, colors.onPrimary, settings.colorScheme) {
                if (settings.colorScheme == Color.White) host.publishPalette(0, 0, 0, 0)
                else host.publishPalette(colors.primary.toArgb(), colors.secondaryContainer.toArgb(), colors.onPrimary.toArgb(), colors.onSecondaryContainer.toArgb())
            }
            AppScreen(isAODEnabled = settings.aodEnabled, settingsViewModel = model)
        }
    }
}
