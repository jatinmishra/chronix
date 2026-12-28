'use client';

import { useI18n } from '@/hooks/useI18n';
import { useEffect, useState } from 'react';
import { Icon } from '@/components/shared/Icon';
import { Avatar } from '@/components/ui/Avatar';
import { Button } from '@/components/ui/Button';
import { Modal } from '@/components/ui/Modal';
import { apiService } from '@/lib/api';
import { eventStatus, formatLongDate, formatTimeRange } from '@/lib/events';
import type { Event, PlaceDetails } from '@/types/api';
import { StatusBadge } from './StatusBadge';

/** Mount with key={event.id} so the location state belongs to one event. */
export const EventDetails = ({ event, onClose, onEdit, onDelete, onInvite }:
    { event: Event; onClose: () => void; onEdit: () => void; onDelete: () => void; onInvite: () => void }) => {
    const [place, setPlace] = useState<PlaceDetails | 'error' | null>(null);

    useEffect(() => {
        if (event.placeId) apiService.getPlaceDetails(event.placeId).then(setPlace).catch(() => setPlace('error'));
    }, [event.placeId]);

    const { t, locale, timeZone } = useI18n();
    const guests = event.guests ?? [];

    return (
        <Modal
            variant="drawer"
            title={t('Event details')}
            onClose={onClose}
            footer={<>
                <Button variant="ghost" onClick={onDelete} className="hover:text-destructive"><Icon name="Trash" className="h-4 w-4" />{t('Delete')}</Button>
                <Button onClick={onEdit}><Icon name="Pencil" className="h-4 w-4" />{t('Edit event')}</Button>
            </>}
        >
            <StatusBadge status={eventStatus(event)} />
            <h3 className="mt-3 break-words text-2xl font-bold">{event.name}</h3>

            <dl className="mt-6 space-y-4 text-sm">
                <Row icon="Calendar" label={t('When')}>
                    <p className="font-medium">{formatLongDate(event.startDateTime, { locale, timeZone })}</p>
                    <p className="text-muted-foreground">{formatTimeRange(event, { locale, timeZone })}</p>
                </Row>
                <Row icon="MapPin" label={t('Where')}>
                    {!event.placeId && <p className="text-muted-foreground">{t('No location set')}</p>}
                    {event.placeId && place === null && <p className="text-muted-foreground">{t('Loading location…')}</p>}
                    {place === 'error' && <p className="text-muted-foreground">{t('Could not load the location')}</p>}
                    {place && place !== 'error' && <>
                        <p className="font-medium">{place.name}</p>
                        <p className="text-muted-foreground">{place.formattedAddress}</p>
                        <a
                            className="mt-1 inline-flex items-center gap-1 font-medium text-primary hover:underline"
                            href={`https://www.openstreetmap.org/?mlat=${place.latitude}&mlon=${place.longitude}#map=17/${place.latitude}/${place.longitude}`}
                            target="_blank"
                            rel="noreferrer"
                        >
                            {t('Open in map')} <Icon name="ExternalLink" className="h-3.5 w-3.5" />
                        </a>
                    </>}
                </Row>
                {event.notes && <Row icon="TextAlignStart" label={t('Notes')}><p className="whitespace-pre-wrap break-words">{event.notes}</p></Row>}
            </dl>

            <button
                type="button"
                onClick={onInvite}
                className="mt-6 flex w-full items-center gap-3 rounded-xl border bg-accent/60 p-4 text-left transition hover:bg-accent focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring"
            >
                <Icon name="Clapperboard" className="h-5 w-5 text-primary" />
                <span className="flex-1">
                    <span className="block text-sm font-semibold">{t('Video invitation')}</span>
                    <span className="block text-xs text-muted-foreground">{t('Preview an animated invite for this event')}</span>
                </span>
                <Icon name="ChevronRight" className="h-4 w-4 text-muted-foreground" />
            </button>

            <h4 className="mb-2 mt-8 text-sm font-semibold">{t('Guest list')} <span className="font-normal text-muted-foreground">({guests.length})</span></h4>
            {guests.length === 0 && <p className="text-sm text-muted-foreground">{t('No one is invited yet. Edit the event to add guests.')}</p>}
            <ul className="divide-y">
                {guests.map(guest => (
                    <li key={guest.id} className="flex items-center gap-3 py-2.5">
                        <Avatar name={guest.name} />
                        <span className="min-w-0">
                            <span className="block truncate text-sm font-medium">{guest.name}</span>
                            <span className="block truncate text-xs text-muted-foreground">{guest.email}</span>
                        </span>
                    </li>
                ))}
            </ul>
        </Modal>
    );
};

const Row = ({ icon, label, children }:
    { icon: React.ComponentProps<typeof Icon>['name']; label: string; children: React.ReactNode }) => (
    <div className="flex gap-3">
        <dt>
            <span className="flex h-9 w-9 items-center justify-center rounded-lg bg-secondary text-muted-foreground">
                <Icon name={icon} className="h-4 w-4" />
            </span>
            <span className="sr-only">{label}</span>
        </dt>
        <dd className="min-w-0 flex-1 pt-0.5">{children}</dd>
    </div>
);
