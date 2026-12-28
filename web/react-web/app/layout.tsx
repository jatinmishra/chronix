import { PreferenceEffects } from '@/components/layout/PreferenceEffects';
import { PREFERENCES_KEY } from '@/lib/preferences';
import './globals.css';
import type { Metadata } from 'next';
import { Inter } from 'next/font/google';
import { AuthProvider } from '@/hooks/useAuth';
import { FeedbackProvider } from '@/components/ui/Feedback';

const sans = Inter({ subsets: ['latin'], variable: '--font-sans' });

export const metadata: Metadata = {
  title: 'Chronix - Event Management',
  description: 'Plan events, manage your guest list and send video invitations.',
};

/** Runs before the first paint, so a dark page never flashes light. */
const themeScript = `try{var t=JSON.parse(localStorage.getItem('${PREFERENCES_KEY}')||'{}').theme;if(t==='dark'||(t!=='light'&&matchMedia('(prefers-color-scheme: dark)').matches))document.documentElement.classList.add('dark')}catch(e){}`;

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    // The theme class and language are set in the browser, so they can differ from the server's.
    <html lang="en" className={`${sans.variable}`} suppressHydrationWarning>
      <head>
        <script dangerouslySetInnerHTML={{ __html: themeScript }} />
      </head>
      <body className="font-sans">
        <PreferenceEffects />
        <AuthProvider>
          <FeedbackProvider>{children}</FeedbackProvider>
        </AuthProvider>
      </body>
    </html>
  );
}
