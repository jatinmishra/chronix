import assert from 'node:assert/strict';
import { test } from 'node:test';
import { dueReminders, reminderKey } from './reminders.ts';

const event = { id: 'a', startDateTime: '2026-03-10T10:00:00Z' };
const at = (time: string) => Date.parse(`2026-03-10T${time}:00Z`);

test('a reminder is due from its lead time until just after the start', () => {
    const due = ['09:29', '09:30', '10:01', '10:05'].map(t => dueReminders([event], 30, new Set(), at(t)).length);
    assert.deepEqual(due, [0, 1, 1, 0]);
});

test('a reminder is shown once', () => {
    assert.equal(dueReminders([event], 30, new Set([reminderKey(event, 30)]), at('09:45')).length, 0);
});
