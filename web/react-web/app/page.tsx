'use client';

import { useEffect, useState } from 'react';
import { useRouter } from 'next/navigation';
import { useAuth } from '@/hooks/useAuth';
import { Icon } from '@/components/shared/Icon';
import { Button } from '@/components/ui/Button';

// --- Landing Page UI Component ---
const LandingPage = () => {
  const router = useRouter();
  const { login } = useAuth();
  const [isDemoLoading, setIsDemoLoading] = useState(false);

  const handleDemoLogin = async () => {
    setIsDemoLoading(true);
    try {
      // Note: Ensure a user with these credentials exists in your backend.
      // This attempts to sign up the user, failing silently if they already exist.
      await fetch('http://localhost:8080/api/users/signup', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ name: 'Demo User', email: 'demo@example.com', password: 'password123' }),
      }).catch(() => {});
      await login({ email: 'demo@example.com', password: 'password123' });
      router.push('/events');
    } catch (error) {
      console.error("Demo login failed:", error);
      alert('Demo login failed. Please ensure the backend is running.');
    } finally {
      setIsDemoLoading(false);
    }
  };

  return (
    <div className="flex flex-col items-center justify-center min-h-screen bg-gradient-to-b from-white to-gray-50 p-6">
      <Icon name="CalendarCheck" className="w-16 h-16 text-primary mb-4" />
      <h1 className="text-5xl font-bold text-center text-primary">Welcome to Chronix</h1>
      <p className="mt-4 text-lg text-muted-foreground text-center max-w-xl">
        The effortless way to manage your events and guests. Organize, invite, and celebrate with ease.
      </p>
      <div className="mt-8 flex flex-col sm:flex-row gap-4">
        <Button onClick={() => router.push('/login')} className="px-8 py-3 text-lg">Login</Button>
        <Button onClick={() => router.push('/signup')} variant="secondary" className="px-8 py-3 text-lg">Sign Up</Button>
      </div>
      <div className="mt-6">
        <Button onClick={handleDemoLogin} variant="ghost" className="px-8 py-3 text-lg text-primary" disabled={isDemoLoading}>
          {isDemoLoading ? 'Logging in...' : 'Explore with a Demo Account'}
        </Button>
      </div>
    </div>
  );
};


// --- Main Page Logic ---
export default function Page() {
  const { user, isLoading } = useAuth();
  const router = useRouter();

  useEffect(() => {
    if (!isLoading && user) {
      router.replace('/events');
    }
  }, [user, isLoading, router]);

  if (isLoading) {
    return <div className="flex items-center justify-center min-h-screen">Loading...</div>;
  }
  
  // If not loading and no user, show the landing page.
  if (!user) {
    return <LandingPage />;
  }

  // If user is loaded, this will be briefly shown before redirecting.
  return <div className="flex items-center justify-center min-h-screen">Redirecting...</div>;
}