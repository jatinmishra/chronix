@file:OptIn(ExperimentalMaterial3Api::class)

package com.jatin.chronix.ui

import android.content.Intent
import android.net.Uri
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Delete
import androidx.compose.material.icons.filled.Directions
import androidx.compose.material.icons.filled.Edit
import androidx.compose.material.icons.filled.Share
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBar
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import com.jatin.chronix.AppViewModel
import com.jatin.chronix.R
import com.jatin.chronix.Screen
import com.jatin.chronix.domain.EventDraft
import com.jatin.chronix.domain.EventStatus
import com.jatin.chronix.domain.start
import com.jatin.chronix.domain.status

@Composable
fun EventDetailScreen(model: AppViewModel, id: String) {
    val event = model.events.firstOrNull { it.id == id }
    if (event == null) {
        // Deleted elsewhere since it was opened.
        LaunchedEffect(Unit) { model.back() }
        return
    }
    val context = LocalContext.current
    val formats = LocalFormats.current
    val now = rememberNow()
    var confirmingDelete by remember { mutableStateOf(false) }
    val place = event.placeId?.let { model.places[it] }
    LaunchedEffect(event.placeId) { event.placeId?.let(model::loadPlace) }

    fun share() {
        val lines = listOfNotNull(event.name, "${formats.dayFull(event.start)}, ${formats.timeRange(event)}", place?.formattedAddress)
        val send = Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, lines.joinToString("\n"))
        context.launchSafely(Intent.createChooser(send, null))
    }

    Scaffold(topBar = { TopAppBar(title = {}, navigationIcon = { BackButton(model::back) }) }) { padding ->
        Column(
            Modifier.fillMaxSize().padding(padding).verticalScroll(rememberScrollState()).padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(14.dp),
        ) {
            StatusBadge(event.status(now))
            Text(event.name, style = MaterialTheme.typography.headlineLarge, fontWeight = FontWeight.Bold)
            if (event.status(now) == EventStatus.UPCOMING) {
                Text(stringResource(R.string.starts_when, formats.relative(event.start, now)), color = MaterialTheme.colorScheme.onSurfaceVariant)
            }
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                ActionTile(stringResource(R.string.share), Icons.Default.Share, Modifier.weight(1f), ::share)
                if (place != null) {
                    ActionTile(stringResource(R.string.directions), Icons.Default.Directions, Modifier.weight(1f)) {
                        val at = "${place.latitude},${place.longitude}"
                        context.launchSafely(viewIntent("geo:$at?q=$at(${Uri.encode(place.name)})"))
                    }
                }
                ActionTile(stringResource(R.string.edit), Icons.Default.Edit, Modifier.weight(1f)) {
                    model.open(Screen.EventEditor(event.id, EventDraft.from(event)))
                }
            }
            Panel {
                Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(14.dp)) {
                    DateTile(event.start)
                    Column {
                        Text(formats.dayFull(event.start), style = MaterialTheme.typography.titleMedium)
                        Text(formats.timeRange(event), color = MaterialTheme.colorScheme.onSurfaceVariant)
                    }
                }
            }
            event.placeId?.let { placeId ->
                Panel {
                    SectionLabel(stringResource(R.string.location))
                    if (place != null) {
                        Text(place.name.ifEmpty { place.formattedAddress }, style = MaterialTheme.typography.titleMedium)
                        Text(place.formattedAddress, color = MaterialTheme.colorScheme.onSurfaceVariant)
                        Text(
                            stringResource(R.string.osm_attribution), Modifier.padding(top = 8.dp),
                            style = MaterialTheme.typography.labelSmall, color = MaterialTheme.colorScheme.onSurfaceVariant,
                        )
                    } else {
                        val failed = model.failedPlaces[placeId] == true
                        Text(stringResource(if (failed) R.string.location_failed else R.string.location_loading))
                    }
                }
            }
            if (!event.notes.isNullOrEmpty()) {
                Panel {
                    SectionLabel(stringResource(R.string.notes))
                    Text(event.notes)
                }
            }
            Panel {
                Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
                    SectionLabel(stringResource(R.string.guests_count, event.guests.size))
                    if (event.guests.isEmpty()) {
                        Text(stringResource(R.string.nobody_invited), color = MaterialTheme.colorScheme.onSurfaceVariant)
                    }
                    event.guests.sortedBy { it.name.lowercase() }.forEach { guest ->
                        Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
                            Avatar(guest.name)
                            Column {
                                Text(guest.name, fontWeight = FontWeight.Medium)
                                Text(guest.email, style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
                            }
                        }
                    }
                }
            }
            ErrorNote(model.actionError)
            OutlinedButton({ confirmingDelete = true }, Modifier.fillMaxWidth(), enabled = !model.deleting, shape = CardShape) {
                Icon(Icons.Default.Delete, null, tint = MaterialTheme.colorScheme.error)
                Text(stringResource(R.string.delete_event), Modifier.padding(start = 8.dp), color = MaterialTheme.colorScheme.error)
            }
        }
    }
    if (confirmingDelete) {
        ConfirmDialog(
            stringResource(R.string.delete_event_title), stringResource(R.string.cannot_undo),
            stringResource(R.string.delete_event), stringResource(R.string.cancel),
            onConfirm = { model.deleteEvent(id) }, onDismiss = { confirmingDelete = false },
        )
    }
}

@Composable
private fun ActionTile(title: String, icon: ImageVector, modifier: Modifier, onClick: () -> Unit) {
    Panel(modifier, onClick, padding = 12.dp) {
        Column(Modifier.fillMaxWidth(), horizontalAlignment = Alignment.CenterHorizontally) {
            Icon(icon, null, tint = MaterialTheme.colorScheme.primary)
            Text(title, style = MaterialTheme.typography.labelMedium, color = MaterialTheme.colorScheme.primary, maxLines = 1)
        }
    }
}
