package org.nsh07.pomodoro.utils.dates

import kotlinx.datetime.DayOfWeek
import kotlinx.datetime.LocalDate
import kotlinx.datetime.toJavaLocalDate
import java.time.format.DateTimeFormatter
import java.time.format.FormatStyle
import java.time.format.TextStyle
import java.util.Locale

actual fun LocalDate.label(style: DateLabel): String = toJavaLocalDate().format(
    if (style == DateLabel.SHORT) DateTimeFormatter.ofPattern("d MMM")
    else DateTimeFormatter.ofLocalizedDate(FormatStyle.LONG)
)

actual fun weekdayLabel(day: DayOfWeek, narrow: Boolean): String =
    java.time.DayOfWeek.of(day.ordinal + 1).getDisplayName(
        if (narrow) TextStyle.NARROW else TextStyle.SHORT, Locale.getDefault()
    )
