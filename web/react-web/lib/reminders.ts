import type { Event } from '@/types/api';

/** How long after its due time a reminder is still worth showing. Hidden tabs run timers late. */
const GRACE = 2 * 60000;

export const reminderKey = (event: Pick<Event, 'id' | 'startDateTime'>, lead: number) =>
    `${event.id}|${event.startDateTime}|${lead}`;

export const dueReminders = <T extends Pick<Event, 'id' | 'startDateTime'>>(events: T[], lead: number, sent: ReadonlySet<string>, now = Date.now()) =>
    events.filter(event => {
        const start = new Date(event.startDateTime).getTime();
        return now >= start - lead * 60000 && now <= start + GRACE && !sent.has(reminderKey(event, lead));
    });
