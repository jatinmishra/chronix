'use client';

import { useI18n } from '@/hooks/useI18n';
import { Button } from '@/components/ui/Button';
import { Icon } from '@/components/shared/Icon';
import { eventStatus, formatLongDate, formatTimeRange, timeUntil } from '@/lib/events';
import type { Event } from '@/types/api';

/** The one thing the host most likely came to check. */
export const NextEvent = ({ event, onSelect }: { event: Event; onSelect: () => void }) => {
    const { t, locale, timeZone } = useI18n();
    const live = eventStatus(event) === 'live';
    const guests = event.guests?.length ?? 0;
    return (
        <section className="rounded-xl border bg-card p-6 shadow-soft">
            <p className={`inline-flex items-center gap-2 text-xs font-semibold uppercase tracking-wide ${live ? 'text-emerald-600 dark:text-emerald-400' : 'text-primary dark:text-accent-foreground'}`}>
                {live && <span className="h-1.5 w-1.5 animate-pulse rounded-full bg-emerald-500" />}
                {live ? t('Happening now') : t('Next event · {when}', { when: timeUntil(event.startDateTime, locale) })}
            </p>
            <div className="mt-2 flex flex-col gap-4 sm:flex-row sm:items-end sm:justify-between">
                <div className="min-w-0">
                    <h2 className="break-words text-xl font-semibold sm:text-2xl">{event.name}</h2>
                    <div className="mt-2 flex flex-wrap gap-x-6 gap-y-2 text-sm text-muted-foreground">
                        <span className="inline-flex items-center gap-2"><Icon name="Calendar" className="h-4 w-4" />{formatLongDate(event.startDateTime, { locale, timeZone })}</span>
                        <span className="inline-flex items-center gap-2"><Icon name="Clock" className="h-4 w-4" />{formatTimeRange(event, { locale, timeZone })}</span>
                        <span className="inline-flex items-center gap-2"><Icon name="Users" className="h-4 w-4" />{guests === 1 ? t('1 guest') : t('{count} guests', { count: guests })}</span>
                    </div>
                </div>
                <Button variant="secondary" onClick={onSelect} className="shrink-0 self-start sm:self-auto">
                    {t('View details')} <Icon name="ArrowRight" className="ml-2 h-4 w-4" />
                </Button>
            </div>
        </section>
    );
};
