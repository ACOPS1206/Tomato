package org.nsh07.pomodoro.service

import kotlinx.coroutines.*
import kotlinx.coroutines.flow.update
import org.nsh07.pomodoro.data.StateRepository
import org.nsh07.pomodoro.host
import org.nsh07.pomodoro.ui.timerScreen.viewModel.TimerAction
import platform.Foundation.NSUserDefaults
import kotlin.time.Clock

internal fun nowMillis() = Clock.System.now().toEpochMilliseconds()

internal object SessionStore : TimerStateStore {
    private const val key = "tomato.session.v1"
    override fun save(state: PersistedTimerState) = with(state) {
        val encoded = listOf(cycles, startTime, pauseTime, pauseDuration, lastSavedDuration,
            timerRunning, infiniteFocus).joinToString("|")
        NSUserDefaults.standardUserDefaults.setObject(encoded, forKey = key)
    }

    override fun load(): PersistedTimerState? = runCatching {
        val fields = NSUserDefaults.standardUserDefaults.stringForKey(key)?.split('|') ?: return null
        PersistedTimerState(fields[0].toInt(), fields[1].toLong(), fields[2].toLong(),
            fields[3].toLong(), fields[4].toLong(), fields[5].toBooleanStrict(), fields[6].toBooleanStrict())
    }.getOrNull()
}

class IosTimer(private val manager: TimerManager, private val state: StateRepository) : TimerHelper {
    private val scope = MainScope()
    private var timeout: Job? = null
    init {
        scope.launch {
            manager.awaitRestore()
            manager.startLoopIfRunning(scope, { _, _, _ -> }, { expire() }, {}, {})
        }
    }

    override fun onAction(action: TimerAction) {
        scope.launch {
            manager.awaitRestore()
            when (action) {
                TimerAction.ResetTimer -> { silence(); manager.resetTimer {} }
                is TimerAction.SkipTimer -> manager.skipTimer({ silence() }, {}, {})
                TimerAction.UndoReset -> manager.undoReset()
                TimerAction.ToggleTimer -> toggle()
                TimerAction.StopAlarm -> {
                    silence()
                    if (state.currentTopic.value.autostartNextSession && !state.timerState.value.timerRunning) toggle()
                }
                else -> Unit
            }
        }
    }

    private fun toggle() {
        manager.toggleTimer(scope, {}, { host.requestNotifications() }, { _, _, _ -> },
            { expire() }, {}, {}, {})
    }

    private fun expire() {
        val prefs = state.settingsState.value
        host.ring(if (prefs.alarmEnabled) prefs.alarmSoundUri ?: "default" else null, prefs.vibrateEnabled,
            prefs.vibrationOnDuration, prefs.vibrationOffDuration, prefs.vibrationAmplitude)
        state.timerState.update { it.copy(alarmRinging = true) }
        timeout?.cancel()
        timeout = scope.launch { delay(60000); silence() }
    }

    private fun silence() {
        timeout?.cancel()
        host.silence()
        state.timerState.update { it.copy(alarmRinging = false) }
    }
}
