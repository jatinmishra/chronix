import React from 'react';
import { fieldClasses } from './Input';

export const Textarea = ({ className = '', ...props }: React.TextareaHTMLAttributes<HTMLTextAreaElement>) =>
  <textarea className={`min-h-[96px] py-2 ${fieldClasses} ${className}`} {...props} />;
