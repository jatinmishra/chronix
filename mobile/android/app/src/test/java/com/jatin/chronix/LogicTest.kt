package com.jatin.chronix

import com.jatin.chronix.data.ApiJson
import com.jatin.chronix.data.Event
import com.jatin.chronix.domain.EventDraft
import com.jatin.chronix.domain.EventStatus
import com.jatin.chronix.domain.GuestDraft
import com.jatin.chronix.domain.monthGrid
import com.jatin.chronix.domain.occursOn
import com.jatin.chronix.domain.parseApiDate
import com.jatin.chronix.domain.status
import com.jatin.chronix.domain.toApiDate
import com.jatin.chronix.domain.toPickerMillis
import com.jatin.chronix.domain.withPickedDate
import kotlinx.serialization.encodeToString
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import java.time.DayOfWeek
import java.time.Instant
import java.time.LocalDate
import java.time.YearMonth
import java.time.ZoneId

class LogicTest {
    private val kolkata = ZoneId.of("Asia/Kolkata")
    private val event = Event("1", "Dinner", "2026-03-10T10:00:00Z", "2026-03-11T09:00:00Z")

    @Test fun datesRoundTripWithoutFractions() {
        assertEquals("2026-03-01T09:30:00Z", toApiDate(parseApiDate("2026-03-01T09:30:00Z")))
        assertEquals("2026-03-01T09:30:00Z", toApiDate(Instant.parse("2026-03-01T09:30:00.750Z")))
    }

    @Test fun statusFollowsTheClock() {
        assertEquals(EventStatus.UPCOMING, event.status(Instant.parse("2026-03-09T00:00:00Z")))
        assertEquals(EventStatus.LIVE, event.status(Instant.parse("2026-03-10T12:00:00Z")))
        assertEquals(EventStatus.PAST, event.status(Instant.parse("2026-03-12T00:00:00Z")))
    }

    @Test fun overnightEventAppearsOnBothDays() {
        val days = (9..12).map { event.occursOn(LocalDate.of(2026, 3, it), ZoneId.of("UTC")) }
        assertEquals(listOf(false, true, true, false), days)
    }

    @Test fun monthGridStartsOnTheChosenWeekday() {
        for (first in listOf(DayOfWeek.MONDAY, DayOfWeek.SUNDAY, DayOfWeek.SATURDAY)) {
            val days = monthGrid(YearMonth.of(2026, 3), first)
            assertEquals(42, days.size)
            assertEquals(first, days.first().dayOfWeek)
            assertTrue(LocalDate.of(2026, 3, 1) in days.take(7))
        }
    }

    @Test fun pickingADateKeepsTheTimeInTheChosenZone() {
        // 20:00 UTC is already the next day in Kolkata.
        val start = Instant.parse("2026-03-10T20:00:00Z")
        assertEquals(start, start.withPickedDate(start.toPickerMillis(kolkata), kolkata))
    }

    @Test fun movingTheStartKeepsTheLength() {
        val draft = EventDraft.new(Instant.parse("2026-03-10T10:00:00Z"), 90)
        val moved = draft.startingAt(Instant.parse("2026-03-12T08:00:00Z"))
        assertEquals(90L, moved.minutes)
    }

    @Test fun editingAndUndoingLeavesNoChanges() {
        val original = EventDraft.from(event)
        assertFalse(original.copy(name = "Lunch") == original)
        assertTrue(original.copy(name = "Lunch").copy(name = "Dinner") == original)
    }

    @Test fun savingKeepsTheVenueAndClearsEmptyNotes() {
        val body = EventDraft.from(event.copy(placeId = "W12", notes = "")).toBody()
        assertEquals("W12", body.placeId)
        assertEquals(null, body.notes)
    }

    @Test fun guestNeedsANameAndAnEmail() {
        assertFalse(GuestDraft(name = "Sam", email = "sam@").isValid)
        assertTrue(GuestDraft(name = "Sam", email = "sam@example.com").isValid)
    }

    @Test fun unknownFieldsFromTheServerAreIgnored() {
        val decoded = ApiJson.decodeFromString<Event>(ApiJson.encodeToString(event).dropLast(1) + ",\"extra\":1}")
        assertEquals(event, decoded)
    }
}
