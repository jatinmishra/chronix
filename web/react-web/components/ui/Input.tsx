import React from 'react';

export const fieldClasses = 'w-full rounded-lg border border-input bg-card px-3 text-sm shadow-sm transition-colors placeholder:text-muted-foreground/70 focus-visible:border-primary focus-visible:outline-none focus-visible:ring-4 focus-visible:ring-primary/10 disabled:cursor-not-allowed disabled:bg-secondary disabled:text-muted-foreground';

export const Input = ({ className = '', ...props }: React.InputHTMLAttributes<HTMLInputElement>) =>
  <input className={`h-10 ${fieldClasses} ${className}`} {...props} />;

/** A label wrapped around its control, so they are associated without IDs. */
export const Field = ({ label, hint, children }: { label: string; hint?: string; children: React.ReactNode }) => (
  <label className="block space-y-1.5">
    <span className="flex justify-between text-sm font-medium">
      {label}
      {hint && <span className="font-normal text-muted-foreground">{hint}</span>}
    </span>
    {children}
  </label>
);

export const Select = ({ className = '', ...props }: React.SelectHTMLAttributes<HTMLSelectElement>) =>
  <select className={`h-10 ${fieldClasses} ${className}`} {...props} />;

export const Switch = ({ checked, onChange, label, disabled }:
  { checked: boolean; onChange: (checked: boolean) => void; label: string; disabled?: boolean }) => (
  <button
    type="button"
    role="switch"
    aria-checked={checked}
    aria-label={label}
    disabled={disabled}
    onClick={() => onChange(!checked)}
    className={`relative h-6 w-11 shrink-0 rounded-full transition-colors focus-visible:outline-none focus-visible:ring-2 focus-visible:ring-ring focus-visible:ring-offset-2 focus-visible:ring-offset-card disabled:opacity-50 ${checked ? 'bg-primary' : 'bg-input'}`}
  >
    <span className={`absolute left-0.5 top-0.5 h-5 w-5 rounded-full bg-white shadow transition-transform ${checked ? 'translate-x-5' : ''}`} />
  </button>
);
