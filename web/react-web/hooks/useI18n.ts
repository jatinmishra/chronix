'use client';

import { useMemo, useSyncExternalStore } from 'react';
import { translate, type Key, type Language } from '@/lib/i18n';
import { usePreferences } from './usePreferences';

const subscribe = (listener: () => void) => {
    window.addEventListener('languagechange', listener);
    return () => window.removeEventListener('languagechange', listener);
};

/** The translator, plus how to format dates and times for this person. */
export const useI18n = () => {
    const preferences = usePreferences();
    const device = useSyncExternalStore(subscribe, () => navigator.language, () => 'en');

    return useMemo(() => {
        const wanted = preferences.language === 'auto' ? device.split('-')[0] : preferences.language;
        const language: Language = wanted === 'es' || wanted === 'hi' ? wanted : 'en';
        // Keep the device's regional habits when it speaks the same language.
        const locale = device.split('-')[0] === language ? device : language;
        return {
            language,
            locale,
            timeZone: preferences.timeZone || undefined,
            t: (key: Key, values?: Record<string, string | number>) => translate(language, key, values),
        };
    }, [preferences.language, preferences.timeZone, device]);
};
