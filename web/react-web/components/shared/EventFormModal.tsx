'use client';

import { useState, useEffect } from 'react';
import { apiService } from '@/lib/api';
import { Modal } from '@/components/ui/Modal';
import { Button } from '@/components/ui/Button';
import { Input } from '@/components/ui/Input';
import { Textarea } from '@/components/ui/Textarea';
import { CardHeader, CardTitle, CardContent } from '@/components/ui/Card';
import { GuestSelection } from './GuestSelection';
import { Icon } from './Icon';

export const EventFormModal = ({ event, onClose, onSave }: { event: any | null, onClose: () => void, onSave: (updatedEvent?: any) => void }) => {
    const isEditMode = !!event;
    const [name, setName] = useState('');
    const [notes, setNotes] = useState('');
    const [startDateTime, setStartDateTime] = useState('');
    const [endDateTime, setEndDateTime] = useState('');
    
    // State for guest management
    const [allGuests, setAllGuests] = useState<any[]>([]);
    const [selectedGuestIDs, setSelectedGuestIDs] = useState<Set<string>>(new Set());
    const [isGuestModalOpen, setIsGuestModalOpen] = useState(false);
    
    const [isLoading, setIsLoading] = useState(false);
    const [isDetailsLoading, setIsDetailsLoading] = useState(isEditMode); // Initially load details in edit mode

    const formatDateForInput = (dateStr: string) => {
        if (!dateStr) return '';
        try {
            const d = new Date(dateStr);
            return d.toISOString().slice(0, 16);
        } catch (e) { return ''; }
    };

    useEffect(() => {
        // Fetch all available guests for the selection modal
        apiService.getGuests().then(setAllGuests);

        if (isEditMode) {
            // In edit mode, fetch the full event details
            setIsDetailsLoading(true);
            apiService.getEvent(event.id)
                .then(detailedEvent => {
                    setName(detailedEvent.name || '');
                    setNotes(detailedEvent.notes || '');
                    setStartDateTime(formatDateForInput(detailedEvent.startDateTime));
                    setEndDateTime(formatDateForInput(detailedEvent.endDateTime));
                    setSelectedGuestIDs(new Set(detailedEvent.guests?.map((g: any) => g.id) || []));
                })
                .catch(err => console.error("Failed to fetch event details", err))
                .finally(() => setIsDetailsLoading(false));
        } else {
            // In create mode, set default dates
            const now = new Date();
            const oneHourFromNow = new Date(now.getTime() + 60 * 60 * 1000);
            setStartDateTime(formatDateForInput(now.toISOString()));
            setEndDateTime(formatDateForInput(oneHourFromNow.toISOString()));
        }
    }, [event]);

    const handleToggleGuest = (guestId: string) => {
        setSelectedGuestIDs(prev => {
            const newSet = new Set(prev);
            if (newSet.has(guestId)) {
                newSet.delete(guestId);
            } else {
                newSet.add(guestId);
            }
            return newSet;
        });
    };

    const handleSubmit = async (e: React.FormEvent) => {
        e.preventDefault();
        
        if (!startDateTime || !endDateTime) {
            alert("Please select a valid start and end time.");
            return;
        }

        setIsLoading(true);
        const eventData = {
            name,
            notes,
            startDateTime: new Date(startDateTime).toISOString().replace(/\.\d{3}Z$/, 'Z'),
            endDateTime: new Date(endDateTime).toISOString().replace(/\.\d{3}Z$/, 'Z'),
            guestIDs: Array.from(selectedGuestIDs),
        };
        
        try {
            let updatedEvent;
            if (isEditMode) {
                updatedEvent = await apiService.updateEvent(event.id, eventData);
            } else {
                updatedEvent = await apiService.createEvent(eventData);
            }
            onSave(updatedEvent);
        } catch (error) {
            console.error("Failed to save event", error);
            alert(`Error: ${error instanceof Error ? error.message : 'An unknown error occurred'}`);
        } finally {
            setIsLoading(false);
        }
    };
    
    const handleDelete = async () => {
        if (isEditMode && confirm('Are you sure you want to delete this event?')) {
            setIsLoading(true);
            try {
                await apiService.deleteEvent(event.id);
                onSave();
            } catch (error) {
                console.error("Failed to delete event", error);
                alert(`Error: ${error instanceof Error ? error.message : 'An unknown error occurred'}`);
            } finally {
                setIsLoading(false);
            }
        }
    };

    return (
        <>
            <Modal isOpen={true} onClose={onClose}>
                <CardHeader>
                    <CardTitle>{isEditMode ? 'Edit Event' : 'Create New Event'}</CardTitle>
                </CardHeader>
                <CardContent>
                    {isDetailsLoading ? (
                        <div className="flex justify-center items-center h-64">
                            <p>Loading event details...</p>
                        </div>
                    ) : (
                        <form onSubmit={handleSubmit} className="space-y-4">
                            <div>
                                <label className="text-sm font-medium">Event Name</label>
                                <Input value={name} onChange={e => setName(e.target.value)} required className="mt-1" />
                            </div>
                            <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
                                <div>
                                    <label className="text-sm font-medium">Start Time</label>
                                    <Input type="datetime-local" value={startDateTime} onChange={e => setStartDateTime(e.target.value)} required className="mt-1" />
                                </div>
                                <div>
                                    <label className="text-sm font-medium">End Time</label>
                                    <Input type="datetime-local" value={endDateTime} onChange={e => setEndDateTime(e.target.value)} required className="mt-1" />
                                </div>
                            </div>
                            
                            <div>
                                <label className="text-sm font-medium">Guests</label>
                                <div className="flex items-center justify-between mt-1 p-3 border rounded-md">
                                    <span className="text-muted-foreground">{selectedGuestIDs.size} guest(s) selected</span>
                                    <Button type="button" variant="secondary" onClick={() => setIsGuestModalOpen(true)}>Edit Guests</Button>
                                </div>
                            </div>

                            <div>
                                <label className="text-sm font-medium">Notes</label>
                                <Textarea value={notes} onChange={e => setNotes(e.target.value)} className="mt-1" />
                            </div>
                            <div className="flex justify-between items-center pt-4">
                                <div>
                                    {isEditMode && (
                                        <Button type="button" variant="destructive" onClick={handleDelete} disabled={isLoading} className="px-4 py-2">Delete</Button>
                                    )}
                                </div>
                                <div className="flex gap-2">
                                    <Button type="button" variant="secondary" onClick={onClose} disabled={isLoading} className="px-4 py-2">Cancel</Button>
                                    <Button type="submit" disabled={isLoading} className="px-4 py-2">{isLoading ? 'Saving...' : 'Save Changes'}</Button>
                                </div>
                            </div>
                        </form>
                    )}
                </CardContent>
            </Modal>

            <Modal isOpen={isGuestModalOpen} onClose={() => setIsGuestModalOpen(false)}>
                <CardHeader>
                    <CardTitle>Manage Guests</CardTitle>
                </CardHeader>
                <CardContent>
                    <GuestSelection 
                        allGuests={allGuests}
                        selectedGuestIDs={selectedGuestIDs}
                        onToggleGuest={handleToggleGuest}
                    />
                    <div className="flex justify-end pt-4">
                        <Button onClick={() => setIsGuestModalOpen(false)} className="px-4 py-2">Done</Button>
                    </div>
                </CardContent>
            </Modal>
        </>
    );
};