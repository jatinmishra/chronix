import { useI18n } from '@/hooks/useI18n';
import { useState } from 'react';
import { Icon } from '@/components/shared/Icon';
import { Avatar } from '@/components/ui/Avatar';
import { Input } from '@/components/ui/Input';
import type { Guest } from '@/types/api';

export const GuestPicker = ({ guests, selected, onToggle, onAddGuests }:
    { guests: Guest[]; selected: Set<string>; onToggle: (id: string) => void; onAddGuests: () => void }) => {
    const [query, setQuery] = useState('');
    const { t } = useI18n();

    if (guests.length === 0) {
        return (
            <p className="rounded-lg border border-dashed p-4 text-sm text-muted-foreground">
                {t('Your guest list is empty.')}{' '}
                <button type="button" onClick={onAddGuests} className="font-medium text-primary hover:underline">{t('Add guests')}</button>
            </p>
        );
    }

    const matches = guests.filter(g => `${g.name} ${g.email}`.toLowerCase().includes(query.toLowerCase()));

    return (
        <div className="rounded-xl border">
            <div className="border-b p-2">
                <Input aria-label={t('Find a guest')} placeholder={t('Find a guest…')} value={query} onChange={e => setQuery(e.target.value)}
                    onKeyDown={e => { if (e.key === 'Enter') e.preventDefault(); }} />
            </div>
            <ul className="max-h-52 overflow-y-auto p-1">
                {matches.length === 0 && <li className="px-3 py-2 text-sm text-muted-foreground">{t('No match.')}</li>}
                {matches.map(guest => (
                    <li key={guest.id}>
                        <label className="flex cursor-pointer items-center gap-3 rounded-lg px-2 py-2 hover:bg-secondary has-[:checked]:bg-accent">
                            <Avatar name={guest.name} className="h-8 w-8 text-[11px]" />
                            <span className="min-w-0 flex-1">
                                <span className="block truncate text-sm font-medium">{guest.name}</span>
                                <span className="block truncate text-xs text-muted-foreground">{guest.email}</span>
                            </span>
                            <input type="checkbox" className="peer sr-only" checked={selected.has(guest.id)} onChange={() => onToggle(guest.id)} />
                            <span aria-hidden className="flex h-5 w-5 items-center justify-center rounded-md border text-transparent peer-checked:border-primary peer-checked:bg-primary peer-checked:text-white peer-focus-visible:ring-2 peer-focus-visible:ring-ring">
                                <Icon name="Check" className="h-3.5 w-3.5" />
                            </span>
                        </label>
                    </li>
                ))}
            </ul>
        </div>
    );
};
