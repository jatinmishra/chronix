'use client';

import React from 'react';

interface ModalProps {
  isOpen: boolean;
  onClose: () => void;
  children: React.ReactNode;
}

export const Modal = ({ isOpen, onClose, children }: ModalProps) => {
  if (!isOpen) return null;

  return (
    <div 
      className="fixed inset-0 z-50 flex items-center justify-center bg-black/60 backdrop-blur-sm" 
      onClick={onClose}
    >
      <div 
        className="relative bg-card rounded-lg shadow-lg w-full max-w-lg m-4" 
        onClick={e => e.stopPropagation()}
      >
        {children}
      </div>
    </div>
  );
};