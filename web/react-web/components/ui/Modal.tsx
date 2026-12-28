'use client';

import { useI18n } from '@/hooks/useI18n';
import { useEffect, useRef } from 'react';
import { Icon } from '@/components/shared/Icon';
import { Button } from './Button';

interface ModalProps {
  title: string;
  onClose: () => void;
  children: React.ReactNode;
  /** Pinned below the scrolling content. */
  footer?: React.ReactNode;
  /** "drawer" slides in from the right, "dialog" is centred. */
  variant?: 'drawer' | 'dialog';
  wide?: boolean;
}

export const Modal = ({ title, onClose, children, footer, variant = 'dialog', wide }: ModalProps) => {
  const { t } = useI18n();
  // The native dialog gives focus trapping, Escape and an inert background.
  const ref = useRef<HTMLDialogElement>(null);
  useEffect(() => {
    const dialog = ref.current;
    if (dialog && !dialog.open) {
      dialog.showModal();
      // React's autoFocus runs before the dialog is open, so it has no effect here.
      dialog.querySelector<HTMLElement>('[data-autofocus]')?.focus();
    }
    return () => dialog?.close();
  }, []);

  const shape = variant === 'drawer'
    ? 'ml-auto mr-0 my-0 h-dvh max-h-dvh w-full max-w-lg animate-panel sm:rounded-l-2xl'
    : `m-auto max-h-[90dvh] w-[calc(100%-2rem)] animate-pop rounded-xl ${wide ? 'max-w-4xl' : 'max-w-md'}`;

  return (
    <dialog
      ref={ref}
      aria-label={title}
      // Escape is handled on keydown: browsers force-close a dialog whose cancel event
      // is refused twice in a row, which would skip an unsaved-changes question.
      onKeyDown={e => { if (e.key === 'Escape') { e.preventDefault(); onClose(); } }}
      onCancel={e => { e.preventDefault(); onClose(); }}
      onClick={e => { if (e.target === ref.current) onClose(); }}
      className={`${shape} bg-card p-0 text-foreground shadow-2xl backdrop:bg-slate-900/40 backdrop:backdrop-blur-sm`}
    >
      <div className={`flex flex-col ${variant === 'drawer' ? 'h-full' : 'max-h-[90dvh]'}`}>
        <header className="flex items-center justify-between gap-4 border-b px-6 py-4">
          <h2 className="text-lg font-semibold">{title}</h2>
          <Button variant="ghost" size="icon" onClick={onClose} aria-label={t('Close')}>
            <Icon name="X" className="h-4 w-4" />
          </Button>
        </header>
        <div className="flex-1 overflow-y-auto px-6 py-5">{children}</div>
        {footer && <footer className="flex items-center justify-between gap-3 border-t bg-background px-6 py-4">{footer}</footer>}
      </div>
    </dialog>
  );
};
