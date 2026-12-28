'use client';

import { useI18n } from '@/hooks/useI18n';
import { Reminders } from './Reminders';
import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { Icon } from '@/components/shared/Icon';
import { Avatar } from '@/components/ui/Avatar';
import { Button } from '@/components/ui/Button';
import { useAuth } from '@/hooks/useAuth';
import { Brand } from './Brand';

const items = [
    { href: '/events', name: 'Events', icon: 'CalendarDays' },
    { href: '/guests', name: 'Guests', icon: 'Users' },
    { href: '/settings', name: 'Settings', icon: 'Settings' },
] as const;

/** A sidebar on wide screens, a bottom tab bar on phones. */
export const AppShell = ({ children }: { children: React.ReactNode }) => {
    const pathname = usePathname();
    const { user, logout } = useAuth();
    const { t } = useI18n();

    return (
        <div className="min-h-dvh md:pl-64">
            <aside className="fixed inset-y-0 left-0 hidden w-64 flex-col border-r bg-card md:flex">
                <Brand className="px-5 py-5" />
                <nav aria-label="Main" className="flex-1 space-y-1 px-3">
                    {items.map(item => (
                        <Link
                            key={item.href}
                            href={item.href}
                            aria-current={pathname === item.href ? 'page' : undefined}
                            className={`flex items-center gap-3 rounded-lg px-3 py-2.5 text-sm font-medium transition ${pathname === item.href ? 'bg-accent text-accent-foreground' : 'text-muted-foreground hover:bg-secondary hover:text-foreground'}`}
                        >
                            <Icon name={item.icon} className="h-5 w-5" />
                            {t(item.name)}
                        </Link>
                    ))}
                </nav>
                <div className="flex items-center gap-3 border-t p-4">
                    <Avatar name={user?.name ?? ''} />
                    <span className="min-w-0 flex-1">
                        <span className="block truncate text-sm font-medium">{user?.name}</span>
                        <span className="block truncate text-xs text-muted-foreground">{user?.email}</span>
                    </span>
                    <Button variant="ghost" size="icon" onClick={logout} aria-label={t('Log out')} title={t('Log out')}>
                        <Icon name="LogOut" className="h-4 w-4" />
                    </Button>
                </div>
            </aside>

            <div className="flex items-center justify-between border-b bg-card px-4 py-3 md:hidden">
                <Brand />
                <Button variant="ghost" size="icon" onClick={logout} aria-label={t('Log out')}><Icon name="LogOut" className="h-4 w-4" /></Button>
            </div>

            <Reminders />
            <main className="mx-auto max-w-5xl px-4 py-6 pb-28 sm:px-8 md:py-10">{children}</main>

            <nav aria-label="Main" className="fixed inset-x-0 bottom-0 z-40 grid grid-cols-3 border-t bg-card md:hidden">
                {items.map(item => (
                    <Link
                        key={item.href}
                        href={item.href}
                        aria-current={pathname === item.href ? 'page' : undefined}
                        className={`flex flex-col items-center gap-1 py-2.5 text-xs font-medium ${pathname === item.href ? 'text-primary' : 'text-muted-foreground'}`}
                    >
                        <Icon name={item.icon} className="h-5 w-5" />
                        {t(item.name)}
                    </Link>
                ))}
            </nav>
        </div>
    );
};
