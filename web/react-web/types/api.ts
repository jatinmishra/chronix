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

export interface Event {
  id: string;
  name: string;
  startDateTime: string;
  endDateTime: string;
  notes?: string;
  guests?: Guest[];
}

export interface EventDTO {
  name: string;
  startDateTime: string;
  endDateTime: string;
  notes?: string;
  guestIDs?: string[];
}

export interface Guest {
  id: string;
  name: string;
  email: string;
  phone?: string;
}

export interface GuestDTO {
  name: string;
  email: string;
  phone?: string;
}

export interface APIError {
  error: boolean;
  reason: string;
}