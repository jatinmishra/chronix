import assert from 'node:assert/strict';
import { test } from 'node:test';
import { fromDateTimeLocal, toApiDate, toDateTimeLocal, wallDate } from './datetime.ts';

test('editing and saving an event keeps its time', () => {
    for (const time of ['2026-03-01T09:30:00Z', '2026-07-15T23:45:00Z']) {
        assert.equal(toApiDate(toDateTimeLocal(time)), time);
    }
});

test('an invalid date gives an empty field', () => {
    assert.equal(toDateTimeLocal('nonsense'), '');
});

test('a clock reading is read in the chosen time zone', () => {
    assert.equal(toApiDate(fromDateTimeLocal('2026-01-15T18:00', 'Asia/Kolkata')), '2026-01-15T12:30:00Z');
    assert.equal(toApiDate(fromDateTimeLocal('2026-07-15T18:00', 'America/New_York')), '2026-07-15T22:00:00Z');
    assert.equal(toDateTimeLocal('2026-07-15T22:00:00Z', 'America/New_York'), '2026-07-15T18:00');
});

test('the calendar day follows the time zone', () => {
    assert.equal(wallDate('2026-03-10T22:00:00Z', 'Asia/Tokyo').getDate(), 11);
});
