export interface User {
  id: string;
  name: string;
  email: string;
}

export interface CreateUserDTO {
  name: string;
  email: string;
  password: string;
}

export interface LoginRequestDTO {
  email: string;
  password: string;
}

export interface UpdateUserDTO {
  name: string;
}

export interface TokenDTO {
  token: string;
}

export interface Guest {
  id: string;
  name: string;
  email: string;
  phone?: string;
  notes?: string;
}

export type GuestDTO = Omit<Guest, 'id'>;

export interface Event {
  id: string;
  name: string;
  startDateTime: string;
  endDateTime: string;
  notes?: string;
  guests?: Guest[];
  placeId?: string;
}

export interface EventDTO {
  name: string;
  startDateTime: string;
  endDateTime: string;
  notes?: string;
  guestIDs?: string[];
  placeId?: string | null;
}

export interface PlaceSearchResult {
  placeId: string;
  description: string;
}

export interface PlaceDetails {
  placeId: string;
  name: string;
  formattedAddress: string;
  latitude: number;
  longitude: number;
}

export interface APIError {
  error: boolean;
  reason: string;
}

/** Everything the app asks of the server. REST and GraphQL both implement it. */
export interface ApiService {
  login(credentials: LoginRequestDTO): Promise<TokenDTO>;
  signup(user: CreateUserDTO): Promise<User>;
  getProfile(): Promise<User>;
  updateProfile(user: UpdateUserDTO): Promise<User>;
  getEvents(): Promise<Event[]>;
  getEvent(id: string): Promise<Event>;
  createEvent(event: EventDTO): Promise<Event>;
  updateEvent(id: string, event: EventDTO): Promise<Event>;
  deleteEvent(id: string): Promise<void>;
  getGuests(): Promise<Guest[]>;
  createGuest(guest: GuestDTO): Promise<Guest>;
  updateGuest(id: string, guest: GuestDTO): Promise<Guest>;
  deleteGuest(id: string): Promise<void>;
  searchPlaces(query: string): Promise<PlaceSearchResult[]>;
  getPlaceDetails(placeId: string): Promise<PlaceDetails>;
}
