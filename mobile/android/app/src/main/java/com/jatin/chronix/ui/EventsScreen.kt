@file:OptIn(ExperimentalMaterial3Api::class)

package com.jatin.chronix.ui

import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectHorizontalDragGestures
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowLeft
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowRight
import androidx.compose.material.icons.filled.Add
import androidx.compose.material.icons.filled.CalendarMonth
import androidx.compose.material.icons.filled.History
import androidx.compose.material.icons.filled.People
import androidx.compose.material.icons.filled.Place
import androidx.compose.material.icons.filled.Schedule
import androidx.compose.material.icons.filled.SearchOff
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FloatingActionButton
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.SegmentedButton
import androidx.compose.material3.SegmentedButtonDefaults
import androidx.compose.material3.SingleChoiceSegmentedButtonRow
import androidx.compose.material3.Text
import androidx.compose.material3.pulltorefresh.PullToRefreshBox
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import com.jatin.chronix.AppViewModel
import com.jatin.chronix.R
import com.jatin.chronix.Screen
import com.jatin.chronix.data.Event
import com.jatin.chronix.domain.EventDraft
import com.jatin.chronix.domain.EventStatus
import com.jatin.chronix.domain.end
import com.jatin.chronix.domain.isThisWeek
import com.jatin.chronix.domain.monthGrid
import com.jatin.chronix.domain.nextQuarterHour
import com.jatin.chronix.domain.occursOn
import com.jatin.chronix.domain.start
import com.jatin.chronix.domain.status
import java.time.Duration
import java.time.Instant
import java.time.LocalDate
import java.time.LocalTime
import java.time.YearMonth
import java.time.format.TextStyle

private enum class Scope(val title: Int) { UPCOMING(R.string.upcoming), PAST(R.string.past), CALENDAR(R.string.calendar) }

@Composable
fun EventsScreen(model: AppViewModel) {
    val settings = LocalSettings.current
    val formats = LocalFormats.current
    val now = rememberNow()
    val haptic = rememberHaptic()
    var query by rememberSaveable { mutableStateOf("") }
    var scope by rememberSaveable { mutableStateOf(if (settings.startOnCalendar) Scope.CALENDAR else Scope.UPCOMING) }
    var month by rememberSaveable { mutableStateOf(YearMonth.now(formats.zone).toString()) }
    var day by rememberSaveable { mutableStateOf(LocalDate.now(formats.zone).toString()) }

    // Picks up changes made elsewhere each time the tab is shown.
    LaunchedEffect(Unit) { model.refreshEvents() }

    val matching = model.events.filter { it.name.contains(query.trim(), ignoreCase = true) }
    val upcoming = model.events.filter { it.status(now) != EventStatus.PAST }
    val listed = if (scope == Scope.PAST) matching.filter { it.status(now) == EventStatus.PAST }.reversed()
    else matching.filter { it.status(now) != EventStatus.PAST }

    fun newEvent() {
        haptic()
        // From the calendar, a new event lands on the chosen day.
        val start = if (scope == Scope.CALENDAR && LocalDate.parse(day) != LocalDate.now(formats.zone)) {
            LocalDate.parse(day).atTime(LocalTime.of(9, 0)).atZone(formats.zone).toInstant()
        } else nextQuarterHour(Instant.now())
        model.open(Screen.EventEditor(null, EventDraft.new(start, settings.defaultDuration)))
    }

    fun open(event: Event) = model.open(Screen.EventDetail(event.id))

    Box(Modifier.fillMaxSize()) {
        PullToRefreshBox(model.loadingEvents, onRefresh = model::refreshEvents, Modifier.fillMaxSize()) {
            LazyColumn(
                Modifier.fillMaxSize(),
                contentPadding = PaddingValues(start = 16.dp, end = 16.dp, top = 12.dp, bottom = 96.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp),
            ) {
                item {
                    Column {
                        Text(stringResource(R.string.tab_events), style = MaterialTheme.typography.headlineLarge, fontWeight = FontWeight.Bold)
                        Text(formats.dayLong(now), color = MaterialTheme.colorScheme.onSurfaceVariant)
                    }
                }
                model.eventsError?.let { error -> item { Panel { ErrorNote(error) } } }
                item { SearchField(query, { query = it }, stringResource(R.string.search_events)) }
                if (query.isEmpty()) {
                    upcoming.firstOrNull()?.let { next -> item { NextEventCard(next, now) { open(next) } } }
                    item {
                        val firstDay = settings.firstDayOfWeek(formats.locale)
                        Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                            StatTile(upcoming.size, R.string.upcoming, Icons.Default.CalendarMonth, Modifier.weight(1f))
                            StatTile(
                                upcoming.count { isThisWeek(it, now, formats.zone, firstDay) },
                                R.string.this_week, Icons.Default.Schedule, Modifier.weight(1f),
                            )
                            StatTile(
                                upcoming.flatMap { it.guests }.distinctBy { it.id }.size,
                                R.string.invited, Icons.Default.People, Modifier.weight(1f),
                            )
                        }
                    }
                }
                item {
                    SingleChoiceSegmentedButtonRow(Modifier.fillMaxWidth()) {
                        Scope.entries.forEachIndexed { index, option ->
                            SegmentedButton(
                                selected = scope == option,
                                onClick = {
                                    haptic()
                                    scope = option
                                },
                                shape = SegmentedButtonDefaults.itemShape(index, Scope.entries.size),
                                icon = {},
                            ) { Text(stringResource(option.title), maxLines = 1) }
                        }
                    }
                }
                if (scope == Scope.CALENDAR) {
                    item {
                        CalendarMonth(
                            matching, YearMonth.parse(month), LocalDate.parse(day),
                            onMonth = { next ->
                                month = next.toString()
                                val today = LocalDate.now(formats.zone)
                                day = (if (YearMonth.from(today) == next) today else next.atDay(1)).toString()
                            },
                            onDay = {
                                haptic()
                                day = it.toString()
                            },
                        )
                    }
                    val chosen = LocalDate.parse(day)
                    val onDay = matching.filter { it.occursOn(chosen, formats.zone) }
                    item { SectionLabel(formats.dayLong(chosen.atTime(12, 0).atZone(formats.zone).toInstant())) }
                    if (onDay.isEmpty()) item {
                        Panel { Text(stringResource(R.string.nothing_planned), color = MaterialTheme.colorScheme.onSurfaceVariant) }
                    }
                    items(onDay, key = { "day-${it.id}" }) { EventRow(it, now) { open(it) } }
                } else if (listed.isEmpty()) {
                    item {
                        when {
                            query.isNotEmpty() -> EmptyState(Icons.Default.SearchOff, stringResource(R.string.no_results))
                            scope == Scope.PAST -> EmptyState(
                                Icons.Default.History, stringResource(R.string.no_past), stringResource(R.string.no_past_hint),
                            )
                            else -> EmptyState(
                                Icons.Default.CalendarMonth, stringResource(R.string.plan_first),
                                stringResource(R.string.plan_first_hint), stringResource(R.string.create_event), ::newEvent,
                            )
                        }
                    }
                } else {
                    listed.groupBy { formats.monthYear(it.start) }.forEach { (heading, events) ->
                        item(key = "month-$heading") { SectionLabel(heading) }
                        items(events, key = { it.id }) { EventRow(it, now) { open(it) } }
                    }
                }
            }
        }
        FloatingActionButton(
            ::newEvent, Modifier.align(Alignment.BottomEnd).padding(16.dp),
            containerColor = MaterialTheme.colorScheme.primary, contentColor = MaterialTheme.colorScheme.onPrimary,
        ) { Icon(Icons.Default.Add, stringResource(R.string.new_event)) }
    }
}

/** The event the host most likely came to check, with a countdown. */
@Composable
private fun NextEventCard(event: Event, now: Instant, onClick: () -> Unit) {
    val formats = LocalFormats.current
    val live = event.status(now) == EventStatus.LIVE
    // Rounded up to the next minute, so it never reads zero before the time comes.
    val left = Duration.between(now, if (live) event.end else event.start).coerceAtLeast(Duration.ZERO).plusSeconds(59)
    Panel(onClick = onClick, padding = 20.dp) {
        Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
            Text(
                stringResource(if (live) R.string.happening_now else R.string.up_next),
                style = MaterialTheme.typography.labelMedium, fontWeight = FontWeight.Bold,
                color = if (live) LiveGreen else MaterialTheme.colorScheme.primary,
            )
            Text(event.name, style = MaterialTheme.typography.headlineSmall, fontWeight = FontWeight.Bold, maxLines = 2, overflow = TextOverflow.Ellipsis)
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp), verticalAlignment = Alignment.Bottom) {
                CountPart(left.toDays(), stringResource(R.string.unit_d))
                CountPart(left.toHours() % 24, stringResource(R.string.unit_h))
                CountPart(left.toMinutes() % 60, stringResource(R.string.unit_m))
                Text(
                    stringResource(if (live) R.string.time_left else R.string.time_to_go),
                    Modifier.padding(bottom = 4.dp), color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
            }
            HorizontalDivider()
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(
                    "${formats.dayShort(event.start)} · ${formats.timeRange(event)}", Modifier.weight(1f),
                    style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant,
                )
                if (event.guests.isNotEmpty()) AvatarStack(event.guests.map { it.name })
            }
        }
    }
}

@Composable
private fun CountPart(value: Long, unit: String) {
    Row(verticalAlignment = Alignment.Bottom) {
        Text("$value", style = MaterialTheme.typography.headlineLarge, fontWeight = FontWeight.SemiBold)
        Text(unit, Modifier.padding(start = 1.dp, bottom = 4.dp), color = MaterialTheme.colorScheme.onSurfaceVariant)
    }
}

@Composable
private fun StatTile(value: Int, label: Int, icon: androidx.compose.ui.graphics.vector.ImageVector, modifier: Modifier) {
    Panel(modifier.semantics(mergeDescendants = true) {}, padding = 12.dp) {
        Icon(icon, null, Modifier.size(18.dp), tint = MaterialTheme.colorScheme.primary)
        Spacer(Modifier.size(6.dp))
        Text("$value", style = MaterialTheme.typography.titleLarge, fontWeight = FontWeight.Bold)
        Text(stringResource(label), style = MaterialTheme.typography.labelSmall, color = MaterialTheme.colorScheme.onSurfaceVariant, maxLines = 1)
    }
}

@Composable
fun EventRow(event: Event, now: Instant, onClick: () -> Unit) {
    val formats = LocalFormats.current
    val status = event.status(now)
    Panel(onClick = onClick, padding = 12.dp) {
        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(14.dp)) {
            DateTile(event.start, muted = status == EventStatus.PAST)
            Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                Text(event.name, style = MaterialTheme.typography.titleMedium, maxLines = 1, overflow = TextOverflow.Ellipsis)
                Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    Text(formats.timeRange(event), style = MaterialTheme.typography.bodyMedium, color = MaterialTheme.colorScheme.onSurfaceVariant)
                    if (event.placeId != null) {
                        Icon(Icons.Default.Place, stringResource(R.string.has_location), Modifier.size(14.dp), tint = MaterialTheme.colorScheme.onSurfaceVariant)
                    }
                }
                if (status == EventStatus.LIVE) StatusBadge(status)
            }
            if (event.guests.isNotEmpty()) AvatarStack(event.guests.map { it.name }, max = 2)
        }
    }
}

/** A month grid with a dot on busy days. */
@Composable
private fun CalendarMonth(
    events: List<Event>,
    month: YearMonth,
    selected: LocalDate,
    onMonth: (YearMonth) -> Unit,
    onDay: (LocalDate) -> Unit,
) {
    val formats = LocalFormats.current
    val firstDay = LocalSettings.current.firstDayOfWeek(formats.locale)
    val today = LocalDate.now(formats.zone)
    val days = monthGrid(month, firstDay)
    val hasEvents = stringResource(R.string.has_events)
    Panel(
        Modifier.pointerInput(month) {
            var dragged = 0f
            detectHorizontalDragGestures(
                onDragStart = { dragged = 0f },
                onDragEnd = {
                    if (dragged < -80) onMonth(month.plusMonths(1))
                    if (dragged > 80) onMonth(month.minusMonths(1))
                },
            ) { _, amount -> dragged += amount }
        },
        padding = 12.dp,
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(
                formats.monthYear(month.atDay(15).atTime(12, 0).atZone(formats.zone).toInstant()),
                Modifier.weight(1f).padding(start = 4.dp), style = MaterialTheme.typography.titleMedium,
            )
            IconButton({ onMonth(month.minusMonths(1)) }) {
                Icon(Icons.AutoMirrored.Filled.KeyboardArrowLeft, stringResource(R.string.previous_month))
            }
            IconButton({ onMonth(month.plusMonths(1)) }) {
                Icon(Icons.AutoMirrored.Filled.KeyboardArrowRight, stringResource(R.string.next_month))
            }
        }
        Row {
            days.take(7).forEach {
                Text(
                    it.dayOfWeek.getDisplayName(TextStyle.NARROW_STANDALONE, formats.locale),
                    Modifier.weight(1f), style = MaterialTheme.typography.labelSmall,
                    color = MaterialTheme.colorScheme.onSurfaceVariant, textAlign = androidx.compose.ui.text.style.TextAlign.Center,
                )
            }
        }
        days.chunked(7).forEach { week ->
            Row(Modifier.padding(top = 4.dp)) {
                week.forEach { date ->
                    val chosen = date == selected
                    val busy = events.any { it.occursOn(date, formats.zone) }
                    val label = formats.dayLong(date.atTime(12, 0).atZone(formats.zone).toInstant())
                    Column(
                        Modifier.weight(1f).clickable { onDay(date) }.semantics {
                            contentDescription = if (busy) "$label, $hasEvents" else label
                            this.selected = chosen
                        },
                        horizontalAlignment = Alignment.CenterHorizontally,
                    ) {
                        Box(
                            Modifier.size(34.dp).background(if (chosen) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.surfaceContainer, CircleShape),
                            contentAlignment = Alignment.Center,
                        ) {
                            Text(
                                "${date.dayOfMonth}",
                                fontWeight = if (date == today) FontWeight.Bold else FontWeight.Normal,
                                color = when {
                                    chosen -> MaterialTheme.colorScheme.onPrimary
                                    date == today -> MaterialTheme.colorScheme.primary
                                    YearMonth.from(date) == month -> MaterialTheme.colorScheme.onSurface
                                    else -> MaterialTheme.colorScheme.onSurfaceVariant.copy(alpha = 0.45f)
                                },
                            )
                        }
                        Box(
                            Modifier.padding(top = 2.dp).size(5.dp)
                                .background(if (busy) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.surfaceContainer, CircleShape),
                        )
                    }
                }
            }
        }
    }
}
