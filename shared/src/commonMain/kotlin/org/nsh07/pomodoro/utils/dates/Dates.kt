package org.nsh07.pomodoro.utils.dates

import kotlinx.datetime.*
import kotlin.time.Clock

fun localToday() = Clock.System.todayIn(TimeZone.currentSystemDefault())
fun localSeconds() = Clock.System.now().toLocalDateTime(TimeZone.currentSystemDefault()).time.toSecondOfDay()
fun LocalDate.plusDays(count: Long) = plus(count, DateTimeUnit.DAY)
fun LocalDate.minusDays(count: Long) = minus(count, DateTimeUnit.DAY)

enum class DateLabel { SHORT, LONG }
expect fun LocalDate.label(style: DateLabel): String
expect fun weekdayLabel(day: DayOfWeek, narrow: Boolean): String
