import type { Event } from '@/types/api';
import { wallDate } from './datetime.ts';

export type EventStatus = 'live' | 'upcoming' | 'past';

export const eventStatus = (event: Pick<Event, 'startDateTime' | 'endDateTime'>, now = new Date()): EventStatus => {
    if (now > new Date(event.endDateTime)) return 'past';
    return now >= new Date(event.startDateTime) ? 'live' : 'upcoming';
};

export interface DateStyle {
    locale?: string;
    /** Undefined means the device's own. */
    timeZone?: string;
}

export const formatTimeRange = (event: Pick<Event, 'startDateTime' | 'endDateTime'>, { locale, timeZone }: DateStyle = {}) => {
    const start = new Date(event.startDateTime);
    const end = new Date(event.endDateTime);
    const time = (d: Date) => d.toLocaleTimeString(locale, { hour: 'numeric', minute: '2-digit', timeZone });
    const sameDay = wallDate(start, timeZone).toDateString() === wallDate(end, timeZone).toDateString();
    const endDay = sameDay ? '' : `${end.toLocaleDateString(locale, { day: 'numeric', month: 'short', timeZone })}, `;
    return `${time(start)} – ${endDay}${time(end)}`;
};

export const formatLongDate = (value: string | Date, { locale, timeZone }: DateStyle = {}) =>
    new Date(value).toLocaleDateString(locale, { weekday: 'long', day: 'numeric', month: 'long', year: 'numeric', timeZone });

/** "in 3 days", "tomorrow", "in 2 hours". */
export const timeUntil = (value: string, locale = 'en', now = new Date()) => {
    const format = new Intl.RelativeTimeFormat(locale, { numeric: 'auto' });
    const minutes = Math.round((new Date(value).getTime() - now.getTime()) / 60000);
    if (Math.abs(minutes) < 60) return format.format(minutes, 'minute');
    if (Math.abs(minutes) < 24 * 60) return format.format(Math.round(minutes / 60), 'hour');
    return format.format(Math.round(minutes / (24 * 60)), 'day');
};

/** Groups events (already sorted) under a month heading such as "December 2026". */
export const groupByMonth = <T extends Pick<Event, 'startDateTime'>>(events: T[], { locale = 'en', timeZone }: DateStyle = {}) => {
    const groups = new Map<string, T[]>();
    for (const event of events) {
        const label = new Date(event.startDateTime).toLocaleDateString(locale, { month: 'long', year: 'numeric', timeZone });
        groups.set(label, [...(groups.get(label) ?? []), event]);
    }
    return [...groups];
};

/** The six weeks shown for a month. weekStart is a Date.getDay() number. */
export const monthGrid = (month: Date, weekStart = 1) => {
    const first = new Date(month.getFullYear(), month.getMonth(), 1);
    const offset = (first.getDay() - weekStart + 7) % 7;
    return Array.from({ length: 42 }, (_, i) => new Date(first.getFullYear(), first.getMonth(), 1 - offset + i));
};

/** True if any part of the event falls on that day in the time zone. */
export const occursOn = (event: Pick<Event, 'startDateTime' | 'endDateTime'>, day: Date, timeZone?: string) => {
    const next = new Date(day.getFullYear(), day.getMonth(), day.getDate() + 1);
    return wallDate(event.startDateTime, timeZone) < next && wallDate(event.endDateTime, timeZone) > day;
};
