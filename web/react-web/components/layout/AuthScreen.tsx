'use client';

import { useI18n } from '@/hooks/useI18n';
import Link from 'next/link';
import { useRouter } from 'next/navigation';
import { useState } from 'react';
import { Icon } from '@/components/shared/Icon';
import { Button } from '@/components/ui/Button';
import { Field, Input } from '@/components/ui/Input';
import { useAuth } from '@/hooks/useAuth';
import { errorMessage } from '@/lib/api';
import { Brand } from './Brand';

const points = ['Plan events with date, place and notes', 'Keep one guest directory for all of them', 'Preview an animated video invitation'] as const;

/** Shared by login and signup: a form beside a short pitch. */
export const AuthScreen = ({ mode }: { mode: 'login' | 'signup' }) => {
    const isSignup = mode === 'signup';
    const { login, signup } = useAuth();
    const router = useRouter();
    const { t } = useI18n();
    const [name, setName] = useState('');
    const [email, setEmail] = useState('');
    const [password, setPassword] = useState('');
    const [error, setError] = useState('');
    const [isLoading, setIsLoading] = useState(false);

    const submit = async (e: React.FormEvent) => {
        e.preventDefault();
        setError('');
        setIsLoading(true);
        try {
            if (isSignup) await signup({ name: name.trim(), email, password });
            await login({ email, password });
            router.push('/events');
        } catch (err) {
            setError(errorMessage(err));
            setIsLoading(false);
        }
    };

    return (
        <div className="grid min-h-dvh lg:grid-cols-2">
            <div className="flex flex-col px-6 py-8">
                <Link href="/" className="self-start"><Brand /></Link>
                <main className="m-auto w-full max-w-sm py-10">
                    <h1 className="text-3xl font-bold">{isSignup ? t('Create your account') : t('Welcome back')}</h1>
                    <p className="mt-2 text-muted-foreground">{isSignup ? t('Start planning your first event.') : t('Log in to manage your events.')}</p>
                    <form onSubmit={submit} className="mt-8 space-y-4">
                        {isSignup && <Field label={t('Name')}><Input autoComplete="name" value={name} onChange={e => setName(e.target.value)} required /></Field>}
                        <Field label={t('Email')}><Input type="email" autoComplete="email" value={email} onChange={e => setEmail(e.target.value)} required /></Field>
                        <Field label={t('Password')} hint={isSignup ? t('8 characters or more') : undefined}>
                            <Input type="password" autoComplete={isSignup ? 'new-password' : 'current-password'} minLength={isSignup ? 8 : undefined} value={password} onChange={e => setPassword(e.target.value)} required />
                        </Field>
                        {error && <p role="alert" className="rounded-lg bg-rose-50 px-3 py-2 text-sm text-rose-800 dark:bg-rose-500/15 dark:text-rose-200">{error}</p>}
                        <Button type="submit" size="lg" className="w-full" disabled={isLoading}>
                            {isLoading ? t('One moment…') : isSignup ? t('Create account') : t('Log in')}
                        </Button>
                    </form>
                    <p className="mt-6 text-center text-sm text-muted-foreground">
                        {isSignup ? t('Already have an account?') : t('New to Chronix?')}{' '}
                        <Link href={isSignup ? '/login' : '/signup'} className="font-semibold text-primary hover:underline">
                            {isSignup ? t('Log in') : t('Sign up')}
                        </Link>
                    </p>
                </main>
            </div>
            <aside className="hidden flex-col justify-center bg-primary p-16 text-white lg:flex">
                <h2 className="max-w-md text-4xl font-bold leading-tight">{t('Every event, every guest, in one place.')}</h2>
                <ul className="mt-8 space-y-4">
                    {points.map(point => (
                        <li key={point} className="flex items-center gap-3 text-white/90">
                            <span className="flex h-6 w-6 items-center justify-center rounded-full bg-white/20"><Icon name="Check" className="h-3.5 w-3.5" /></span>
                            {t(point)}
                        </li>
                    ))}
                </ul>
            </aside>
        </div>
    );
};
