'use client';

import { useDiscardGuard } from '@/hooks/useDiscardGuard';
import { useI18n } from '@/hooks/useI18n';
import { useState } from 'react';
import { Button } from '@/components/ui/Button';
import { useFeedback } from '@/components/ui/Feedback';
import { Field, Input } from '@/components/ui/Input';
import { Modal } from '@/components/ui/Modal';
import { Textarea } from '@/components/ui/Textarea';
import { apiService, errorMessage } from '@/lib/api';
import type { Guest } from '@/types/api';

export const GuestForm = ({ guest, onClose, onSaved }:
    { guest?: Guest; onClose: () => void; onSaved: () => void }) => {
    const { notify, confirm } = useFeedback();
    const { t } = useI18n();
    const [name, setName] = useState(guest?.name ?? '');
    const [email, setEmail] = useState(guest?.email ?? '');
    const [phone, setPhone] = useState(guest?.phone ?? '');
    const [notes, setNotes] = useState(guest?.notes ?? '');
    const [error, setError] = useState('');
    const [isSaving, setIsSaving] = useState(false);

    const isDirty = name !== (guest?.name ?? '') || email !== (guest?.email ?? '')
        || phone !== (guest?.phone ?? '') || notes !== (guest?.notes ?? '');
    const confirmLeave = useDiscardGuard(isDirty);
    const close = async () => { if (await confirmLeave()) onClose(); };

    const run = async (work: () => Promise<unknown>, done: string) => {
        setError('');
        setIsSaving(true);
        try {
            await work();
            notify(done);
            onSaved();
        } catch (err) {
            setError(errorMessage(err));
            setIsSaving(false);
        }
    };

    const submit = (e: React.FormEvent) => {
        e.preventDefault();
        const data = { name: name.trim(), email, phone, notes };
        run(() => guest ? apiService.updateGuest(guest.id, data) : apiService.createGuest(data),
            guest ? t('Guest updated') : t('Guest added'));
    };

    const remove = async () => {
        if (guest && await confirm({ title: t('Delete this guest?'), message: t('{name} will be removed from your directory and every event.', { name: guest.name }), action: t('Delete guest') })) {
            run(() => apiService.deleteGuest(guest.id), t('Guest deleted'));
        }
    };

    return (
        <Modal
            variant="drawer"
            title={guest ? t('Edit guest') : t('Add guest')}
            onClose={close}
            footer={<>
                {guest && <Button variant="ghost" onClick={remove} disabled={isSaving} className="hover:text-destructive">{t('Delete')}</Button>}
                <div className="ml-auto flex gap-2">
                    <Button variant="secondary" onClick={close}>{t('Cancel')}</Button>
                    <Button type="submit" form="guest-form" disabled={isSaving}>{isSaving ? t('Saving…') : t('Save guest')}</Button>
                </div>
            </>}
        >
            <form id="guest-form" onSubmit={submit} className="space-y-5">
                <Field label={t('Full name')}><Input value={name} onChange={e => setName(e.target.value)} maxLength={200} required data-autofocus /></Field>
                <Field label={t('Email')}><Input type="email" value={email} onChange={e => setEmail(e.target.value)} required /></Field>
                <Field label={t('Phone')} hint={t('Optional')}><Input type="tel" value={phone} onChange={e => setPhone(e.target.value)} maxLength={50} /></Field>
                <Field label={t('Notes')} hint={t('Optional')}><Textarea value={notes} onChange={e => setNotes(e.target.value)} placeholder={t('Dietary needs, plus-one…')} maxLength={5000} /></Field>
                <p role="alert" className="text-sm text-destructive">{error}</p>
            </form>
        </Modal>
    );
};
