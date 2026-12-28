package com.jatin.chronix.ui

import android.text.format.DateFormat
import androidx.activity.compose.BackHandler
import androidx.compose.animation.AnimatedVisibility
import androidx.compose.animation.fadeIn
import androidx.compose.animation.fadeOut
import androidx.compose.animation.scaleIn
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.consumeWindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.CalendarMonth
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.filled.People
import androidx.compose.material.icons.filled.Settings
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.NavigationBar
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveableStateHolder
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalConfiguration
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.unit.dp
import com.jatin.chronix.AppViewModel
import com.jatin.chronix.R
import com.jatin.chronix.Screen
import com.jatin.chronix.Tab
import kotlinx.coroutines.delay

@Composable
fun ChronixApp(model: AppViewModel) {
    val settings = model.settings
    val locale = LocalConfiguration.current.locales[0]
    val formats = Formats(locale, settings.zone, DateFormat.is24HourFormat(LocalContext.current))

    CompositionLocalProvider(LocalSettings provides settings, LocalFormats provides formats) {
        ChronixTheme(settings.appearance) {
            Surface(Modifier.fillMaxSize(), color = MaterialTheme.colorScheme.background) {
                if (model.signedIn) SignedIn(model) else LoginScreen(model)
            }
        }
    }
}

@Composable
private fun SignedIn(model: AppViewModel) {
    // Keeps each tab's scroll position and search while another screen covers it.
    val saved = rememberSaveableStateHolder()
    var savedCount by remember { mutableIntStateOf(0) }
    var showSaved by remember { mutableStateOf(false) }
    val haptic = rememberHaptic()
    val onSaved: () -> Unit = {
        haptic()
        savedCount++
    }
    LaunchedEffect(savedCount) {
        if (savedCount == 0) return@LaunchedEffect
        showSaved = true
        delay(900)
        showSaved = false
    }

    Box(Modifier.fillMaxSize()) {
        when (val screen = model.stack.lastOrNull()) {
            null -> {
                BackHandler(model.tab != Tab.EVENTS) { model.tab = Tab.EVENTS }
                Scaffold(bottomBar = { BottomBar(model) }) { padding ->
                    Box(Modifier.padding(padding).consumeWindowInsets(padding)) {
                        saved.SaveableStateProvider(model.tab.name) {
                            when (model.tab) {
                                Tab.EVENTS -> EventsScreen(model)
                                Tab.GUESTS -> GuestsScreen(model)
                                Tab.SETTINGS -> SettingsScreen(model)
                            }
                        }
                    }
                }
            }
            else -> {
                BackHandler { model.back() }
                when (screen) {
                    is Screen.EventDetail -> EventDetailScreen(model, screen.id)
                    // Editors register their own back handling, to ask before discarding.
                    is Screen.EventEditor -> EventEditScreen(model, screen, onSaved)
                    is Screen.GuestDetail -> GuestDetailScreen(model, screen.id)
                    is Screen.GuestEditor -> GuestEditScreen(model, screen, onSaved)
                    Screen.Profile -> ProfileScreen(model, onSaved)
                    Screen.TimeZones -> TimeZoneScreen(model)
                }
            }
        }
        AnimatedVisibility(showSaved, Modifier.align(Alignment.Center), enter = scaleIn() + fadeIn(), exit = fadeOut()) {
            Icon(Icons.Default.CheckCircle, null, Modifier.size(96.dp), tint = LiveGreen)
        }
    }
}

@Composable
private fun BottomBar(model: AppViewModel) {
    val haptic = rememberHaptic()
    NavigationBar(containerColor = MaterialTheme.colorScheme.surfaceContainer) {
        listOf(
            Triple(Tab.EVENTS, Icons.Default.CalendarMonth, R.string.tab_events),
            Triple(Tab.GUESTS, Icons.Default.People, R.string.tab_guests),
            Triple(Tab.SETTINGS, Icons.Default.Settings, R.string.tab_settings),
        ).forEach { (tab, icon, label) ->
            NavigationBarItem(
                selected = model.tab == tab,
                onClick = {
                    haptic()
                    model.tab = tab
                },
                icon = { Icon(icon, null) },
                label = { Text(stringResource(label)) },
            )
        }
    }
}
