'use client';

import { useI18n } from '@/hooks/useI18n';
import Link from 'next/link';
import { useRouter } from 'next/navigation';
import { useEffect } from 'react';
import { Brand } from '@/components/layout/Brand';
import { Icon } from '@/components/shared/Icon';
import { buttonClasses } from '@/components/ui/Button';
import { Card } from '@/components/ui/Card';
import { useAuth } from '@/hooks/useAuth';

const features = [
    { icon: 'CalendarDays', title: 'Agenda and calendar', text: 'See what is next at a glance, or browse month by month.' },
    { icon: 'Users', title: 'Guest directory', text: 'Add people once and invite them to any event.' },
    { icon: 'Clapperboard', title: 'Video invitations', text: 'Preview an animated invite built from your event.' },
] as const;

export default function LandingPage() {
    const { user, isLoading } = useAuth();
    const router = useRouter();
    const { t } = useI18n();

    useEffect(() => {
        if (!isLoading && user) router.replace('/events');
    }, [user, isLoading, router]);

    if (isLoading || user) {
        return <div className="flex min-h-dvh items-center justify-center text-muted-foreground">{t('Loading…')}</div>;
    }

    return (
        <div className="min-h-dvh bg-background">
            <header className="mx-auto flex max-w-5xl items-center justify-between px-6 py-5">
                <Brand />
                <nav className="flex gap-2">
                    <Link href="/login" className={buttonClasses('ghost')}>{t('Log in')}</Link>
                    <Link href="/signup" className={buttonClasses('primary')}>{t('Sign up')}</Link>
                </nav>
            </header>
            <main className="mx-auto max-w-5xl px-6 pb-20 pt-16 text-center sm:pt-24">
                <h1 className="mx-auto max-w-3xl text-4xl font-extrabold sm:text-6xl">
                    {t('Host events people')}{' '}
                    <span className="text-primary">{t('remember')}</span>
                </h1>
                <p className="mx-auto mt-5 max-w-xl text-lg text-muted-foreground">
                    {t('Set the date, pick the place, gather your guests. Chronix keeps the whole plan together.')}
                </p>
                <div className="mt-8 flex flex-wrap justify-center gap-3">
                    <Link href="/signup" className={buttonClasses('primary', 'lg')}>{t('Plan your first event')} <Icon name="ArrowRight" className="h-4 w-4" /></Link>
                    <Link href="/login" className={buttonClasses('secondary', 'lg')}>{t('I have an account')}</Link>
                </div>
                <div className="mt-20 grid gap-4 text-left sm:grid-cols-3">
                    {features.map(feature => (
                        <Card key={feature.title} className="p-6">
                            <span className="flex h-10 w-10 items-center justify-center rounded-xl bg-accent text-accent-foreground">
                                <Icon name={feature.icon} className="h-5 w-5" />
                            </span>
                            <h2 className="mt-4 font-semibold">{t(feature.title)}</h2>
                            <p className="mt-1 text-sm text-muted-foreground">{t(feature.text)}</p>
                        </Card>
                    ))}
                </div>
            </main>
        </div>
    );
}
