// The GraphQL implementation of ApiService. It returns the same shapes as REST,
// so screens cannot tell which one is in use.
import type {
    ApiService, Event, EventDTO, Guest, GuestDTO, PlaceDetails, PlaceSearchResult, TokenDTO, User,
} from '@/types/api';

export interface GraphQLOptions {
    url: string;
    getToken: () => string | null;
    /** Called when the server rejects a token we sent. */
    onUnauthorized: () => void;
    /** Called when the server has no GraphQL endpoint. */
    onUnavailable?: () => void;
}

interface GraphQLResponse {
    data?: Record<string, unknown> | null;
    errors?: { message: string; extensions?: { code?: string } }[];
    /** Set by REST-style errors, such as a body that is too large. */
    reason?: string;
}

const USER = 'id name email';
const GUEST = 'id name email phone notes';
const EVENT = `id name startDateTime endDateTime notes placeId guests { ${GUEST} }`;

/** REST leaves empty values out of a response; GraphQL sends null. */
const withoutNulls = (value: unknown): unknown => {
    if (Array.isArray(value)) return value.map(withoutNulls);
    if (value === null || typeof value !== 'object') return value;
    return Object.fromEntries(Object.entries(value)
        .filter(([, entry]) => entry !== null)
        .map(([key, entry]) => [key, withoutNulls(entry)]));
};

// GraphQL rejects unknown input fields, so pick them one by one.
const eventInput = ({ name, startDateTime, endDateTime, notes, guestIDs, placeId }: EventDTO) =>
    ({ name, startDateTime, endDateTime, notes, guestIDs, placeId });
const guestInput = ({ name, email, phone, notes }: GuestDTO) => ({ name, email, phone, notes });

export const createGraphqlService = ({ url, getToken, onUnauthorized, onUnavailable }: GraphQLOptions): ApiService => {
    /** Runs a document with one root field and returns that field. */
    async function run<T>(field: string, query: string, variables?: Record<string, unknown>): Promise<T> {
        const token = getToken();
        const response = await fetch(url, {
            method: 'POST',
            headers: { 'Content-Type': 'application/json', ...(token && { Authorization: `Bearer ${token}` }) },
            body: JSON.stringify({ query, variables }),
        });

        if (response.status === 404) onUnavailable?.();
        const body: GraphQLResponse | null = await response.json().catch(() => null);
        const error = body?.errors?.[0];
        if (error) {
            if (error.extensions?.code === 'UNAUTHENTICATED' && token) onUnauthorized();
            throw new Error(error.message);
        }
        if (!response.ok || !body?.data) throw new Error(body?.reason ?? `Request failed (${response.status})`);
        return withoutNulls(body.data[field]) as T;
    }

    return {
        login: ({ email, password }) => run<TokenDTO>('login',
            'mutation Login($email: String!, $password: String!) { login(email: $email, password: $password) { token } }',
            { email, password }),
        signup: ({ name, email, password }) => run<User>('signup',
            `mutation Signup($input: SignupInput!) { signup(input: $input) { ${USER} } }`,
            { input: { name, email, password } }),
        getProfile: () => run<User>('profile', `query Profile { profile { ${USER} } }`),
        updateProfile: ({ name }) => run<User>('updateProfile',
            `mutation UpdateProfile($input: ProfileInput!) { updateProfile(input: $input) { ${USER} } }`,
            { input: { name } }),
        getEvents: () => run<Event[]>('events', `query Events { events { ${EVENT} } }`),
        getEvent: id => run<Event>('event', `query Event($id: UUID!) { event(id: $id) { ${EVENT} } }`, { id }),
        createEvent: event => run<Event>('createEvent',
            `mutation CreateEvent($input: EventInput!) { createEvent(input: $input) { ${EVENT} } }`,
            { input: eventInput(event) }),
        updateEvent: (id, event) => run<Event>('updateEvent',
            `mutation UpdateEvent($id: UUID!, $input: EventInput!) { updateEvent(id: $id, input: $input) { ${EVENT} } }`,
            { id, input: eventInput(event) }),
        deleteEvent: async id => {
            await run('deleteEvent', 'mutation DeleteEvent($id: UUID!) { deleteEvent(id: $id) }', { id });
        },
        getGuests: () => run<Guest[]>('guests', `query Guests { guests { ${GUEST} } }`),
        createGuest: guest => run<Guest>('createGuest',
            `mutation CreateGuest($input: GuestInput!) { createGuest(input: $input) { ${GUEST} } }`,
            { input: guestInput(guest) }),
        updateGuest: (id, guest) => run<Guest>('updateGuest',
            `mutation UpdateGuest($id: UUID!, $input: GuestInput!) { updateGuest(id: $id, input: $input) { ${GUEST} } }`,
            { id, input: guestInput(guest) }),
        deleteGuest: async id => {
            await run('deleteGuest', 'mutation DeleteGuest($id: UUID!) { deleteGuest(id: $id) }', { id });
        },
        searchPlaces: query => run<PlaceSearchResult[]>('searchPlaces',
            'query SearchPlaces($query: String!) { searchPlaces(query: $query) { placeId description } }',
            { query }),
        getPlaceDetails: placeId => run<PlaceDetails>('place',
            'query Place($placeId: String!) { place(placeId: $placeId) { placeId name formattedAddress latitude longitude } }',
            { placeId }),
    };
};
