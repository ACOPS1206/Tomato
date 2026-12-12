package org.nsh07.pomodoro

import androidx.compose.foundation.isSystemInDarkTheme
import androidx.compose.runtime.*
import androidx.compose.ui.window.ComposeUIViewController
import org.koin.core.context.startKoin
import org.koin.compose.viewmodel.koinViewModel
import org.nsh07.pomodoro.di.*
import org.nsh07.pomodoro.ui.AppScreen
import org.nsh07.pomodoro.ui.settingsScreen.viewModel.SettingsViewModel
import org.nsh07.pomodoro.ui.theme.TomatoTheme
import platform.UIKit.UIViewController

interface NativeHost {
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

fun mainController(platform: NativeHost): UIViewController {
    host = platform
    startKoin { modules(dbModule, viewModels, servicesModule, flavorModule, flavorUiModule) }
    return ComposeUIViewController {
        val model = koinViewModel<SettingsViewModel>()
        val settings by model.settingsState.collectAsState()
        val dark = when (settings.theme) {
            "dark" -> true
            "light" -> false
            else -> isSystemInDarkTheme()
        }
        TomatoTheme(darkTheme = dark, seedColor = settings.colorScheme, blackTheme = settings.blackTheme) {
            AppScreen(isAODEnabled = settings.aodEnabled, settingsViewModel = model)
        }
    }
}
