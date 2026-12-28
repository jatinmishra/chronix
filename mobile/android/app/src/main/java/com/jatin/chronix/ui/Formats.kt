package com.jatin.chronix.ui

import android.icu.text.RelativeDateTimeFormatter
import android.icu.util.ULocale
import android.text.format.DateFormat
import androidx.compose.runtime.Composable
import androidx.compose.runtime.compositionLocalOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.produceState
import com.jatin.chronix.data.Event
import com.jatin.chronix.data.Settings
import com.jatin.chronix.domain.end
import com.jatin.chronix.domain.start
import kotlinx.coroutines.delay
import java.time.Duration
import java.time.Instant
import java.time.ZoneId
import java.time.format.DateTimeFormatter
import java.util.Locale
import kotlin.math.abs
import kotlin.math.roundToLong

/** Dates in the chosen language and time zone. */
class Formats(val locale: Locale, val zone: ZoneId, val is24Hour: Boolean) {
    private fun format(skeleton: String, value: Instant): String =
        DateTimeFormatter.ofPattern(DateFormat.getBestDateTimePattern(locale, skeleton), locale)
            .format(value.atZone(zone))

    fun time(value: Instant) = format(if (is24Hour) "Hm" else "hm", value)
    fun monthYear(value: Instant) = format("MMMMyyyy", value)
    fun monthShort(value: Instant) = format("MMM", value)
    fun dayNumber(value: Instant) = format("d", value)
    fun dayLong(value: Instant) = format("EEEEdMMMM", value)
    fun dayShort(value: Instant) = format("EEEdMMM", value)
    fun dayFull(value: Instant) = format("EEEEdMMMMyyyy", value)
    fun dayMedium(value: Instant) = format("dMMMyyyy", value)
    fun dateTime(value: Instant) = "${dayMedium(value)}, ${time(value)}"

    fun timeRange(event: Event): String {
        val sameDay = event.start.atZone(zone).toLocalDate() == event.end.atZone(zone).toLocalDate()
        val end = if (sameDay) time(event.end) else "${format("dMMM", event.end)}, ${time(event.end)}"
        return "${time(event.start)} – $end"
    }

    /** "in 3 days", "in 2 hours". */
    fun relative(target: Instant, now: Instant): String {
        val formatter = RelativeDateTimeFormatter.getInstance(ULocale.forLocale(locale))
        val minutes = Duration.between(now, target).seconds / 60.0
        // The newer RelativeDateTimeUnit needs API 28.
        val (value, unit) = when {
            abs(minutes) < 60 -> minutes to RelativeDateTimeFormatter.RelativeUnit.MINUTES
            abs(minutes) < 24 * 60 -> minutes / 60 to RelativeDateTimeFormatter.RelativeUnit.HOURS
            else -> minutes / (24 * 60) to RelativeDateTimeFormatter.RelativeUnit.DAYS
        }
        val direction = if (value < 0) RelativeDateTimeFormatter.Direction.LAST else RelativeDateTimeFormatter.Direction.NEXT
        return formatter.format(abs(value).roundToLong().toDouble(), direction, unit)
    }
}

val LocalFormats = compositionLocalOf<Formats> { error("No formats") }
val LocalSettings = compositionLocalOf { Settings() }

/** The current time, refreshed often enough for countdowns and "live" labels. */
@Composable
fun rememberNow(): Instant {
    val now by produceState(Instant.now()) {
        while (true) {
            delay(15_000)
            value = Instant.now()
        }
    }
    return now
}
