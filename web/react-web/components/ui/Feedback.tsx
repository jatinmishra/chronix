'use client';

import { useI18n } from '@/hooks/useI18n';
import { createContext, useCallback, useContext, useState } from 'react';
import { Icon } from '@/components/shared/Icon';
import { Button } from './Button';
import { Modal } from './Modal';

interface Toast { id: number; message: string; tone: 'success' | 'error' }
interface Question { title: string; message: string; action: string; cancel?: string; resolve: (ok: boolean) => void }

interface Feedback {
  notify: (message: string, tone?: Toast['tone']) => void;
  confirm: (question: Omit<Question, 'resolve'>) => Promise<boolean>;
}

const FeedbackContext = createContext<Feedback | null>(null);

/** Toasts and confirmation dialogs, in place of the browser's alert() and confirm(). */
export const FeedbackProvider = ({ children }: { children: React.ReactNode }) => {
  const [toasts, setToasts] = useState<Toast[]>([]);
  const [question, setQuestion] = useState<Question | null>(null);
  const { t } = useI18n();

  const notify = useCallback<Feedback['notify']>((message, tone = 'success') => {
    const id = Date.now() + Math.random();
    setToasts(current => [...current, { id, message, tone }]);
    setTimeout(() => setToasts(current => current.filter(t => t.id !== id)), 4000);
  }, []);

  const confirm = useCallback<Feedback['confirm']>(
    q => new Promise(resolve => setQuestion({ ...q, resolve })), []);

  const answer = (ok: boolean) => {
    question?.resolve(ok);
    setQuestion(null);
  };

  return (
    <FeedbackContext.Provider value={{ notify, confirm }}>
      {children}
      {question && (
        <Modal
          title={question.title}
          onClose={() => answer(false)}
          footer={<>
            <Button variant="secondary" className="ml-auto" onClick={() => answer(false)}>{question.cancel ?? t('Cancel')}</Button>
            <Button variant="destructive" onClick={() => answer(true)}>{question.action}</Button>
          </>}
        >
          <p className="text-sm text-muted-foreground">{question.message}</p>
        </Modal>
      )}
      <div aria-live="polite" className="fixed bottom-24 left-1/2 z-50 flex -translate-x-1/2 flex-col items-center gap-2 md:bottom-6">
        {toasts.map(t => (
          <div key={t.id} className="flex animate-pop items-center gap-2 whitespace-nowrap rounded-full bg-slate-900 dark:border dark:bg-slate-800 px-4 py-2.5 text-sm text-white shadow-lg">
            <Icon name={t.tone === 'success' ? 'CircleCheck' : 'Info'} className={`h-4 w-4 ${t.tone === 'success' ? 'text-emerald-400' : 'text-rose-400'}`} />
            {t.message}
          </div>
        ))}
      </div>
    </FeedbackContext.Provider>
  );
};

export const useFeedback = () => {
  const context = useContext(FeedbackContext);
  if (!context) throw new Error('useFeedback must be used inside <FeedbackProvider>.');
  return context;
};
