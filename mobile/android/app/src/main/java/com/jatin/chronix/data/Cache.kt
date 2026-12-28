package com.jatin.chronix.data

import android.content.Context
import kotlinx.serialization.encodeToString
import java.io.File

/** The last lists the server sent, so the app still shows something offline. */
class Cache(context: Context) {
    private val events = File(context.filesDir, "events.json")
    private val guests = File(context.filesDir, "guests.json")

    fun events(): List<Event> = read(events)
    fun guests(): List<Guest> = read(guests)

    fun saveEvents(list: List<Event>) = write(events, ApiJson.encodeToString(list))
    fun saveGuests(list: List<Guest>) = write(guests, ApiJson.encodeToString(list))

    fun clear() {
        events.delete()
        guests.delete()
    }

    private inline fun <reified T> read(file: File): List<T> =
        runCatching { ApiJson.decodeFromString<List<T>>(file.readText()) }.getOrDefault(emptyList())

    private fun write(file: File, text: String) {
        runCatching {
            val temporary = File(file.path + ".tmp")
            temporary.writeText(text)
            temporary.renameTo(file)
        }
    }
}
