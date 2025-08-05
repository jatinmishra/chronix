'use client';

import React from 'react';

interface EventStatusBadgeProps {
  startTime: string;
  endTime: string;
}

export const EventStatusBadge = ({ startTime, endTime }: EventStatusBadgeProps) => {
  const getStatus = (): { text: string; className: string } => {
    const now = new Date();
    const start = new Date(startTime);
    const end = new Date(endTime);

    if (now > end) {
      return { text: 'Completed', className: 'bg-gray-100 text-gray-600' };
    }
    if (now >= start && now <= end) {
      return { text: 'Running', className: 'bg-green-100 text-green-700' };
    }
    return { text: 'Upcoming', className: 'bg-blue-100 text-blue-700' };
  };

  const { text, className } = getStatus();

  return (
    <span className={`px-2 py-1 text-xs font-medium rounded-full ${className}`}>
      {text}
    </span>
  );
};