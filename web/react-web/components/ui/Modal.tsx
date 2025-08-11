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
      className="fixed inset-0 z-50 flex items-center justify-center bg-black/60 backdrop-blur-sm p-4" 
      onClick={onClose}
    >
      <div 
        className="relative bg-card rounded-lg shadow-lg w-fit h-fit min-w-[50rem] min-h-[200px] max-w-[95vw] max-h-[95vh] overflow-auto" 
        onClick={e => e.stopPropagation()}
      >
        {children}
      </div>
    </div>
  );
};
