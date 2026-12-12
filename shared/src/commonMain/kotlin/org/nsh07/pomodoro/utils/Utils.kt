/*
 * Copyright (c) 2025-2026 Nishant Mishra
 *
 * This file is part of Tomato - a minimalist pomodoro timer for Android.
 *
 * Tomato is free software: you can redistribute it and/or modify it under the terms of the GNU
 * General Public License as published by the Free Software Foundation, either version 3 of the
 * License, or (at your option) any later version.
 *
 * Tomato is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even
 * the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU General
 * Public License for more details.
 *
 * You should have received a copy of the GNU General Public License along with Tomato.
 * If not, see <https://www.gnu.org/licenses/>.
 */

package org.nsh07.pomodoro.utils

fun millisecondsToStr(t: Long): String =
    (t / 60000).toString().padStart(2, '0') + ":" + (t / 1000 % 60).toString().padStart(2, '0')

fun millisecondsToHours(t: Long, format: String = "%dh") = formatLabel(format, t / 3600000)
fun millisecondsToMinutes(t: Long, format: String = "%dm") = formatLabel(format, t / 60000)
fun millisecondsToHoursMinutes(t: Long, format: String = $$"%1$dh %2$dm") =
    formatLabel(format, t / 3600000, t / 60000 % 60)

private val field = Regex("""%(?:(\d+)\$)?[ds%]""")
fun formatLabel(pattern: String, vararg values: Any): String {
    var next = 0
    return field.replace(pattern) {
        if (it.value == "%%") "%" else {
            val index = it.groupValues[1].toIntOrNull()?.minus(1) ?: next++
            values.getOrNull(index)?.toString() ?: it.value
        }
    }
}

fun <T> MutableList<T>.onBack() {
    if (size > 1) removeLastOrNull()
}

fun <T> MutableList<T>.onTopLevelNavigate(screen: T) {
    if (size < 2) add(screen)
    else set(1, screen)
}

/**
 * Checks the system SDK version on Android
 *
 * @param version SDK version code
 * @return false if device is not running Android or SDK version is lower than [version], else true
 */
expect fun androidSdkVersionAtLeast(version: Int): Boolean

expect fun androidDeviceManufacturerIs(manufacturer: String): Boolean

/**
 * Returns the default alarm tone for the device
 *
 * @return string representation of the path (or URI) of the alarm tone, or null if none
 */
expect fun getDefaultAlarmTone(): String?

/**
 * Cross-platform function for using the system-provided logger
 *
 * @param tag tag for the log message. This is often used on Android to mark logs.
 * @param message message to be logged
 */
expect fun logError(tag: String, message: String): Int

enum class OS {
    ANDROID, LINUX, WINDOWS, MACOS, IOS
}

expect val currentOS: OS