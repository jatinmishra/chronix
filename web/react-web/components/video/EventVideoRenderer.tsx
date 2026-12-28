'use client';

import { useI18n } from '@/hooks/useI18n';
import { useSyncExternalStore } from 'react';
import { Player } from '@remotion/player';
import { EventVideo, eventVideoSchema } from '@/chronix-video/src/EventVideo';
import type { Event } from '@/types/api';

const subscribe = () => () => {};

export const EventVideoRenderer = ({ eventData }: { eventData: Event }) => {
    const { t, locale, timeZone } = useI18n();
    // The player only works in the browser.
    const isClient = useSyncExternalStore(subscribe, () => true, () => false);

    return (
            <div className="aspect-video w-full rounded-lg overflow-hidden border bg-black">
                {isClient && (
                    <Player
                        component={EventVideo}
                        compositionWidth={1920}
                        compositionHeight={1080}
                        fps={30}
                        durationInFrames={180}
                        controls
                        loop
                        autoPlay
                        schema={eventVideoSchema}
                        inputProps={{
                            name: eventData.name,
                            startDateTime: eventData.startDateTime,
                            notes: eventData.notes,
                            guests: eventData.guests ?? [],
                            primaryColor: '#6366F1',
                            locale,
                            timeZone,
                            guestsLabel: t('Featured Guests'),
                            // Passing the placeholder through lets the video fill in its own count.
                            moreLabel: t('+{count} more attendees'),
                        }}
                        style={{ width: '100%' }}
                    />
                )}
            </div>
    );
};
