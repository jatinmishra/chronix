'use client';

import { useState, useEffect } from 'react';
import { apiService } from '@/lib/api';
import { Modal } from '@/components/ui/Modal';
import { Button } from '@/components/ui/Button';
import { Input } from '@/components/ui/Input';
import { CardHeader, CardTitle, CardContent } from '@/components/ui/Card';

export const GuestFormModal = ({ guest, onClose, onSave }: { guest: any | null, onClose: () => void, onSave: () => void }) => {
    const isEditMode = !!guest;
    const [name, setName] = useState('');
    const [email, setEmail] = useState('');
    const [phone, setPhone] = useState('');
    const [isLoading, setIsLoading] = useState(false);

    useEffect(() => {
        if (guest) {
            setName(guest.name || '');
            setEmail(guest.email || '');
            setPhone(guest.phone || '');
        }
    }, [guest]);

    const handleSubmit = async (e: React.FormEvent) => {
        e.preventDefault();
        setIsLoading(true);
        const guestData = { name, email, phone };
        
        try {
            if (isEditMode) {
                await apiService.updateGuest(guest.id, guestData);
            } else {
                await apiService.createGuest(guestData);
            }
            onSave();
        } catch (error) {
            console.error("Failed to save guest", error);
            alert(`Error: ${error instanceof Error ? error.message : 'An unknown error occurred'}`);
        } finally {
            setIsLoading(false);
        }
    };
    
    const handleDelete = async () => {
        if (isEditMode && confirm('Are you sure you want to delete this guest?')) {
            setIsLoading(true);
            try {
                await apiService.deleteGuest(guest.id);
                onSave();
            } catch (error) {
                console.error("Failed to delete guest", error);
                alert(`Error: ${error instanceof Error ? error.message : 'An unknown error occurred'}`);
            } finally {
                setIsLoading(false);
            }
        }
    };

    return (
        <Modal isOpen={true} onClose={onClose}>
            <CardHeader>
                <CardTitle>{isEditMode ? 'Edit Guest' : 'Add New Guest'}</CardTitle>
            </CardHeader>
            <CardContent>
                <form onSubmit={handleSubmit} className="space-y-4">
                    <div>
                        <label className="text-sm font-medium">Full Name</label>
                        <Input value={name} onChange={e => setName(e.target.value)} required className="mt-1" />
                    </div>
                    <div>
                        <label className="text-sm font-medium">Email</label>
                        <Input type="email" value={email} onChange={e => setEmail(e.target.value)} required className="mt-1" />
                    </div>
                    <div>
                        <label className="text-sm font-medium">Phone (Optional)</label>
                        <Input value={phone} onChange={e => setPhone(e.target.value)} className="mt-1" />
                    </div>
                    <div className="flex justify-between items-center pt-4">
                        <div>
                            {isEditMode && (
                                <Button type="button" variant="destructive" onClick={handleDelete} disabled={isLoading} className="px-4 py-2">Delete</Button>
                            )}
                        </div>
                        <div className="flex gap-2">
                            <Button type="button" variant="secondary" onClick={onClose} disabled={isLoading} className="px-4 py-2">Cancel</Button>
                            <Button type="submit" disabled={isLoading} className="px-4 py-2">{isLoading ? 'Saving...' : 'Save Guest'}</Button>
                        </div>
                    </div>
                </form>
            </CardContent>
        </Modal>
    );
};