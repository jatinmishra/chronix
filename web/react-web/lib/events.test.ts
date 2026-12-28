import assert from 'node:assert/strict';
import { test } from 'node:test';
import { eventStatus, groupByMonth, monthGrid, occursOn } from './events.ts';

const event = { startDateTime: '2026-03-10T10:00:00', endDateTime: '2026-03-11T09:00:00' };

test('status follows the clock', () => {
    assert.equal(eventStatus(event, new Date('2026-03-09T00:00:00')), 'upcoming');
    assert.equal(eventStatus(event, new Date('2026-03-10T12:00:00')), 'live');
    assert.equal(eventStatus(event, new Date('2026-03-12T00:00:00')), 'past');
});

test('the month grid starts on a Monday and covers six weeks', () => {
    const days = monthGrid(new Date(2026, 2, 15));
    assert.equal(days.length, 42);
    assert.equal(days[0].getDay(), 1);
    assert.equal(days[0].getDate(), 23);
});

test('an overnight event appears on both days', () => {
    assert.deepEqual([9, 10, 11, 12].map(d => occursOn(event, new Date(2026, 2, d))), [false, true, true, false]);
});

test('events are grouped by month in order', () => {
    const groups = groupByMonth([event, { startDateTime: '2026-04-01T10:00:00' }]);
    assert.deepEqual(groups.map(([label]) => label), ['March 2026', 'April 2026']);
});
