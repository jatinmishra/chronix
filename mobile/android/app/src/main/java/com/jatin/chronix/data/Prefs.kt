package com.jatin.chronix.data

import android.content.Context
import android.content.res.Configuration
import java.time.DayOfWeek
import java.time.ZoneId
import java.time.temporal.WeekFields
import java.util.Locale

enum class Appearance { SYSTEM, LIGHT, DARK }

/** Choices stored on this device. */
data class Settings(
    val appearance: Appearance = Appearance.SYSTEM,
    /** "" follows the device; otherwise "en", "es" or "hi". */
    val language: String = "",
    /** "" follows the device; otherwise a zone ID. */
    val timeZone: String = "",
    /** 0 follows the locale; otherwise a [DayOfWeek] value. */
    val weekStart: Int = 0,
    val defaultDuration: Int = 60,
    val startOnCalendar: Boolean = false,
    val haptics: Boolean = true,
    val reminders: Boolean = false,
    val reminderMinutes: Int = 30,
    val lastSynced: Long = 0,
    val apiProtocol: ApiProtocol = ApiProtocol.REST,
) {
    val zone: ZoneId
        get() = runCatching { ZoneId.of(timeZone) }.getOrElse { ZoneId.systemDefault() }

    fun firstDayOfWeek(locale: Locale): DayOfWeek =
        if (weekStart in 1..7) DayOfWeek.of(weekStart) else WeekFields.of(locale).firstDayOfWeek
}

class Prefs(context: Context) {
    private val prefs = context.getSharedPreferences("settings", Context.MODE_PRIVATE)

    fun load() = Settings(
        appearance = Appearance.entries.getOrElse(prefs.getInt("appearance", 0)) { Appearance.SYSTEM },
        language = prefs.getString("language", "").orEmpty(),
        timeZone = prefs.getString("timeZone", "").orEmpty(),
        weekStart = prefs.getInt("weekStart", 0),
        defaultDuration = prefs.getInt("defaultDuration", 60),
        startOnCalendar = prefs.getBoolean("startOnCalendar", false),
        haptics = prefs.getBoolean("haptics", true),
        reminders = prefs.getBoolean("reminders", false),
        reminderMinutes = prefs.getInt("reminderMinutes", 30),
        lastSynced = prefs.getLong("lastSynced", 0),
        apiProtocol = ApiProtocol.entries.getOrElse(prefs.getInt("apiProtocol", 0)) { ApiProtocol.REST },
    )

    fun save(settings: Settings) {
        prefs.edit()
            .putInt("appearance", settings.appearance.ordinal)
            .putString("language", settings.language)
            .putString("timeZone", settings.timeZone)
            .putInt("weekStart", settings.weekStart)
            .putInt("defaultDuration", settings.defaultDuration)
            .putBoolean("startOnCalendar", settings.startOnCalendar)
            .putBoolean("haptics", settings.haptics)
            .putBoolean("reminders", settings.reminders)
            .putInt("reminderMinutes", settings.reminderMinutes)
            .putLong("lastSynced", settings.lastSynced)
            .putInt("apiProtocol", settings.apiProtocol.ordinal)
            .apply()
    }
}

/** A context whose strings and formats use the language chosen in Settings. */
fun Context.inChosenLanguage(): Context {
    val language = Prefs(this).load().language
    if (language.isEmpty()) return this
    val configuration = Configuration(resources.configuration)
    configuration.setLocale(Locale.forLanguageTag(language))
    return createConfigurationContext(configuration)
}
