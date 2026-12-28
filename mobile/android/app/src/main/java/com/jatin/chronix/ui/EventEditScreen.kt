@file:OptIn(ExperimentalMaterial3Api::class, ExperimentalLayoutApi::class)

package com.jatin.chronix.ui

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.KeyboardActions
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.Notes
import androidx.compose.material.icons.filled.Add
import androidx.compose.material.icons.filled.CalendarMonth
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.filled.Map
import androidx.compose.material.icons.filled.People
import androidx.compose.material.icons.filled.Place
import androidx.compose.material.icons.filled.RadioButtonUnchecked
import androidx.compose.material.icons.filled.Search
import androidx.compose.material.icons.filled.SearchOff
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.AssistChip
import androidx.compose.material3.Button
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.DatePicker
import androidx.compose.material3.DatePickerDialog
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilterChip
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TimePicker
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.rememberDatePickerState
import androidx.compose.material3.rememberTimePickerState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.input.ImeAction
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import com.jatin.chronix.AppViewModel
import com.jatin.chronix.R
import com.jatin.chronix.Screen
import com.jatin.chronix.data.ApiException
import com.jatin.chronix.data.Guest
import com.jatin.chronix.data.PlaceSuggestion
import com.jatin.chronix.domain.toPickerMillis
import com.jatin.chronix.domain.withPickedDate
import com.jatin.chronix.domain.withPickedTime
import kotlinx.coroutines.launch
import java.time.Instant

private enum class Picking { NONE, GUESTS, PLACE }

@Composable
fun EventEditScreen(model: AppViewModel, editor: Screen.EventEditor, onSaved: () -> Unit) {
    var picking by remember { mutableStateOf(Picking.NONE) }
    var asking by remember { mutableStateOf(false) }
    val draft = editor.draft
    LaunchedEffect(Unit) { model.refreshGuests() }
    LaunchedEffect(draft.placeId) { draft.placeId?.let(model::loadPlace) }

    fun close() {
        // Discarding cannot stop a request that is already on its way.
        if (editor.saving) return
        if (editor.hasChanges) asking = true else model.back()
    }
    BackHandler { close() }

    when (picking) {
        Picking.GUESTS -> GuestPicker(model.guests, draft.guestIds, { editor.draft = editor.draft.copy(guestIds = it) }) {
            picking = Picking.NONE
        }
        Picking.PLACE -> PlaceSearch(model, onClose = { picking = Picking.NONE }) {
            editor.draft = editor.draft.copy(placeId = it)
            picking = Picking.NONE
        }
        Picking.NONE -> Scaffold(
            Modifier.imePadding(),
            topBar = {
                TopAppBar(
                    title = { Text(stringResource(if (editor.id == null) R.string.new_event else R.string.edit_event)) },
                    navigationIcon = {
                        IconButton(::close) { Icon(Icons.Default.Close, stringResource(R.string.cancel)) }
                    },
                )
            },
            bottomBar = {
                Column(Modifier.navigationBarsPadding().padding(horizontal = 16.dp, vertical = 10.dp)) {
                    ErrorNote(editor.error, Modifier.padding(bottom = 6.dp))
                    BusyButton(
                        stringResource(if (editor.id == null) R.string.create_event else R.string.save_changes),
                        busy = editor.saving, enabled = draft.isValid,
                        onClick = { model.save(editor, onSaved) },
                    )
                }
            },
        ) { padding ->
            Column(
                Modifier.fillMaxSize().padding(padding).verticalScroll(rememberScrollState()).padding(16.dp),
                verticalArrangement = Arrangement.spacedBy(14.dp),
            ) {
                Panel {
                    OutlinedTextField(
                        draft.name, { editor.draft = editor.draft.copy(name = it.take(200)) }, Modifier.fillMaxWidth(),
                        label = { Text(stringResource(R.string.name_event)) }, maxLines = 3, shape = CardShape,
                        keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.Sentences),
                    )
                }
                if (editor.id == null) Templates(editor)
                Schedule(editor)
                Venue(model, editor) { picking = Picking.PLACE }
                Invitees(model.guests, editor) { picking = Picking.GUESTS }
                Notes(editor)
            }
        }
    }

    if (asking) {
        ConfirmDialog(
            stringResource(R.string.discard_title), stringResource(R.string.discard_text),
            stringResource(R.string.discard), stringResource(R.string.keep_editing),
            onConfirm = model::back, onDismiss = { asking = false },
        )
    }
}

/** Starting points for a new event: a name and a typical length. */
@Composable
private fun Templates(editor: Screen.EventEditor) {
    val haptic = rememberHaptic()
    val templates = listOf(
        stringResource(R.string.meeting) to 60L, stringResource(R.string.dinner) to 120L,
        stringResource(R.string.birthday) to 180L, stringResource(R.string.coffee) to 30L,
        stringResource(R.string.workshop) to 180L,
    )
    Row(Modifier.horizontalScroll(rememberScrollState()), horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        templates.forEach { (name, minutes) ->
            FilterChip(
                selected = editor.draft.name == name,
                onClick = {
                    haptic()
                    editor.draft = editor.draft.copy(name = name).lasting(minutes)
                },
                label = { Text(name) },
            )
        }
    }
}

@Composable
private fun Schedule(editor: Screen.EventEditor) {
    val haptic = rememberHaptic()
    val draft = editor.draft
    Panel {
        Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
            SectionHeader(stringResource(R.string.schedule), Icons.Default.CalendarMonth)
            DateTimeRow(stringResource(R.string.starts), draft.start) { editor.draft = editor.draft.startingAt(it) }
            DateTimeRow(stringResource(R.string.ends), draft.end) { editor.draft = editor.draft.copy(end = it) }
            FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                listOf(30L to R.string.min_30, 60L to R.string.hr_1, 120L to R.string.hr_2, 180L to R.string.hr_3)
                    .forEach { (minutes, label) ->
                        FilterChip(
                            selected = draft.minutes == minutes,
                            onClick = {
                                haptic()
                                editor.draft = editor.draft.lasting(minutes)
                            },
                            label = { Text(stringResource(label)) },
                        )
                    }
            }
            if (!draft.endsAfterStart) {
                Text(stringResource(R.string.end_after_start), color = MaterialTheme.colorScheme.error)
            }
        }
    }
}

@Composable
private fun DateTimeRow(label: String, value: Instant, onChange: (Instant) -> Unit) {
    val formats = LocalFormats.current
    var pickingDate by remember { mutableStateOf(false) }
    var pickingTime by remember { mutableStateOf(false) }
    Column {
        SectionLabel(label)
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            OutlinedButton({ pickingDate = true }, Modifier.weight(1f), shape = CardShape) { Text(formats.dayMedium(value)) }
            OutlinedButton({ pickingTime = true }, shape = CardShape) { Text(formats.time(value)) }
        }
    }
    if (pickingDate) {
        val state = rememberDatePickerState(initialSelectedDateMillis = value.toPickerMillis(formats.zone))
        DatePickerDialog(
            onDismissRequest = { pickingDate = false },
            confirmButton = {
                TextButton({
                    state.selectedDateMillis?.let { onChange(value.withPickedDate(it, formats.zone)) }
                    pickingDate = false
                }) { Text(stringResource(R.string.ok)) }
            },
            dismissButton = { TextButton({ pickingDate = false }) { Text(stringResource(R.string.cancel)) } },
        ) { DatePicker(state) }
    }
    if (pickingTime) {
        val local = value.atZone(formats.zone)
        val state = rememberTimePickerState(local.hour, local.minute, formats.is24Hour)
        AlertDialog(
            onDismissRequest = { pickingTime = false },
            confirmButton = {
                TextButton({
                    onChange(value.withPickedTime(state.hour, state.minute, formats.zone))
                    pickingTime = false
                }) { Text(stringResource(R.string.ok)) }
            },
            dismissButton = { TextButton({ pickingTime = false }) { Text(stringResource(R.string.cancel)) } },
            text = { TimePicker(state) },
        )
    }
}

@Composable
private fun Venue(model: AppViewModel, editor: Screen.EventEditor, onSearch: () -> Unit) {
    val placeId = editor.draft.placeId
    Panel {
        Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
            SectionHeader(stringResource(R.string.location), Icons.Default.Place)
            if (placeId == null) {
                OutlinedButton(onSearch, Modifier.fillMaxWidth(), shape = CardShape) {
                    Icon(Icons.Default.Search, null)
                    Text(stringResource(R.string.search_venue), Modifier.padding(start = 8.dp))
                }
            } else {
                val place = model.places[placeId]
                when {
                    place != null -> {
                        // Some map entries, such as street addresses, have no name.
                        Text(place.name.ifEmpty { place.formattedAddress }, style = MaterialTheme.typography.titleSmall)
                        Text(place.formattedAddress, style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
                        Text(stringResource(R.string.osm_attribution), style = MaterialTheme.typography.labelSmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
                    }
                    model.failedPlaces[placeId] == true -> Text(stringResource(R.string.venue_unavailable))
                    else -> CircularProgressIndicator(Modifier.size(24.dp))
                }
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    OutlinedButton(onSearch) { Text(stringResource(R.string.change)) }
                    TextButton({ editor.draft = editor.draft.copy(placeId = null) }) {
                        Text(stringResource(R.string.remove), color = MaterialTheme.colorScheme.error)
                    }
                }
            }
        }
    }
}

@Composable
private fun Invitees(guests: List<Guest>, editor: Screen.EventEditor, onInvite: () -> Unit) {
    val chosen = guests.filter { it.id in editor.draft.guestIds }
    Panel {
        Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
            SectionHeader(
                stringResource(R.string.tab_guests), Icons.Default.People,
                stringResource(R.string.invited_count, editor.draft.guestIds.size),
            )
            FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                AssistChip(onInvite, { Text(stringResource(R.string.invite)) }, leadingIcon = { Icon(Icons.Default.Add, null) })
                chosen.forEach { guest ->
                    AssistChip(
                        { editor.draft = editor.draft.copy(guestIds = editor.draft.guestIds - guest.id) },
                        { Text(guest.name, maxLines = 1) },
                        trailingIcon = { Icon(Icons.Default.Close, stringResource(R.string.remove), Modifier.size(16.dp)) },
                    )
                }
            }
        }
    }
}

@Composable
private fun Notes(editor: Screen.EventEditor) {
    Panel {
        Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
            SectionHeader(stringResource(R.string.notes), Icons.AutoMirrored.Filled.Notes)
            NotesField(
                editor.draft.notes, stringResource(R.string.notes_hint),
                listOf(stringResource(R.string.agenda), stringResource(R.string.dress_code), stringResource(R.string.parking)),
            ) { editor.draft = editor.draft.copy(notes = it) }
        }
    }
}

/** A notes box with shortcuts that add a labelled line. */
@Composable
fun NotesField(value: String, placeholder: String, prompts: List<String>, onChange: (String) -> Unit) {
    OutlinedTextField(
        value, { onChange(it.take(5000)) }, Modifier.fillMaxWidth(),
        placeholder = { Text(placeholder) }, minLines = 3, maxLines = 10, shape = CardShape,
        keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.Sentences),
    )
    FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        prompts.forEach { prompt ->
            AssistChip(
                { onChange((value + (if (value.isEmpty()) "" else "\n") + "$prompt: ").take(5000)) },
                { Text(prompt) },
                leadingIcon = { Icon(Icons.Default.Add, null, Modifier.size(16.dp)) },
            )
        }
    }
}

@Composable
private fun GuestPicker(guests: List<Guest>, chosen: Set<String>, onChange: (Set<String>) -> Unit, onClose: () -> Unit) {
    val haptic = rememberHaptic()
    var query by remember { mutableStateOf("") }
    BackHandler(onBack = onClose)
    Scaffold(
        Modifier.imePadding(),
        topBar = { TopAppBar(title = { Text(stringResource(R.string.invite_guests)) }, navigationIcon = { BackButton(onClose) }) },
    ) { padding ->
        LazyColumn(Modifier.fillMaxSize().padding(padding)) {
            item { SearchField(query, { query = it }, stringResource(R.string.find_guest), Modifier.padding(horizontal = 16.dp)) }
            if (guests.isEmpty()) item {
                EmptyState(Icons.Default.People, stringResource(R.string.no_guests), stringResource(R.string.add_in_guests_tab))
            }
            items(guests.filter { "${it.name} ${it.email}".contains(query.trim(), ignoreCase = true) }, key = { it.id }) { guest ->
                val selected = guest.id in chosen
                Row(
                    Modifier.fillMaxWidth().clickable {
                        haptic()
                        onChange(if (selected) chosen - guest.id else chosen + guest.id)
                    }.padding(horizontal = 16.dp, vertical = 10.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Avatar(guest.name)
                    Column(Modifier.weight(1f).padding(start = 12.dp)) {
                        Text(guest.name)
                        Text(guest.email, style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
                    }
                    Icon(
                        if (selected) Icons.Default.CheckCircle else Icons.Default.RadioButtonUnchecked, null,
                        tint = if (selected) MaterialTheme.colorScheme.primary else MaterialTheme.colorScheme.outline,
                    )
                }
            }
        }
    }
}

/**
 * Venue search. It runs only when Search is pressed, never while typing,
 * because the map service behind the backend does not allow search-as-you-type.
 */
@Composable
private fun PlaceSearch(model: AppViewModel, onClose: () -> Unit, onSelect: (String) -> Unit) {
    var query by remember { mutableStateOf("") }
    var results by remember { mutableStateOf<List<PlaceSuggestion>?>(null) }
    var searching by remember { mutableStateOf(false) }
    var failure by remember { mutableStateOf<String?>(null) }
    val scope = rememberCoroutineScope()
    val serverError = stringResource(R.string.error_server)
    val canSearch = query.trim().length >= 3 && !searching
    BackHandler(onBack = onClose)

    fun run() {
        if (!canSearch) return
        searching = true
        failure = null
        scope.launch {
            model.searchPlaces(query.trim())
                .onSuccess { results = it }
                .onFailure {
                    results = null
                    failure = (it as? ApiException)?.reason ?: serverError
                }
            searching = false
        }
    }

    Scaffold(
        Modifier.imePadding(),
        topBar = { TopAppBar(title = { Text(stringResource(R.string.location)) }, navigationIcon = { BackButton(onClose) }) },
        bottomBar = {
            Text(
                stringResource(R.string.osm_attribution), Modifier.navigationBarsPadding().padding(16.dp),
                style = MaterialTheme.typography.labelSmall, color = MaterialTheme.colorScheme.onSurfaceVariant,
            )
        },
    ) { padding ->
        Column(Modifier.fillMaxSize().padding(padding).padding(horizontal = 16.dp)) {
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                OutlinedTextField(
                    query, { query = it.take(200) }, Modifier.weight(1f),
                    placeholder = { Text(stringResource(R.string.venue_query)) }, singleLine = true, shape = CardShape,
                    keyboardOptions = KeyboardOptions(imeAction = ImeAction.Search),
                    keyboardActions = KeyboardActions(onSearch = { run() }),
                )
                Button(::run, enabled = canSearch, shape = CardShape) { Text(stringResource(R.string.search)) }
            }
            val found = results
            when {
                searching -> Box(Modifier.fillMaxWidth().padding(32.dp), contentAlignment = Alignment.Center) { CircularProgressIndicator() }
                failure != null -> EmptyState(Icons.Default.SearchOff, stringResource(R.string.search_failed), failure)
                found == null -> EmptyState(Icons.Default.Map, stringResource(R.string.find_venue), stringResource(R.string.find_venue_hint))
                found.isEmpty() -> EmptyState(Icons.Default.SearchOff, stringResource(R.string.no_results))
                else -> LazyColumn(Modifier.padding(top = 8.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    items(found) { suggestion ->
                        // The description reads "Name, street, city, …".
                        Panel(onClick = { onSelect(suggestion.placeId) }, padding = 12.dp) {
                            Text(suggestion.description.substringBefore(','), style = MaterialTheme.typography.titleSmall)
                            val rest = suggestion.description.substringAfter(',', "").trim()
                            if (rest.isNotEmpty()) Text(
                                rest, style = MaterialTheme.typography.bodySmall,
                                color = MaterialTheme.colorScheme.onSurfaceVariant, maxLines = 2, overflow = TextOverflow.Ellipsis,
                            )
                        }
                    }
                }
            }
        }
    }
}
