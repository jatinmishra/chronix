package com.jatin.chronix

import com.jatin.chronix.data.ApiException
import com.jatin.chronix.data.HttpTransport
import com.jatin.chronix.data.graphQlResult
import kotlinx.serialization.json.JsonPrimitive
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Test

class GraphQlTest {
    @Test
    fun `GraphQL sits beside the REST root`() {
        fun url(base: String) = HttpTransport(base, { null }, {}).graphQlUrl
        assertEquals("http://10.0.2.2:8080/graphql", url("http://10.0.2.2:8080/api"))
        assertEquals("https://example.com/v1/graphql", url("https://example.com/v1/api/"))
    }

    @Test
    fun `reads the aliased result`() {
        assertEquals(JsonPrimitive("ok"), graphQlResult("""{"data":{"result":"ok"}}""") {})
    }

    @Test
    fun `an error carries the server's message and ends an unauthenticated session`() {
        var expired = false
        val reply = """{"data":null,"errors":[{"message":"Sign in","extensions":{"code":"UNAUTHENTICATED","status":401}}]}"""
        val error = assertThrows(ApiException::class.java) { graphQlResult(reply) { expired = true } }
        assertEquals("Sign in", error.reason)
        assertEquals(401, error.status)
        assertEquals(true, expired)
    }
}
