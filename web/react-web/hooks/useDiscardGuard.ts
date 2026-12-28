'use client';

import { useEffect } from 'react';
import { useFeedback } from '@/components/ui/Feedback';
import { useI18n } from './useI18n';

/** Asks before unsaved edits are thrown away, by closing the editor or leaving the page. */
export const useDiscardGuard = (isDirty: boolean) => {
    const { confirm } = useFeedback();
    const { t } = useI18n();

    useEffect(() => {
        if (!isDirty) return;
        const warn = (e: BeforeUnloadEvent) => e.preventDefault();
        window.addEventListener('beforeunload', warn);
        return () => window.removeEventListener('beforeunload', warn);
    }, [isDirty]);

    /** Resolves to true when it is fine to leave. */
    return async () => !isDirty || confirm({
        title: t('Discard changes?'),
        message: t('Your changes have not been saved.'),
        action: t('Discard changes'),
        cancel: t('Keep editing'),
    });
};
