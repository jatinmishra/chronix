'use client';

import { useState, useEffect } from 'react';
import { apiService } from '@/lib/api';
import { Button } from '@/components/ui/Button';
import { Card, CardContent } from '@/components/ui/Card';
import { Icon } from '@/components/shared/Icon';
import { GuestFormModal } from '@/components/shared/GuestFormModal';

export default function GuestsPage() {
    const [guests, setGuests] = useState<any[]>([]);
    const [selectedGuest, setSelectedGuest] = useState<any | null>(null);
    const [isModalOpen, setIsModalOpen] = useState(false);
    const [isLoading, setIsLoading] = useState(true);

    const fetchGuests = async () => {
        setIsLoading(true);
        try {
            const data = await apiService.getGuests();
            setGuests(data);
        } catch (err) {
            console.error("Failed to fetch guests:", err);
        } finally {
            setIsLoading(false);
        }
    };

    useEffect(() => {
        fetchGuests();
    }, []);

    const handleOpenModal = (guest: any | null = null) => {
        setSelectedGuest(guest);
        setIsModalOpen(true);
    };

    const handleCloseModal = () => {
        setIsModalOpen(false);
        setSelectedGuest(null);
    };
    
    const handleSave = () => {
        handleCloseModal();
        fetchGuests(); // Refetch guests after saving
    };

    return (
        <div>
            <div className="flex justify-between items-center mb-6">
                <h2 className="text-3xl font-bold">Guests</h2>
                <Button className="gap-2 px-4 py-2" onClick={() => handleOpenModal()}>
                    <Icon name="UserPlus" className="w-4 h-4" /> Add Guest
                </Button>
            </div>

            <Card>
                <CardContent className="p-0">
                    {isLoading ? (
                        <p className="p-6 text-center">Loading guests...</p>
                    ) : (
                        <table className="w-full">
                            <thead className="border-b">
                                <tr className="text-left text-sm text-muted-foreground">
                                    <th className="p-4 font-medium">Name</th>
                                    <th className="p-4 font-medium">Email</th>
                                    <th className="p-4 font-medium">Phone</th>
                                    <th className="p-4 font-medium text-right">Actions</th>
                                </tr>
                            </thead>
                            <tbody>
                                {guests.map(guest => (
                                    <tr key={guest.id} className="border-b last:border-b-0">
                                        <td className="p-4 font-medium">{guest.name}</td>
                                        <td className="p-4 text-muted-foreground">{guest.email}</td>
                                        <td className="p-4 text-muted-foreground">{guest.phone || 'N/A'}</td>
                                        <td className="p-4 text-right">
                                            <Button variant="ghost" className="px-4 py-2" onClick={() => handleOpenModal(guest)}>
                                                Edit
                                            </Button>
                                        </td>
                                    </tr>
                                ))}
                            </tbody>
                        </table>
                    )}
                </CardContent>
            </Card>
            
            {isModalOpen && (
                <GuestFormModal 
                    guest={selectedGuest} 
                    onClose={handleCloseModal} 
                    onSave={handleSave} 
                />
            )}
        </div>
    );
}