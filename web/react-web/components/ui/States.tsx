'use client';

import { useI18n } from '@/hooks/useI18n';
import { Icon } from '@/components/shared/Icon';
import type { ComponentProps } from 'react';
import { Button } from './Button';

export const EmptyState = ({ icon, title, text, children }:
  { icon: ComponentProps<typeof Icon>['name']; title: string; text: string; children?: React.ReactNode }) => (
  <div className="flex flex-col items-center rounded-xl border border-dashed bg-card px-6 py-14 text-center">
    <span className="mb-4 flex h-12 w-12 items-center justify-center rounded-xl bg-accent text-accent-foreground">
      <Icon name={icon} className="h-6 w-6" />
    </span>
    <h3 className="font-semibold">{title}</h3>
    <p className="mt-1 max-w-sm text-sm text-muted-foreground">{text}</p>
    {children && <div className="mt-5">{children}</div>}
  </div>
);

export const ErrorBanner = ({ message, onRetry }: { message: string; onRetry: () => void }) => {
  const { t } = useI18n();
  return (
  <div role="alert" className="mb-6 flex items-center justify-between gap-4 rounded-xl border border-rose-200 bg-rose-50 px-4 py-3 text-sm text-rose-800 dark:border-rose-500/30 dark:bg-rose-500/15 dark:text-rose-200">
    <span>{message}</span>
    <Button variant="secondary" size="sm" onClick={onRetry}>{t('Retry')}</Button>
  </div>
  );
};

export const Skeleton = ({ className }: { className: string }) =>
  <div className={`animate-pulse rounded-xl bg-secondary ${className}`} />;
