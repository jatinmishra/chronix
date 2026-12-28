package com.jatin.chronix.data

import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext
import java.net.HttpURLConnection
import java.net.URL

/** What REST and GraphQL have in common: the server address, the token and the handling of an expired session. */
class HttpTransport(
    baseUrl: String,
    private val token: () -> String?,
    /** Called with the rejected token when the server answers 401 to it. */
    private val onUnauthorized: (String) -> Unit,
) {
    private val base = baseUrl.trimEnd('/')

    /** GraphQL sits beside `/api`, not under it. */
    val graphQlUrl = base.removeSuffix("/api") + "/graphql"

    fun restUrl(path: String) = "$base/$path"

    class Reply(val text: String, private val sentToken: String?, private val onUnauthorized: (String) -> Unit) {
        /** Ends the session, if this request carried a token. */
        fun expireSession() {
            sentToken?.let(onUnauthorized)
        }
    }

    suspend fun send(method: String, url: String, body: String?, authorized: Boolean = true): Reply =
        withContext(Dispatchers.IO) {
            val sentToken = if (authorized) token() else null
            val connection = URL(url).openConnection() as HttpURLConnection
            try {
                connection.requestMethod = method
                connection.connectTimeout = 10_000
                connection.readTimeout = 20_000
                // A redirect could carry the token to another host.
                connection.instanceFollowRedirects = false
                connection.setRequestProperty("Accept", "application/json")
                if (sentToken != null) connection.setRequestProperty("Authorization", "Bearer $sentToken")
                if (body != null) {
                    connection.doOutput = true
                    connection.setRequestProperty("Content-Type", "application/json")
                    connection.outputStream.use { it.write(body.toByteArray()) }
                }
                val status = connection.responseCode
                if (status !in 200..299) {
                    if (status == 401 && sentToken != null) onUnauthorized(sentToken)
                    val text = connection.errorStream?.bufferedReader()?.use { it.readText() }
                    val reason = text?.let { runCatching { ApiJson.decodeFromString<ErrorReply>(it).reason }.getOrNull() }
                    throw ApiException(status, reason)
                }
                Reply(connection.inputStream.bufferedReader().use { it.readText() }, sentToken, onUnauthorized)
            } finally {
                connection.disconnect()
            }
        }
}
