'use client';

import { useState, useEffect } from 'react';
import { apiService } from '@/lib/api';
import { Button } from '@/components/ui/Button';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/Card';
import { Icon } from '@/components/shared/Icon';
import { EventFormModal } from '@/components/shared/EventFormModal';
import { EventStatusBadge } from '@/components/shared/EventStatusBadge';
import { Modal } from '@/components/ui/Modal';
import { EventVideoRenderer } from '@/chronix-video/src/EventVideoRenderer';

export default function EventsPage() {
    const [events, setEvents] = useState<any[]>([]);
    const [selectedEventForForm, setSelectedEventForForm] = useState<any | null>(null);
    const [selectedEventForVideo, setSelectedEventForVideo] = useState<any | null>(null);
    const [isFormModalOpen, setIsFormModalOpen] = useState(false);
    const [isVideoModalOpen, setIsVideoModalOpen] = useState(false);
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

    const handleOpenFormModal = (event: any | null = null) => {
        setSelectedEventForForm(event);
        setIsFormModalOpen(true);
    };

    const handleCloseFormModal = () => {
        setIsFormModalOpen(false);
        setSelectedEventForForm(null);
    };
    
    const handleOpenVideoModal = (event: any) => {
        setSelectedEventForVideo(event);
        setIsVideoModalOpen(true);
    };

    const handleCloseVideoModal = () => {
        setIsVideoModalOpen(false);
        setSelectedEventForVideo(null);
    };

    const handleSave = (updatedEvent?: any) => {
        handleCloseFormModal();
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
                <Button className="gap-2 px-4 py-2" onClick={() => handleOpenFormModal()}>
                    <Icon name="Plus" className="w-4 h-4" /> Add Event
                </Button>
            </div>

            {isLoading ? (
                <p>Loading events...</p>
            ) : (
                <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6">
                    {events.map(event => (
                        <Card key={event.id} className="h-full flex flex-col hover:shadow-lg transition-shadow duration-300">
                            <button onClick={() => handleOpenFormModal(event)} className="text-left w-full h-full flex flex-col flex-grow">
                                <CardHeader>
                                    <div className="flex justify-between items-start">
                                        <CardTitle className="line-clamp-2">{event.name}</CardTitle>
                                        <EventStatusBadge startTime={event.startDateTime} endTime={event.endDateTime} />
                                    </div>
                                </CardHeader>
                                <CardContent className="flex-grow flex flex-col justify-between">
                                    <div>
                                        <div className="flex items-center text-sm text-muted-foreground mb-3">
                                            <Icon name="Calendar" className="w-4 h-4 mr-2" />
                                            <span>{new Date(event.startDateTime).toLocaleDateString()}</span>
                                        </div>
                                        <p className="text-sm line-clamp-3">{event.notes || 'No description.'}</p>
                                    </div>
                                    <div className="flex items-center text-sm text-muted-foreground mt-4 pt-4 border-t">
                                        <Icon name="Users" className="w-4 h-4 mr-2" />
                                        <span>{event.guests?.length || 0} Guest(s)</span>
                                    </div>
                                </CardContent>
                            </button>
                            <div className="p-4 border-t">
                                <Button variant="secondary" className="gap-2 px-4 py-2" onClick={() => handleOpenVideoModal(event)}>
                                    <Icon name="Film" className="w-4 h-4" /> Create Video Invitation
                                </Button>
                            </div>
                        </Card>
                    ))}
                </div>
            )}
            
            {isFormModalOpen && (
                <EventFormModal 
                    event={selectedEventForForm} 
                    onClose={handleCloseFormModal} 
                    onSave={handleSave} 
                />
            )}

            {isVideoModalOpen && (
                <Modal isOpen={isVideoModalOpen} onClose={handleCloseVideoModal}>
                    <EventVideoRenderer eventData={selectedEventForVideo} />
                </Modal>
            )}
        </div>
    );
}