package com.jatin.chronix.domain

import com.jatin.chronix.data.Event
import com.jatin.chronix.data.EventBody
import com.jatin.chronix.data.Guest
import com.jatin.chronix.data.GuestBody
import java.time.Duration
import java.time.Instant

/** What the event editor holds. Comparing with the original tells whether anything changed. */
data class EventDraft(
    val name: String,
    val notes: String,
    val start: Instant,
    val end: Instant,
    val guestIds: Set<String>,
    val placeId: String?,
) {
    val endsAfterStart get() = end > start
    val isValid get() = name.isNotBlank() && endsAfterStart
    val minutes get() = Duration.between(start, end).toMinutes()

    /** Moving the start keeps the event's length. */
    fun startingAt(value: Instant): EventDraft {
        val length = Duration.between(start, end)
        return copy(start = value, end = if (length > Duration.ZERO) value.plus(length) else end)
    }

    fun lasting(minutes: Long) = copy(end = start.plusSeconds(minutes * 60))

    fun toBody() = EventBody(
        name = name.trim(),
        startDateTime = toApiDate(start),
        endDateTime = toApiDate(end),
        notes = notes.ifBlank { null },
        guestIDs = guestIds.sorted(),
        placeId = placeId,
    )

    companion object {
        fun from(event: Event) = EventDraft(
            event.name, event.notes.orEmpty(), event.start, event.end,
            event.guests.map { it.id }.toSet(), event.placeId,
        )

        fun new(start: Instant, minutes: Int) =
            EventDraft("", "", start, start.plusSeconds(minutes * 60L), emptySet(), null)
    }
}

data class GuestDraft(val name: String = "", val email: String = "", val phone: String = "", val notes: String = "") {
    val isValid get() = name.isNotBlank() && looksLikeEmail(email)

    fun toBody() = GuestBody(name.trim(), email.trim(), phone.trim().ifEmpty { null }, notes.ifBlank { null })

    companion object {
        fun from(guest: Guest) = GuestDraft(guest.name, guest.email, guest.phone.orEmpty(), guest.notes.orEmpty())
    }
}
