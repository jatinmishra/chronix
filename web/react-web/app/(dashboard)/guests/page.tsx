'use client';

import { useI18n } from '@/hooks/useI18n';
import { useCallback, useEffect, useState } from 'react';
import { GuestForm } from '@/components/guests/GuestForm';
import { PageHeader } from '@/components/layout/PageHeader';
import { Icon } from '@/components/shared/Icon';
import { Avatar } from '@/components/ui/Avatar';
import { Button } from '@/components/ui/Button';
import { Card } from '@/components/ui/Card';
import { Input } from '@/components/ui/Input';
import { EmptyState, ErrorBanner, Skeleton } from '@/components/ui/States';
import { apiService, errorMessage } from '@/lib/api';
import type { Event, Guest } from '@/types/api';

export default function GuestsPage() {
    const [data, setData] = useState<{ guests: Guest[]; events: Event[] } | null>(null);
    const [error, setError] = useState('');
    const [query, setQuery] = useState('');
    const [editing, setEditing] = useState<{ guest?: Guest } | null>(null);
    const { t } = useI18n();

    const load = useCallback(() =>
        Promise.all([apiService.getGuests(), apiService.getEvents()])
            .then(([guests, events]) => { setData({ guests, events }); setError(''); })
            .catch(err => setError(errorMessage(err))),
    []);

    useEffect(() => { load(); }, [load]);

    const guests = data?.guests ?? [];
    const matches = guests.filter(g => `${g.name} ${g.email} ${g.phone ?? ''}`.toLowerCase().includes(query.trim().toLowerCase()));
    const invitations = (id: string) => data?.events.filter(e => e.guests?.some(g => g.id === id)).length ?? 0;
    const addButton = <Button onClick={() => setEditing({})}><Icon name="UserPlus" className="h-4 w-4" />{t('Add guest')}</Button>;

    return (
        <>
            <PageHeader
                title={t('Guests')}
                subtitle={!data ? t('Your guest directory') : guests.length === 1 ? t('1 person in your directory') : t('{count} people in your directory', { count: guests.length })}
                action={addButton}
            />
            {error && <ErrorBanner message={error} onRetry={load} />}

            {data === null ? !error && <Skeleton className="h-64" /> : guests.length === 0 ? (
                <EmptyState icon="Users" title={t('No guests yet')} text={t('Add the people you invite, then pick them when you plan an event.')}>{addButton}</EmptyState>
            ) : (
                <>
                    <div className="relative mb-4 sm:max-w-sm">
                        <Icon name="Search" className="pointer-events-none absolute left-3 top-3 h-4 w-4 text-muted-foreground" />
                        <Input aria-label={t('Search guests')} placeholder={t('Search name, email or phone…')} value={query} onChange={e => setQuery(e.target.value)} className="pl-9" />
                    </div>
                    {matches.length === 0 ? (
                        <EmptyState icon="SearchX" title={t('No matching guests')} text={t('Nothing matches “{query}”.', { query })} />
                    ) : (
                        <Card>
                            <ul className="divide-y">
                                {matches.map(guest => (
                                    <li key={guest.id}>
                                        <button
                                            type="button"
                                            onClick={() => setEditing({ guest })}
                                            className="group flex w-full items-center gap-4 px-4 py-3.5 text-left transition first:rounded-t-2xl hover:bg-background focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-inset focus-visible:ring-ring sm:px-5"
                                        >
                                            <Avatar name={guest.name} className="h-10 w-10 text-sm" />
                                            <span className="min-w-0 flex-1">
                                                <span className="block truncate font-medium">{guest.name}</span>
                                                <span className="block truncate text-sm text-muted-foreground">{guest.email}</span>
                                            </span>
                                            <span className="hidden w-36 truncate text-sm text-muted-foreground md:block">{guest.phone || '—'}</span>
                                            <span className="hidden rounded-full bg-secondary px-2.5 py-1 text-xs font-medium text-muted-foreground sm:block">
                                                {invitations(guest.id) === 1 ? t('1 event') : t('{count} events', { count: invitations(guest.id) })}
                                            </span>
                                            <Icon name="Pencil" className="h-4 w-4 text-muted-foreground group-hover:text-primary" />
                                        </button>
                                    </li>
                                ))}
                            </ul>
                        </Card>
                    )}
                </>
            )}
            {editing && <GuestForm guest={editing.guest} onClose={() => setEditing(null)} onSaved={() => { setEditing(null); load(); }} />}
        </>
    );
}
