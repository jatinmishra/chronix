'use client';

import { useI18n } from '@/hooks/useI18n';
import { usePreferences } from '@/hooks/usePreferences';
import { wallDate } from '@/lib/datetime';
import { useCallback, useEffect, useState } from 'react';
import { CalendarView } from '@/components/events/CalendarView';
import { EventDetails } from '@/components/events/EventDetails';
import { EventForm } from '@/components/events/EventForm';
import { EventRow } from '@/components/events/EventRow';
import { NextEvent } from '@/components/events/NextEvent';
import { PageHeader } from '@/components/layout/PageHeader';
import { Icon } from '@/components/shared/Icon';
import { Button } from '@/components/ui/Button';
import { Card } from '@/components/ui/Card';
import { useFeedback } from '@/components/ui/Feedback';
import { Input } from '@/components/ui/Input';
import { Modal } from '@/components/ui/Modal';
import { EmptyState, ErrorBanner, Skeleton } from '@/components/ui/States';
import { EventVideoRenderer } from '@/components/video/EventVideoRenderer';
import { useAuth } from '@/hooks/useAuth';
import { apiService, errorMessage } from '@/lib/api';
import { eventStatus, groupByMonth } from '@/lib/events';
import type { Event } from '@/types/api';

type Panel =
    | { kind: 'details' | 'video'; id: string }
    | { kind: 'form'; id?: string; day?: Date }
    | null;

const tabs = [['upcoming', 'Upcoming'], ['past', 'Past'], ['calendar', 'Calendar']] as const;

const greeting = (hour: number) => {
    return hour < 12 ? 'Good morning' : hour < 18 ? 'Good afternoon' : 'Good evening';
};

export default function EventsPage() {
    const { user } = useAuth();
    const { notify, confirm } = useFeedback();
    const { t, locale, timeZone } = useI18n();
    const { openOnCalendar } = usePreferences();
    const [events, setEvents] = useState<Event[] | null>(null);
    const [error, setError] = useState('');
    const [view, setView] = useState<(typeof tabs)[number][0]>(openOnCalendar ? 'calendar' : 'upcoming');
    const [query, setQuery] = useState('');
    const [panel, setPanel] = useState<Panel>(null);

    const load = useCallback(() =>
        apiService.getEvents()
            .then(data => { setEvents(data); setError(''); })
            .catch(err => setError(errorMessage(err))),
    []);

    useEffect(() => { load(); }, [load]);

    const all = [...(events ?? [])].sort((a, b) => a.startDateTime.localeCompare(b.startDateTime));
    const current = all.filter(e => eventStatus(e) !== 'past');
    const past = all.filter(e => eventStatus(e) === 'past').reverse();
    const matches = (e: Event) => e.name.toLowerCase().includes(query.trim().toLowerCase());
    const listed = (view === 'past' ? past : current).filter(matches);
    const selected = all.find(e => e.id === panel?.id);

    const now = wallDate(new Date(), timeZone);
    const stats = [
        { label: 'Upcoming events', value: current.length, icon: 'CalendarClock' },
        { label: 'This month', value: all.filter(e => { const d = wallDate(e.startDateTime, timeZone); return d.getMonth() === now.getMonth() && d.getFullYear() === now.getFullYear(); }).length, icon: 'CalendarDays' },
        { label: 'Guests invited', value: new Set(current.flatMap(e => e.guests?.map(g => g.id) ?? [])).size, icon: 'Users' },
    ] as const;

    const saved = (event: Event) => {
        const isNew = !events?.some(e => e.id === event.id);
        setEvents(list => [...(list ?? []).filter(e => e.id !== event.id), event]);
        notify(isNew ? t('Event created') : t('Changes saved'));
        setView(v => v === 'calendar' ? v : eventStatus(event) === 'past' ? 'past' : 'upcoming');
        setPanel({ kind: 'details', id: event.id });
    };

    const remove = async (event: Event) => {
        setPanel(null);
        const ok = await confirm({ title: t('Delete this event?'), message: t('“{name}” and its guest list will be removed. This cannot be undone.', { name: event.name }), action: t('Delete event') });
        if (!ok) return setPanel({ kind: 'details', id: event.id });
        try {
            await apiService.deleteEvent(event.id);
            setEvents(list => (list ?? []).filter(e => e.id !== event.id));
            notify(t('Event deleted'));
        } catch (err) {
            notify(errorMessage(err), 'error');
        }
    };

    return (
        <>
            <PageHeader
                title={`${t(greeting(now.getHours()))}${user ? `, ${user.name.split(' ')[0]}` : ''}`}
                subtitle={t('Here is what you are hosting.')}
                action={<Button onClick={() => setPanel({ kind: 'form' })}><Icon name="Plus" className="h-4 w-4" />{t('New event')}</Button>}
            />

            {error && <ErrorBanner message={error} onRetry={load} />}

            {events === null ? !error && (
                <div className="space-y-4" aria-label={t('Loading events')}>
                    <Skeleton className="h-52" /><Skeleton className="h-24" /><Skeleton className="h-24" />
                </div>
            ) : (
                <div className="space-y-8">
                    {current[0] && <NextEvent event={current[0]} onSelect={() => setPanel({ kind: 'details', id: current[0].id })} />}

                    <div className="grid grid-cols-3 gap-2 sm:gap-4">
                        {stats.map(stat => (
                            <Card key={stat.label} className="flex items-center justify-center gap-4 p-3 text-center sm:justify-start sm:p-5 sm:text-left">
                                <span className="hidden h-11 w-11 shrink-0 items-center sm:flex justify-center rounded-xl bg-accent text-accent-foreground">
                                    <Icon name={stat.icon} className="h-5 w-5" />
                                </span>
                                <span>
                                    <span className="block text-2xl font-bold leading-tight">{stat.value}</span>
                                    <span className="block text-xs text-muted-foreground sm:text-sm">{t(stat.label)}</span>
                                </span>
                            </Card>
                        ))}
                    </div>

                    <section className="space-y-4">
                        <div className="flex flex-col gap-3 sm:flex-row sm:items-center sm:justify-between">
                            <div className="inline-flex self-start rounded-xl bg-secondary p-1">
                                {tabs.map(([id, label]) => (
                                    <button
                                        key={id}
                                        type="button"
                                        aria-pressed={view === id}
                                        onClick={() => setView(id)}
                                        className={`rounded-lg px-4 py-1.5 text-sm font-medium transition ${view === id ? 'bg-card shadow-sm' : 'text-muted-foreground hover:text-foreground'}`}
                                    >
                                        {t(label)}
                                    </button>
                                ))}
                            </div>
                            <div className="relative sm:w-72">
                                <Icon name="Search" className="pointer-events-none absolute left-3 top-3 h-4 w-4 text-muted-foreground" />
                                <Input aria-label={t('Search events')} placeholder={t('Search events…')} value={query} onChange={e => setQuery(e.target.value)} className="pl-9" />
                            </div>
                        </div>

                        {view === 'calendar' ? (
                            <CalendarView
                                events={all.filter(matches)}
                                onSelect={e => setPanel({ kind: 'details', id: e.id })}
                                onCreate={day => setPanel({ kind: 'form', day })}
                            />
                        ) : listed.length === 0 ? (
                            query
                                ? <EmptyState icon="SearchX" title={t('No matching events')} text={t('Nothing here matches “{query}”.', { query })} />
                                : view === 'past'
                                    ? <EmptyState icon="RotateCcwClock" title={t('No past events')} text={t('Events move here once they end.')} />
                                    : (
                                        <EmptyState icon="CalendarPlus" title={t('Plan your first event')} text={t('Pick a date, choose a place and invite your guests.')}>
                                            <Button onClick={() => setPanel({ kind: 'form' })}>{t('Create event')}</Button>
                                        </EmptyState>
                                    )
                        ) : (
                            groupByMonth(listed, { locale, timeZone }).map(([month, items]) => (
                                <div key={month} className="space-y-3">
                                    <h3 className="pt-2 text-sm font-semibold text-muted-foreground">{month}</h3>
                                    {items.map(event => <EventRow key={event.id} event={event} onSelect={() => setPanel({ kind: 'details', id: event.id })} />)}
                                </div>
                            ))
                        )}
                    </section>
                </div>
            )}

            {panel?.kind === 'details' && selected && (
                <EventDetails
                    key={selected.id}
                    event={selected}
                    onClose={() => setPanel(null)}
                    onEdit={() => setPanel({ kind: 'form', id: selected.id })}
                    onDelete={() => remove(selected)}
                    onInvite={() => setPanel({ kind: 'video', id: selected.id })}
                />
            )}
            {panel?.kind === 'form' && (
                <EventForm
                    event={selected}
                    day={panel.day}
                    onClose={() => setPanel(selected ? { kind: 'details', id: selected.id } : null)}
                    onSaved={saved}
                />
            )}
            {panel?.kind === 'video' && selected && (
                <Modal wide title={t('Video invitation')} onClose={() => setPanel({ kind: 'details', id: selected.id })}>
                    <EventVideoRenderer eventData={selected} />
                </Modal>
            )}
        </>
    );
}
