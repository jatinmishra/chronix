'use client';

import { useRouter } from 'next/navigation';
import { useDiscardGuard } from '@/hooks/useDiscardGuard';
import { useI18n } from '@/hooks/useI18n';
import { usePreferences } from '@/hooks/usePreferences';
import { useEffect, useRef, useState } from 'react';
import { GuestPicker } from '@/components/guests/GuestPicker';
import { PlaceSearchInput } from '@/components/shared/PlaceSearchInput';
import { Button } from '@/components/ui/Button';
import { Field, Input } from '@/components/ui/Input';
import { Modal } from '@/components/ui/Modal';
import { Textarea } from '@/components/ui/Textarea';
import { apiService, errorMessage } from '@/lib/api';
import { fromDateTimeLocal, toApiDate, toDateTimeLocal } from '@/lib/datetime';
import type { Event, Guest } from '@/types/api';

const HOUR = 60 * 60 * 1000;

/** A sensible default: the next full hour, or 6 pm on a day picked in the calendar. */
const defaultStart = (day: Date | undefined, timeZone?: string) => {
    // A calendar day already carries the date in the chosen time zone.
    if (day) return toDateTimeLocal(new Date(day.getFullYear(), day.getMonth(), day.getDate(), 18));
    const thisHour = `${toDateTimeLocal(new Date(), timeZone).slice(0, 14)}00`;
    return toDateTimeLocal(new Date(fromDateTimeLocal(thisHour, timeZone).getTime() + HOUR), timeZone);
};

const signature = (...fields: unknown[]) => JSON.stringify(fields);

export const EventForm = ({ event, day, onClose, onSaved }:
    { event?: Event; day?: Date; onClose: () => void; onSaved: (event: Event) => void }) => {
    const { t, timeZone } = useI18n();
    const { duration } = usePreferences();
    const router = useRouter();
    // What the editor opened with, to tell whether anything has changed.
    const [initial] = useState(() => {
        const start = event ? toDateTimeLocal(event.startDateTime, timeZone) : defaultStart(day, timeZone);
        const end = toDateTimeLocal(event?.endDateTime ?? new Date(fromDateTimeLocal(start, timeZone).getTime() + duration * 60000), timeZone);
        return { start, end, guestIds: (event?.guests?.map(g => g.id) ?? []).sort(), placeId: event?.placeId ?? null };
    });
    const [name, setName] = useState(event?.name ?? '');
    const [notes, setNotes] = useState(event?.notes ?? '');
    const [start, setStart] = useState(initial.start);
    const [end, setEnd] = useState(initial.end);
    const [guests, setGuests] = useState<Guest[]>([]);
    const [selected, setSelected] = useState(() => new Set(initial.guestIds));
    const [placeId, setPlaceId] = useState(initial.placeId);
    const [place, setPlace] = useState('');
    const [error, setError] = useState('');
    const [isSaving, setIsSaving] = useState(false);

    const isDirty = signature(name, notes, start, end, [...selected].sort(), placeId)
        !== signature(event?.name ?? '', event?.notes ?? '', initial.start, initial.end, initial.guestIds, initial.placeId)
        // Text typed into the location box without picking a result.
        || (!placeId && place.trim() !== '');
    const confirmLeave = useDiscardGuard(isDirty);
    const close = async () => { if (await confirmLeave()) onClose(); };
    const addGuests = async () => { if (await confirmLeave()) router.push('/guests'); };

    useEffect(() => {
        apiService.getGuests().then(setGuests).catch(err => setError(errorMessage(err)));
        if (event?.placeId) {
            apiService.getPlaceDetails(event.placeId)
                // Do not overwrite anything typed while this was loading.
                .then(d => setPlace(current => current || d.formattedAddress))
                .catch(() => setPlace(current => current || t('Saved location (address unavailable)')));
        }
    // The translation of the fallback text is not worth a second request.
    // eslint-disable-next-line react-hooks/exhaustive-deps
    }, [event?.placeId]);

    // Moving the start keeps the event's length. While a year is being typed it passes
    // through values like 0002, so only complete ones count.
    const at = (local: string) => fromDateTimeLocal(local, timeZone).getTime();
    const isComplete = (local: string) => local >= '1000';
    const length = useRef(isComplete(initial.start) ? at(initial.end) - at(initial.start) : 0);
    const changeStart = (value: string) => {
        setStart(value);
        if (isComplete(value) && length.current > 0) setEnd(toDateTimeLocal(new Date(at(value) + length.current), timeZone));
    };
    const changeEnd = (value: string) => {
        setEnd(value);
        if (isComplete(value) && isComplete(start) && at(value) > at(start)) length.current = at(value) - at(start);
    };

    const toggle = (id: string) => setSelected(current => {
        const next = new Set(current);
        if (!next.delete(id)) next.add(id);
        return next;
    });

    const submit = async (e: React.FormEvent) => {
        e.preventDefault();
        // An untouched time keeps its exact instant, even in the hour a clock change repeats.
        const startsAt = event && start === initial.start ? new Date(event.startDateTime) : fromDateTimeLocal(start, timeZone);
        const endsAt = event && end === initial.end ? new Date(event.endDateTime) : fromDateTimeLocal(end, timeZone);
        if (endsAt <= startsAt) {
            setError(t('The event must end after it starts.'));
            return;
        }
        // Saving now would drop the typed text and remove any location already saved.
        if (!placeId && place.trim()) {
            setError(t('Pick a search result for the location, or clear it.'));
            return;
        }
        setError('');
        setIsSaving(true);
        const data = {
            name: name.trim(), notes, placeId,
            startDateTime: toApiDate(startsAt), endDateTime: toApiDate(endsAt),
            guestIDs: [...selected],
        };
        try {
            onSaved(event ? await apiService.updateEvent(event.id, data) : await apiService.createEvent(data));
        } catch (err) {
            setError(errorMessage(err));
            setIsSaving(false);
        }
    };

    return (
        <Modal
            variant="drawer"
            title={event ? t('Edit event') : t('New event')}
            onClose={close}
            footer={<>
                <p role="alert" className="text-sm text-destructive">{error}</p>
                <div className="ml-auto flex gap-2">
                    <Button variant="secondary" onClick={close}>{t('Cancel')}</Button>
                    <Button type="submit" form="event-form" disabled={isSaving}>
                        {isSaving ? t('Saving…') : event ? t('Save changes') : t('Create event')}
                    </Button>
                </div>
            </>}
        >
            <form id="event-form" onSubmit={submit} className="space-y-5">
                <Field label={t('Event name')}>
                    <Input value={name} onChange={e => setName(e.target.value)} placeholder={t('Team offsite, birthday dinner…')} maxLength={200} required data-autofocus />
                </Field>
                <div className="grid gap-4 sm:grid-cols-2">
                    <Field label={t('Starts')}><Input type="datetime-local" value={start} onChange={e => changeStart(e.target.value)} required /></Field>
                    <Field label={t('Ends')}><Input type="datetime-local" value={end} onChange={e => changeEnd(e.target.value)} required /></Field>
                </div>
                {timeZone && <p className="!mt-2 text-xs text-muted-foreground">{t('Times are in {zone}.', { zone: timeZone.replace(/_/g, ' ') })}</p>}
                <PlaceSearchInput value={place} onChange={(id, text) => { setPlaceId(id); setPlace(text); }} />
                <div className="space-y-1.5">
                    <p className="flex justify-between text-sm font-medium">
                        {t('Guests')} <span className="font-normal text-muted-foreground">{t('{count} selected', { count: selected.size })}</span>
                    </p>
                    <GuestPicker guests={guests} selected={selected} onToggle={toggle} onAddGuests={addGuests} />
                </div>
                <Field label={t('Notes')} hint={t('Optional')}>
                    <Textarea value={notes} onChange={e => setNotes(e.target.value)} placeholder={t('Agenda, dress code, parking…')} maxLength={5000} />
                </Field>
            </form>
        </Modal>
    );
};
