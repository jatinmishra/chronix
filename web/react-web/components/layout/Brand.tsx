import { Icon } from '@/components/shared/Icon';

export const Brand = ({ className = '' }: { className?: string }) => (
    <span className={`inline-flex items-center gap-2.5 text-xl font-semibold ${className}`}>
        <span className="flex h-9 w-9 items-center justify-center rounded-lg bg-primary text-primary-foreground">
            <Icon name="CalendarCheck" className="h-5 w-5" />
        </span>
        Chronix
    </span>
);
