'use client';

import { useState, useEffect, useCallback, createContext, useContext, ReactNode } from 'react';
import { apiService, TOKEN_KEY, UNAUTHORIZED_EVENT } from '@/lib/api';
import type { CreateUserDTO, LoginRequestDTO, User } from '@/types/api';

interface AuthState {
    user: User | null;
    /** True until a stored token has been checked. */
    isLoading: boolean;
    login: (credentials: LoginRequestDTO) => Promise<void>;
    signup: (user: CreateUserDTO) => Promise<void>;
    logout: () => void;
    setUser: (user: User) => void;
}

const AuthContext = createContext<AuthState | null>(null);

export const AuthProvider = ({ children }: { children: ReactNode }) => {
    const [user, setUser] = useState<User | null>(null);
    const [isLoading, setIsLoading] = useState(true);

    const logout = useCallback(() => {
        localStorage.removeItem(TOKEN_KEY);
        setUser(null);
    }, []);

    // Restore the session once on page load.
    useEffect(() => {
        const restore = async () => {
            if (localStorage.getItem(TOKEN_KEY)) {
                try {
                    setUser(await apiService.getProfile());
                } catch (error) {
                    // A rejected token signs out through UNAUTHORIZED_EVENT. Anything else
                    // (server restarting, no network) keeps it, so a reload can try again.
                    console.error('Failed to fetch profile', error);
                }
            }
            setIsLoading(false);
        };
        restore();
    }, []);

    useEffect(() => {
        window.addEventListener(UNAUTHORIZED_EVENT, logout);
        return () => window.removeEventListener(UNAUTHORIZED_EVENT, logout);
    }, [logout]);

    // Follow sign-in and sign-out from other tabs, which share the token.
    useEffect(() => {
        const sync = (event: StorageEvent) => {
            if (event.key === TOKEN_KEY) window.location.reload();
        };
        window.addEventListener('storage', sync);
        return () => window.removeEventListener('storage', sync);
    }, []);

    const login = async (credentials: LoginRequestDTO) => {
        const { token } = await apiService.login(credentials);
        localStorage.setItem(TOKEN_KEY, token);
        setUser(await apiService.getProfile());
    };

    const signup = async (newUser: CreateUserDTO) => {
        await apiService.signup(newUser);
    };

    return (
        <AuthContext.Provider value={{ user, isLoading, login, signup, logout, setUser }}>
            {children}
        </AuthContext.Provider>
    );
};

export const useAuth = () => {
    const context = useContext(AuthContext);
    if (!context) throw new Error('useAuth must be used inside <AuthProvider>.');
    return context;
};
