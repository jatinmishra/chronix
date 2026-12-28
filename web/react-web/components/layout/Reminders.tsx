'use client';

import { useEffect } from 'react';
import { useI18n } from '@/hooks/useI18n';
import { usePreferences } from '@/hooks/usePreferences';
import { apiService } from '@/lib/api';
import { dueReminders, reminderKey } from '@/lib/reminders';

const SENT_KEY = 'chronix:reminders-sent';

/**
 * Browser notifications for upcoming events. There is no push server, so they
 * only appear while Chronix is open in a tab.
 */
export const Reminders = () => {
    const { reminders, reminderLead } = usePreferences();
    const { t, locale, timeZone } = useI18n();

    useEffect(() => {
        if (!reminders || typeof Notification === 'undefined') return;

        const check = async () => {
            if (Notification.permission !== 'granted') return;
            try {
                const events = await apiService.getEvents();
                const sent = new Set<string>(JSON.parse(localStorage.getItem(SENT_KEY) ?? '[]'));
                for (const event of dueReminders(events, reminderLead, sent)) {
                    const key = reminderKey(event, reminderLead);
                    const time = new Date(event.startDateTime).toLocaleTimeString(locale, { hour: 'numeric', minute: '2-digit', timeZone });
                    sent.add(key);
                    localStorage.setItem(SENT_KEY, JSON.stringify([...sent].slice(-100)));
                    // The tag stops a second tab from showing it twice.
                    new Notification(event.name, { body: t('Starts at {time}', { time }), tag: key });
                }
            } catch (error) {
                // Try again on the next tick. Some mobile browsers refuse new Notification().
                console.warn('Could not show reminders', error);
            }
        };

        check();
        const timer = setInterval(check, 60000);
        return () => clearInterval(timer);
    }, [reminders, reminderLead, t, locale, timeZone]);

    return null;
};
