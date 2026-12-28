'use client';

import { useI18n } from '@/hooks/useI18n';
import { usePreferences } from '@/hooks/usePreferences';
import { wallDate } from '@/lib/datetime';
import { useState } from 'react';
import { Icon } from '@/components/shared/Icon';
import { Button } from '@/components/ui/Button';
import { Card } from '@/components/ui/Card';
import { eventStatus, monthGrid, occursOn } from '@/lib/events';
import type { Event } from '@/types/api';

export const CalendarView = ({ events, onSelect, onCreate }:
    { events: Event[]; onSelect: (event: Event) => void; onCreate: (day: Date) => void }) => {
    const { t, locale, timeZone } = useI18n();
    const { weekStart } = usePreferences();
    const now = () => wallDate(new Date(), timeZone);
    const [month, setMonth] = useState(now);
    const today = now().toDateString();
    const days = monthGrid(month, weekStart);
    const shift = (by: number) => setMonth(m => new Date(m.getFullYear(), m.getMonth() + by, 1));

    return (
        <Card className="overflow-hidden">
            <div className="flex items-center justify-between px-4 py-3">
                <h2 className="text-lg font-semibold">{month.toLocaleDateString(locale, { month: 'long', year: 'numeric' })}</h2>
                <div className="flex items-center gap-1">
                    <Button variant="ghost" size="icon" aria-label={t('Previous month')} onClick={() => shift(-1)}><Icon name="ChevronLeft" className="h-4 w-4" /></Button>
                    <Button variant="secondary" size="sm" onClick={() => setMonth(now())}>{t('Today')}</Button>
                    <Button variant="ghost" size="icon" aria-label={t('Next month')} onClick={() => shift(1)}><Icon name="ChevronRight" className="h-4 w-4" /></Button>
                </div>
            </div>
            <div className="grid grid-cols-7 border-t bg-background text-center text-xs font-medium text-muted-foreground">
                {days.slice(0, 7).map(d => <div key={d.getDay()} className="py-2">{d.toLocaleDateString(locale, { weekday: 'short' })}</div>)}
            </div>
            <div className="grid grid-cols-7 gap-px bg-border">
                {days.map(day => {
                    const onDay = events.filter(e => occursOn(e, day, timeZone));
                    const inMonth = day.getMonth() === month.getMonth();
                    return (
                        <div key={day.toISOString()} className={`min-h-20 min-w-0 p-1.5 sm:min-h-28 ${inMonth ? 'bg-card' : 'bg-background text-muted-foreground'}`}>
                            <button
                                type="button"
                                onClick={() => onCreate(day)}
                                aria-label={t('New event on {date}', { date: day.toLocaleDateString(locale, { dateStyle: 'long' }) })}
                                className={`flex h-6 w-6 items-center justify-center rounded-full text-xs font-medium hover:bg-accent ${day.toDateString() === today ? 'bg-primary text-white hover:bg-primary' : ''}`}
                            >
                                {day.getDate()}
                            </button>
                            <div className="mt-1 space-y-1">
                                {onDay.slice(0, 3).map(event => (
                                    <button
                                        key={event.id}
                                        type="button"
                                        onClick={() => onSelect(event)}
                                        title={event.name}
                                        className={`block w-full truncate rounded-md px-1.5 py-0.5 text-left text-[11px] font-medium sm:text-xs ${eventStatus(event) === 'past' ? 'bg-secondary text-muted-foreground' : 'bg-accent text-accent-foreground hover:bg-accent/70'}`}
                                    >
                                        {event.name}
                                    </button>
                                ))}
                                {onDay.length > 3 && <p className="px-1.5 text-[11px] text-muted-foreground">{t('+{count} more', { count: onDay.length - 3 })}</p>}
                            </div>
                        </div>
                    );
                })}
            </div>
        </Card>
    );
};
