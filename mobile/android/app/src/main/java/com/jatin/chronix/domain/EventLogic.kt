package com.jatin.chronix.domain

import com.jatin.chronix.data.Event
import java.time.DayOfWeek
import java.time.Instant
import java.time.LocalDate
import java.time.LocalTime
import java.time.OffsetDateTime
import java.time.YearMonth
import java.time.ZoneId
import java.time.ZoneOffset
import java.time.temporal.ChronoUnit
import java.time.temporal.TemporalAdjusters

enum class EventStatus { LIVE, UPCOMING, PAST }

fun parseApiDate(value: String): Instant =
    runCatching { OffsetDateTime.parse(value).toInstant() }.getOrDefault(Instant.EPOCH)

/** ISO 8601 without fractions of a second, which is what the API's date decoder accepts. */
fun toApiDate(value: Instant): String = value.truncatedTo(ChronoUnit.SECONDS).toString()

val Event.start: Instant get() = parseApiDate(startDateTime)
val Event.end: Instant get() = parseApiDate(endDateTime)

fun Event.status(now: Instant): EventStatus = when {
    now > end -> EventStatus.PAST
    now >= start -> EventStatus.LIVE
    else -> EventStatus.UPCOMING
}

/** True if any part of the event falls on that day in that zone. */
fun Event.occursOn(day: LocalDate, zone: ZoneId): Boolean {
    val dayStart = day.atStartOfDay(zone).toInstant()
    val next = day.plusDays(1).atStartOfDay(zone).toInstant()
    return start < next && end > dayStart
}

/** The six weeks shown for a month. */
fun monthGrid(month: YearMonth, firstDay: DayOfWeek): List<LocalDate> {
    val start = month.atDay(1).with(TemporalAdjusters.previousOrSame(firstDay))
    return List(42) { start.plusDays(it.toLong()) }
}

fun isThisWeek(event: Event, now: Instant, zone: ZoneId, firstDay: DayOfWeek): Boolean {
    fun weekOf(instant: Instant) = instant.atZone(zone).toLocalDate().with(TemporalAdjusters.previousOrSame(firstDay))
    return weekOf(event.start) == weekOf(now)
}

/** The date picker works in UTC midnights; these keep the chosen calendar day intact. */
fun Instant.toPickerMillis(zone: ZoneId): Long =
    atZone(zone).toLocalDate().atStartOfDay(ZoneOffset.UTC).toInstant().toEpochMilli()

fun Instant.withPickedDate(pickerMillis: Long, zone: ZoneId): Instant {
    val date = Instant.ofEpochMilli(pickerMillis).atZone(ZoneOffset.UTC).toLocalDate()
    return date.atTime(atZone(zone).toLocalTime()).atZone(zone).toInstant()
}

fun Instant.withPickedTime(hour: Int, minute: Int, zone: ZoneId): Instant =
    atZone(zone).toLocalDate().atTime(LocalTime.of(hour, minute)).atZone(zone).toInstant()

/** A new event starts at the next full quarter hour. */
fun nextQuarterHour(now: Instant): Instant {
    val quarter = 15 * 60L
    return Instant.ofEpochSecond((now.epochSecond / quarter + 1) * quarter)
}

fun looksLikeEmail(value: String): Boolean = Regex("""[^@\s]+@[^@\s]+\.[^@\s]+""").matches(value.trim())

fun initials(name: String): String =
    name.split(' ').filter { it.isNotBlank() }.take(2)
        .joinToString("") { it.substring(0, it.offsetByCodePoints(0, 1)) }
        .uppercase().ifEmpty { "?" }
