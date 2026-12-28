'use client';

import { useI18n } from '@/hooks/useI18n';
import { Button } from '@/components/ui/Button';

export default function ErrorPage({ reset }: { error: Error; reset: () => void }) {
    const { t } = useI18n();
    return (
        <div className="flex flex-col items-center justify-center min-h-screen gap-4">
            <p>{t('Something went wrong.')}</p>
            <Button onClick={reset}>{t('Try again')}</Button>
        </div>
    );
}
