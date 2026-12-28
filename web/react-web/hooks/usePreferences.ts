'use client';

import { useSyncExternalStore } from 'react';
import { defaultPreferences, parsePreferences, PREFERENCES_KEY, type Preferences } from '@/lib/preferences';

const listeners = new Set<() => void>();
let raw: string | null | undefined;
let current = defaultPreferences;

// Storage can throw when the browser blocks it; keep working with what is in memory.
const read = () => {
    try {
        return localStorage.getItem(PREFERENCES_KEY);
    } catch {
        return raw ?? null;
    }
};

export const getPreferences = (): Preferences => {
    const next = read();
    if (next !== raw) {
        raw = next;
        current = parsePreferences(next);
    }
    return current;
};

export const savePreferences = (change: Partial<Preferences>) => {
    current = { ...getPreferences(), ...change };
    raw = JSON.stringify(current);
    try {
        localStorage.setItem(PREFERENCES_KEY, raw);
    } catch { /* The choice lasts until the page is closed. */ }
    listeners.forEach(listener => listener());
};

const subscribe = (listener: () => void) => {
    listeners.add(listener);
    window.addEventListener('storage', listener); // Changes made in another tab.
    return () => {
        listeners.delete(listener);
        window.removeEventListener('storage', listener);
    };
};

export const usePreferences = () => useSyncExternalStore(subscribe, getPreferences, () => defaultPreferences);
