package com.jatin.chronix.data

import kotlinx.coroutines.CancellationException
import kotlinx.serialization.Serializable
import kotlinx.serialization.json.JsonElement
import kotlinx.serialization.json.JsonObject
import kotlinx.serialization.json.JsonPrimitive
import kotlinx.serialization.json.buildJsonObject
import kotlinx.serialization.json.decodeFromJsonElement
import kotlinx.serialization.json.encodeToJsonElement
import kotlinx.serialization.json.jsonObject
import kotlinx.serialization.json.put

private const val USER = "id name email"
private const val GUEST = "id name email phone notes"
private const val EVENT = "id name startDateTime endDateTime notes placeId guests { $GUEST }"

@Serializable
private data class GraphQlReply(val data: JsonElement? = null, val errors: List<GraphQlError> = emptyList())

@Serializable
private data class GraphQlError(val message: String, val extensions: Extensions? = null) {
    @Serializable
    data class Extensions(val code: String? = null, val status: Int? = null)
}

/** The value of `result` in a reply. Errors arrive with status 200, so they are looked for first. */
internal fun graphQlResult(reply: String, expireSession: () -> Unit): JsonElement {
    val decoded = decodeReply { ApiJson.decodeFromString<GraphQlReply>(reply) }
    decoded.errors.firstOrNull()?.let { error ->
        if (error.extensions?.code == "UNAUTHENTICATED") expireSession()
        throw ApiException(error.extensions?.status ?: 400, error.message)
    }
    return decodeReply { requireNotNull((decoded.data as? JsonObject)?.get("result")) }
}

/** Every operation is a POST to one URL. Each query aliases its one root field to `result`. */
class GraphQlApi(
    private val http: HttpTransport,
    /** Called when the server has no GraphQL endpoint. */
    private val onUnavailable: () -> Unit = {},
) : ChronixApi {
    override suspend fun login(body: LoginBody): TokenReply = run(
        "mutation Login(\$email: String!, \$password: String!) { result: login(email: \$email, password: \$password) { token } }",
        ApiJson.encodeToJsonElement(body).jsonObject, authorized = false,
    )

    override suspend fun signup(body: SignupBody): User = run(
        "mutation Signup(\$input: SignupInput!) { result: signup(input: \$input) { $USER } }",
        variables(input = ApiJson.encodeToJsonElement(body)), authorized = false,
    )

    override suspend fun profile(): User = run("query Profile { result: profile { $USER } }")

    override suspend fun updateProfile(body: NameBody): User = run(
        "mutation UpdateProfile(\$input: ProfileInput!) { result: updateProfile(input: \$input) { $USER } }",
        variables(input = ApiJson.encodeToJsonElement(body)),
    )

    override suspend fun events(): List<Event> = run("query Events { result: events { $EVENT } }")

    override suspend fun createEvent(body: EventBody): Event = run(
        "mutation CreateEvent(\$input: EventInput!) { result: createEvent(input: \$input) { $EVENT } }",
        variables(input = ApiJson.encodeToJsonElement(body)),
    )

    override suspend fun updateEvent(id: String, body: EventBody): Event = run(
        "mutation UpdateEvent(\$id: UUID!, \$input: EventInput!) { result: updateEvent(id: \$id, input: \$input) { $EVENT } }",
        variables(id, ApiJson.encodeToJsonElement(body)),
    )

    override suspend fun deleteEvent(id: String) {
        run<Boolean>("mutation DeleteEvent(\$id: UUID!) { result: deleteEvent(id: \$id) }", variables(id))
    }

    override suspend fun guests(): List<Guest> = run("query Guests { result: guests { $GUEST } }")

    override suspend fun createGuest(body: GuestBody): Guest = run(
        "mutation CreateGuest(\$input: GuestInput!) { result: createGuest(input: \$input) { $GUEST } }",
        variables(input = ApiJson.encodeToJsonElement(body)),
    )

    override suspend fun updateGuest(id: String, body: GuestBody): Guest = run(
        "mutation UpdateGuest(\$id: UUID!, \$input: GuestInput!) { result: updateGuest(id: \$id, input: \$input) { $GUEST } }",
        variables(id, ApiJson.encodeToJsonElement(body)),
    )

    override suspend fun deleteGuest(id: String) {
        run<Boolean>("mutation DeleteGuest(\$id: UUID!) { result: deleteGuest(id: \$id) }", variables(id))
    }

    override suspend fun searchPlaces(query: String): List<PlaceSuggestion> = run(
        "query SearchPlaces(\$query: String!) { result: searchPlaces(query: \$query) { placeId description } }",
        buildJsonObject { put("query", query) },
    )

    override suspend fun place(id: String): Place = run(
        "query Place(\$placeId: String!) { result: place(placeId: \$placeId) { placeId name formattedAddress latitude longitude } }",
        buildJsonObject { put("placeId", id) },
    )

    /** Older servers only speak REST, so the app checks before switching. */
    suspend fun isAvailable(): Boolean = try {
        run<String>("query Health { result: health }", authorized = false) == "ok"
    } catch (e: CancellationException) {
        throw e
    } catch (e: Exception) {
        false
    }

    private fun variables(id: String? = null, input: JsonElement? = null) = buildJsonObject {
        if (id != null) put("id", id)
        if (input != null) put("input", input)
    }

    private suspend inline fun <reified T> run(
        query: String,
        variables: JsonObject = JsonObject(emptyMap()),
        authorized: Boolean = true,
    ): T {
        val body = JsonObject(mapOf("query" to JsonPrimitive(query), "variables" to variables))
        val reply = try {
            http.send("POST", http.graphQlUrl, body.toString(), authorized)
        } catch (e: ApiException) {
            if (e.status == 404) onUnavailable()
            throw e
        }
        val result = graphQlResult(reply.text, reply::expireSession)
        return decodeReply { ApiJson.decodeFromJsonElement<T>(result) }
    }
}
