const initials = (name: string) =>
  name.trim().split(/\s+/).slice(0, 2).map(word => word[0]?.toUpperCase() ?? '').join('') || '?';

export const Avatar = ({ name, className = 'h-9 w-9 text-xs' }: { name: string; className?: string }) => (
  <span title={name} className={`inline-flex shrink-0 items-center justify-center rounded-full bg-secondary font-semibold text-muted-foreground ${className}`}>
    {initials(name)}
  </span>
);

export const AvatarStack = ({ names, max = 4 }: { names: string[]; max?: number }) => (
  <span className="flex -space-x-1.5">
    {names.slice(0, max).map((name, i) => <Avatar key={i} name={name} className="h-7 w-7 text-[10px] ring-2 ring-card" />)}
    {names.length > max && (
      <span className="inline-flex h-7 min-w-7 items-center justify-center rounded-full bg-secondary px-1.5 text-[10px] font-semibold text-muted-foreground ring-2 ring-card">
        +{names.length - max}
      </span>
    )}
  </span>
);
