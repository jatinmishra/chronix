// A time zone of undefined means the device's own.
const pad = (value: number) => String(value).padStart(2, '0');

/** The clock reading of an instant in a time zone. */
const parts = (date: Date, timeZone?: string) => {
    const format = new Intl.DateTimeFormat('en-US', {
        timeZone, hourCycle: 'h23',
        year: 'numeric', month: 'numeric', day: 'numeric', hour: 'numeric', minute: 'numeric',
    });
    const read = Object.fromEntries(format.formatToParts(date).map(p => [p.type, Number(p.value)]));
    return [read.year, read.month, read.day, read.hour, read.minute] as const;
};

/**
 * A Date whose local fields (getDate, getHours…) show the time in the given zone.
 * Use it for calendar arithmetic only: it is not the same instant.
 */
export const wallDate = (value: string | Date, timeZone?: string) => {
    const [year, month, day, hour, minute] = parts(new Date(value), timeZone);
    return new Date(year, month - 1, day, hour, minute);
};

/** Formats an instant for <input type="datetime-local">, which holds a clock reading, not UTC. */
export const toDateTimeLocal = (value: string | Date, timeZone?: string): string => {
    const date = new Date(value);
    if (Number.isNaN(date.getTime())) return '';
    const [year, month, day, hour, minute] = parts(date, timeZone);
    return `${year}-${pad(month)}-${pad(day)}T${pad(hour)}:${pad(minute)}`;
};

/** The instant at which clocks in the zone read this input value. */
export const fromDateTimeLocal = (local: string, timeZone?: string): Date => {
    const reading = Date.parse(`${local}Z`);
    if (!timeZone || Number.isNaN(reading)) return new Date(local);
    const offset = (instant: number) => Date.parse(`${toDateTimeLocal(new Date(instant), timeZone)}Z`) - instant;
    // Two passes settle the offset on either side of a daylight-saving change.
    return new Date(reading - offset(reading - offset(reading)));
};

/** ISO 8601 without milliseconds, which is what the API's date decoder accepts. */
export const toApiDate = (value: string | Date): string =>
    new Date(value).toISOString().replace(/\.\d{3}Z$/, 'Z');
