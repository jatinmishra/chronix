// --- API SERVICE ---
const API_BASE_URL = 'http://localhost:8080/api';

export const apiService = {
    async request(endpoint: string, options: RequestInit = {}) {
        const token = typeof window !== 'undefined' ? localStorage.getItem('authToken') : null;
        const config: RequestInit = {
            ...options,
            headers: {
                'Content-Type': 'application/json',
                ...(token && { Authorization: `Bearer ${token}` }),
                ...options.headers,
            },
        };
        const response = await fetch(`${API_BASE_URL}${endpoint}`, config);
        if (!response.ok) {
            const error = await response.json();
            throw new Error(error.reason || 'An error occurred');
        }
        if (response.status === 204) return null;
        return response.json();
    },
    login: (credentials: any) => apiService.request('/users/login', { method: 'POST', body: JSON.stringify(credentials) }),
    signup: (userData: any) => apiService.request('/users/signup', { method: 'POST', body: JSON.stringify(userData) }),
    getProfile: () => apiService.request('/users/profile'),
    updateProfile: (userData: any) => apiService.request('/users/profile', { method: 'PUT', body: JSON.stringify(userData) }),
    getEvents: () => apiService.request('/events'),
    getEvent: (id: string) => apiService.request(`/events/${id}`), // <-- ADD THIS LINE
    createEvent: (eventData: any) => apiService.request('/events', { method: 'POST', body: JSON.stringify(eventData) }),
    updateEvent: (id: string, eventData: any) => apiService.request(`/events/${id}`, { method: 'PUT', body: JSON.stringify(eventData) }),
    deleteEvent: (id: string) => apiService.request(`/events/${id}`, { method: 'DELETE' }),
    getGuests: () => apiService.request('/guests'),
    createGuest: (guestData: any) => apiService.request('/guests', { method: 'POST', body: JSON.stringify(guestData) }),
    updateGuest: (id: string, guestData: any) => apiService.request(`/guests/${id}`, { method: 'PUT', body: JSON.stringify(guestData) }),
    deleteGuest: (id: string) => apiService.request(`/guests/${id}`, { method: 'DELETE' }),
};