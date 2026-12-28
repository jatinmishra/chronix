'use client';

import { useEffect } from 'react';
import { useI18n } from '@/hooks/useI18n';
import { usePreferences } from '@/hooks/usePreferences';

/** Applies the theme and language to the document. */
export const PreferenceEffects = () => {
    const { theme } = usePreferences();
    const { language } = useI18n();

    useEffect(() => {
        const system = window.matchMedia('(prefers-color-scheme: dark)');
        const apply = () => document.documentElement.classList.toggle('dark', theme === 'dark' || (theme === 'system' && system.matches));
        apply();
        system.addEventListener('change', apply);
        return () => system.removeEventListener('change', apply);
    }, [theme]);

    useEffect(() => { document.documentElement.lang = language; }, [language]);

    return null;
};
