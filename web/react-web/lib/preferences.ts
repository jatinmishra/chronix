/** Choices kept in this browser. They are not synced to the account. */
export interface Preferences {
    theme: 'system' | 'light' | 'dark';
    language: 'auto' | 'en' | 'es' | 'hi';
    /** IANA name, or '' to follow the device. */
    timeZone: string;
    /** 0 is Sunday, as in Date.getDay(). */
    weekStart: 0 | 1 | 6;
    /** Minutes. */
    duration: number;
    openOnCalendar: boolean;
    reminders: boolean;
    /** Minutes before the start. */
    reminderLead: number;
    /** How the app talks to the server. */
    protocol: 'rest' | 'graphql';
}

export const PREFERENCES_KEY = 'chronix:preferences';

export const defaultPreferences: Preferences = {
    theme: 'system', language: 'auto', timeZone: '', weekStart: 1,
    duration: 60, openOnCalendar: false, reminders: false, reminderLead: 30,
    protocol: 'rest',
};

const isTimeZone = (value: unknown) => {
    if (typeof value !== 'string') return false;
    try {
        new Intl.DateTimeFormat('en', { timeZone: value || undefined });
        return true;
    } catch {
        return false;
    }
};

/** Anything missing or invalid falls back to its default. */
export const parsePreferences = (json: string | null): Preferences => {
    let stored: Partial<Record<keyof Preferences, unknown>> = {};
    try {
        stored = JSON.parse(json ?? '{}') ?? {};
    } catch { /* A damaged value is the same as none. */ }

    const pick = <K extends keyof Preferences>(key: K, valid: (value: unknown) => boolean) =>
        (valid(stored[key]) ? stored[key] : defaultPreferences[key]) as Preferences[K];
    const oneOf = (...options: unknown[]) => (value: unknown) => options.includes(value);
    const isBoolean = (value: unknown) => typeof value === 'boolean';

    return {
        theme: pick('theme', oneOf('system', 'light', 'dark')),
        language: pick('language', oneOf('auto', 'en', 'es', 'hi')),
        timeZone: pick('timeZone', isTimeZone),
        weekStart: pick('weekStart', oneOf(0, 1, 6)),
        duration: pick('duration', oneOf(30, 60, 90, 120, 180)),
        openOnCalendar: pick('openOnCalendar', isBoolean),
        reminders: pick('reminders', isBoolean),
        reminderLead: pick('reminderLead', oneOf(0, 10, 30, 60, 1440)),
        protocol: pick('protocol', oneOf('rest', 'graphql')),
    };
};
