'use client';

import { useState, useEffect } from 'react';
import { apiService } from '@/lib/api';
import { Button } from '@/components/ui/Button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/Card';
import { Icon } from '@/components/shared/Icon';
import { EventFormModal } from '@/components/shared/EventFormModal';
import { EventStatusBadge } from '@/components/shared/EventStatusBadge'; // <-- Import the new component

export default function EventsPage() {
    const [events, setEvents] = useState<any[]>([]);
    const [selectedEvent, setSelectedEvent] = useState<any | null>(null);
    const [isModalOpen, setIsModalOpen] = useState(false);
    const [isLoading, setIsLoading] = useState(true);

    const fetchEvents = async () => {
        setIsLoading(true);
        try {
            const data = await apiService.getEvents();
            setEvents(data);
        } catch (err) {
            console.error("Failed to fetch events:", err);
        } finally {
            setIsLoading(false);
        }
    };

    useEffect(() => {
        fetchEvents();
    }, []);

    const handleOpenModal = (event: any | null = null) => {
        setSelectedEvent(event);
        setIsModalOpen(true);
    };

    const handleCloseModal = () => {
        setIsModalOpen(false);
        setSelectedEvent(null);
    };
    
    const handleSave = (updatedEvent?: any) => {
        handleCloseModal();
        if (updatedEvent) {
            setEvents(prevEvents => {
                const index = prevEvents.findIndex(e => e.id === updatedEvent.id);
                if (index > -1) {
                    const newEvents = [...prevEvents];
                    newEvents[index] = updatedEvent;
                    return newEvents;
                } else {
                    return [...prevEvents, updatedEvent];
                }
            });
        } else {
            fetchEvents();
        }
    };

    return (
        <div>
            <div className="flex justify-between items-center mb-6">
                <h2 className="text-3xl font-bold">Events</h2>
                <Button className="gap-2 px-4 py-2" onClick={() => handleOpenModal()}>
                    <Icon name="Plus" className="w-4 h-4" /> Add Event
                </Button>
            </div>

            {isLoading ? (
                <p>Loading events...</p>
            ) : (
                <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6">
                    {events.map(event => (
                        <button key={event.id} onClick={() => handleOpenModal(event)} className="text-left">
                            <Card className="h-full hover:shadow-md transition-shadow">
                                <CardHeader>
                                    <div className="flex justify-between items-start">
                                        <CardTitle>{event.name}</CardTitle>
                                        {/* --- ADD THE STATUS BADGE HERE --- */}
                                        <EventStatusBadge startTime={event.startDateTime} endTime={event.endDateTime} />
                                    </div>
                                </CardHeader>
                                <CardContent>
                                    <p className="text-muted-foreground text-sm">{new Date(event.startDateTime).toLocaleString()}</p>
                                    <p className="mt-2 text-sm line-clamp-2">{event.notes || 'No description.'}</p>
                                </CardContent>
                            </Card>
                        </button>
                    ))}
                </div>
            )}
            
            {isModalOpen && (
                <EventFormModal 
                    event={selectedEvent} 
                    onClose={handleCloseModal} 
                    onSave={handleSave} 
                />
            )}
        </div>
    );
}