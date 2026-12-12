package org.nsh07.pomodoro.service

import kotlinx.coroutines.*
import kotlinx.coroutines.flow.update
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import org.nsh07.pomodoro.ui.timerScreen.viewModel.TimerMode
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
    private val actions = Mutex()
    private var lastActivityUpdate = 0L

    init {
        scope.launch {
            manager.awaitRestore()
            manager.startLoopIfRunning(scope, ::refreshPetalRing, { expire() }, { publish() }, {})
            publish()
        }
    }

    private fun publish() {
        val s = state.timerState.value
        val finite = !(s.timerMode == TimerMode.FOCUS && s.infiniteFocus)
        val remaining = if (s.timerRunning) manager.remainingInInterval() else state.time.value
        lastActivityUpdate = nowMillis()
        host.publishTimer(s.timerMode.name, s.timerRunning, s.totalTime / 1000.0,
            remaining.coerceAtLeast(0L) / 1000.0, s.currentFocusCount,
            s.totalFocusCount, finite && s.sessionActive && !s.alarmRinging)
    }

    private suspend fun refreshPetalRing(time: Long, notification: Boolean, widget: Boolean) {
        if (time > 0L && nowMillis() - lastActivityUpdate >= 30_000L) publish()
    }

    fun refresh() {
        scope.launch {
            manager.awaitRestore()
            actions.withLock {
                manager.expireIntervalIfDue({ expire() }, {}, {})
                publish()
            }
        }
    }

    suspend fun control(command: String) = withContext(Dispatchers.Main) {
        manager.awaitRestore()
        actions.withLock {
            val expired = manager.expireIntervalIfDue({ expire() }, {}, {})
            val s = state.timerState.value
            if (command == "start" && !expired && !s.sessionActive && !s.alarmRinging) {
                toggle()
            } else if (!expired && s.sessionActive && !s.alarmRinging) {
                when (command) {
                    "pause" -> if (s.timerRunning) toggle()
                    "resume" -> if (!s.timerRunning) toggle()
                    "reset" -> handle(TimerAction.ResetTimer)
                    "skip" -> handle(TimerAction.SkipTimer(true))
                    else -> Unit
                }
            }
            publish()
        }
    }

    override fun onAction(action: TimerAction) {
        scope.launch {
            manager.awaitRestore()
            actions.withLock {
                handle(action)
                publish()
            }
        }
    }

    private suspend fun handle(action: TimerAction) {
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

    private fun toggle() {
        manager.toggleTimer(scope, {}, { host.requestNotifications() }, ::refreshPetalRing,
            { expire() }, { publish() }, {}, {})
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
