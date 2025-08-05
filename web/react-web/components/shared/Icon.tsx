import { icons, LucideProps } from 'lucide-react';

export const Icon = ({ name, color, size, className }: { name: keyof typeof icons } & LucideProps) => {
  const LucideIcon = icons[name];
  return <LucideIcon color={color} size={size} className={className} />;
};