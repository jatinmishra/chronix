'use client';

import { useI18n } from '@/hooks/useI18n';
import { wallDate } from '@/lib/datetime';
import { Icon } from '@/components/shared/Icon';
import { AvatarStack } from '@/components/ui/Avatar';
import { eventStatus, formatTimeRange } from '@/lib/events';
import type { Event } from '@/types/api';
import { StatusBadge } from './StatusBadge';

export const DateTile = ({ date, muted }: { date: string; muted?: boolean }) => {
    const { locale, timeZone } = useI18n();
    const d = new Date(date);
    return (
        <span className={`flex h-14 w-14 shrink-0 flex-col items-center justify-center rounded-xl ${muted ? 'bg-secondary text-muted-foreground' : 'bg-accent text-accent-foreground'}`}>
            <span className="text-[10px] font-semibold uppercase tracking-wider">{d.toLocaleDateString(locale, { month: 'short', timeZone })}</span>
            <span className="font-display text-xl font-bold leading-none">{wallDate(d, timeZone).getDate()}</span>
        </span>
    );
};

export const EventRow = ({ event, onSelect }: { event: Event; onSelect: () => void }) => {
    const { t, locale, timeZone } = useI18n();
    const status = eventStatus(event);
    const guests = event.guests ?? [];
    return (
        <button
            type="button"
            onClick={onSelect}
            className="group flex w-full items-center gap-4 rounded-xl border bg-card p-4 text-left shadow-soft transition hover:border-primary/30 focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring"
        >
            <DateTile date={event.startDateTime} muted={status === 'past'} />
            <span className="min-w-0 flex-1">
                <span className="flex items-center gap-2">
                    <span className="truncate font-semibold">{event.name}</span>
                    {status === 'live' && <StatusBadge status={status} />}
                </span>
                <span className="mt-1 flex flex-wrap items-center gap-x-3 text-sm text-muted-foreground">
                    <span>{new Date(event.startDateTime).toLocaleDateString(locale, { weekday: 'short', timeZone })} · {formatTimeRange(event, { locale, timeZone })}</span>
                    {event.placeId && <span className="inline-flex items-center gap-1"><Icon name="MapPin" className="h-3.5 w-3.5" />{t('Has location')}</span>}
                </span>
            </span>
            <span className="hidden sm:block">
                {guests.length > 0
                    ? <AvatarStack names={guests.map(g => g.name)} />
                    : <span className="text-xs text-muted-foreground">{t('No guests yet')}</span>}
            </span>
            <Icon name="ChevronRight" className="h-4 w-4 shrink-0 text-muted-foreground transition group-hover:translate-x-0.5 group-hover:text-primary" />
        </button>
    );
};
