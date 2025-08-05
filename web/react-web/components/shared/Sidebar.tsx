'use client';

import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { Icon } from './Icon';
import { Button } from '@/components/ui/Button';
import { useAuth } from '@/hooks/useAuth';

export const Sidebar = () => {
  const pathname = usePathname();
  const { logout } = useAuth();
  const navItems = [
    { href: '/events', name: 'Events', icon: 'CalendarDays' },
    { href: '/guests', name: 'Guests', icon: 'Users' },
    { href: '/settings', name: 'Settings', icon: 'Settings' },
  ];

  return (
    <aside className="w-64 bg-card border-r flex flex-col">
      <div className="p-6 border-b flex items-center gap-2">
        <Icon name="CalendarCheck" className="w-8 h-8 text-primary" />
        <h1 className="text-2xl font-bold text-primary">Chronix</h1>
      </div>
      <nav className="flex-1 p-4 space-y-2">
        {navItems.map(item => (
          <Link key={item.name} href={item.href}>
            <span className={`w-full flex items-center gap-3 px-4 py-2 rounded-md text-left transition-colors ${pathname === item.href ? 'bg-primary text-primary-foreground' : 'hover:bg-accent'}`}>
              <Icon name={item.icon as any} className="w-5 h-5" />
              <span>{item.name}</span>
            </span>
          </Link>
        ))}
      </nav>
      <div className="p-4 border-t">
        <Button onClick={logout} variant="secondary" className="w-full justify-start gap-3 px-4 py-2">
          <Icon name="LogOut" className="w-5 h-5" />
          <span>Logout</span>
        </Button>
      </div>
    </aside>
  );
};