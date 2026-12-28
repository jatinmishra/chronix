import { getPreferences, savePreferences } from '@/hooks/usePreferences';
import { createGraphqlService } from '@/lib/graphql';
import type {
    ApiService, CreateUserDTO, Event, EventDTO, Guest, GuestDTO, LoginRequestDTO,
    PlaceDetails, PlaceSearchResult, TokenDTO, UpdateUserDTO, User,
} from '@/types/api';

const API_BASE_URL = process.env.NEXT_PUBLIC_API_BASE_URL ?? 'http://localhost:8080/api';
const GRAPHQL_URL = process.env.NEXT_PUBLIC_GRAPHQL_URL ?? API_BASE_URL.replace(/\/api\/?$/, '/graphql');

export const TOKEN_KEY = 'authToken';
/** Fired when the server rejects our token, so the app can sign out. */
export const UNAUTHORIZED_EVENT = 'chronix:unauthorized';

const getToken = () => (typeof window !== 'undefined' ? localStorage.getItem(TOKEN_KEY) : null);
const onUnauthorized = () => window.dispatchEvent(new Event(UNAUTHORIZED_EVENT));

async function request<T>(endpoint: string, options: RequestInit = {}): Promise<T> {
    const token = getToken();
    const response = await fetch(`${API_BASE_URL}${endpoint}`, {
        ...options,
        headers: {
            'Content-Type': 'application/json',
            ...(token && { Authorization: `Bearer ${token}` }),
            ...options.headers,
        },
    });

    if (!response.ok) {
        if (response.status === 401 && token) onUnauthorized();
        // A proxy or crash may answer with something other than JSON.
        const body = await response.json().catch(() => null);
        throw new Error(body?.reason ?? `Request failed (${response.status})`);
    }
    if (response.status === 204) return undefined as T;
    return response.json();
}

const send = <T>(method: string, endpoint: string, body?: unknown) =>
    request<T>(endpoint, { method, body: body === undefined ? undefined : JSON.stringify(body) });

const restService: ApiService = {
    login: (credentials: LoginRequestDTO) => send<TokenDTO>('POST', '/users/login', credentials),
    signup: (user: CreateUserDTO) => send<User>('POST', '/users/signup', user),
    getProfile: () => request<User>('/users/profile'),
    updateProfile: (user: UpdateUserDTO) => send<User>('PUT', '/users/profile', user),
    getEvents: () => request<Event[]>('/events'),
    getEvent: (id: string) => request<Event>(`/events/${id}`),
    createEvent: (event: EventDTO) => send<Event>('POST', '/events', event),
    updateEvent: (id: string, event: EventDTO) => send<Event>('PUT', `/events/${id}`, event),
    deleteEvent: (id: string) => send<void>('DELETE', `/events/${id}`),
    getGuests: () => request<Guest[]>('/guests'),
    createGuest: (guest: GuestDTO) => send<Guest>('POST', '/guests', guest),
    updateGuest: (id: string, guest: GuestDTO) => send<Guest>('PUT', `/guests/${id}`, guest),
    deleteGuest: (id: string) => send<void>('DELETE', `/guests/${id}`),
    searchPlaces: (query: string) => request<PlaceSearchResult[]>(`/places/search?q=${encodeURIComponent(query)}`),
    getPlaceDetails: (placeId: string) => request<PlaceDetails>(`/places/details/${encodeURIComponent(placeId)}`),
};

const graphqlService = createGraphqlService({
    url: GRAPHQL_URL, getToken, onUnauthorized,
    // A REST-only server would otherwise lock the user out: the switch is behind sign-in.
    onUnavailable: () => savePreferences({ ...getPreferences(), protocol: 'rest' }),
});

/** Calls the server with whichever protocol is chosen in Settings at that moment. */
export const apiService = new Proxy(restService, {
    get: (_, method: keyof ApiService) =>
        (getPreferences().protocol === 'graphql' ? graphqlService : restService)[method],
});

/** Older servers only speak REST, so check before switching. */
export const isGraphqlAvailable = () => fetch(GRAPHQL_URL, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ query: '{ health }' }),
}).then(async response => response.ok && (await response.json()).data?.health === 'ok').catch(() => false);

export const errorMessage = (error: unknown) =>
    error instanceof Error ? error.message : 'An unknown error occurred';
