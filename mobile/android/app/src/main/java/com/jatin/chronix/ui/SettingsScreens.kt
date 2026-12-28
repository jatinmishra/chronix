@file:OptIn(ExperimentalMaterial3Api::class)

package com.jatin.chronix.ui

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.provider.Settings
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.imePadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Alarm
import androidx.compose.material.icons.filled.CalendarMonth
import androidx.compose.material.icons.filled.CalendarViewMonth
import androidx.compose.material.icons.filled.Check
import androidx.compose.material.icons.filled.Contrast
import androidx.compose.material.icons.filled.HourglassEmpty
import androidx.compose.material.icons.filled.Info
import androidx.compose.material.icons.filled.Language
import androidx.compose.material.icons.filled.Notifications
import androidx.compose.material.icons.filled.Schedule
import androidx.compose.material.icons.filled.SwapHoriz
import androidx.compose.material.icons.filled.Sync
import androidx.compose.material.icons.filled.Vibration
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.RadioButton
import androidx.compose.material3.Scaffold
import androidx.compose.material3.SegmentedButton
import androidx.compose.material3.SegmentedButtonDefaults
import androidx.compose.material3.SingleChoiceSegmentedButtonRow
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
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
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import com.jatin.chronix.AppViewModel
import com.jatin.chronix.BuildConfig
import com.jatin.chronix.R
import com.jatin.chronix.Screen
import com.jatin.chronix.data.ApiProtocol
import com.jatin.chronix.data.Appearance
import java.time.DayOfWeek
import java.time.Instant
import java.time.ZoneId
import java.time.format.TextStyle

@Composable
fun SettingsScreen(model: AppViewModel) {
    val settings = model.settings
    val formats = LocalFormats.current
    val context = LocalContext.current
    val haptic = rememberHaptic()
    var confirmingLogout by remember { mutableStateOf(false) }
    var denied by remember { mutableStateOf(false) }
    LaunchedEffect(Unit) { model.loadProfile() }

    fun allowReminders() {
        denied = false
        model.update { it.copy(reminders = true) }
    }
    val permission = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        if (granted) allowReminders() else denied = true
    }
    fun setReminders(on: Boolean) {
        haptic()
        when {
            !on -> model.update { it.copy(reminders = false) }
            Build.VERSION.SDK_INT >= 33 &&
                ContextCompat.checkSelfPermission(context, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED ->
                permission.launch(Manifest.permission.POST_NOTIFICATIONS)
            !NotificationManagerCompat.from(context).areNotificationsEnabled() -> denied = true
            else -> allowReminders()
        }
    }

    val languages = listOf("" to stringResource(R.string.theme_system), "en" to "English", "es" to "Español", "hi" to "हिन्दी")
    val weekDays = listOf(0 to stringResource(R.string.automatic)) + listOf(
        DayOfWeek.SUNDAY.value to stringResource(R.string.sunday),
        DayOfWeek.MONDAY.value to stringResource(R.string.monday),
        DayOfWeek.SATURDAY.value to stringResource(R.string.saturday),
    )
    val lengths = listOf(
        30 to stringResource(R.string.min_30), 60 to stringResource(R.string.hr_1),
        120 to stringResource(R.string.hr_2), 180 to stringResource(R.string.hr_3),
    )
    val leads = listOf(
        0 to stringResource(R.string.at_start), 10 to stringResource(R.string.before_10),
        30 to stringResource(R.string.before_30), 60 to stringResource(R.string.before_60),
        1440 to stringResource(R.string.before_day),
    )

    Column(
        Modifier.fillMaxSize().verticalScroll(rememberScrollState()).padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        Text(stringResource(R.string.tab_settings), style = MaterialTheme.typography.headlineLarge, fontWeight = FontWeight.Bold)
        Panel(onClick = { model.open(Screen.Profile) }) {
            Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(14.dp)) {
                Avatar(model.user?.name.orEmpty(), 56.dp)
                Column {
                    Text(model.user?.name ?: stringResource(R.string.profile), style = MaterialTheme.typography.titleLarge)
                    model.user?.let { Text(it.email, color = MaterialTheme.colorScheme.onSurfaceVariant) }
                }
            }
        }
        ErrorNote(model.actionError)

        SectionLabel(stringResource(R.string.appearance))
        Panel {
            SettingLabel(stringResource(R.string.theme), Icons.Default.Contrast)
            SingleChoiceSegmentedButtonRow(Modifier.fillMaxWidth().padding(top = 10.dp)) {
                listOf(R.string.theme_system, R.string.theme_light, R.string.theme_dark).forEachIndexed { index, label ->
                    SegmentedButton(
                        selected = settings.appearance.ordinal == index,
                        onClick = {
                            haptic()
                            model.update { it.copy(appearance = Appearance.entries[index]) }
                        },
                        shape = SegmentedButtonDefaults.itemShape(index, 3),
                        icon = {},
                    ) { Text(stringResource(label), maxLines = 1) }
                }
            }
        }

        SectionLabel(stringResource(R.string.language_region))
        Panel(padding = 0.dp) {
            ChoiceRow(stringResource(R.string.language), Icons.Default.Language, languages, settings.language) { code ->
                if (code != settings.language) {
                    model.update { it.copy(language = code) }
                    // Rebuilds the screen with the new strings.
                    (context as? Activity)?.recreate()
                }
            }
            SettingRow(
                stringResource(R.string.time_zone), Icons.Default.Schedule,
                value = settings.timeZone.replace('_', ' ').ifEmpty { stringResource(R.string.automatic) },
                onClick = { model.open(Screen.TimeZones) },
            )
            ChoiceRow(stringResource(R.string.week_starts), Icons.Default.CalendarMonth, weekDays, settings.weekStart) { day ->
                model.update { it.copy(weekStart = day) }
            }
        }
        Text(stringResource(R.string.time_zone_note), style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)

        SectionLabel(stringResource(R.string.events_section))
        Panel(padding = 0.dp) {
            ChoiceRow(stringResource(R.string.default_length), Icons.Default.HourglassEmpty, lengths, settings.defaultDuration) { minutes ->
                model.update { it.copy(defaultDuration = minutes) }
            }
            SwitchRow(stringResource(R.string.open_on_calendar), Icons.Default.CalendarViewMonth, settings.startOnCalendar) { on ->
                haptic()
                model.update { it.copy(startOnCalendar = on) }
            }
        }

        SectionLabel(stringResource(R.string.notifications))
        Panel(padding = 0.dp) {
            SwitchRow(stringResource(R.string.event_reminders), Icons.Default.Notifications, settings.reminders, ::setReminders)
            if (settings.reminders) {
                ChoiceRow(stringResource(R.string.remind_me), Icons.Default.Alarm, leads, settings.reminderMinutes) { minutes ->
                    model.update { it.copy(reminderMinutes = minutes) }
                }
            }
        }
        if (denied) {
            Text(stringResource(R.string.notifications_denied), color = MaterialTheme.colorScheme.error)
            TextButton({
                context.launchSafely(
                    Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE, context.packageName)
                )
            }) { Text(stringResource(R.string.open_settings)) }
        }

        SectionLabel(stringResource(R.string.general))
        Panel(padding = 0.dp) {
            SwitchRow(stringResource(R.string.haptics), Icons.Default.Vibration, settings.haptics) { on ->
                model.update { it.copy(haptics = on) }
            }
        }

        SectionLabel(stringResource(R.string.data_about))
        Panel {
            SettingLabel(stringResource(R.string.api_protocol), Icons.Default.SwapHoriz)
            SingleChoiceSegmentedButtonRow(Modifier.fillMaxWidth().padding(top = 10.dp)) {
                ApiProtocol.entries.forEachIndexed { index, choice ->
                    SegmentedButton(
                        selected = settings.apiProtocol == choice,
                        onClick = {
                            haptic()
                            model.chooseProtocol(choice)
                        },
                        shape = SegmentedButtonDefaults.itemShape(index, ApiProtocol.entries.size),
                        icon = {},
                    ) { Text(if (choice == ApiProtocol.REST) "REST" else "GraphQL", maxLines = 1) }
                }
            }
        }
        Text(stringResource(R.string.api_protocol_note), style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
        if (model.graphQlUnavailable) {
            Text(stringResource(R.string.graphql_unavailable), color = MaterialTheme.colorScheme.error)
        }
        Panel(padding = 0.dp) {
            SettingRow(
                stringResource(R.string.sync_now), Icons.Default.Sync,
                value = if (settings.lastSynced > 0) formats.dateTime(Instant.ofEpochMilli(settings.lastSynced)) else null,
                onClick = model::sync,
            ) {
                if (model.syncing) CircularProgressIndicator(Modifier.padding(start = 8.dp))
            }
            SettingRow(stringResource(R.string.version), Icons.Default.Info, value = "${BuildConfig.VERSION_NAME} (${BuildConfig.VERSION_CODE})")
        }
        ErrorNote(model.syncError)

        OutlinedButton({ confirmingLogout = true }, Modifier.fillMaxWidth(), shape = CardShape) {
            Text(stringResource(R.string.log_out), color = MaterialTheme.colorScheme.error)
        }
    }

    if (confirmingLogout) {
        ConfirmDialog(
            stringResource(R.string.log_out_title), null,
            stringResource(R.string.log_out), stringResource(R.string.cancel),
            onConfirm = model::logout, onDismiss = { confirmingLogout = false },
        )
    }
}

@Composable
private fun SettingLabel(title: String, icon: ImageVector) {
    Row(verticalAlignment = Alignment.CenterVertically, horizontalArrangement = Arrangement.spacedBy(12.dp)) {
        IconBadge(icon)
        Text(title)
    }
}

@Composable
private fun SettingRow(
    title: String,
    icon: ImageVector,
    value: String? = null,
    onClick: (() -> Unit)? = null,
    trailing: @Composable () -> Unit = {},
) {
    Row(
        Modifier.fillMaxWidth()
            .then(if (onClick != null) Modifier.clickable(onClick = onClick) else Modifier)
            .padding(16.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        IconBadge(icon)
        Column(Modifier.weight(1f)) {
            Text(title)
            if (value != null) Text(value, style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
        }
        trailing()
    }
}

@Composable
private fun SwitchRow(title: String, icon: ImageVector, checked: Boolean, onChange: (Boolean) -> Unit) {
    SettingRow(title, icon, onClick = { onChange(!checked) }) { Switch(checked, onChange) }
}

/** A row showing the current choice, which opens a list of options. */
@Composable
private fun <T> ChoiceRow(title: String, icon: ImageVector, options: List<Pair<T, String>>, selected: T, onSelect: (T) -> Unit) {
    var open by remember { mutableStateOf(false) }
    val haptic = rememberHaptic()
    SettingRow(title, icon, value = options.firstOrNull { it.first == selected }?.second, onClick = { open = true })
    if (open) {
        AlertDialog(
            onDismissRequest = { open = false },
            title = { Text(title) },
            text = {
                Column(Modifier.verticalScroll(rememberScrollState())) {
                    options.forEach { (value, label) ->
                        val choose = {
                            haptic()
                            open = false
                            onSelect(value)
                        }
                        Row(Modifier.fillMaxWidth().clickable(onClick = choose).padding(vertical = 4.dp), verticalAlignment = Alignment.CenterVertically) {
                            RadioButton(value == selected, choose)
                            Text(label)
                        }
                    }
                }
            },
            confirmButton = { TextButton({ open = false }) { Text(stringResource(R.string.cancel)) } },
        )
    }
}

@Composable
fun ProfileScreen(model: AppViewModel, onSaved: () -> Unit) {
    val user = model.user
    var name by remember(user?.name) { mutableStateOf(user?.name.orEmpty()) }
    Scaffold(
        Modifier.imePadding(),
        topBar = { TopAppBar(title = { Text(stringResource(R.string.profile)) }, navigationIcon = { BackButton(model::back) }) },
    ) { padding ->
        Column(Modifier.padding(padding).padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
            OutlinedTextField(
                name, { name = it.take(200) }, Modifier.fillMaxWidth(),
                label = { Text(stringResource(R.string.display_name)) }, singleLine = true, shape = CardShape,
            )
            user?.let { Text(it.email, color = MaterialTheme.colorScheme.onSurfaceVariant) }
            ErrorNote(model.actionError)
            BusyButton(
                stringResource(R.string.save_name), busy = false,
                enabled = user != null && name.isNotBlank() && name.trim() != user.name,
                onClick = { model.saveName(name, onSaved) },
            )
        }
    }
}

@Composable
fun TimeZoneScreen(model: AppViewModel) {
    val formats = LocalFormats.current
    var query by remember { mutableStateOf("") }
    val zones = remember { ZoneId.getAvailableZoneIds().sorted() }
    val matches = zones.filter { it.replace('_', ' ').contains(query.trim(), ignoreCase = true) }
    fun choose(id: String) {
        model.update { it.copy(timeZone = id) }
        model.back()
    }
    Scaffold(
        Modifier.imePadding(),
        topBar = { TopAppBar(title = { Text(stringResource(R.string.time_zone)) }, navigationIcon = { BackButton(model::back) }) },
    ) { padding ->
        Column(Modifier.padding(padding)) {
            SearchField(query, { query = it }, stringResource(R.string.city), Modifier.padding(horizontal = 16.dp))
            LazyColumn(Modifier.fillMaxSize()) {
                if (query.isEmpty()) item {
                    ZoneRow(stringResource(R.string.automatic), null, model.settings.timeZone.isEmpty()) { choose("") }
                }
                items(matches, key = { it }) { id ->
                    val name = ZoneId.of(id).getDisplayName(TextStyle.FULL, formats.locale)
                    ZoneRow(id.replace('_', ' '), name, model.settings.timeZone == id) { choose(id) }
                }
            }
        }
    }
}

@Composable
private fun ZoneRow(title: String, detail: String?, selected: Boolean, onClick: () -> Unit) {
    Row(Modifier.fillMaxWidth().clickable(onClick = onClick).padding(horizontal = 16.dp, vertical = 10.dp), verticalAlignment = Alignment.CenterVertically) {
        Column(Modifier.weight(1f)) {
            Text(title)
            if (detail != null) Text(detail, style = MaterialTheme.typography.bodySmall, color = MaterialTheme.colorScheme.onSurfaceVariant)
        }
        if (selected) Icon(Icons.Default.Check, null, tint = MaterialTheme.colorScheme.primary)
    }
}
