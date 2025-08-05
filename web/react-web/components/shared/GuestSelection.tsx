'use client';

import React from 'react';
import { Icon } from './Icon';

interface Guest {
  id: string;
  name: string;
}

interface GuestSelectionProps {
  allGuests: Guest[];
  selectedGuestIDs: Set<string>;
  onToggleGuest: (guestId: string) => void;
}

export const GuestSelection = ({ allGuests, selectedGuestIDs, onToggleGuest }: GuestSelectionProps) => {
  if (allGuests.length === 0) {
    return <p className="text-sm text-muted-foreground">No guests available. Please add guests from the 'Guests' tab first.</p>;
  }

  return (
    <div className="space-y-2 max-h-48 overflow-y-auto rounded-md border p-2">
      {allGuests.map(guest => (
        <button
          key={guest.id}
          type="button"
          onClick={() => onToggleGuest(guest.id)}
          className={`w-full flex items-center justify-between p-2 rounded-md text-left transition-colors ${
            selectedGuestIDs.has(guest.id) ? 'bg-accent' : 'hover:bg-accent/50'
          }`}
        >
          <span>{guest.name}</span>
          {selectedGuestIDs.has(guest.id) && <Icon name="Check" className="w-4 h-4 text-primary" />}
        </button>
      ))}
    </div>
  );
};