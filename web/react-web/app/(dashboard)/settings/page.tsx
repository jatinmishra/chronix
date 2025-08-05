'use client';

import { useState, useEffect } from 'react';
import { useAuth } from '@/hooks/useAuth';
import { Button } from '@/components/ui/Button';
import { Input } from '@/components/ui/Input';
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/Card';
import { apiService } from '@/lib/api';

export default function SettingsPage() {
    const { user, setUser, logout } = useAuth();
    const [name, setName] = useState('');
    const [isLoading, setIsLoading] = useState(false);

    useEffect(() => {
        if (user) {
            setName(user.name);
        }
    }, [user]);

    const handleUpdateProfile = async () => {
        setIsLoading(true);
        try {
            const updatedUser = await apiService.updateProfile({ name });
            setUser(updatedUser); // Update the user in the auth context
            alert('Profile updated successfully!');
        } catch (error) {
            console.error("Failed to update profile", error);
            alert(`Error: ${error instanceof Error ? error.message : 'An unknown error occurred'}`);
        } finally {
            setIsLoading(false);
        }
    };

    return (
        <div>
            <h2 className="text-3xl font-bold mb-6">Settings</h2>
            <div className="space-y-6 max-w-lg">
                <Card>
                    <CardHeader>
                        <CardTitle>User Profile</CardTitle>
                    </CardHeader>
                    <CardContent className="space-y-4">
                        <div>
                            <label className="text-sm font-medium text-muted-foreground">Name</label>
                            <Input 
                                value={name} 
                                onChange={(e) => setName(e.target.value)} 
                                className="mt-1" 
                            />
                        </div>
                        <div>
                            <label className="text-sm font-medium text-muted-foreground">Email</label>
                            <Input 
                                value={user?.email || ''} 
                                disabled 
                                className="mt-1 bg-secondary" 
                            />
                        </div>
                        <Button 
                            onClick={handleUpdateProfile} 
                            disabled={isLoading || name === user?.name}
                            className="w-full px-4 py-2"
                        >
                            {isLoading ? 'Updating...' : 'Update Profile'}
                        </Button>
                    </CardContent>
                </Card>
            </div>
        </div>
    );
}