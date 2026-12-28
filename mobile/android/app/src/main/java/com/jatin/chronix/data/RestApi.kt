package com.jatin.chronix.data

import kotlinx.serialization.encodeToString
import java.net.URLEncoder

class RestApi(private val http: HttpTransport) : ChronixApi {
    override suspend fun login(body: LoginBody): TokenReply = call("POST", "users/login", ApiJson.encodeToString(body))
    override suspend fun signup(body: SignupBody): User = call("POST", "users/signup", ApiJson.encodeToString(body))
    override suspend fun profile(): User = call("GET", "users/profile")
    override suspend fun updateProfile(body: NameBody): User = call("PUT", "users/profile", ApiJson.encodeToString(body))

    override suspend fun events(): List<Event> = call("GET", "events")
    override suspend fun createEvent(body: EventBody): Event = call("POST", "events", ApiJson.encodeToString(body))
    override suspend fun updateEvent(id: String, body: EventBody): Event = call("PUT", "events/$id", ApiJson.encodeToString(body))
    override suspend fun deleteEvent(id: String) { send("DELETE", "events/$id") }

    override suspend fun guests(): List<Guest> = call("GET", "guests")
    override suspend fun createGuest(body: GuestBody): Guest = call("POST", "guests", ApiJson.encodeToString(body))
    override suspend fun updateGuest(id: String, body: GuestBody): Guest = call("PUT", "guests/$id", ApiJson.encodeToString(body))
    override suspend fun deleteGuest(id: String) { send("DELETE", "guests/$id") }

    override suspend fun searchPlaces(query: String): List<PlaceSuggestion> =
        call("GET", "places/search?q=" + URLEncoder.encode(query, "UTF-8"))

    override suspend fun place(id: String): Place = call("GET", "places/details/" + URLEncoder.encode(id, "UTF-8"))

    private suspend inline fun <reified T> call(method: String, path: String, body: String? = null): T {
        val reply = send(method, path, body)
        return decodeReply { ApiJson.decodeFromString<T>(reply) }
    }

    private suspend fun send(method: String, path: String, body: String? = null): String =
        http.send(method, http.restUrl(path), body).text
}
