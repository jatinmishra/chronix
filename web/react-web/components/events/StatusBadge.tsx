'use client';

import { useI18n } from '@/hooks/useI18n';
import type { Key } from '@/lib/i18n';
import type { EventStatus } from '@/lib/events';

const styles: Record<EventStatus, [Key, string]> = {
    live: ['Live now', 'bg-emerald-50 text-emerald-700 ring-emerald-600/20 dark:bg-emerald-500/15 dark:text-emerald-300'],
    upcoming: ['Upcoming|status', 'bg-indigo-50 text-indigo-700 ring-indigo-600/20 dark:bg-indigo-500/15 dark:text-indigo-300'],
    past: ['Ended', 'bg-slate-100 text-slate-600 ring-slate-500/20 dark:bg-slate-500/15 dark:text-slate-300'],
};

export const StatusBadge = ({ status }: { status: EventStatus }) => {
    const { t } = useI18n();
    return (
    <span className={`inline-flex items-center gap-1.5 rounded-full px-2.5 py-0.5 text-xs font-medium ring-1 ring-inset ${styles[status][1]}`}>
        {status === 'live' && <span className="h-1.5 w-1.5 animate-pulse rounded-full bg-emerald-500" />}
        {t(styles[status][0])}
    </span>
    );
};
