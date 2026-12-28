@file:OptIn(ExperimentalMaterial3Api::class, ExperimentalFoundationApi::class)

package com.jatin.chronix.ui

import android.content.Intent
import android.net.Uri
import androidx.activity.compose.BackHandler
import androidx.compose.foundation.ExperimentalFoundationApi
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.Notes
import androidx.compose.material.icons.filled.Add
import androidx.compose.material.icons.filled.Close
import androidx.compose.material.icons.filled.Email
import androidx.compose.material.icons.filled.People
import androidx.compose.material.icons.filled.Phone
import androidx.compose.material.icons.filled.SearchOff
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FloatingActionButton
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.pulltorefresh.PullToRefreshBox
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardCapitalization
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import com.jatin.chronix.AppViewModel
import com.jatin.chronix.R
import com.jatin.chronix.Screen
import com.jatin.chronix.domain.GuestDraft
import com.jatin.chronix.domain.start

@Composable
fun GuestsScreen(model: AppViewModel) {
    var query by rememberSaveable { mutableStateOf("") }
    LaunchedEffect(Unit) { model.refreshGuests() }
    val matches = model.guests.filter { "${it.name} ${it.email} ${it.phone.orEmpty()}".contains(query.trim(), ignoreCase = true) }
    fun add() = model.open(Screen.GuestEditor(null, GuestDraft()))

    Box(Modifier.fillMaxSize()) {
        PullToRefreshBox(model.loadingGuests, onRefresh = model::refreshGuests, Modifier.fillMaxSize()) {
            LazyColumn(
                Modifier.fillMaxSize(),
                contentPadding = PaddingValues(start = 16.dp, end = 16.dp, top = 12.dp, bottom = 96.dp),
                verticalArrangement = Arrangement.spacedBy(8.dp),
            ) {
                item { Text(stringResource(R.string.tab_guests), style = MaterialTheme.typography.headlineLarge, fontWeight = FontWeight.Bold) }
                model.guestsError?.let { error -> item { Panel { ErrorNote(error) } } }
                item { SearchField(query, { query = it }, stringResource(R.string.search_guests)) }
                if (model.guests.isEmpty() && !model.loadingGuests) item {
                    EmptyState(
                        Icons.Default.People, stringResource(R.string.no_guests), stringResource(R.string.guests_hint),
                        stringResource(R.string.add_guest), ::add,
                    )
                } else if (matches.isEmpty() && query.isNotEmpty()) item {
                    EmptyState(Icons.Default.SearchOff, stringResource(R.string.no_results))
                }
                matches.groupBy { it.name.take(1).uppercase() }.forEach { (letter, guests) ->
                    item(key = "letter-$letter") { SectionLabel(letter) }
                    items(guests, key = { it.id }) { guest ->
                        Panel(onClick = { model.open(Screen.GuestDetail(guest.id)) }, padding = 12.dp) {
                            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                                Avatar(guest.name, 44.dp)
                                Column {
                                    Text(guest.name, style = MaterialTheme.typography.titleMedium)
                                    Text(guest.email, color = MaterialTheme.colorScheme.onSurfaceVariant, maxLines = 1)
                                }
                            }
                        }
                    }
                }
            }
        }
        FloatingActionButton(
            ::add, Modifier.align(Alignment.BottomEnd).padding(16.dp),
            containerColor = MaterialTheme.colorScheme.primary, contentColor = MaterialTheme.colorScheme.onPrimary,
        ) { Icon(Icons.Default.Add, stringResource(R.string.add_guest)) }
    }
}

@Composable
fun GuestDetailScreen(model: AppViewModel, id: String) {
    val guest = model.guests.firstOrNull { it.id == id }
    if (guest == null) {
        LaunchedEffect(Unit) { model.back() }
        return
    }
    val context = LocalContext.current
    val formats = LocalFormats.current
    var confirmingDelete by remember { mutableStateOf(false) }
    val invitations = model.events.filter { event -> event.guests.any { it.id == id } }.sortedByDescending { it.start }

    Scaffold(
        topBar = {
            TopAppBar(
                title = {},
                navigationIcon = { BackButton(model::back) },
                actions = {
                    TextButton({ model.open(Screen.GuestEditor(id, GuestDraft.from(guest))) }) { Text(stringResource(R.string.edit)) }
                },
            )
        },
    ) { padding ->
        Column(
            Modifier.fillMaxSize().padding(padding).verticalScroll(rememberScrollState()).padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(14.dp),
        ) {
            Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally) {
                Avatar(guest.name, 88.dp)
                Text(guest.name, Modifier.padding(top = 10.dp), style = MaterialTheme.typography.headlineSmall, fontWeight = FontWeight.Bold, textAlign = TextAlign.Center)
                Text(stringResource(R.string.events_invited, invitations.size), color = MaterialTheme.colorScheme.onSurfaceVariant)
            }
            Panel {
                SectionLabel(stringResource(R.string.contact))
                ContactRow(guest.email, Icons.Default.Email, stringResource(R.string.email)) {
                    context.launchSafely(Intent(Intent.ACTION_SENDTO, Uri.fromParts("mailto", guest.email, null)))
                }
                if (!guest.phone.isNullOrEmpty()) {
                    ContactRow(guest.phone, Icons.Default.Phone, stringResource(R.string.call)) {
                        context.launchSafely(Intent(Intent.ACTION_DIAL, Uri.fromParts("tel", guest.phone, null)))
                    }
                }
            }
            if (!guest.notes.isNullOrEmpty()) {
                Panel {
                    SectionLabel(stringResource(R.string.notes))
                    Text(guest.notes)
                }
            }
            Panel {
                Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    SectionLabel(stringResource(R.string.invited_to))
                    if (invitations.isEmpty()) {
                        Text(stringResource(R.string.no_events_yet), color = MaterialTheme.colorScheme.onSurfaceVariant)
                    }
                    invitations.forEach { event ->
                        Column(Modifier.fillMaxWidth().clickable { model.open(Screen.EventDetail(event.id)) }) {
                            Text(event.name)
                            Text(formats.dateTime(event.start), style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
                        }
                    }
                }
            }
            ErrorNote(model.actionError)
            OutlinedButton({ confirmingDelete = true }, Modifier.fillMaxWidth(), enabled = !model.deleting, shape = CardShape) {
                Text(stringResource(R.string.delete_guest), color = MaterialTheme.colorScheme.error)
            }
        }
    }
    if (confirmingDelete) {
        ConfirmDialog(
            stringResource(R.string.delete_guest_title), stringResource(R.string.removed_everywhere),
            stringResource(R.string.delete_guest), stringResource(R.string.cancel),
            onConfirm = { model.deleteGuest(id) }, onDismiss = { confirmingDelete = false },
        )
    }
}

@Composable
private fun ContactRow(value: String, icon: ImageVector, label: String, onClick: () -> Unit) {
    Row(
        Modifier.fillMaxWidth().clickable(onClickLabel = label, onClick = onClick).padding(vertical = 10.dp),
        horizontalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        Icon(icon, label, tint = MaterialTheme.colorScheme.primary)
        Text(value)
    }
}

@Composable
fun GuestEditScreen(model: AppViewModel, editor: Screen.GuestEditor, onSaved: () -> Unit) {
    var asking by remember { mutableStateOf(false) }
    val draft = editor.draft
    fun close() {
        // Discarding cannot stop a request that is already on its way.
        if (editor.saving) return
        if (editor.hasChanges) asking = true else model.back()
    }
    BackHandler { close() }

    Scaffold(
        Modifier.imePadding(),
        topBar = {
            TopAppBar(
                title = { Text(stringResource(if (editor.id == null) R.string.new_guest else R.string.edit_guest)) },
                navigationIcon = { IconButton(::close) { Icon(Icons.Default.Close, stringResource(R.string.cancel)) } },
            )
        },
        bottomBar = {
            Column(Modifier.navigationBarsPadding().padding(horizontal = 16.dp, vertical = 10.dp)) {
                ErrorNote(editor.error, Modifier.padding(bottom = 6.dp))
                BusyButton(
                    stringResource(if (editor.id == null) R.string.add_guest else R.string.save_changes),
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
                Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally) {
                    Avatar(draft.name, 88.dp)
                    OutlinedTextField(
                        draft.name, { editor.draft = editor.draft.copy(name = it.take(200)) },
                        Modifier.fillMaxWidth().padding(top = 10.dp),
                        label = { Text(stringResource(R.string.full_name)) }, singleLine = true, shape = CardShape,
                        keyboardOptions = KeyboardOptions(capitalization = KeyboardCapitalization.Words),
                    )
                }
            }
            Panel {
                Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    SectionHeader(stringResource(R.string.contact), Icons.Default.Email)
                    OutlinedTextField(
                        draft.email, { editor.draft = editor.draft.copy(email = it) }, Modifier.fillMaxWidth(),
                        label = { Text(stringResource(R.string.email)) }, singleLine = true, shape = CardShape,
                        keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Email),
                    )
                    OutlinedTextField(
                        draft.phone, { editor.draft = editor.draft.copy(phone = it.take(50)) }, Modifier.fillMaxWidth(),
                        label = { Text(stringResource(R.string.phone_optional)) }, singleLine = true, shape = CardShape,
                        keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Phone),
                    )
                }
            }
            Panel {
                Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                    SectionHeader(stringResource(R.string.notes), Icons.AutoMirrored.Filled.Notes)
                    NotesField(
                        draft.notes, stringResource(R.string.guest_notes_hint),
                        listOf(stringResource(R.string.dietary), stringResource(R.string.plus_one), stringResource(R.string.access)),
                    ) { editor.draft = editor.draft.copy(notes = it) }
                }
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
