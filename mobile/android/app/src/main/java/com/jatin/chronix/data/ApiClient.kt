package com.jatin.chronix.data

import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import kotlinx.serialization.encodeToString
import kotlinx.serialization.json.Json
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import java.net.URLEncoder

/** The server answered with an error. `reason` is its own explanation, when it gave one. */
class ApiException(val status: Int, val reason: String?) : IOException(reason ?: "Request failed ($status)")

val ApiJson = Json { ignoreUnknownKeys = true }

/** The protocol chosen in Settings. */
enum class ApiProtocol { REST, GRAPHQL }

/**
 * Everything the app asks of the Chronix backend. [RestApi] and [GraphQlApi] both implement it,
 * so screens do not know which is in use.
 */
interface ChronixApi {
    suspend fun login(body: LoginBody): TokenReply
    suspend fun signup(body: SignupBody): User
    suspend fun profile(): User
    suspend fun updateProfile(body: NameBody): User
    suspend fun events(): List<Event>
    suspend fun createEvent(body: EventBody): Event
    suspend fun updateEvent(id: String, body: EventBody): Event
    suspend fun deleteEvent(id: String)
    suspend fun guests(): List<Guest>
    suspend fun createGuest(body: GuestBody): Guest
    suspend fun updateGuest(id: String, body: GuestBody): Guest
    suspend fun deleteGuest(id: String)
    suspend fun searchPlaces(query: String): List<PlaceSuggestion>
    suspend fun place(id: String): Place
}

internal inline fun <reified T> decodeReply(reply: () -> T): T = try {
    reply()
} catch (e: IllegalArgumentException) {
    throw IOException("Unreadable reply", e)
}
