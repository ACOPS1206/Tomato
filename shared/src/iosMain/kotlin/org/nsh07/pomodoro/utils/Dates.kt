package org.nsh07.pomodoro.utils.dates

import kotlinx.datetime.*
import platform.Foundation.*

private fun LocalDate.render(format: String): String {
    val formatter = NSDateFormatter()
    formatter.timeZone = NSTimeZone.timeZoneForSecondsFromGMT(0)
    formatter.dateFormat = format
    return formatter.stringFromDate(NSDate.dateWithTimeIntervalSince1970(toEpochDays() * 86400.0))
}

actual fun LocalDate.label(style: DateLabel) =
    render(if (style == DateLabel.SHORT) "d MMM" else "yyyy MMMM d")

actual fun weekdayLabel(day: DayOfWeek, narrow: Boolean) =
    LocalDate(2024, 1, 1 + day.ordinal).render(if (narrow) "EEEEE" else "EEE")
