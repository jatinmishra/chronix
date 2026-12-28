import { useI18n } from '@/hooks/useI18n';
import { useState } from 'react';
import { apiService, errorMessage } from '@/lib/api';
import { Button } from '@/components/ui/Button';
import { Input } from '@/components/ui/Input';
import type { PlaceSearchResult } from '@/types/api';

interface PlaceSearchInputProps {
    value: string;
    onChange: (placeId: string | null, description: string) => void;
}

/**
 * Searches only when asked. The geocoder's usage policy forbids
 * search-as-you-type.
 */
export const PlaceSearchInput = ({ value, onChange }: PlaceSearchInputProps) => {
    const [results, setResults] = useState<PlaceSearchResult[] | null>(null);
    const [isLoading, setIsLoading] = useState(false);
    const [error, setError] = useState('');
    const { t } = useI18n();

    const search = async () => {
        if (value.trim().length < 3) {
            setError(t('Type at least 3 characters.'));
            return;
        }
        setError('');
        setIsLoading(true);
        try {
            setResults(await apiService.searchPlaces(value));
        } catch (err) {
            setError(errorMessage(err));
        } finally {
            setIsLoading(false);
        }
    };

    return (
        <div className="relative w-full">
            <label htmlFor="location" className="text-sm font-medium">{t('Location')}</label>
            <div className="mt-1.5 flex gap-2">
                <Input
                    id="location"
                    value={value}
                    // Typed text is not a place until one is picked, so drop the old ID.
                    onChange={e => { onChange(null, e.target.value); setResults(null); }}
                    onKeyDown={e => { if (e.key === 'Enter') { e.preventDefault(); search(); } }}
                    placeholder={t('Type an address, then press Search')}
                    autoComplete="off"
                />
                <Button type="button" variant="secondary" onClick={search} disabled={isLoading}>
                    {isLoading ? t('Searching…') : t('Search')}
                </Button>
            </div>
            {error && <p role="alert" className="mt-1 text-sm text-destructive">{error}</p>}
            {results && (
                <ul className="absolute z-50 w-full mt-1 bg-card border rounded-xl shadow-lift max-h-60 overflow-auto">
                    {results.length === 0 && <li className="px-4 py-2 text-sm text-muted-foreground">{t('No results found.')}</li>}
                    {results.map(place => (
                        <li key={place.placeId}>
                            <button
                                type="button"
                                className="w-full px-4 py-2 text-left text-sm hover:bg-accent"
                                onClick={() => { onChange(place.placeId, place.description); setResults(null); }}
                            >
                                {place.description}
                            </button>
                        </li>
                    ))}
                </ul>
            )}
            <p className="mt-1 text-xs text-muted-foreground">{t('Search data © OpenStreetMap contributors')}</p>
        </div>
    );
};
