'use client';

import { useState, useEffect, createContext, useContext, ReactNode } from 'react';
import { apiService } from '@/lib/api';

const AuthContext = createContext<any>(null);

export const AuthProvider = ({ children }: { children: ReactNode }) => {
    const [user, setUser] = useState(null);
    const [token, setToken] = useState<string | null>(null);
    const [isLoading, setIsLoading] = useState(true);
    
    useEffect(() => {
        setToken(localStorage.getItem('authToken'));
    }, []);

    useEffect(() => {
        const loadUser = async () => {
            if (token) {
                try {
                    const profile = await apiService.getProfile();
                    setUser(profile);
                } catch (error) {
                    console.error("Failed to fetch profile", error);
                    logout();
                }
            }
            setIsLoading(false);
        };
        loadUser();
    }, [token]);

    const login = async (credentials: any) => {
        const { token } = await apiService.login(credentials);
        localStorage.setItem('authToken', token);
        setToken(token);
    };

    const signup = async (userData: any) => {
        await apiService.signup(userData);
    };
    
    const logout = () => {
        localStorage.removeItem('authToken');
        setToken(null);
        setUser(null);
    };

    const value = { user, token, isLoading, login, signup, logout, setUser };
    
    return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
};

export const useAuth = () => useContext(AuthContext);