'use client';

import { useState, useSyncExternalStore } from 'react';
import { PageHeader } from '@/components/layout/PageHeader';
import { Avatar } from '@/components/ui/Avatar';
import { Button } from '@/components/ui/Button';
import { Card } from '@/components/ui/Card';
import { useFeedback } from '@/components/ui/Feedback';
import { Field, Input, Select, Switch } from '@/components/ui/Input';
import { useAuth } from '@/hooks/useAuth';
import { useI18n } from '@/hooks/useI18n';
import { savePreferences, usePreferences } from '@/hooks/usePreferences';
import { apiService, errorMessage, isGraphqlAvailable } from '@/lib/api';
import { defaultPreferences, type Preferences } from '@/lib/preferences';
import packageInfo from '@/package.json';

const themes = [['system', 'System'], ['light', 'Light'], ['dark', 'Dark']] as const;
// Each language is named in itself, so it can be found from any of them.
const languages = [['en', 'English'], ['es', 'Español'], ['hi', 'हिन्दी']] as const;
const protocols = [['rest', 'REST'], ['graphql', 'GraphQL']] as const;
const durations = [30, 60, 90, 120, 180];
const leads = [0, 10, 30, 60, 1440];

const never = () => () => {};
type Permission = NotificationPermission | 'unsupported';
const readPermission = (): Permission => typeof Notification === 'undefined' ? 'unsupported' : Notification.permission;

export default function SettingsPage() {
    const { user, setUser, logout } = useAuth();
    const { notify } = useFeedback();
    const { t, locale } = useI18n();
    const preferences = usePreferences();
    const [name, setName] = useState(user?.name ?? '');
    const [isSaving, setIsSaving] = useState(false);
    const [asked, setAsked] = useState<Permission | null>(null);
    const initialPermission = useSyncExternalStore(never, readPermission, (): Permission => 'default');
    const permission = asked ?? initialPermission;
    const [zones] = useState(() => Intl.supportedValuesOf('timeZone'));

    const save = async (e: React.FormEvent) => {
        e.preventDefault();
        setIsSaving(true);
        try {
            setUser(await apiService.updateProfile({ name: name.trim() }));
            notify(t('Profile updated'));
        } catch (err) {
            notify(errorMessage(err), 'error');
        } finally {
            setIsSaving(false);
        }
    };

    const setReminders = async (on: boolean) => {
        if (!on) return savePreferences({ reminders: false });
        const result = await Notification.requestPermission();
        setAsked(result);
        if (result === 'granted') savePreferences({ reminders: true });
    };

    const setProtocol = async (protocol: Preferences['protocol']) => {
        if (protocol === 'graphql' && !await isGraphqlAvailable()) {
            return notify(t('This server does not offer GraphQL.'), 'error');
        }
        savePreferences({ protocol });
    };

    const durationLabel = (minutes: number) => minutes < 60 || minutes % 60
        ? t('{count} minutes', { count: minutes })
        : minutes === 60 ? t('1 hour') : t('{count} hours', { count: minutes / 60 });
    const leadLabel = (minutes: number) => minutes === 0 ? t('At the start time')
        : minutes === 1440 ? t('1 day before')
        : minutes === 60 ? t('1 hour before') : t('{count} minutes before', { count: minutes });
    const weekdayName = (day: number) => new Date(2023, 0, 1 + day).toLocaleDateString(locale, { weekday: 'long' }); // 1 January 2023 was a Sunday.

    return (
        <>
            <PageHeader title={t('Settings')} subtitle={t('Manage your account and preferences.')} />
            <div className="max-w-2xl space-y-6">
                <Card>
                    <div className="flex items-center gap-4 border-b p-6">
                        <Avatar name={user?.name ?? ''} className="h-14 w-14 text-lg" />
                        <div className="min-w-0">
                            <p className="truncate font-semibold">{user?.name}</p>
                            <p className="truncate text-sm text-muted-foreground">{user?.email}</p>
                        </div>
                    </div>
                    <form onSubmit={save} className="space-y-5 p-6">
                        <Field label={t('Display name')}><Input value={name} onChange={e => setName(e.target.value)} maxLength={200} required /></Field>
                        <Field label={t('Email')} hint={t('Cannot be changed')}><Input value={user?.email ?? ''} disabled /></Field>
                        <div className="flex justify-end">
                            <Button type="submit" disabled={isSaving || !name.trim() || name.trim() === user?.name}>{isSaving ? t('Saving…') : t('Save changes')}</Button>
                        </div>
                    </form>
                </Card>

                <Section title={t('Appearance')}>
                    <Row label={t('Theme')}>
                        <Segmented label={t('Theme')} options={themes.map(([value, label]) => [value, t(label)] as const)}
                            value={preferences.theme} onChange={theme => savePreferences({ theme })} />
                    </Row>
                </Section>

                <Section title={t('Language & region')}>
                    <Row label={t('Language')}>
                        <Select aria-label={t('Language')} className="sm:w-64" value={preferences.language}
                            onChange={e => savePreferences({ language: e.target.value as Preferences['language'] })}>
                            <option value="auto">{t('Automatic')}</option>
                            {languages.map(([value, label]) => <option key={value} value={value}>{label}</option>)}
                        </Select>
                    </Row>
                    <Row label={t('Time zone')}>
                        <Select aria-label={t('Time zone')} className="sm:w-64" value={preferences.timeZone}
                            onChange={e => savePreferences({ timeZone: e.target.value })}>
                            <option value="">{t('Automatic')}</option>
                            {/* A saved zone may be an alias that the list leaves out. */}
                            {preferences.timeZone && !zones.includes(preferences.timeZone) && <option value={preferences.timeZone}>{preferences.timeZone}</option>}
                            {zones.map(zone => <option key={zone} value={zone}>{zone.replace(/_/g, ' ')}</option>)}
                        </Select>
                    </Row>
                    <Row label={t('Week starts on')}>
                        <Select aria-label={t('Week starts on')} className="sm:w-64" value={preferences.weekStart}
                            onChange={e => savePreferences({ weekStart: Number(e.target.value) as Preferences['weekStart'] })}>
                            {[1, 0, 6].map(day => <option key={day} value={day}>{weekdayName(day)}</option>)}
                        </Select>
                    </Row>
                </Section>

                <Section title={t('Events')}>
                    <Row label={t('Default event length')}>
                        <Select aria-label={t('Default event length')} className="sm:w-64" value={preferences.duration}
                            onChange={e => savePreferences({ duration: Number(e.target.value) })}>
                            {durations.map(minutes => <option key={minutes} value={minutes}>{durationLabel(minutes)}</option>)}
                        </Select>
                    </Row>
                    <Row label={t('Open on the calendar')} hint={t('Show the calendar first on the Events page.')} inline>
                        <Switch label={t('Open on the calendar')} checked={preferences.openOnCalendar} onChange={openOnCalendar => savePreferences({ openOnCalendar })} />
                    </Row>
                </Section>

                <Section title={t('Notifications')}>
                    <Row
                        label={t('Event reminders')}
                        hint={permission === 'unsupported' ? t('This browser does not support notifications.')
                            : permission === 'denied' ? t('Notifications are blocked. Allow them in your browser’s site settings.')
                            : t('Shown only while Chronix is open in a browser tab.')}
                        inline
                    >
                        <Switch label={t('Event reminders')} checked={preferences.reminders && permission === 'granted'} onChange={setReminders}
                            disabled={permission === 'unsupported' || permission === 'denied'} />
                    </Row>
                    {preferences.reminders && permission === 'granted' && (
                        <Row label={t('Remind me')}>
                            <Select aria-label={t('Remind me')} className="sm:w-64" value={preferences.reminderLead}
                                onChange={e => savePreferences({ reminderLead: Number(e.target.value) })}>
                                {leads.map(minutes => <option key={minutes} value={minutes}>{leadLabel(minutes)}</option>)}
                            </Select>
                        </Row>
                    )}
                </Section>

                <Section title={t('Connection')}>
                    <Row label={t('API protocol')} hint={t('How this app talks to the server. Both do the same things.')}>
                        <Segmented label={t('API protocol')} options={protocols} value={preferences.protocol} onChange={setProtocol} />
                    </Row>
                </Section>

                <Section title={t('About')}>
                    <Row label={t('Version')} inline><span className="text-sm text-muted-foreground">{packageInfo.version}</span></Row>
                    <Row label={t('Preferences are saved in this browser only.')} inline>
                        <Button variant="secondary" size="sm" onClick={() => { savePreferences(defaultPreferences); notify(t('Preferences reset')); }}>{t('Reset preferences')}</Button>
                    </Row>
                </Section>

                <Card className="flex flex-wrap items-center justify-between gap-4 p-6">
                    <div>
                        <p className="font-semibold">{t('Sign out')}</p>
                        <p className="text-sm text-muted-foreground">{t('End your session on this browser.')}</p>
                    </div>
                    <Button variant="secondary" onClick={logout}>{t('Log out')}</Button>
                </Card>
            </div>
        </>
    );
}

function Segmented<T extends string>({ label, options, value, onChange }: {
    label: string; options: readonly (readonly [T, string])[]; value: T; onChange: (value: T) => void;
}) {
    return (
        <div role="group" aria-label={label} className="inline-flex self-start rounded-xl bg-secondary p-1 sm:self-auto">
            {options.map(([option, text]) => (
                <button
                    key={option}
                    type="button"
                    aria-pressed={value === option}
                    onClick={() => onChange(option)}
                    className={`rounded-lg px-4 py-1.5 text-sm font-medium transition ${value === option ? 'bg-card shadow-sm' : 'text-muted-foreground hover:text-foreground'}`}
                >
                    {text}
                </button>
            ))}
        </div>
    );
}

const Section = ({ title, children }: { title: string; children: React.ReactNode }) => (
    <Card>
        <h2 className="border-b px-6 py-4 font-semibold">{title}</h2>
        <div className="divide-y">{children}</div>
    </Card>
);

/** "inline" keeps a small control beside its label on narrow screens too. */
const Row = ({ label, hint, inline, children }: { label: string; hint?: string; inline?: boolean; children: React.ReactNode }) => (
    <div className={`flex gap-3 px-6 py-4 ${inline ? 'items-center justify-between' : 'flex-col sm:flex-row sm:items-center sm:justify-between'}`}>
        <div>
            <p className="text-sm font-medium">{label}</p>
            {hint && <p className="mt-0.5 text-sm text-muted-foreground">{hint}</p>}
        </div>
        {children}
    </div>
);
