package com.jatin.chronix.data

import kotlinx.serialization.Serializable

@Serializable
data class Guest(
    val id: String,
    val name: String,
    val email: String,
    val phone: String? = null,
    val notes: String? = null,
)

@Serializable
data class Event(
    val id: String,
    val name: String,
    val startDateTime: String,
    val endDateTime: String,
    val notes: String? = null,
    val guests: List<Guest> = emptyList(),
    val placeId: String? = null,
)

/** The server replaces the whole event, so every field is sent, the location included. */
@Serializable
data class EventBody(
    val name: String,
    val startDateTime: String,
    val endDateTime: String,
    val notes: String?,
    val guestIDs: List<String>,
    val placeId: String?,
)

@Serializable
data class GuestBody(val name: String, val email: String, val phone: String?, val notes: String?)

@Serializable
data class User(val id: String, val name: String, val email: String)

@Serializable
data class Place(
    val placeId: String,
    val name: String,
    val formattedAddress: String,
    val latitude: Double,
    val longitude: Double,
)

@Serializable
data class PlaceSuggestion(val placeId: String, val description: String)

@Serializable
data class LoginBody(val email: String, val password: String)

@Serializable
data class SignupBody(val name: String, val email: String, val password: String)

@Serializable
data class NameBody(val name: String)

@Serializable
data class TokenReply(val token: String)

@Serializable
data class ErrorReply(val reason: String? = null)
